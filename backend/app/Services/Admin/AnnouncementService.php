<?php

namespace App\Services\Admin;

use App\Jobs\SendAnnouncement;
use App\Models\Announcement;
use App\Models\User;
use App\Services\Notifications\NotificationService;

/**
 * Announcements from the admins to everybody. Sending saves the announcement and hands it to
 * the queue; the queue worker puts it in each inbox (see `SendAnnouncement`).
 */
class AnnouncementService
{
    public function __construct(
        private readonly AdminLogger $log,
        private readonly NotificationService $notifications,
    ) {
        //
    }

    /** How many accounts an announcement goes to: everybody who can sign in. */
    public function audience(): int
    {
        return User::query()->where('is_active', true)->count();
    }

    public function send(string $title, string $body, ?User $admin = null): Announcement
    {
        $admin ??= auth('web')->user();

        $announcement = new Announcement;
        $announcement->forceFill([
            'admin_id' => $admin instanceof User ? $admin->id : null,
            'title' => $title,
            'body' => $body,
        ])->save();

        $audience = $this->audience();

        SendAnnouncement::dispatch($announcement->id);

        $this->log->record('announcement.sent', 'announcement', $announcement->id, $title, ['audience' => $audience]);

        return $announcement->refresh();
    }

    /** Shows an admin what the announcement will look like: only their own inbox gets it, and nothing is saved. */
    public function sendTest(User $admin, string $title, string $body): void
    {
        $this->notifications->announcement($admin, null, $title, $body);
    }
}
