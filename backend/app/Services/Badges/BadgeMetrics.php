<?php

namespace App\Services\Badges;

use App\Enums\BadgeCriteria;
use App\Models\Badge;
use App\Models\User;
use App\Services\Leaderboard\LeaderboardService;
use Illuminate\Support\Facades\DB;

/**
 * The counts a badge can depend on, for one user. Each one is looked up only
 * when a badge needs it, and only once.
 */
final class BadgeMetrics
{
    private ?int $uniqueCafes = null;

    private ?int $nightCheckins = null;

    private ?int $reviews = null;

    /** @var array<int, int> */
    private array $categoryCheckins = [];

    private bool $rankLoaded = false;

    private ?int $rank = null;

    public function __construct(
        private readonly User $user,
        private readonly LeaderboardService $leaderboard,
    ) {
        //
    }

    /** How far along the user is, or null for badges that have no counter (rank). */
    public function current(Badge $badge): ?int
    {
        return match ($badge->criteria_type) {
            BadgeCriteria::TotalCheckins => $this->user->total_checkins,
            BadgeCriteria::UniqueCafes => $this->uniqueCafes(),
            BadgeCriteria::CategoryCheckins => $badge->category_id === null
                ? 0
                : $this->categoryCheckins($badge->category_id),
            BadgeCriteria::NightCheckins => $this->nightCheckins(),
            BadgeCriteria::Reviews => $this->reviews(),
            BadgeCriteria::LeaderboardRank => null,
        };
    }

    public function isEarned(Badge $badge): bool
    {
        if ($badge->criteria_type === BadgeCriteria::LeaderboardRank) {
            $rank = $this->rank();

            return $rank !== null && $rank <= $badge->criteria_value;
        }

        return ($this->current($badge) ?? 0) >= $badge->criteria_value;
    }

    private function uniqueCafes(): int
    {
        return $this->uniqueCafes ??= DB::table('check_ins')
            ->where('user_id', $this->user->id)
            ->distinct()
            ->count('cafe_id');
    }

    private function categoryCheckins(int $categoryId): int
    {
        // Cafes an admin deleted since still count: the visit happened.
        return $this->categoryCheckins[$categoryId] ??= DB::table('check_ins')
            ->join('cafes', 'cafes.id', '=', 'check_ins.cafe_id')
            ->where('check_ins.user_id', $this->user->id)
            ->where('cafes.category_id', $categoryId)
            ->count();
    }

    private function nightCheckins(): int
    {
        if ($this->nightCheckins !== null) {
            return $this->nightCheckins;
        }

        $timezone = (string) config('checkin.timezone');
        $from = (int) config('gamification.night.from_hour');
        $until = (int) config('gamification.night.until_hour');

        return $this->nightCheckins = DB::table('check_ins')
            ->where('user_id', $this->user->id)
            ->where(function ($query) use ($timezone, $from, $until) {
                $query->whereRaw('EXTRACT(HOUR FROM checked_in_at AT TIME ZONE CAST(? AS text)) >= ?', [$timezone, $from])
                    ->orWhereRaw('EXTRACT(HOUR FROM checked_in_at AT TIME ZONE CAST(? AS text)) < ?', [$timezone, $until]);
            })
            ->count();
    }

    private function reviews(): int
    {
        // Hidden reviews do not count, and neither do deleted ones.
        return $this->reviews ??= DB::table('reviews')
            ->where('user_id', $this->user->id)
            ->where('is_hidden', false)
            ->whereNull('deleted_at')
            ->count();
    }

    private function rank(): ?int
    {
        if (! $this->rankLoaded) {
            $this->rank = $this->leaderboard->rankOf($this->user);
            $this->rankLoaded = true;
        }

        return $this->rank;
    }
}
