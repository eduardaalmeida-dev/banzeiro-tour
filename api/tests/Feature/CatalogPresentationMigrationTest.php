<?php

namespace Tests\Feature;

use App\Models\BoatTrip;
use App\Models\Craft;
use App\Models\Meal;
use App\Models\Trail;
use Illuminate\Foundation\Testing\DatabaseMigrations;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class CatalogPresentationMigrationTest extends TestCase
{
    use DatabaseMigrations;

    public function test_public_identity_migration_preserves_private_identity_and_versions_even_across_owners(): void
    {
        $migration = require database_path('migrations/2026_12_09_153707_add_public_uuid_to_catalog_tables.php');
        $migration->down();
        $before = [];
        foreach ([BoatTrip::class, Trail::class, Craft::class, Meal::class] as $model) {
            $uuid = fake()->uuid();
            foreach ([1, 2] as $position) {
                $values = $model::factory()->make(['client_uuid' => $uuid, 'version' => 7])->getAttributes();
                $id = DB::table((new $model)->getTable())->insertGetId($values);
                $before[] = [(new $model)->getTable(), $id, $values];
            }
        }

        $migration->up();

        $publicUuids = [];
        foreach ($before as [$table, $id, $values]) {
            $stored = (array) DB::table($table)->where('id', $id)->first();
            $this->assertNotEmpty($stored['public_uuid']);
            $this->assertNotSame($values['client_uuid'], $stored['public_uuid']);
            $this->assertNotContains($stored['public_uuid'], $publicUuids);
            $publicUuids[] = $stored['public_uuid'];
            $this->assertDatabaseHas($table, [
                'id' => $id, 'user_id' => $values['user_id'], 'client_uuid' => $values['client_uuid'], 'version' => 7,
            ]);
        }
    }

    public function test_upgrade_preserves_existing_catalog_data_and_leaves_unknown_presentation_null(): void
    {
        $migration = require database_path('migrations/2026_12_09_150727_add_presentation_fields_to_catalog_tables.php');
        $migration->down();
        $items = [
            BoatTrip::factory()->create(['current_booked' => 2, 'max_capacity' => 8, 'price_per_seat' => 87.50, 'version' => 3]),
            Trail::factory()->create(['version' => 4]),
            Craft::factory()->create(['quantity' => 7, 'price' => 42.75]),
            Meal::factory()->create(['reserved_portions' => 3, 'max_portions' => 10, 'price' => 29.90]),
        ];
        $before = [];
        foreach ($items as $item) {
            $before[$item->getTable()] = (array) DB::table($item->getTable())->where('id', $item->id)->first();
        }

        $migration->up();

        foreach ($items as $item) {
            $stored = (array) DB::table($item->getTable())->where('id', $item->id)->first();
            foreach ($before[$item->getTable()] as $field => $value) {
                $this->assertSame($value, $stored[$field], "{$item->getTable()}.{$field}");
            }
            foreach (['public_title', 'offer_description', 'community', 'price_unit', 'presentation_version', 'cover_media_id'] as $field) {
                $this->assertNull($stored[$field]);
            }
        }
        $this->assertNull(DB::table('trails')->value('price'));
    }
}
