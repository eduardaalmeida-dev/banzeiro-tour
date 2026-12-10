<?php

namespace Tests\Feature;

use App\Models\Locality;
use Database\Seeders\LocalitySeeder;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Validation\ValidationException;
use Tests\TestCase;

class LocalityCatalogTest extends TestCase
{
    use RefreshDatabase;

    public function test_referenced_municipality_cannot_be_deleted(): void
    {
        $this->seed(LocalitySeeder::class);
        $this->expectException(QueryException::class);
        Locality::findOrFail('am-iranduba')->delete();
    }

    public function test_seed_is_idempotent_and_public_snapshot_has_canonical_hierarchy(): void
    {
        $this->seed(LocalitySeeder::class);
        $this->seed(LocalitySeeder::class);

        $response = $this->getJson('/api/localities')->assertOk()->assertJsonCount(39, 'data');

        $this->assertDatabaseCount('localities', 39);
        $tumbira = collect($response->json('data'))->firstWhere('id', 'am-iranduba-tumbira');
        $this->assertSame('Iranduba', $tumbira['municipality_name']);
        $this->assertSame('am-iranduba', $tumbira['municipality_id']);
        $this->getJson('/api/localities?query=sao%20joao')->assertOk()
            ->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', 'am-manaus-sao-joao-do-tupe');
        Locality::findOrFail('am-iranduba-tumbira')->update(['active' => false]);
        $this->getJson('/api/localities?municipality_id=am-iranduba')->assertOk()->assertJsonCount(3, 'data');
        $this->getJson('/api/localities?municipality_id=unknown')->assertUnprocessable();
    }

    public function test_rejects_community_parent_that_is_not_a_municipality(): void
    {
        $this->seed(LocalitySeeder::class);
        $this->expectException(ValidationException::class);

        Locality::factory()->create(['kind' => 'community', 'parent_id' => 'am-iranduba-tumbira']);
    }

    /**
     * A basic feature test example.
     */
    public function test_reference_manifest_has_unique_ids_sources_and_valid_municipal_parents(): void
    {
        $path = database_path('data/tourist_localities.v1.json');
        $manifest = json_decode(file_get_contents($path), true, flags: JSON_THROW_ON_ERROR);
        $rows = collect($manifest['data'])->keyBy('id');
        $this->assertCount(39, $rows);
        $this->assertCount(28, $rows->where('kind', 'municipality'));
        $this->assertCount(11, $rows->where('kind', 'community'));
        $this->assertCount(39, array_unique(array_column($manifest['data'], 'id')));
        foreach ($rows as $row) {
            $this->assertSame('AM', $row['state']);
            $this->assertNotEmpty($row['sources']);
            $this->assertSame('2026-12-09', $row['researched_on']);
            if ($row['kind'] === 'community') {
                $this->assertSame('municipality', $rows[$row['parent_id']]['kind']);
            } else {
                $this->assertNull($row['parent_id']);
            }
        }
        $this->assertSame(hash_file('sha256', $path), hash_file('sha256', base_path('../assets/data/tourist_localities.v1.json')));
    }
}
