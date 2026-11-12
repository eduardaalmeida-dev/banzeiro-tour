<?php

namespace Database\Seeders;

use App\Models\Craft;
use Illuminate\Database\Seeder;

class CraftSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        Craft::factory()->count(3)->create();
    }
}
