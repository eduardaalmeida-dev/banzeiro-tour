<?php

namespace Database\Factories;

use App\Models\Locality;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Locality>
 */
class LocalityFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'id' => 'am-'.fake()->unique()->slug(3),
            'name' => fake()->city(),
            'kind' => 'municipality',
            'state' => 'AM',
            'parent_id' => null,
            'active' => true,
            'catalog_version' => 1,
            'researched_on' => '2026-12-09',
            'sources' => [['title' => 'Fonte de teste', 'url' => 'https://example.test/localities']],
        ];
    }
}
