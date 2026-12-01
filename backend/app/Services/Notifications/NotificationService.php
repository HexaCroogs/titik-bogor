<?php

namespace App\Services\Notifications;

use App\Models\Badge;
use App\Models\User;
use App\Notifications\AnnouncementPosted;
use App\Notifications\BadgeUnlocked;
use App\Notifications\CheckInRecorded;
use App\Notifications\RankImproved;
use Illuminate\Notifications\DatabaseNotification;
use Illuminate\Notifications\Notification;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Throwable;

/**
 * Puts things in the user's inbox. A notification is a courtesy, never a reason
 * to fail what the user just did: if one cannot be saved, it is logged and the
 * check-in or the review goes ahead.
 */
class NotificationService
{
    /** A check-in was saved. */
    public function checkedIn(User $user, int $cafeId, string $cafeName, int $points): void
    {
        $this->send($user, new CheckInRecorded($cafeId, $cafeName, $points));
    }

    /**
     * Tells the user when they reach a rank group (see `config/inbox.php`) for the
     * first time, or a better one. Moving up inside the same group is not news.
     */
    public function rankChanged(User $user, ?int $before, ?int $after): void
    {
        $milestone = $this->milestone($after);

        if ($after === null || $milestone === null) {
            return;
        }

        $previous = $this->milestone($before);

        if ($previous !== null && $previous <= $milestone) {
            return;
        }

        $this->send($user, new RankImproved($after, $milestone));
    }

    /** A badge was awarded. */
    public function badgeUnlocked(User $user, Badge $badge): void
    {
        $this->send($user, new BadgeUnlocked($badge->code, $badge->name, $badge->description, $badge->icon));
    }

    /** An announcement from the admins. `$announcementId` is null for a test sent to one admin. */
    public function announcement(User $user, ?int $announcementId, string $title, string $body): void
    {
        $this->send($user, new AnnouncementPosted($announcementId, $title, $body));
    }

    /** The smallest rank group the rank belongs to, or null when it is outside all of them. */
    private function milestone(?int $rank): ?int
    {
        if ($rank === null) {
            return null;
        }

        return collect(config('inbox.rank_milestones'))
            ->map(fn ($milestone) => (int) $milestone)
            ->sort()
            ->values()
            ->first(fn (int $milestone) => $rank <= $milestone);
    }

    private function send(User $user, Notification $notification): void
    {
        try {
            $notification->id = (string) Str::uuid();

            $user->notify($notification);

            // Eloquent saves whole seconds. Store the exact moment, so notifications made in
            // the same second (a check-in, a rank and a badge) keep the order they happened in.
            DatabaseNotification::query()
                ->whereKey($notification->id)
                ->update(['created_at' => now()->format('Y-m-d H:i:s.uP')]);
        } catch (Throwable $e) {
            Log::warning('Could not create a notification', [
                'notification' => $notification::class,
                'error' => $e->getMessage(),
            ]);
        }
    }
}
