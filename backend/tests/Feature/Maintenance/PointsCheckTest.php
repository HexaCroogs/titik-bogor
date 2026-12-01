<?php

namespace Tests\Feature\Maintenance;

use App\Models\CheckIn;
use App\Models\PointTransaction;
use App\Models\User;
use App\Services\Admin\UserAdmin;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PointsCheckTest extends TestCase
{
    use RefreshDatabase;

    private function userWithOneCheckIn(int $points = 10): User
    {
        $user = User::factory()->create(['total_points' => $points, 'total_checkins' => 1, 'points_reached_at' => now()]);
        $checkIn = CheckIn::factory()->create(['user_id' => $user->id, 'points_awarded' => $points]);

        PointTransaction::create([
            'user_id' => $user->id,
            'points' => $points,
            'reason' => 'check_in',
            'reference_type' => CheckIn::class,
            'reference_id' => $checkIn->id,
        ]);

        return $user;
    }

    public function test_matching_totals_pass(): void
    {
        $this->userWithOneCheckIn();
        User::factory()->admin()->create();

        $this->artisan('points:check')
            ->expectsOutputToContain('All totals match')
            ->assertExitCode(0);
    }

    public function test_wrong_points_are_reported(): void
    {
        $user = $this->userWithOneCheckIn();
        $user->forceFill(['total_points' => 999])->save();

        $this->artisan('points:check')
            ->expectsOutputToContain($user->username)
            ->assertExitCode(1);

        // Reporting changes nothing.
        $this->assertSame(999, $user->fresh()->total_points);
    }

    public function test_wrong_check_in_counts_are_reported(): void
    {
        $user = $this->userWithOneCheckIn();
        $user->forceFill(['total_checkins' => 5])->save();

        $this->artisan('points:check')->assertExitCode(1);
    }

    public function test_fix_sets_the_totals_from_the_ledger_and_the_check_ins(): void
    {
        $user = $this->userWithOneCheckIn(10);
        $user->forceFill(['total_points' => 999, 'total_checkins' => 5])->save();

        $this->artisan('points:check --fix')->assertExitCode(0);

        $user->refresh();
        $this->assertSame(10, $user->total_points);
        $this->assertSame(1, $user->total_checkins);

        $this->artisan('points:check')->assertExitCode(0);
    }

    public function test_a_removed_check_in_still_adds_up(): void
    {
        // The admin panel takes points back with a negative ledger line (see Step 45).
        $user = $this->userWithOneCheckIn(10);
        $checkIn = CheckIn::where('user_id', $user->id)->firstOrFail();

        app(UserAdmin::class)->removeCheckIn($checkIn);

        $this->artisan('points:check')->assertExitCode(0);
    }
}
