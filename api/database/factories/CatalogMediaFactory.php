<?php

namespace Database\Factories;

use App\Models\CatalogMedia;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<CatalogMedia>
 */
class CatalogMediaFactory extends Factory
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
            'catalog_type' => 'craft',
            'catalog_client_uuid' => fake()->uuid(),
            'client_uuid' => fake()->uuid(),
            'disk' => 'public',
            'path' => 'catalog/'.fake()->uuid().'.jpg',
            'mime_type' => 'image/jpeg',
            'byte_size' => fake()->numberBetween(1_000, 500_000),
            'version' => 1,
        ];
    }
}
