<?php

namespace Tests\Feature\Notifications;

use App\Models\User;
use App\Notifications\CheckInRecorded;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Notifications\DatabaseNotification;
use Illuminate\Support\Str;
use Tests\TestCase;

class NotificationInboxTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();

        $this->user = User::factory()->create();
        $this->actAs($this->user);
    }

    /** Sends the next requests as this user. */
    private function actAs(User $user): void
    {
        $this->app['auth']->forgetGuards();
        $this->withToken($user->createToken('test')->plainTextToken);
    }

    /** Puts a check-in notification in the user's inbox, made this many minutes ago. */
    private function inboxItem(User $user, string $cafe = 'Kopi Satu', int $minutesAgo = 0, bool $read = false): DatabaseNotification
    {
        $notification = new CheckInRecorded(7, $cafe, 10);
        $notification->id = (string) Str::uuid();
        $user->notify($notification);

        $notification = DatabaseNotification::findOrFail($notification->id);
        $notification->forceFill([
            'created_at' => now()->subMinutes($minutesAgo),
            'read_at' => $read ? now() : null,
        ])->save();

        return $notification;
    }

    public function test_guests_cannot_use_the_inbox(): void
    {
        $id = $this->inboxItem($this->user)->id;

        $this->app['auth']->forgetGuards();
        $this->withHeaders(['Authorization' => '']);

        $this->getJson('/api/v1/notifications')->assertUnauthorized();
        $this->getJson('/api/v1/notifications/unread-count')->assertUnauthorized();
        $this->postJson('/api/v1/notifications/read-all')->assertUnauthorized();
        $this->postJson("/api/v1/notifications/{$id}/read")->assertUnauthorized();
    }

    public function test_the_inbox_lists_my_notifications_newest_first(): void
    {
        $old = $this->inboxItem($this->user, 'Lama', minutesAgo: 30);
        $new = $this->inboxItem($this->user, 'Baru', minutesAgo: 5, read: true);
        $this->inboxItem(User::factory()->create(), 'Punya orang lain');

        $response = $this->getJson('/api/v1/notifications')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('meta.total', 2)
            ->assertJsonPath('unread_count', 1)
            ->assertJsonPath('data.0.kind', 'check_in')
            ->assertJsonPath('data.0.title', 'Check-in berhasil')
            ->assertJsonPath('data.0.read', true)
            ->assertJsonPath('data.1.read', false)
            ->assertJsonPath('data.1.read_at', null);

        $this->assertSame([$new->id, $old->id], $response->json('data.*.id'));
        $this->assertStringContainsString('Baru', $response->json('data.0.body'));
    }

    public function test_a_notification_carries_what_the_app_needs_to_open_the_right_screen(): void
    {
        $this->inboxItem($this->user, 'Kopi Satu');

        $this->getJson('/api/v1/notifications')
            ->assertOk()
            ->assertJsonPath('data.0.params.cafe_id', 7)
            ->assertJsonPath('data.0.params.cafe_name', 'Kopi Satu')
            ->assertJsonPath('data.0.params.points', 10)
            ->assertJsonMissingPath('data.0.params.title')
            ->assertJsonMissingPath('data.0.params.kind');
    }

    public function test_an_empty_inbox_is_an_empty_list(): void
    {
        $this->getJson('/api/v1/notifications')
            ->assertOk()
            ->assertJsonCount(0, 'data')
            ->assertJsonPath('unread_count', 0);
    }

    public function test_the_inbox_is_paged_and_the_unread_count_covers_all_pages(): void
    {
        foreach (range(1, 3) as $minutes) {
            $this->inboxItem($this->user, minutesAgo: $minutes);
        }

        $this->getJson('/api/v1/notifications?per_page=2')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('meta.last_page', 2)
            ->assertJsonPath('unread_count', 3);

        $this->getJson('/api/v1/notifications?per_page=500')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('per_page');
    }

    public function test_the_unread_count_counts_only_my_unread_notifications(): void
    {
        $this->inboxItem($this->user);
        $this->inboxItem($this->user);
        $this->inboxItem($this->user, read: true);
        $this->inboxItem(User::factory()->create());

        $this->getJson('/api/v1/notifications/unread-count')
            ->assertOk()
            ->assertJsonPath('data.count', 2);
    }

    public function test_reading_a_notification_marks_only_that_one(): void
    {
        $first = $this->inboxItem($this->user, minutesAgo: 10);
        $second = $this->inboxItem($this->user, minutesAgo: 5);

        $this->postJson("/api/v1/notifications/{$first->id}/read")
            ->assertOk()
            ->assertJsonPath('data.id', $first->id)
            ->assertJsonPath('data.read', true);

        $this->assertNotNull($first->refresh()->read_at);
        $this->assertNull($second->refresh()->read_at);
    }

    public function test_a_single_notification_keeps_the_outer_data_key(): void
    {
        $item = $this->inboxItem($this->user, 'Kopi Satu');

        $response = $this->postJson("/api/v1/notifications/{$item->id}/read")->assertOk();

        // The details for the app must not be mistaken for the wrapper.
        $this->assertSame(['data'], array_keys($response->json()));
        $this->assertSame(7, $response->json('data.params.cafe_id'));
    }

    public function test_reading_twice_keeps_the_first_reading_time(): void
    {
        $item = $this->inboxItem($this->user);

        $this->postJson("/api/v1/notifications/{$item->id}/read")->assertOk();
        $firstTime = $item->refresh()->read_at;

        $this->travel(5)->minutes();
        $this->postJson("/api/v1/notifications/{$item->id}/read")->assertOk();

        $this->assertTrue($firstTime->equalTo($item->refresh()->read_at));
    }

    public function test_someone_elses_notification_cannot_be_read(): void
    {
        $theirs = $this->inboxItem(User::factory()->create());

        $this->postJson("/api/v1/notifications/{$theirs->id}/read")->assertNotFound();

        $this->assertNull($theirs->refresh()->read_at);
    }

    public function test_an_unknown_or_malformed_id_answers_404(): void
    {
        $this->postJson('/api/v1/notifications/'.Str::uuid().'/read')->assertNotFound();
        $this->postJson('/api/v1/notifications/not-an-id/read')->assertNotFound();
    }

    public function test_reading_everything_marks_all_of_mine_and_nobody_elses(): void
    {
        $mine = [$this->inboxItem($this->user), $this->inboxItem($this->user, read: true), $this->inboxItem($this->user)];
        $theirs = $this->inboxItem(User::factory()->create());

        $this->postJson('/api/v1/notifications/read-all')->assertNoContent();

        foreach ($mine as $item) {
            $this->assertNotNull($item->refresh()->read_at);
        }
        $this->assertNull($theirs->refresh()->read_at);

        $this->getJson('/api/v1/notifications/unread-count')->assertJsonPath('data.count', 0);
    }
}
