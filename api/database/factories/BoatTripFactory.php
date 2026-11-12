<?php

namespace Database\Factories;

use App\Models\BoatTrip;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<BoatTrip>
 */
class BoatTripFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory()->state(['profile_type' => 'barqueiro']),
            'client_uuid' => fake()->uuid(),
            'boat_name' => fake()->words(3, true),
            'origin' => fake()->city(),
            'destination' => fake()->city(),
            'departure_time' => fake()->time('H:i'),
            'max_capacity' => fake()->numberBetween(1, 12),
            'current_booked' => 0,
            'price_per_seat' => fake()->randomFloat(2, 20, 500),
            'publication_state' => 'published',
            'published_at' => now(),
            'version' => 1,
        ];
    }
}
