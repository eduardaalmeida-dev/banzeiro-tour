<?php

namespace Database\Factories;

use App\Models\Meal;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Meal>
 */
class MealFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'user_id' => User::factory()->state(['profile_type' => 'cozinheira']),
            'client_uuid' => fake()->uuid(),
            'meal_type' => fake()->randomElement(['Café Regional', 'Almoço da Floresta', 'Merenda']),
            'dish_name' => fake()->words(3, true),
            'time_window' => '11:30 - 13:30',
            'max_portions' => fake()->numberBetween(1, 100),
            'reserved_portions' => 0,
            'price' => fake()->randomFloat(2, 10, 200),
            'publication_state' => 'published',
            'published_at' => now(),
            'version' => 1,
        ];
    }
}
