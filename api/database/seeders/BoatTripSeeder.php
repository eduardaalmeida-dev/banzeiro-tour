<?php

namespace Database\Seeders;

use App\Models\BoatTrip;
use Illuminate\Database\Seeder;

class BoatTripSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        BoatTrip::factory()->count(3)->create();
    }
}
