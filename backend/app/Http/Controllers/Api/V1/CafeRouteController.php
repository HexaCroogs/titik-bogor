<?php

namespace App\Http\Controllers\Api\V1;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Http\Requests\Cafes\RouteRequest;
use App\Models\Cafe;
use App\Services\Routing\RouteService;
use Illuminate\Http\JsonResponse;

/**
 * @group Cafes
 *
 * @authenticated
 */
class CafeRouteController extends Controller
{
    /**
     * Route to a cafe
     *
     * The route from a point (usually the user's position) to an active cafe, calculated by OpenRouteService and cached briefly. `points` are `[latitude, longitude]` pairs, in order from start to finish; `bbox` is `[west, south, east, north]`. Walking is refused beyond 10 km (straight line).
     *
     * @urlParam id integer required The cafe id. Example: 12
     *
     * @queryParam lat number required Start latitude. Example: -6.595
     * @queryParam lng number required Start longitude. Example: 106.7942
     * @queryParam mode string `walking` (default) or `driving`. Example: walking
     *
     * @response 200 {"data":{"mode":"walking","distance_m":843,"duration_s":604,"bbox":[106.7942,-6.5953,106.7948,-6.5948],"points":[[-6.595,106.7942],[-6.5948,106.7945],[-6.5953,106.7948]],"attribution":"openrouteservice.org | © OpenStreetMap contributors"}}
     * @response 404 {"message":"Data tidak ditemukan.","code":"NOT_FOUND"}
     * @response 422 {"message":"Tempat ini terlalu jauh untuk berjalan kaki. Coba rute berkendara.","code":"ROUTE_TOO_FAR","details":{"mode":"walking","distance_m":25400,"max_m":10000}}
     * @response 503 {"message":"Layanan rute sedang tidak tersedia. Coba lagi nanti.","code":"ROUTING_UNAVAILABLE"}
     */
    public function __invoke(RouteRequest $request, RouteService $routes, int $id): JsonResponse
    {
        $latitude = (float) $request->validated('lat');
        $longitude = (float) $request->validated('lng');
        $mode = $request->validated('mode') ?? 'walking';

        $cafe = Cafe::query()
            ->active()
            ->forListing()
            ->withDistanceFrom($latitude, $longitude)
            ->where('cafes.id', $id)
            ->firstOrFail();

        $straightLine = (int) round((float) $cafe->distance_m);

        if ($mode === 'walking' && $straightLine > (int) config('routing.walking_max_m')) {
            throw new ApiException(
                'Tempat ini terlalu jauh untuk berjalan kaki. Coba rute berkendara.',
                'ROUTE_TOO_FAR',
                422,
                [
                    'mode' => 'walking',
                    'distance_m' => $straightLine,
                    'max_m' => (int) config('routing.walking_max_m'),
                ],
            );
        }

        $route = $routes->route($latitude, $longitude, $cafe->latitude, $cafe->longitude, $mode);

        return response()->json([
            'data' => ['mode' => $mode, ...$route, 'attribution' => config('routing.attribution')],
        ]);
    }
}
