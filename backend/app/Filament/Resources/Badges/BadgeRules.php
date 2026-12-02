<?php

namespace App\Filament\Resources\Badges;

use App\Enums\BadgeCriteria;

/** How the admin panel talks about the rule of a badge. */
final class BadgeRules
{
    /** @return array<string, string> */
    public static function options(): array
    {
        $options = [];

        foreach (BadgeCriteria::cases() as $rule) {
            $options[$rule->value] = self::label($rule);
        }

        return $options;
    }

    public static function label(BadgeCriteria $rule): string
    {
        return match ($rule) {
            BadgeCriteria::TotalCheckins => 'Total check-ins',
            BadgeCriteria::UniqueCafes => 'Different places visited',
            BadgeCriteria::CategoryCheckins => 'Check-ins in one category',
            BadgeCriteria::NightCheckins => 'Night check-ins',
            BadgeCriteria::LeaderboardRank => 'Leaderboard rank (Top N)',
            BadgeCriteria::Reviews => 'Reviews written',
        };
    }

    /** What the number means for this rule. */
    public static function numberHelp(BadgeCriteria $rule): string
    {
        return match ($rule) {
            BadgeCriteria::LeaderboardRank => 'The badge goes to everybody at this rank or better, so 10 means "Top 10".',
            default => 'How many it takes to earn the badge.',
        };
    }
}
