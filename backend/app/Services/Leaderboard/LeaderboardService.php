<?php

namespace App\Services\Leaderboard;

use App\Enums\Role;
use App\Models\User;
use Illuminate\Database\Query\Builder;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;

/**
 * Who is ahead of whom. Players are ordered by points; ties go to whoever
 * reached the score first, then to whoever has more check-ins, then to the
 * lower account id, so the order is always the same and never ambiguous.
 */
class LeaderboardService
{
    /**
     * The best players, best first.
     *
     * @return list<array{rank: int, id: int, username: string, total_points: int, total_checkins: int}>
     */
    public function top(?int $size = null): array
    {
        $size ??= (int) config('gamification.leaderboard.size');
        $seconds = (int) config('gamification.leaderboard.cache_seconds');

        $load = fn () => $this->loadTop($size);

        return $seconds > 0
            ? Cache::remember($this->cacheKey($size), $seconds, $load)
            : $load();
    }

    /** Clears the remembered board, so the next request sees fresh points. */
    public function forget(): void
    {
        Cache::forget($this->cacheKey((int) config('gamification.leaderboard.size')));
    }

    /** How many people are on the board. */
    public function total(): int
    {
        return $this->players()->count();
    }

    /** Whether this user can appear on the board at all. */
    public function isRanked(User $user): bool
    {
        return $user->is_active && $user->role === Role::User && $user->total_points > 0;
    }

    /** A user's position (1 is the best), or null if they are not ranked. Always live. */
    public function rankOf(User $user): ?int
    {
        if (! $this->isRanked($user)) {
            return null;
        }

        $points = $user->total_points;
        $checkins = $user->total_checkins;
        // The exact stored value, so no precision is lost.
        $reached = $user->getRawOriginal('points_reached_at');

        // A missing time counts as "last", the same as the ordering below.
        $reachedEarlier = fn (Builder $query) => $reached === null
            ? $query->whereNotNull('points_reached_at')
            : $query->where('points_reached_at', '<', $reached);

        $reachedSameTime = fn (Builder $query) => $reached === null
            ? $query->whereNull('points_reached_at')
            : $query->where('points_reached_at', $reached);

        $ahead = $this->players()->where(function (Builder $query) use ($user, $points, $checkins, $reachedEarlier, $reachedSameTime) {
            $query->where('total_points', '>', $points)
                ->orWhere(function (Builder $query) use ($user, $points, $checkins, $reachedEarlier, $reachedSameTime) {
                    $query->where('total_points', $points)
                        ->where(function (Builder $query) use ($user, $checkins, $reachedEarlier, $reachedSameTime) {
                            $query->where($reachedEarlier)
                                ->orWhere(function (Builder $query) use ($user, $checkins, $reachedSameTime) {
                                    $reachedSameTime($query)->where(function (Builder $query) use ($user, $checkins) {
                                        $query->where('total_checkins', '>', $checkins)
                                            ->orWhere(function (Builder $query) use ($user, $checkins) {
                                                $query->where('total_checkins', $checkins)
                                                    ->where('id', '<', $user->id);
                                            });
                                    });
                                });
                        });
                });
        })->count();

        return $ahead + 1;
    }

    /**
     * @return list<array{rank: int, id: int, username: string, total_points: int, total_checkins: int}>
     */
    private function loadTop(int $size): array
    {
        $rows = $this->players()
            ->select(['id', 'username', 'total_points', 'total_checkins'])
            ->orderByDesc('total_points')
            ->orderBy('points_reached_at')
            ->orderByDesc('total_checkins')
            ->orderBy('id')
            ->limit($size)
            ->get();

        $board = [];

        foreach ($rows as $index => $row) {
            $board[] = [
                'rank' => $index + 1,
                'id' => (int) $row->id,
                'username' => $row->username,
                'total_points' => (int) $row->total_points,
                'total_checkins' => (int) $row->total_checkins,
            ];
        }

        return $board;
    }

    /** The people who can be ranked: active players with at least one point. */
    private function players(): Builder
    {
        return DB::table('users')
            ->where('is_active', true)
            ->where('role', Role::User->value)
            ->where('total_points', '>', 0);
    }

    private function cacheKey(int $size): string
    {
        return "leaderboard:top:{$size}";
    }
}
