<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Resources\CheckInResource;
use App\Models\CheckIn;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

/**
 * @group Check-ins
 *
 * @authenticated
 */
class MeCheckInController extends Controller
{
    /**
     * My check-in history
     *
     * The signed-in user's own check-ins, newest first, paginated. Places an admin has since deleted still show their name.
     *
     * @queryParam per_page integer Page size, 1 to 50 (default 20). Example: 20
     * @queryParam page integer Page number. Example: 1
     *
     * @response 200 {"data":[{"id":5,"cafe":{"id":12,"name":"Bean Spot","category":{"id":1,"name":"Kafe","slug":"kafe"}},"checked_in_at":"2026-11-10T03:00:00+00:00","check_in_date":"2026-11-10","distance_m":75,"points_awarded":10}],"links":{"first":"http://localhost:8000/api/v1/me/check-ins?page=1","last":"http://localhost:8000/api/v1/me/check-ins?page=1","prev":null,"next":null},"meta":{"current_page":1,"last_page":1,"per_page":20,"total":1}}
     */
    public function index(Request $request): AnonymousResourceCollection
    {
        $validated = $request->validate([
            'per_page' => ['nullable', 'integer', 'between:1,50'],
        ]);

        $checkIns = CheckIn::query()
            ->where('user_id', $request->user()->id)
            ->with('cafe.category')
            ->orderByDesc('checked_in_at')
            ->orderByDesc('id')
            ->paginate((int) ($validated['per_page'] ?? 20))
            ->withQueryString();

        return CheckInResource::collection($checkIns);
    }
}
