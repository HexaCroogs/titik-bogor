<?php

namespace App\Services\Users;

use App\Models\User;
use App\Services\Auth\EmailCodes;
use App\Services\Leaderboard\LeaderboardService;
use App\Services\Reviews\ReviewService;
use Illuminate\Support\Facades\DB;

/**
 * Deletes an account for good. Used when people delete their own account in the app
 * and when an admin deletes one in the admin panel, so both do exactly the same.
 */
class AccountDeleter
{
    public function __construct(
        private readonly ReviewService $reviews,
        private readonly LeaderboardService $leaderboard,
        private readonly EmailCodes $emailCodes,
    ) {
        //
    }

    public function delete(User $user): void
    {
        DB::transaction(function () use ($user) {
            // Sanctum tokens have no foreign key, so remove them explicitly.
            $user->tokens()->delete();

            // Take the reviews out first, so each cafe's rating is recalculated without them.
            $this->reviews->removeAllFor($user);

            // Notifications point at the user without a foreign key, so remove them explicitly.
            $user->notifications()->delete();

            // Codes are kept by email address, not by user.
            $this->emailCodes->forget($user->email);

            // Check-ins, points, badges and push devices go with the account (foreign keys).
            $user->delete();
        });

        // They may have been on the board.
        $this->leaderboard->forget();
    }
}
