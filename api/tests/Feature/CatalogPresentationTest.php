<?php

namespace Tests\Feature;

use App\Models\BoatTrip;
use App\Models\Craft;
use App\Models\Meal;
use App\Models\ProviderProfile;
use App\Models\Trail;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class CatalogPresentationTest extends TestCase
{
    use RefreshDatabase;

    #[DataProvider('categories')]
    public function test_enriched_catalog_is_created_read_and_updated_with_its_own_description(string $type, string $role, string $model, string $unit): void
    {
        $owner = User::factory()->create(['profile_type' => $role]);
        ProviderProfile::factory()->for($owner)->create(['service_description' => 'Descrição geral do prestador']);
        Sanctum::actingAs($owner);
        $payload = $this->payload($model, $unit);
        $spoofedPublicUuid = fake()->uuid();
        $payload['public_uuid'] = $spoofedPublicUuid;

        $created = $this->postJson("/api/me/catalog/{$type}", $payload)->assertCreated();
        $publicId = $created->json('public_id');
        $this->assertNotSame("{$type}:{$spoofedPublicUuid}", $publicId);

        $created->assertJsonPath('data.public_title', 'Vivência da comunidade')
            ->assertJsonPath('data.offer_description', 'Descrição específica desta oferta')
            ->assertJsonPath('data.community', 'Tumbira')
            ->assertJsonPath('data.price_unit', $unit)
            ->assertJsonPath('data.presentation_version', 1);
        $this->assertDatabaseHas((new $model)->getTable(), [
            'user_id' => $owner->id, 'client_uuid' => $payload['client_uuid'],
            'public_title' => 'Vivência da comunidade', 'community' => 'Tumbira',
        ]);
        $this->getJson("/api/me/catalog/{$type}")->assertOk()->assertJsonPath('data.0.data.offer_description', $payload['offer_description']);
        $this->patchJson("/api/me/catalog/{$type}/{$payload['client_uuid']}", [
            ...$payload, 'public_title' => 'Título atualizado', 'version' => 1,
        ])->assertOk()->assertJsonPath('data.public_title', 'Título atualizado')->assertJsonPath('version', 2)
            ->assertJsonPath('public_id', $publicId);
        $this->assertSame('Descrição geral do prestador', $owner->providerProfile->fresh()->service_description);
    }

    #[DataProvider('invalidPresentation')]
    public function test_invalid_presentation_returns_422_without_creating_offer(string $field, mixed $value): void
    {
        $owner = User::factory()->create(['profile_type' => 'guia']);
        Sanctum::actingAs($owner);
        $payload = [...$this->payload(Trail::class, 'person'), $field => $value];

        $response = $this->postJson('/api/me/catalog/trails', $payload);

        $response->assertUnprocessable()->assertJsonValidationErrors($field);
        $this->assertNotEmpty($response->json("errors.{$field}.0"));
        $this->assertDatabaseCount('trails', 0);
    }

    public function test_missing_enriched_fields_are_required_and_comma_price_is_normalized(): void
    {
        Sanctum::actingAs(User::factory()->create(['profile_type' => 'guia']));
        $payload = $this->payload(Trail::class, 'person');
        $incomplete = $payload;
        unset($incomplete['public_title'], $incomplete['community'], $incomplete['offer_description'], $incomplete['price_unit'], $incomplete['price']);

        $this->postJson('/api/me/catalog/trails', $incomplete)->assertUnprocessable()
            ->assertJsonValidationErrors(['public_title', 'community', 'offer_description', 'price_unit', 'price']);
        $this->postJson('/api/me/catalog/trails', [...$payload, 'price' => '87,50'])->assertCreated()
            ->assertJsonPath('data.price', '87.50');
    }

    public function test_legacy_updates_preserve_enriched_data_and_stale_update_returns_409(): void
    {
        $owner = User::factory()->create(['profile_type' => 'guia']);
        Sanctum::actingAs($owner);
        $payload = $this->payload(Trail::class, 'person');
        $legacy = array_diff_key($payload, array_flip(['presentation_version', 'public_title', 'offer_description', 'community', 'price_unit', 'price']));
        $uuid = $payload['client_uuid'];
        $this->postJson('/api/me/catalog/trails', $legacy)->assertCreated()->assertJsonPath('data.price', null);
        $this->postJson('/api/me/catalog/trails', $legacy)->assertOk()->assertJsonPath('version', 1);
        $this->patchJson("/api/me/catalog/trails/{$uuid}", [...$payload, 'version' => 1])->assertOk()->assertJsonPath('version', 2);

        $this->patchJson("/api/me/catalog/trails/{$uuid}", [...$legacy, 'version' => 2])->assertOk()
            ->assertJsonPath('data.offer_description', $payload['offer_description'])
            ->assertJsonPath('data.public_title', $payload['public_title'])
            ->assertJsonPath('data.presentation_version', 1)
            ->assertJsonPath('data.price', '87.50')->assertJsonPath('version', 3);
        $this->patchJson("/api/me/catalog/trails/{$uuid}", [...$legacy, 'version' => 2])->assertConflict()
            ->assertJsonPath('current.version', 3);
        $this->patchJson("/api/me/catalog/trails/{$uuid}", [...$legacy, 'version' => 3, 'presentation_version' => 0])->assertUnprocessable();
        $this->patchJson("/api/me/catalog/trails/{$uuid}", [...$legacy, 'version' => 3, 'public_title' => null])->assertUnprocessable();
        $this->assertDatabaseCount('trails', 1);
        $this->assertDatabaseHas('trails', ['client_uuid' => $uuid, 'public_title' => $payload['public_title'], 'version' => 3]);
    }

    public static function categories(): array
    {
        return [
            ['boat-trips', 'barqueiro', BoatTrip::class, 'seat'],
            ['trails', 'guia', Trail::class, 'person'],
            ['crafts', 'artesa', Craft::class, 'piece'],
            ['meals', 'cozinheira', Meal::class, 'portion'],
        ];
    }

    public static function invalidPresentation(): array
    {
        return [
            ['public_title', '  '], ['public_title', str_repeat('a', 256)],
            ['community', null], ['community', str_repeat('a', 256)],
            ['offer_description', ''], ['offer_description', str_repeat('a', 10001)],
            ['price', 0], ['price', -1], ['price', 'NaN'], ['price', 'INF'],
            ['price', '100000000.00'], ['price', '1.234'],
            ['price_unit', 'seat'], ['presentation_version', 0],
        ];
    }

    private function payload(string $model, string $unit): array
    {
        return [
            ...$model::factory()->make()->getAttributes(),
            'client_uuid' => fake()->uuid(), 'presentation_version' => 1,
            'public_title' => 'Vivência da comunidade',
            'offer_description' => 'Descrição específica desta oferta',
            'community' => 'Tumbira', 'price_unit' => $unit,
            ...($model === Trail::class ? ['price' => 87.50] : []),
        ];
    }
}
