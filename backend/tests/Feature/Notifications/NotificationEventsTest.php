<?php

namespace Tests\Feature\Notifications;

use App\Models\Badge;
use App\Models\Cafe;
use App\Models\User;
use App\Notifications\CheckInRecorded;
use App\Services\Badges\BadgeService;
use App\Services\Notifications\NotificationService;
use Database\Seeders\BadgeSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Notifications\DatabaseNotification;
use Illuminate\Support\Facades\Log;
use Mockery;
use RuntimeException;
use Tests\TestCase;

class NotificationEventsTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        config(['gamification.leaderboard.cache_seconds' => 0]);
    }

    /** A user's notifications in the order they were made. */
    private function inboxOf(User $user): array
    {
        return $user->notifications()->reorder('created_at', 'asc')->get()
            ->map(fn (DatabaseNotification $notification) => $notification->data)
            ->all();
    }

    public function test_a_check_in_fills_the_inbox_in_the_order_things_happened(): void
    {
        $this->seed(BadgeSeeder::class);
        $user = User::factory()->create();
        $cafe = Cafe::factory()->at(-6.5950, 106.7942)->create(['name' => 'Bean Spot']);
        $this->withToken($user->createToken('test')->plainTextToken);

        $this->postJson("/api/v1/cafes/{$cafe->id}/check-ins", [
            'lat' => -6.5950,
            'lng' => 106.7942,
            'accuracy' => 10,
            'captured_at' => now()->toIso8601String(),
        ])->assertSuccessful();

        $inbox = $this->inboxOf($user);

        // The check-in, then the rank (alone on the board, so first place), then the badges.
        $this->assertSame(['check_in', 'rank', 'badge', 'badge'], array_column($inbox, 'kind'));

        $this->assertSame('Bean Spot', $inbox[0]['cafe_name']);
        $this->assertSame($cafe->id, $inbox[0]['cafe_id']);
        $this->assertSame((int) config('checkin.points'), $inbox[0]['points']);

        $this->assertSame(1, $inbox[1]['rank']);
        $this->assertSame(1, $inbox[1]['milestone']);

        $this->assertSame(['first_checkin', 'top_10'], array_column(array_slice($inbox, 2), 'badge_code'));
    }

    public function test_every_awarded_badge_gets_one_notification_and_only_once(): void
    {
        $this->seed(BadgeSeeder::class);
        $user = User::factory()->create();
        $user->forceFill(['total_checkins' => 1])->save();

        $badges = app(BadgeService::class);

        $this->assertSame(['first_checkin'], $badges->evaluate($user)->pluck('code')->all());
        $inbox = $this->inboxOf($user);

        $this->assertCount(1, $inbox);
        $this->assertSame('badge', $inbox[0]['kind']);
        $this->assertSame('first_checkin', $inbox[0]['badge_code']);
        $this->assertSame('Badge baru: Check-in Pertama', $inbox[0]['title']);

        // Nothing new earned, nothing new in the inbox.
        $this->assertCount(0, $badges->evaluate($user));
        $this->assertCount(1, $this->inboxOf($user));
    }

    public function test_a_rank_notification_is_sent_only_when_a_better_group_is_reached(): void
    {
        // [rank before, rank after, the group it reaches, or null for no notification]
        $cases = [
            'first ever check-in, lands in the top 10' => [null, 8, 10],
            'first ever check-in, takes first place' => [null, 1, 1],
            'first ever check-in, outside every group' => [null, 70, null],
            'a move inside the top 10' => [8, 5, null],
            'out of the top 50, into the top 50' => [60, 45, 50],
            'out of the top 50, into the top 10' => [60, 9, 10],
            'into the top 10 from the top 50' => [12, 9, 10],
            'to first place from the top 10' => [3, 1, 1],
            'no change' => [10, 10, null],
            'a worse rank' => [9, 11, null],
            'a move below the top 50' => [90, 80, null],
        ];

        foreach ($cases as $name => [$before, $after, $milestone]) {
            $user = User::factory()->create();

            app(NotificationService::class)->rankChanged($user, $before, $after);

            $inbox = $this->inboxOf($user);

            $this->assertCount($milestone === null ? 0 : 1, $inbox, $name);

            if ($milestone !== null) {
                $this->assertSame('rank', $inbox[0]['kind'], $name);
                $this->assertSame($after, $inbox[0]['rank'], $name);
                $this->assertSame($milestone, $inbox[0]['milestone'], $name);
            }
        }
    }

    public function test_the_rank_texts_are_in_indonesian(): void
    {
        $user = User::factory()->create();
        $service = app(NotificationService::class);

        $service->rankChanged($user, null, 1);
        $service->rankChanged($user, null, 7);
        $service->rankChanged($user, null, 30);

        $titles = array_column($this->inboxOf($user), 'title');

        $this->assertSame(['Kamu di puncak!', 'Masuk 10 besar!', 'Masuk 50 besar!'], $titles);
    }

    public function test_the_check_in_text_names_the_place_and_the_points(): void
    {
        $user = User::factory()->create();

        app(NotificationService::class)->checkedIn($user, 3, 'Kopi Satu', 10);

        $item = $this->inboxOf($user)[0];

        $this->assertSame('Check-in berhasil', $item['title']);
        $this->assertSame('Kamu check-in di Kopi Satu dan dapat +10 poin.', $item['body']);
    }

    public function test_a_notification_that_cannot_be_saved_never_stops_what_the_user_did(): void
    {
        Log::spy();

        $user = Mockery::mock(User::class)->makePartial();
        $user->shouldReceive('notify')->once()->andThrow(new RuntimeException('boom'));

        $badge = (new Badge)->forceFill([
            'code' => 'first_checkin',
            'name' => 'Check-in Pertama',
            'description' => '1 check-in',
            'icon' => 'x',
        ]);

        app(NotificationService::class)->badgeUnlocked($user, $badge);

        Log::shouldHaveReceived('warning')
            ->withArgs(fn ($message, $context = []) => $message === 'Could not create a notification' && ($context['error'] ?? null) === 'boom')
            ->once();
    }

    public function test_deleting_an_account_deletes_its_notifications_and_leaves_the_others(): void
    {
        $user = User::factory()->create();
        $other = User::factory()->create();
        $user->notify(new CheckInRecorded(1, 'Kopi Satu', 10));
        $other->notify(new CheckInRecorded(1, 'Kopi Satu', 10));

        $this->withToken($user->createToken('test')->plainTextToken);
        $this->deleteJson('/api/v1/me', ['password' => 'password'])->assertNoContent();

        $this->assertSame(1, DatabaseNotification::count());
        $this->assertSame(1, $other->notifications()->count());
    }
}
