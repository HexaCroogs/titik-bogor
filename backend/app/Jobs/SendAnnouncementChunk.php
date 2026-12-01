<?php

namespace App\Jobs;

use App\Models\Announcement;
use App\Models\User;
use App\Services\Notifications\NotificationService;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;

/** Puts an announcement in the inbox of some people (and sends the push, when it is switched on). */
class SendAnnouncementChunk implements ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable;

    /** Retrying would put the announcement in the same inboxes twice. */
    public int $tries = 1;

    /**
     * @param  list<int>  $userIds
     */
    public function __construct(
        public readonly int $announcementId,
        public readonly array $userIds,
    ) {
        //
    }

    public function handle(NotificationService $notifications): void
    {
        $announcement = Announcement::query()->find($this->announcementId);

        if ($announcement === null) {
            return;
        }

        // Somebody blocked since the announcement was sent does not get it.
        $users = User::query()->whereIn('id', $this->userIds)->where('is_active', true)->get();

        foreach ($users as $user) {
            $notifications->announcement($user, $announcement->id, $announcement->title, $announcement->body);
        }

        if ($users->isNotEmpty()) {
            Announcement::query()->whereKey($announcement->id)->increment('recipient_count', $users->count());
        }
    }
}
