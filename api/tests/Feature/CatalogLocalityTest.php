<?php

namespace Tests\Feature;

use App\Models\BoatTrip;
use App\Models\Craft;
use App\Models\Locality;
use App\Models\Meal;
use App\Models\ProviderProfile;
use App\Models\Trail;
use App\Models\User;
use Database\Seeders\LocalitySeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class CatalogLocalityTest extends TestCase
{
    use RefreshDatabase;

    #[DataProvider('categories')]
    public function test_new_contract_derives_location_and_legacy_updates_preserve_it(string $type, string $role, string $model, string $unit): void
    {
        $this->seed(LocalitySeeder::class);
        $owner = User::factory()->create(['profile_type' => $role]);
        ProviderProfile::factory()->for($owner)->create(['verified' => true]);
        Sanctum::actingAs($owner);
        $payload = [...$model::factory()->make()->getAttributes(),
            'client_uuid' => fake()->uuid(), 'presentation_version' => 1,
            'public_title' => 'Oferta real', 'offer_description' => 'Descrição da oferta',
            'community' => 'Texto adulterado', 'price_unit' => $unit,
            'location_version' => 1, 'locality_id' => 'am-iranduba-tumbira',
            ...($model === Trail::class ? ['price' => 50] : [])];

        $created = $this->postJson("/api/me/catalog/{$type}", $payload)->assertCreated()
            ->assertJsonPath('data.locality_id', 'am-iranduba-tumbira')
            ->assertJsonPath('data.community', 'Tumbira — Iranduba, AM');

        $this->assertDatabaseHas((new $model)->getTable(), ['client_uuid' => $payload['client_uuid'], 'locality_id' => 'am-iranduba-tumbira']);
        $legacy = array_diff_key($payload, array_flip(['location_version', 'locality_id']));
        $this->patchJson("/api/me/catalog/{$type}/{$payload['client_uuid']}", [...$legacy, 'version' => 1])
            ->assertOk()->assertJsonPath('data.locality_id', 'am-iranduba-tumbira')->assertJsonPath('data.community', 'Tumbira — Iranduba, AM');
        $this->getJson('/api/experiences?locality_id=am-iranduba-tumbira')->assertOk()
            ->assertJsonPath('data.0.id', $created->json('public_id'))
            ->assertJsonPath('data.0.municipality_id', 'am-iranduba')
            ->assertJsonPath('data.0.projection_schema_version', 2)
            ->assertJsonMissingPath('data.0.email');
        $this->getJson('/api/experiences?locality_id=am-iranduba')->assertOk()->assertJsonCount(1, 'data');
        $this->getJson('/api/experiences?locality_id=am-manaus')->assertOk()->assertJsonCount(0, 'data');
        $this->postJson("/api/me/catalog/{$type}", [...$payload, 'client_uuid' => fake()->uuid(), 'locality_id' => 'unknown'])
            ->assertUnprocessable()->assertJsonValidationErrors('locality_id');
        $missing = $payload;
        unset($missing['locality_id']);
        $this->postJson("/api/me/catalog/{$type}", $missing)->assertUnprocessable()->assertJsonValidationErrors('locality_id');
        Locality::findOrFail('am-iranduba-tumbira')->update(['active' => false]);
        $this->postJson("/api/me/catalog/{$type}", [...$payload, 'client_uuid' => fake()->uuid()])->assertUnprocessable()->assertJsonValidationErrors('locality_id');
        $this->assertDatabaseCount((new $model)->getTable(), 1);
    }

    public function test_public_filter_runs_before_pagination_and_keeps_publication_rules(): void
    {
        $this->seed(LocalitySeeder::class);
        $owner = User::factory()->create(['profile_type' => 'guia']);
        ProviderProfile::factory()->for($owner)->create(['verified' => true]);
        Trail::factory()->count(25)->for($owner)->create(['locality_id' => 'am-manaus']);
        $target = Trail::factory()->for($owner)->create(['locality_id' => 'am-iranduba-tumbira']);
        Trail::factory()->for($owner)->create(['locality_id' => 'am-iranduba-tumbira', 'publication_state' => 'draft']);

        $this->getJson('/api/experiences?locality_id=am-iranduba-tumbira&per_page=1')->assertOk()
            ->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $target->publicId())->assertJsonPath('next_cursor', null);
        $this->getJson('/api/experiences?locality_id=unknown')->assertUnprocessable();
    }

    public function test_backfill_reports_then_links_only_qualified_names_without_changing_identity(): void
    {
        $this->seed(LocalitySeeder::class);
        $qualified = Trail::factory()->create(['community' => 'Tumbira — Iranduba, AM']);
        $ambiguous = Trail::factory()->create(['community' => 'Nova Esperança']);
        $this->artisan('app:backfill-catalog-localities')->assertSuccessful();
        $this->assertNull($qualified->fresh()->locality_id);
        $this->artisan('app:backfill-catalog-localities', ['--write' => true])->assertSuccessful();
        $this->artisan('app:backfill-catalog-localities', ['--write' => true])->assertSuccessful();
        $this->assertSame('am-iranduba-tumbira', $qualified->fresh()->locality_id);
        $this->assertSame(2, $qualified->fresh()->version);
        $this->assertSame($qualified->publicId(), $qualified->fresh()->publicId());
        $this->assertNull($ambiguous->fresh()->locality_id);
    }

    public function test_additive_migration_preserves_populated_catalogs(): void
    {
        $migration = require glob(database_path('migrations/*_add_locality_to_catalog_tables.php'))[0];
        $migration->down();
        $items = [];
        foreach ([BoatTrip::class, Trail::class, Craft::class, Meal::class] as $model) {
            $items[] = $model::factory()->create(['community' => 'Nome antigo']);
        }
        $migration->up();
        foreach ($items as $item) {
            $this->assertSame($item->client_uuid, $item->fresh()->client_uuid);
            $this->assertSame($item->publicId(), $item->fresh()->publicId());
            $this->assertSame('Nome antigo', $item->fresh()->community);
            $this->assertNull($item->fresh()->locality_id);
        }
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
}
