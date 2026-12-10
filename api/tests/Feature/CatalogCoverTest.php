<?php

namespace Tests\Feature;

use App\Models\BoatTrip;
use App\Models\CatalogMedia;
use App\Models\Craft;
use App\Models\Meal;
use App\Models\ProviderProfile;
use App\Models\Trail;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class CatalogCoverTest extends TestCase
{
    use RefreshDatabase;

    #[DataProvider('categories')]
    public function test_cover_upload_is_private_versioned_and_idempotent_for_every_category(string $type, string $role, string $model): void
    {
        Storage::fake('local');
        $owner = User::factory()->create(['profile_type' => $role]);
        $item = $model::factory()->for($owner)->create();
        Sanctum::actingAs($owner);
        $uuid = fake()->uuid();
        $payload = ['client_uuid' => $uuid, 'role' => 'cover', 'item_version' => 1, 'file' => UploadedFile::fake()->image('cover.png')];
        $path = "/api/me/catalog/{$type}/{$item->client_uuid}/media";

        $first = $this->postJson($path, $payload)->assertCreated();
        $this->postJson($path, $payload)->assertOk()->assertJsonPath('id', $first->json('id'))
            ->assertJsonPath('item.version', 2);

        $media = CatalogMedia::query()->sole();
        Storage::disk('local')->assertExists($media->path);
        $this->assertSame('local', $media->disk);
        $this->assertSame('image/png', $media->mime_type);
        $this->assertSame($media->id, $item->fresh()->cover_media_id);
        $first->assertJsonPath('item.data.cover_media_uuid', $uuid)->assertJsonPath('item.version', 2);
        $this->assertStringContainsString('/cover/'.$uuid, $first->json('url'));
        $this->assertCount(1, Storage::disk('local')->allFiles());
    }

    public function test_stale_or_reused_upload_cannot_replace_a_newer_cover(): void
    {
        Storage::fake('local');
        $owner = User::factory()->create(['profile_type' => 'artesa']);
        $item = Craft::factory()->for($owner)->create();
        $other = Craft::factory()->for($owner)->create();
        Sanctum::actingAs($owner);
        $path = "/api/me/catalog/crafts/{$item->client_uuid}/media";
        $firstUuid = fake()->uuid();
        $first = ['client_uuid' => $firstUuid, 'role' => 'cover', 'item_version' => 1, 'file' => UploadedFile::fake()->image('first.jpg')];
        $this->postJson($path, $first)->assertCreated();
        $next = [...$first, 'client_uuid' => fake()->uuid(), 'file' => UploadedFile::fake()->image('next.jpg')];

        $this->postJson($path, $next)->assertConflict()->assertJsonPath('current.version', 2);
        $this->postJson($path, [...$next, 'item_version' => 2])->assertCreated()->assertJsonPath('item.version', 3);
        $this->postJson($path, $first)->assertOk()->assertJsonPath('item.data.cover_media_uuid', $next['client_uuid']);
        $this->postJson("/api/me/catalog/crafts/{$other->client_uuid}/media", $first)->assertConflict();

        $this->assertDatabaseCount('catalog_media', 2);
        $this->assertCount(2, Storage::disk('local')->allFiles());
        $this->assertSame($next['client_uuid'], $item->fresh()->coverMedia->client_uuid);
    }

    public function test_invalid_files_or_unauthorized_uploads_leave_cover_unchanged(): void
    {
        Storage::fake('local');
        $owner = User::factory()->create(['profile_type' => 'guia']);
        $other = User::factory()->create(['profile_type' => 'guia']);
        $item = Trail::factory()->for($owner)->create();
        $path = "/api/me/catalog/trails/{$item->client_uuid}/media";
        $payload = ['client_uuid' => fake()->uuid(), 'role' => 'cover', 'item_version' => 1, 'file' => UploadedFile::fake()->image('ok.jpg')];

        $this->postJson($path, $payload)->assertUnauthorized();
        Sanctum::actingAs($other);
        $this->postJson($path, $payload)->assertNotFound();
        Sanctum::actingAs($owner);
        $this->postJson($path, [...$payload, 'file' => UploadedFile::fake()->create('unsafe.svg', 1, 'image/svg+xml')])->assertUnprocessable()->assertJsonValidationErrors('file');
        $this->postJson($path, [...$payload, 'file' => UploadedFile::fake()->image('huge.jpg')->size(5121)])->assertUnprocessable()->assertJsonValidationErrors('file');
        $this->postJson($path, array_diff_key($payload, ['item_version' => true]))->assertUnprocessable()->assertJsonValidationErrors('item_version');

        $this->assertNull($item->fresh()->cover_media_id);
        $this->assertDatabaseCount('catalog_media', 0);
        $this->assertCount(0, Storage::disk('local')->allFiles());

        $saved = $this->postJson($path, $payload)->assertCreated();
        $this->postJson($path, [...$payload, 'client_uuid' => fake()->uuid(), 'item_version' => 2,
            'file' => UploadedFile::fake()->create('not-an-image.txt', 1, 'text/plain'),
        ])->assertUnprocessable()->assertJsonValidationErrors('file');
        $this->assertSame($saved->json('id'), $item->fresh()->cover_media_id);
        $this->assertCount(1, Storage::disk('local')->allFiles());
    }

    public function test_public_cover_requires_current_binding_publication_and_verification(): void
    {
        Storage::fake('local');
        $owner = User::factory()->create(['profile_type' => 'guia']);
        ProviderProfile::factory()->for($owner)->create(['verified' => false]);
        $item = Trail::factory()->for($owner)->create(['publication_state' => 'draft']);
        $media = CatalogMedia::factory()->for($owner)->create([
            'catalog_type' => 'trails', 'catalog_client_uuid' => $item->client_uuid,
            'disk' => 'local', 'path' => 'test/cover.png', 'mime_type' => 'image/png',
        ]);
        Storage::disk('local')->put($media->path, 'saved image bytes');
        $item->update(['cover_media_id' => $media->id]);
        $url = $media->coverUrl();

        $this->get($url)->assertNotFound();
        $item->update(['publication_state' => 'published']);
        $this->get($url)->assertNotFound();
        $owner->providerProfile->forceFill(['verified' => true])->save();
        $this->get($url)->assertOk()->assertHeader('Content-Type', 'image/png')->assertStreamedContent('saved image bytes');
        $item->update(['publication_state' => 'draft']);
        Sanctum::actingAs($owner);
        $this->get($url)->assertOk();
        Sanctum::actingAs(User::factory()->create(['profile_type' => 'guia']));
        $this->get($url)->assertNotFound();
        $item->update(['cover_media_id' => null]);
        Sanctum::actingAs($owner);
        $this->get($url)->assertNotFound();
    }

    public static function categories(): array
    {
        return [
            ['boat-trips', 'barqueiro', BoatTrip::class], ['trails', 'guia', Trail::class],
            ['crafts', 'artesa', Craft::class], ['meals', 'cozinheira', Meal::class],
        ];
    }

    public function test_distinct_public_offers_resolve_their_own_cover_when_private_and_media_uuids_match(): void
    {
        Storage::fake('local');
        $clientUuid = fake()->uuid();
        $mediaUuid = fake()->uuid();
        $urls = [];
        foreach (['first image', 'second image'] as $content) {
            $owner = User::factory()->create(['profile_type' => 'guia']);
            ProviderProfile::factory()->for($owner)->create(['verified' => true]);
            $item = Trail::factory()->for($owner)->create(['client_uuid' => $clientUuid]);
            $media = CatalogMedia::factory()->for($owner)->create([
                'catalog_type' => 'trails', 'catalog_client_uuid' => $clientUuid, 'client_uuid' => $mediaUuid,
                'disk' => 'local', 'path' => "covers/{$owner->id}.png", 'mime_type' => 'image/png',
            ]);
            Storage::disk('local')->put($media->path, $content);
            $item->update(['cover_media_id' => $media->id]);
            $urls[] = $media->coverUrl($item);
        }

        $this->get($urls[0])->assertOk()->assertStreamedContent('first image');
        $this->get($urls[1])->assertOk()->assertStreamedContent('second image');
        $this->assertNotSame($urls[0], $urls[1]);
    }
}
