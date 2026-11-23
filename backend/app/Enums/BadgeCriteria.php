<?php

namespace App\Enums;

/** The kinds of count a badge can be based on. */
enum BadgeCriteria: string
{
    case TotalCheckins = 'total_checkins';
    case UniqueCafes = 'unique_cafes';
    case CategoryCheckins = 'category_checkins';
    case NightCheckins = 'night_checkins';
    case LeaderboardRank = 'leaderboard_rank';
    case Reviews = 'reviews';
}
