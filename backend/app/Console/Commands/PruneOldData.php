<?php

namespace App\Console\Commands;

use App\Models\DeviceToken;
use Illuminate\Console\Command;
use Illuminate\Notifications\DatabaseNotification;
use Illuminate\Support\Facades\DB;

class PruneOldData extends Command
{
    protected $signature = 'data:prune {--dry-run : Only count what would change}';

    protected $description = 'Delete old read notifications and stale push tokens, and round old check-in coordinates (see config/retention.php)';

    public function handle(): int
    {
        $dry = (bool) $this->option('dry-run');

        $this->report('Read notifications deleted', $this->notifications($dry), $dry);
        $this->report('Stale push tokens deleted', $this->deviceTokens($dry), $dry);
        $this->report('Check-in coordinates rounded', $this->coordinates($dry), $dry);

        return self::SUCCESS;
    }

    private function report(string $what, int $count, bool $dry): void
    {
        $this->line(($dry ? '[dry run] ' : '').$what.': '.$count);
    }

    private function notifications(bool $dry): int
    {
        $query = DatabaseNotification::query()
            ->whereNotNull('read_at')
            ->where('read_at', '<', now()->subDays((int) config('retention.read_notifications_days')));

        return $dry ? $query->count() : $query->delete();
    }

    private function deviceTokens(bool $dry): int
    {
        $query = DeviceToken::query()
            ->whereRaw('COALESCE(last_seen_at, created_at) < ?', [now()->subDays((int) config('retention.device_token_days'))]);

        return $dry ? $query->count() : $query->delete();
    }

    /**
     * Rounds the position of old check-ins. The generated map column follows by itself.
     * Rows that are already rounded are left alone, so running it again changes nothing.
     */
    private function coordinates(bool $dry): int
    {
        $decimals = max(0, (int) config('retention.coordinate_decimals'));

        $query = DB::table('check_ins')
            ->where('checked_in_at', '<', now()->subDays((int) config('retention.check_in_coordinates_days')))
            ->where(function ($query) use ($decimals) {
                $query->whereRaw('user_latitude <> ROUND(user_latitude, ?)', [$decimals])
                    ->orWhereRaw('user_longitude <> ROUND(user_longitude, ?)', [$decimals]);
            });

        if ($dry) {
            return $query->count();
        }

        return $query->update([
            'user_latitude' => DB::raw('ROUND(user_latitude, '.$decimals.')'),
            'user_longitude' => DB::raw('ROUND(user_longitude, '.$decimals.')'),
        ]);
    }
}
