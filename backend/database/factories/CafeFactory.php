<?php

namespace Database\Factories;

use App\Models\Cafe;
use App\Models\Category;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Cafe>
 */
class CafeFactory extends Factory
{
    public function definition(): array
    {
        return [
            'category_id' => Category::factory(),
            'name' => fake()->unique()->words(2, true).' Coffee',
            'address' => fake()->streetAddress(),
            // Somewhere inside Bogor.
            'latitude' => fake()->randomFloat(7, -6.64, -6.53),
            'longitude' => fake()->randomFloat(7, 106.74, 106.835),
            'is_active' => true,
        ];
    }

    public function at(float $latitude, float $longitude): static
    {
        return $this->state(fn () => [
            'latitude' => $latitude,
            'longitude' => $longitude,
        ]);
    }

    public function inactive(): static
    {
        return $this->state(fn () => ['is_active' => false]);
    }
}
