<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\CheckIns\StoreCheckInRequest;
use App\Http\Resources\BadgeResource;
use App\Http\Resources\CheckInResource;
use App\Services\CheckIns\CheckInService;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Carbon;

/**
 * @group Check-ins
 *
 * @authenticated
 */
class CheckInController extends Controller
{
    /**
     * Check in at a cafe
     *
     * Records a visit and awards points when the user is within the radius (100 m by default) of the cafe. The distance is calculated by the server from the submitted position, never taken from the app. One check-in per cafe per day; the day is counted in Jakarta time. The cafe detail tells the app the radius and the points. The answer also says how the user's leaderboard rank changed (`rank.before` is null if they were not ranked yet) and lists any badges this check-in unlocked.
     *
     * @urlParam id integer required The cafe id. Example: 12
     *
     * @bodyParam lat number required The user's latitude. Example: -6.595
     * @bodyParam lng number required The user's longitude. Example: 106.7942
     * @bodyParam accuracy number The GPS accuracy radius in meters, as reported by the phone. Readings worse than 100 m are refused. Example: 12
     * @bodyParam captured_at string required When the phone took the reading (ISO 8601). Readings more than 2 minutes old are refused. Example: 2026-11-10T03:00:00Z
     * @bodyParam is_mock boolean Whether Android flagged the location as mocked. Recorded for review; advisory only. Example: false
     *
     * @response 201 {"data":{"id":5,"cafe":{"id":12,"name":"Bean Spot","category":{"id":1,"name":"Kafe","slug":"kafe"}},"checked_in_at":"2026-11-10T03:00:00+00:00","check_in_date":"2026-11-10","distance_m":75,"points_awarded":10,"total_points":40,"rank":{"before":9,"after":7},"new_badges":[{"id":2,"code":"coffee_lover","name":"Penikmat Kopi","description":"5 check-in","icon":"🔥"}]}}
     * @response 404 {"message":"Data tidak ditemukan.","code":"NOT_FOUND"}
     * @response 409 {"message":"Kamu sudah check-in di sini hari ini.","code":"ALREADY_CHECKED_IN","details":{"check_in_date":"2026-11-10"}}
     * @response 422 {"message":"Kamu terlalu jauh dari tempat ini untuk check-in.","code":"CHECKIN_OUT_OF_RANGE","details":{"distance_m":312,"radius_m":100}}
     * @response 429 {"message":"Terlalu banyak percobaan. Coba lagi nanti.","code":"TOO_MANY_REQUESTS"}
     */
    public function store(StoreCheckInRequest $request, CheckInService $checkIns, int $id): JsonResponse
    {
        $user = $request->user();

        $outcome = $checkIns->checkIn(
            $user,
            $id,
            (float) $request->validated('lat'),
            (float) $request->validated('lng'),
            $request->validated('accuracy') === null ? null : (float) $request->validated('accuracy'),
            Carbon::parse($request->validated('captured_at')),
            (bool) $request->validated('is_mock', false),
        );

        $outcome->checkIn->load('cafe.category');

        return response()->json([
            'data' => [
                ...CheckInResource::make($outcome->checkIn)->resolve(),
                // The user's new total, so the app can update itself.
                'total_points' => $user->total_points,
                'rank' => ['before' => $outcome->rankBefore, 'after' => $outcome->rankAfter],
                'new_badges' => BadgeResource::collection($outcome->newBadges)->resolve(),
            ],
        ], 201);
    }
}
