<?php

namespace Database\Factories;

use App\Models\Cafe;
use App\Models\CheckIn;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<CheckIn>
 */
class CheckInFactory extends Factory
{
    public function definition(): array
    {
        return [
            'user_id' => User::factory(),
            'cafe_id' => Cafe::factory(),
            'checked_in_at' => now(),
            'check_in_date' => now(config('checkin.timezone'))->toDateString(),
            'user_latitude' => -6.5950,
            'user_longitude' => 106.7942,
            'distance_m' => 50,
            'accuracy_m' => 10,
            'points_awarded' => 10,
        ];
    }
}
