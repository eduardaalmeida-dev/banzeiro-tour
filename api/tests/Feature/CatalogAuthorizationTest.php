<?php

namespace Tests\Feature;

use App\Models\BoatTrip;
use App\Models\CatalogMedia;
use App\Models\Craft;
use App\Models\ProviderProfile;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CatalogAuthorizationTest extends TestCase
{
    use RefreshDatabase;

    public function test_provider_only_reads_and_updates_own_catalog_items(): void
    {
        $owner = $this->provider('barqueiro');
        $other = $this->provider('barqueiro');
        $ownerTrip = BoatTrip::factory()->for($owner)->create();
        $otherTrip = BoatTrip::factory()->for($other)->create();

        Sanctum::actingAs($owner);

        $this->getJson('/api/me/catalog/boat-trips')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.client_uuid', $ownerTrip->client_uuid);

        $this->patchJson("/api/me/catalog/boat-trips/{$otherTrip->client_uuid}", [
            'client_uuid' => $otherTrip->client_uuid,
            'boat_name' => 'Tentativa indevida',
            'origin' => 'Manaus',
            'destination' => 'Tumbira',
            'departure_time' => '08:30',
            'max_capacity' => 8,
            'price_per_seat' => 120,
            'version' => 1,
        ])->assertNotFound();

        $this->assertFalse($owner->can('update', $otherTrip));
    }

    public function test_owner_catalog_supports_cursor_pagination(): void
    {
        $owner = $this->provider('barqueiro');
        BoatTrip::factory()->count(21)->for($owner)->create();
        Sanctum::actingAs($owner);

        $this->getJson('/api/me/catalog/boat-trips?per_page=20')
            ->assertOk()
            ->assertJsonCount(20, 'data')
            ->assertJsonPath('next_cursor', '20');

        $this->getJson('/api/me/catalog/boat-trips?per_page=20&cursor=20')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('next_cursor', null);
    }

    public function test_only_the_matching_provider_profile_can_create_a_catalog_type(): void
    {
        Sanctum::actingAs($this->provider('guia'));

        $this->postJson('/api/me/catalog/boat-trips', $this->boatTripPayload())
            ->assertForbidden();
    }

    public function test_authenticated_profile_endpoint_returns_safe_profile_data(): void
    {
        $user = $this->provider('guia');
        ProviderProfile::query()->whereKey($user->providerProfile->id)->update([
            'service_description' => 'Vivências guiadas na floresta.',
            'verified' => true,
        ]);
        Sanctum::actingAs($user);

        $this->getJson('/api/me')
            ->assertOk()
            ->assertJsonPath('id', $user->id)
            ->assertJsonPath('name', $user->name)
            ->assertJsonPath('profile_type', 'guia')
            ->assertJsonPath('verified', true)
            ->assertJsonPath('service_description', 'Vivências guiadas na floresta.')
            ->assertJsonMissingPath('professional_metadata')
            ->assertJsonMissingPath('phone');
    }

    public function test_catalog_creation_is_idempotent_and_updates_increment_version(): void
    {
        Sanctum::actingAs($this->provider('barqueiro'));
        $payload = $this->boatTripPayload();

        $created = $this->postJson('/api/me/catalog/boat-trips', $payload)
            ->assertCreated()
            ->assertJsonPath('client_uuid', $payload['client_uuid']);

        $createdId = $created->json('id');

        $this->postJson('/api/me/catalog/boat-trips', $payload)
            ->assertOk()
            ->assertJsonPath('id', $createdId)
            ->assertJsonPath('version', 1);

        $this->patchJson("/api/me/catalog/boat-trips/{$payload['client_uuid']}", [
            ...$payload,
            'boat_name' => 'Voadeira atualizada',
            'version' => 1,
        ])->assertOk()
            ->assertJsonPath('data.boat_name', 'Voadeira atualizada')
            ->assertJsonPath('version', 2);

        $this->assertDatabaseCount('boat_trips', 1);
    }

    public function test_stale_catalog_update_returns_current_server_representation(): void
    {
        $owner = $this->provider('barqueiro');
        $trip = BoatTrip::factory()->for($owner)->create(['version' => 2]);
        Sanctum::actingAs($owner);

        $this->patchJson("/api/me/catalog/boat-trips/{$trip->client_uuid}", [
            ...$this->boatTripPayload(),
            'client_uuid' => $trip->client_uuid,
            'version' => 1,
        ])->assertConflict()
            ->assertJsonPath('current.client_uuid', $trip->client_uuid)
            ->assertJsonPath('current.version', 2);

        $this->assertDatabaseHas('boat_trips', [
            'id' => $trip->id,
            'version' => 2,
        ]);
    }

    public function test_owner_can_upload_media_once_and_other_provider_cannot_upload_to_item(): void
    {
        Storage::fake('public');
        $owner = $this->provider('artesa');
        $other = $this->provider('artesa');
        $craft = Craft::factory()->for($owner)->create();
        Sanctum::actingAs($owner);
        $mediaUuid = fake()->uuid();

        $this->postJson("/api/me/catalog/crafts/{$craft->client_uuid}/media", [
            'client_uuid' => $mediaUuid,
            'file' => UploadedFile::fake()->image('biojoia.jpg'),
        ])->assertCreated()
            ->assertJsonPath('client_uuid', $mediaUuid);

        $media = CatalogMedia::query()->sole();
        Storage::disk('public')->assertExists($media->path);
        $this->assertNotNull($craft->fresh()->photo_path);

        Sanctum::actingAs($other);
        $this->postJson("/api/me/catalog/crafts/{$craft->client_uuid}/media", [
            'client_uuid' => fake()->uuid(),
            'file' => UploadedFile::fake()->image('tentativa.jpg'),
        ])->assertNotFound();

        $this->assertDatabaseCount('catalog_media', 1);
    }

    /**
     * @return array<string, mixed>
     */
    private function boatTripPayload(): array
    {
        return [
            'client_uuid' => fake()->uuid(),
            'boat_name' => 'Voadeira Rio Negro II',
            'origin' => 'Manaus',
            'destination' => 'Tumbira',
            'departure_time' => '08:30',
            'max_capacity' => 8,
            'current_booked' => 0,
            'price_per_seat' => 120,
        ];
    }

    private function provider(string $profileType): User
    {
        $user = User::factory()->create(['profile_type' => $profileType]);
        ProviderProfile::factory()->for($user)->create();

        return $user;
    }
}
