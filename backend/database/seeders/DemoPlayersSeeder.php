<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;

/**
 * Twelve pretend players for trying out the leaderboard. Local use only.
 * Remove them with:
 *   php artisan tinker --execute="App\Models\User::where('email', 'like', '%@demo.test')->delete();"
 */
class DemoPlayersSeeder extends Seeder
{
    public function run(): void
    {
        if (! app()->environment('local')) {
            $this->command?->error('Demo players can only be created in the local environment.');

            return;
        }

        // username, points, check-ins. Some tie on points on purpose.
        $players = [
            ['demo_ayu', 240, 24], ['demo_budi', 180, 18], ['demo_citra', 150, 15],
            ['demo_dimas', 150, 12], ['demo_eka', 120, 12], ['demo_fajar', 90, 9],
            ['demo_gita', 90, 9], ['demo_hadi', 70, 7], ['demo_indah', 50, 5],
            ['demo_joko', 40, 4], ['demo_kiki', 30, 3], ['demo_lina', 20, 2],
        ];

        foreach ($players as $index => [$username, $points, $checkins]) {
            $user = User::firstOrCreate(
                ['email' => "{$username}@demo.test"],
                ['name' => ucfirst(str_replace('demo_', '', $username)).' Demo', 'username' => $username, 'password' => 'password'],
            );

            $user->forceFill([
                'total_points' => $points,
                'total_checkins' => $checkins,
                // The earlier in the list, the earlier the score was reached.
                'points_reached_at' => now()->subHours(48 - $index),
            ])->save();
        }
    }
}
