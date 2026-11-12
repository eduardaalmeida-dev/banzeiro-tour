<?php

namespace Database\Factories;

use App\Models\Craft;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Craft>
 */
class CraftFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory()->state(['profile_type' => 'artesa']),
            'client_uuid' => fake()->uuid(),
            'photo_path' => null,
            'name' => fake()->words(3, true),
            'raw_material' => fake()->randomElement(['Sementes Naturais', 'Madeira Caída', 'Fibra de Arumã']),
            'quantity' => fake()->numberBetween(1, 99),
            'price' => fake()->randomFloat(2, 10, 500),
            'publication_state' => 'published',
            'published_at' => now(),
            'version' => 1,
        ];
    }
}
