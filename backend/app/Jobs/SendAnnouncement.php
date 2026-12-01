<?php

namespace App\Jobs;

use App\Models\Announcement;
use App\Models\User;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Database\Eloquent\Collection;
use Illuminate\Foundation\Bus\Dispatchable;
use Illuminate\Queue\InteractsWithQueue;

/**
 * Splits an announcement over everybody with an active account, a few hundred people per job,
 * so a long list never sits in one slow job.
 */
class SendAnnouncement implements ShouldQueue
{
    use Dispatchable, InteractsWithQueue, Queueable;

    /** Sending twice would put the same announcement in an inbox twice. */
    public int $tries = 1;

    public function __construct(public readonly int $announcementId)
    {
        //
    }

    public function handle(): void
    {
        $announcement = Announcement::query()->find($this->announcementId);

        if ($announcement === null) {
            return;
        }

        User::query()
            ->where('is_active', true)
            ->select('users.id')
            ->chunkById(max(1, (int) config('announcements.chunk_size')), function (Collection $users) use ($announcement) {
                SendAnnouncementChunk::dispatch($announcement->id, $users->pluck('id')->map(fn ($id) => (int) $id)->all());
            }, 'users.id', 'id');
    }
}
