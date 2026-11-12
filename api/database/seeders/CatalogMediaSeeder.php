<?php

namespace Database\Seeders;

use App\Models\CatalogMedia;
use Illuminate\Database\Seeder;

class CatalogMediaSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        CatalogMedia::factory()->count(3)->create();
    }
}
