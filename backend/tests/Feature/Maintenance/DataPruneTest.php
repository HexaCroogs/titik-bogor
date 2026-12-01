<?php

namespace Tests\Feature\Maintenance;

use App\Models\CheckIn;
use App\Models\DeviceToken;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Notifications\DatabaseNotification;
use Illuminate\Support\Str;
use Tests\TestCase;

class DataPruneTest extends TestCase
{
    use RefreshDatabase;

    private function notification(User $user, ?\DateTimeInterface $readAt): DatabaseNotification
    {
        return DatabaseNotification::query()->create([
            'id' => (string) Str::uuid(),
            'type' => 'test',
            'notifiable_type' => User::class,
            'notifiable_id' => $user->id,
            'data' => ['kind' => 'badge', 'title' => 'T', 'body' => 'B'],
            'read_at' => $readAt,
        ]);
    }

    public function test_only_old_read_notifications_are_deleted(): void
    {
        $user = User::factory()->create();

        $oldRead = $this->notification($user, now()->subDays(100));
        $recentRead = $this->notification($user, now()->subDays(10));
        $oldUnread = $this->notification($user, null);
        DatabaseNotification::query()->whereKey($oldUnread->id)->update(['created_at' => now()->subDays(400)]);

        $this->artisan('data:prune')->expectsOutputToContain('Read notifications deleted: 1')->assertExitCode(0);

        $this->assertNull(DatabaseNotification::find($oldRead->id));
        $this->assertNotNull(DatabaseNotification::find($recentRead->id));
        $this->assertNotNull(DatabaseNotification::find($oldUnread->id));
    }

    public function test_stale_push_tokens_are_deleted(): void
    {
        $user = User::factory()->create();

        $stale = DeviceToken::create(['user_id' => $user->id, 'token' => 'stale', 'platform' => 'android', 'last_seen_at' => now()->subDays(90)]);
        $fresh = DeviceToken::create(['user_id' => $user->id, 'token' => 'fresh', 'platform' => 'android', 'last_seen_at' => now()->subDays(2)]);
        // Never reported a time: judged by when it was created, which is now.
        $neverSeen = DeviceToken::create(['user_id' => $user->id, 'token' => 'never', 'platform' => 'android']);

        $this->artisan('data:prune')->assertExitCode(0);

        $this->assertNull(DeviceToken::find($stale->id));
        $this->assertNotNull(DeviceToken::find($fresh->id));
        $this->assertNotNull(DeviceToken::find($neverSeen->id));
    }

    public function test_old_check_in_coordinates_are_rounded_and_new_ones_are_not(): void
    {
        $old = CheckIn::factory()->create([
            'user_latitude' => -6.5950123,
            'user_longitude' => 106.7942456,
            'checked_in_at' => now()->subDays(100),
            'check_in_date' => now()->subDays(100)->toDateString(),
            'distance_m' => 42,
        ]);
        $recent = CheckIn::factory()->create(['user_latitude' => -6.5950123, 'user_longitude' => 106.7942456]);

        $this->artisan('data:prune')->expectsOutputToContain('Check-in coordinates rounded: 1')->assertExitCode(0);

        $old->refresh();
        $this->assertEqualsWithDelta(-6.60, $old->user_latitude, 0.0000001);
        $this->assertEqualsWithDelta(106.79, $old->user_longitude, 0.0000001);
        // What the visit proved stays.
        $this->assertEquals(42, $old->distance_m);

        $recent->refresh();
        $this->assertEqualsWithDelta(-6.5950123, $recent->user_latitude, 0.0000001);
        $this->assertEqualsWithDelta(106.7942456, $recent->user_longitude, 0.0000001);

        // A second run finds nothing left to round.
        $this->artisan('data:prune')->expectsOutputToContain('Check-in coordinates rounded: 0')->assertExitCode(0);
    }

    public function test_a_dry_run_changes_nothing(): void
    {
        $user = User::factory()->create();
        $oldRead = $this->notification($user, now()->subDays(100));
        $check = CheckIn::factory()->create([
            'user_latitude' => -6.5950123,
            'checked_in_at' => now()->subDays(100),
            'check_in_date' => now()->subDays(100)->toDateString(),
        ]);

        $this->artisan('data:prune --dry-run')
            ->expectsOutputToContain('[dry run] Read notifications deleted: 1')
            ->expectsOutputToContain('[dry run] Check-in coordinates rounded: 1')
            ->assertExitCode(0);

        $this->assertNotNull(DatabaseNotification::find($oldRead->id));
        $this->assertEqualsWithDelta(-6.5950123, $check->fresh()->user_latitude, 0.0000001);
    }
}
