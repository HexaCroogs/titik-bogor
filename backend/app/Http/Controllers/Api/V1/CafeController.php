<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Cafes\CafeIndexRequest;
use App\Http\Requests\Cafes\LocationRequest;
use App\Http\Requests\Cafes\MapRequest;
use App\Http\Requests\Cafes\NearbyRequest;
use App\Http\Resources\CafeDetailResource;
use App\Http\Resources\CafeMarkerResource;
use App\Http\Resources\CafeResource;
use App\Models\Cafe;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Validation\ValidationException;

/**
 * @group Cafes
 *
 * @authenticated
 */
class CafeController extends Controller
{
    /**
     * List cafes
     *
     * Active cafes only, paginated. Search, filters and sorting can be combined. When `lat` and `lng` are sent, every cafe includes `distance_m` (meters, calculated by PostGIS).
     *
     * @queryParam q string Search by name or address, case-insensitive. Example: kopi
     * @queryParam category_id integer Only this category. Example: 1
     * @queryParam min_rating number Minimum average rating, 0 to 5. Example: 4
     * @queryParam lat number Your latitude. Required with `lng`, `max_distance_m` or `sort=distance`. Example: -6.595
     * @queryParam lng number Your longitude. Example: 106.7942
     * @queryParam max_distance_m integer Only cafes within this many meters (needs `lat` and `lng`). Example: 3000
     * @queryParam sort string `distance` (default when a location is given), `rating`, or `name` (default otherwise). Example: distance
     * @queryParam per_page integer Page size, 1 to 50 (default 20). Example: 20
     * @queryParam page integer Page number. Example: 1
     *
     * @response 200 {"data":[{"id":12,"name":"Bean Spot","category":{"id":1,"name":"Kafe","slug":"kafe"},"address":null,"latitude":-6.5953,"longitude":106.7948,"rating_avg":0.0,"rating_count":0,"distance_m":75}],"links":{"first":"http://localhost:8000/api/v1/cafes?page=1","last":"http://localhost:8000/api/v1/cafes?page=1","prev":null,"next":null},"meta":{"current_page":1,"last_page":1,"per_page":20,"total":1}}
     * @response 422 {"message":"Data yang dikirim tidak valid.","code":"VALIDATION_FAILED","errors":{"lat":["Latitude wajib diisi jika urutan adalah distance."]}}
     */
    public function index(CafeIndexRequest $request): AnonymousResourceCollection
    {
        $filters = $request->validated();
        $hasPoint = isset($filters['lat'], $filters['lng']);

        $query = Cafe::query()->active()->forListing();

        if (! empty($filters['q'])) {
            $query->search($filters['q']);
        }

        if (isset($filters['category_id'])) {
            $query->where('cafes.category_id', $filters['category_id']);
        }

        if (isset($filters['min_rating'])) {
            $query->where('cafes.rating_avg', '>=', $filters['min_rating']);
        }

        if ($hasPoint) {
            $latitude = (float) $filters['lat'];
            $longitude = (float) $filters['lng'];

            $query->withDistanceFrom($latitude, $longitude);

            if (isset($filters['max_distance_m'])) {
                $query->withinRadius($latitude, $longitude, (float) $filters['max_distance_m']);
            }
        }

        $sort = $filters['sort'] ?? ($hasPoint ? 'distance' : 'name');

        if ($sort === 'distance') {
            $query->orderBy('distance_m')->orderBy('cafes.name');
        } elseif ($sort === 'rating') {
            $query->orderByDesc('cafes.rating_avg')->orderByDesc('cafes.rating_count')->orderBy('cafes.name');
        } else {
            $query->orderBy('cafes.name');
        }

        $query->orderBy('cafes.id');

        $perPage = (int) ($filters['per_page'] ?? config('discovery.per_page.default'));

        return CafeResource::collection($query->paginate($perPage)->withQueryString());
    }

    /**
     * Nearby cafes
     *
     * The closest active cafes to a point, nearest first. The radius defaults to 3 km and is capped at 20 km; at most 50 cafes are returned.
     *
     * @queryParam lat number required Your latitude. Example: -6.595
     * @queryParam lng number required Your longitude. Example: 106.7942
     * @queryParam radius_m integer Search radius in meters. Example: 1500
     *
     * @response 200 {"data":[{"id":12,"name":"Bean Spot","category":{"id":1,"name":"Kafe","slug":"kafe"},"address":null,"latitude":-6.5953,"longitude":106.7948,"rating_avg":0.0,"rating_count":0,"distance_m":75}]}
     * @response 422 {"message":"Data yang dikirim tidak valid.","code":"VALIDATION_FAILED","errors":{"lat":["Latitude wajib diisi."]}}
     */
    public function nearby(NearbyRequest $request): AnonymousResourceCollection
    {
        $latitude = (float) $request->validated('lat');
        $longitude = (float) $request->validated('lng');
        $radius = (float) ($request->validated('radius_m') ?? config('discovery.nearby.default_radius_m'));

        $cafes = Cafe::query()
            ->active()
            ->forListing()
            ->withDistanceFrom($latitude, $longitude)
            ->withinRadius($latitude, $longitude, $radius)
            ->orderBy('distance_m')
            ->orderBy('cafes.id')
            ->limit((int) config('discovery.nearby.limit'))
            ->get();

        return CafeResource::collection($cafes);
    }

    /**
     * Map markers
     *
     * Every active cafe as a small record (id, name, position, category), for drawing pins. It accepts the same search and filters as the list, so the map and the list show the same places. Pass `bbox` to get only the cafes in the visible part of the map.
     *
     * @queryParam bbox string West, south, east, north in decimal degrees. Example: 106.78,-6.61,106.81,-6.58
     * @queryParam category_id integer Only this category. Example: 1
     * @queryParam q string Search by name or address, case-insensitive. Example: kopi
     * @queryParam min_rating number Minimum average rating, 0 to 5. Places nobody has reviewed yet have no rating, so they are left out. Example: 4
     * @queryParam lat number Your latitude. Required with `lng` or `max_distance_m`. Example: -6.595
     * @queryParam lng number Your longitude. Example: 106.7942
     * @queryParam max_distance_m integer Only cafes within this many meters (needs `lat` and `lng`). Example: 3000
     *
     * @response 200 {"data":[{"id":12,"name":"Bean Spot","latitude":-6.5953,"longitude":106.7948,"category_id":1}]}
     * @response 422 {"message":"Data yang dikirim tidak valid.","code":"VALIDATION_FAILED","errors":{"bbox":["Area peta tidak valid. Gunakan barat,selatan,timur,utara dengan barat < timur dan selatan < utara."]}}
     */
    public function map(MapRequest $request): AnonymousResourceCollection
    {
        $query = Cafe::query()
            ->active()
            ->select(['cafes.id', 'cafes.name', 'cafes.latitude', 'cafes.longitude', 'cafes.category_id'])
            ->orderBy('cafes.id');

        if ($request->validated('category_id') !== null) {
            $query->where('cafes.category_id', $request->validated('category_id'));
        }

        if ($request->validated('q') !== null) {
            $query->search($request->validated('q'));
        }

        if ($request->validated('min_rating') !== null) {
            $query->where('cafes.rating_avg', '>=', $request->validated('min_rating'));
        }

        if ($request->validated('max_distance_m') !== null) {
            $query->withinRadius(
                (float) $request->validated('lat'),
                (float) $request->validated('lng'),
                (float) $request->validated('max_distance_m'),
            );
        }

        if ($request->validated('bbox') !== null) {
            [$west, $south, $east, $north] = array_map('floatval', explode(',', $request->validated('bbox')));

            if ($west >= $east || $south >= $north) {
                throw ValidationException::withMessages([
                    'bbox' => 'Area peta tidak valid. Gunakan barat,selatan,timur,utara dengan barat < timur dan selatan < utara.',
                ]);
            }

            $query->whereBetween('cafes.latitude', [$south, $north])
                ->whereBetween('cafes.longitude', [$west, $east]);
        }

        return CafeMarkerResource::collection($query->get());
    }

    /**
     * Cafe details
     *
     * Everything about one active cafe. Send `lat` and `lng` to also get `distance_m`. Hidden, deleted and unknown cafes all answer `404`.
     *
     * @urlParam id integer required The cafe id. Example: 12
     *
     * @queryParam lat number Your latitude. Example: -6.595
     * @queryParam lng number Your longitude. Example: 106.7942
     *
     * @response 200 {"data":{"id":12,"name":"Bean Spot","category":{"id":1,"name":"Kafe","slug":"kafe"},"address":"Jalan Raya Pajajaran, Kota Bogor","latitude":-6.5953,"longitude":106.7948,"rating_avg":0.0,"rating_count":0,"distance_m":75,"description":null,"phone":"+6281234567890","website":"https://example.com","opening_hours":"Mo-Su 08:00-22:00","check_in":{"radius_m":100,"points":10,"checked_in_today":false},"review":{"can_review":true,"my_review":null}}}
     * @response 404 {"message":"Data tidak ditemukan.","code":"NOT_FOUND"}
     */
    public function show(LocationRequest $request, int $id): CafeDetailResource
    {
        $query = Cafe::query()->active()->forDetail();

        if ($request->validated('lat') !== null) {
            $query->withDistanceFrom(
                (float) $request->validated('lat'),
                (float) $request->validated('lng'),
            );
        }

        return CafeDetailResource::make($query->where('cafes.id', $id)->firstOrFail());
    }
}
