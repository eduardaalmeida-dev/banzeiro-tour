<?php

namespace Database\Factories;

use App\Models\Trail;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Trail>
 */
class TrailFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory()->state(['profile_type' => 'guia']),
            'client_uuid' => fake()->uuid(),
            'name' => fake()->words(3, true),
            'level' => fake()->randomElement(['Leve', 'Moderada', 'Selva Densa']),
            'duration' => fake()->numberBetween(1, 6).'h',
            'gps_coordinates' => fake()->latitude().', '.fake()->longitude(),
            'max_people' => fake()->numberBetween(1, 30),
            'publication_state' => 'published',
            'published_at' => now(),
            'version' => 1,
        ];
    }
}
