<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\BadgeResource;
use App\Services\Badges\BadgeService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

/**
 * @group Badges
 *
 * @authenticated
 */
class BadgeController extends Controller
{
    /**
     * My badges
     *
     * Every active badge with the signed-in user's status: whether it is earned (and when), and the progress towards it. `progress` is null for badges without a counter, like "Top 10".
     *
     * @response 200 {"data":[{"id":1,"code":"first_checkin","name":"Check-in Pertama","description":"1 check-in","icon":"☕","earned":true,"earned_at":"2026-11-10T03:00:00+00:00","progress":{"current":1,"target":1}},{"id":2,"code":"coffee_lover","name":"Penikmat Kopi","description":"5 check-in","icon":"🔥","earned":false,"earned_at":null,"progress":{"current":3,"target":5}},{"id":6,"code":"top_10","name":"Top 10","description":"Masuk 10 besar","icon":"👑","earned":false,"earned_at":null,"progress":null}],"meta":{"earned":1,"total":3}}
     */
    public function index(Request $request, BadgeService $badges): JsonResponse
    {
        $items = $badges->collection($request->user());

        return response()->json([
            'data' => array_map(fn (array $item) => [
                ...BadgeResource::make($item['badge'])->resolve(),
                'earned' => $item['earned_at'] !== null,
                'earned_at' => $item['earned_at']?->toIso8601String(),
                'progress' => $item['current'] === null
                    ? null
                    : ['current' => $item['current'], 'target' => $item['badge']->criteria_value],
            ], $items),
            'meta' => [
                'earned' => count(array_filter($items, fn (array $item) => $item['earned_at'] !== null)),
                'total' => count($items),
            ],
        ]);
    }
}
