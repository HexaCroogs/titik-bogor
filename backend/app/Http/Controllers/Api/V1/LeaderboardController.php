<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Services\Leaderboard\LeaderboardService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * @group Leaderboard
 *
 * @authenticated
 */
class LeaderboardController extends Controller
{
    /**
     * Leaderboard
     *
     * The top players of all time, best first (50 by default), shown by username only. `meta.me` is the signed-in user's own position even when they are outside the top list, and is null if they are not ranked (no points yet, or an admin). Ties go to whoever reached the score first, then to whoever has more check-ins.
     *
     * @response 200 {"data":[{"rank":1,"user":{"id":3,"username":"fauzan_ngopi"},"total_points":120,"total_checkins":12,"is_me":false}],"meta":{"me":{"rank":57,"total_points":20,"total_checkins":2},"total":240,"size":50}}
     */
    public function index(Request $request, LeaderboardService $leaderboard): JsonResponse
    {
        $user = $request->user();
        $rank = $leaderboard->rankOf($user);

        return response()->json([
            'data' => array_map(fn (array $entry) => [
                'rank' => $entry['rank'],
                'user' => ['id' => $entry['id'], 'username' => $entry['username']],
                'total_points' => $entry['total_points'],
                'total_checkins' => $entry['total_checkins'],
                'is_me' => $entry['id'] === $user->id,
            ], $leaderboard->top()),
            'meta' => [
                'me' => $rank === null ? null : [
                    'rank' => $rank,
                    'total_points' => $user->total_points,
                    'total_checkins' => $user->total_checkins,
                ],
                'total' => $leaderboard->total(),
                'size' => (int) config('gamification.leaderboard.size'),
            ],
        ]);
    }
}
