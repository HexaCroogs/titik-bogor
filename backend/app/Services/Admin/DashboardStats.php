<?php

namespace App\Services\Admin;

use App\Models\Cafe;
use App\Models\Review;
use App\Models\User;
use Carbon\CarbonImmutable;
use Carbon\CarbonInterface;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Support\Facades\DB;

/**
 * The numbers on the admin dashboard. "Today" and the days in the chart follow the clock
 * in `config/admin.php` (Jakarta), while the database keeps everything in UTC.
 */
class DashboardStats
{
    /**
     * People who use the app: admins are not counted.
     *
     * @return array{total: int, joined_week: int, online: int, today: int, week: int}
     */
    public function users(): array
    {
        $people = fn (): Builder => User::query()->where('role', 'user');

        return [
            'total' => $people()->count(),
            'joined_week' => $people()->where('created_at', '>=', $this->utc($this->weekStart()))->count(),
            'online' => $people()->where('last_seen_at', '>=', $this->utc($this->onlineSince()))->count(),
            'today' => $people()->where('last_seen_at', '>=', $this->utc($this->today()))->count(),
            'week' => $people()->where('last_seen_at', '>=', $this->utc($this->weekStart()))->count(),
        ];
    }

    /**
     * @return array{visible: int, hidden: int}
     */
    public function cafes(): array
    {
        return [
            'visible' => Cafe::query()->active()->count(),
            'hidden' => Cafe::query()->where('is_active', false)->count(),
        ];
    }

    /**
     * @return array{today: int, week: int}
     */
    public function checkIns(): array
    {
        $since = fn (CarbonInterface $from): int => DB::table('check_ins')
            ->where('checked_in_at', '>=', $this->utc($from))
            ->count();

        return [
            'today' => $since($this->today()),
            'week' => $since($this->weekStart()),
        ];
    }

    /**
     * Check-ins per day, oldest first, with a zero for days without any.
     *
     * @return array<string, int> `2026-12-02` => 14
     */
    public function checkInsPerDay(int $days): array
    {
        $first = $this->today()->subDays($days - 1);

        $counts = DB::table('check_ins')
            ->selectRaw('(checked_in_at AT TIME ZONE ?)::date AS day, COUNT(*) AS total', [$this->timezone()])
            ->where('checked_in_at', '>=', $this->utc($first))
            ->groupBy('day')
            ->pluck('total', 'day');

        $perDay = [];

        for ($i = 0; $i < $days; $i++) {
            $day = $first->addDays($i)->format('Y-m-d');
            $perDay[$day] = (int) ($counts[$day] ?? 0);
        }

        return $perDay;
    }

    /**
     * Reviews people can see. The average is null until there is one.
     *
     * @return array{visible: int, hidden: int, average: float|null}
     */
    public function reviews(): array
    {
        $visible = Review::query()->visible()->count();

        return [
            'visible' => $visible,
            'hidden' => Review::query()->where('is_hidden', true)->count(),
            'average' => $visible === 0 ? null : round((float) Review::query()->visible()->avg('rating'), 1),
        ];
    }

    /**
     * The cafes with the most check-ins in the last $days days, each with a `visits` count.
     *
     * @return Builder<Cafe>
     */
    public function topCafes(int $days = 30, int $limit = 5): Builder
    {
        return Cafe::query()
            ->join('check_ins', 'check_ins.cafe_id', '=', 'cafes.id')
            ->where('check_ins.checked_in_at', '>=', $this->utc($this->today()->subDays($days - 1)))
            ->groupBy('cafes.id')
            ->selectRaw('cafes.id, cafes.name, cafes.rating_avg, COUNT(check_ins.id) AS visits')
            ->orderByDesc('visits')
            ->orderBy('cafes.name')
            ->limit($limit);
    }

    /**
     * The people with the most points, the same order as the leaderboard.
     *
     * @return Builder<User>
     */
    public function topUsers(int $limit = 5): Builder
    {
        return User::query()
            ->where('role', 'user')
            ->where('total_points', '>', 0)
            ->select(['id', 'name', 'username', 'total_points', 'total_checkins'])
            ->orderByDesc('total_points')
            ->orderBy('points_reached_at')
            ->orderBy('id')
            ->limit($limit);
    }

    private function timezone(): string
    {
        return (string) config('admin.timezone');
    }

    private function today(): CarbonImmutable
    {
        return now($this->timezone())->toImmutable()->startOfDay();
    }

    /** The last seven days, today included. */
    private function weekStart(): CarbonImmutable
    {
        return $this->today()->subDays(6);
    }

    private function onlineSince(): CarbonImmutable
    {
        return now()->toImmutable()->subMinutes((int) config('admin.online_minutes'));
    }

    /** A moment as UTC text, the way the database keeps it. */
    private function utc(CarbonInterface $time): string
    {
        return $time->copy()->utc()->format('Y-m-d H:i:s.u');
    }
}
