<?php

namespace Tests\Feature\Admin;

use App\Filament\Resources\Announcements\Pages\ListAnnouncements;
use App\Jobs\SendAnnouncement;
use App\Jobs\SendAnnouncementChunk;
use App\Jobs\SendPushNotification;
use App\Models\AdminLog;
use App\Models\Announcement;
use App\Models\User;
use App\Services\Admin\AnnouncementService;
use App\Services\Notifications\NotificationService;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Queue;
use Livewire\Livewire;
use Tests\TestCase;

class AnnouncementTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();

        Filament::setCurrentPanel(Filament::getPanel('admin'));

        $this->admin = User::factory()->admin()->create(['username' => 'boss']);
        $this->actingAs($this->admin);
    }

    private function announcement(): Announcement
    {
        $announcement = new Announcement;
        $announcement->forceFill(['title' => 'Promo kopi', 'body' => 'Diskon hari ini'])->save();

        return $announcement;
    }

    public function test_sending_saves_the_announcement_queues_it_and_logs_it(): void
    {
        Queue::fake();
        User::factory()->count(2)->create();
        User::factory()->create(['is_active' => false]);

        $announcement = app(AnnouncementService::class)->send('Promo kopi', 'Diskon hari ini');

        $this->assertSame($this->admin->id, $announcement->admin_id);
        $this->assertSame(0, $announcement->recipient_count);
        $this->assertNotNull($announcement->sent_at);

        Queue::assertPushed(SendAnnouncement::class, fn (SendAnnouncement $job) => $job->announcementId === $announcement->id);

        $log = AdminLog::where('action', 'announcement.sent')->firstOrFail();
        $this->assertSame('Promo kopi', $log->subject_label);
        // The admin and the two active players; the blocked one is left out.
        $this->assertSame(3, $log->getAttribute('changes')['audience']);
    }

    public function test_the_job_splits_active_accounts_into_chunks(): void
    {
        Queue::fake();
        config(['announcements.chunk_size' => 2]);

        $active = User::factory()->count(4)->create();
        $blocked = User::factory()->create(['is_active' => false]);
        $announcement = $this->announcement();

        (new SendAnnouncement($announcement->id))->handle();

        // 4 players + the admin = 5 people, two per job.
        Queue::assertPushed(SendAnnouncementChunk::class, 3);

        $ids = collect(Queue::pushed(SendAnnouncementChunk::class))->flatMap(fn ($job) => $job->userIds);

        $this->assertCount(5, $ids);
        $this->assertTrue($active->every(fn (User $user) => $ids->contains($user->id)));
        $this->assertFalse($ids->contains($blocked->id));
    }

    public function test_a_chunk_puts_the_announcement_in_the_inboxes_and_counts_them(): void
    {
        $one = User::factory()->create();
        $two = User::factory()->create();
        $announcement = $this->announcement();

        (new SendAnnouncementChunk($announcement->id, [$one->id, $two->id]))->handle(app(NotificationService::class));

        $this->assertSame(1, $one->notifications()->count());
        $this->assertSame(1, $two->notifications()->count());
        $this->assertSame(2, $announcement->fresh()->recipient_count);

        $data = $one->notifications()->first()->data;
        $this->assertSame('announcement', $data['kind']);
        $this->assertSame('Promo kopi', $data['title']);
        $this->assertSame('Diskon hari ini', $data['body']);
        $this->assertSame($announcement->id, $data['announcement_id']);
    }

    public function test_somebody_blocked_in_the_meantime_does_not_get_it(): void
    {
        $user = User::factory()->create(['is_active' => false]);
        $announcement = $this->announcement();

        (new SendAnnouncementChunk($announcement->id, [$user->id]))->handle(app(NotificationService::class));

        $this->assertSame(0, $user->notifications()->count());
        $this->assertSame(0, $announcement->fresh()->recipient_count);
    }

    public function test_the_app_inbox_shows_the_announcement(): void
    {
        $user = User::factory()->create();
        $announcement = $this->announcement();

        (new SendAnnouncementChunk($announcement->id, [$user->id]))->handle(app(NotificationService::class));

        $this->actingAs($user)
            ->getJson('/api/v1/notifications')
            ->assertOk()
            ->assertJsonPath('data.0.kind', 'announcement')
            ->assertJsonPath('data.0.title', 'Promo kopi')
            ->assertJsonPath('data.0.params.announcement_id', $announcement->id)
            ->assertJsonPath('unread_count', 1);
    }

    public function test_it_is_pushed_to_phones_when_push_is_on(): void
    {
        Queue::fake();
        config(['push.enabled' => true]);

        $users = User::factory()->count(2)->create();
        $announcement = $this->announcement();

        (new SendAnnouncementChunk($announcement->id, $users->pluck('id')->all()))->handle(app(NotificationService::class));

        Queue::assertPushed(SendPushNotification::class, 2);
        Queue::assertPushed(
            SendPushNotification::class,
            fn (SendPushNotification $job) => $job->title === 'Promo kopi' && $job->data['kind'] === 'announcement',
        );
    }

    public function test_a_test_goes_only_to_the_admin_and_is_not_saved(): void
    {
        $player = User::factory()->create();

        app(AnnouncementService::class)->sendTest($this->admin, 'Uji coba', 'Halo');

        $this->assertSame(1, $this->admin->notifications()->count());
        $this->assertSame(0, $player->notifications()->count());
        $this->assertSame(0, Announcement::count());

        $data = $this->admin->notifications()->first()->data;
        $this->assertSame('announcement', $data['kind']);
        $this->assertArrayNotHasKey('announcement_id', $data);
    }

    public function test_the_page_sends_an_announcement(): void
    {
        Queue::fake();

        $this->get('/admin/announcements')->assertOk();

        Livewire::test(ListAnnouncements::class)
            ->callAction('send', ['title' => 'Promo kopi', 'body' => 'Diskon hari ini'])
            ->assertHasNoActionErrors();

        $this->assertSame(1, Announcement::count());
        Queue::assertPushed(SendAnnouncement::class);
    }

    public function test_the_page_refuses_an_empty_or_too_long_announcement(): void
    {
        Queue::fake();

        Livewire::test(ListAnnouncements::class)
            ->callAction('send', ['title' => '', 'body' => 'Halo'])
            ->assertHasActionErrors(['title' => 'required']);

        Livewire::test(ListAnnouncements::class)
            ->callAction('send', ['title' => str_repeat('a', 61), 'body' => 'Halo'])
            ->assertHasActionErrors(['title']);

        $this->assertSame(0, Announcement::count());
        Queue::assertNothingPushed();
    }

    public function test_the_page_sends_a_test_to_the_signed_in_admin(): void
    {
        Livewire::test(ListAnnouncements::class)
            ->callAction('sendTest', ['title' => 'Uji coba', 'body' => 'Halo'])
            ->assertHasNoActionErrors();

        $this->assertSame(1, $this->admin->notifications()->count());
        $this->assertSame(0, Announcement::count());
    }

    public function test_players_cannot_open_the_announcements_page(): void
    {
        $this->actingAs(User::factory()->create());

        $this->get('/admin/announcements')->assertForbidden();
    }
}
