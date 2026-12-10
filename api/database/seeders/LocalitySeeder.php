<?php

namespace Database\Seeders;

use App\Models\Locality;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class LocalitySeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $manifest = json_decode(file_get_contents(database_path('data/tourist_localities.v1.json')), true, flags: JSON_THROW_ON_ERROR);
        DB::transaction(function () use ($manifest): void {
            foreach ($manifest['data'] as $row) {
                $existing = Locality::find($row['id']);
                if ($existing === null || $existing->catalog_version < $manifest['version']) {
                    Locality::updateOrCreate(['id' => $row['id']], $row);
                }
            }
        });
    }
}
