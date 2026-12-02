<?php

namespace App\Services\Routing;

use App\Exceptions\ApiException;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * Asks OpenRouteService for a route. The rest of the app never talks to the
 * provider directly, so it can be swapped without touching the mobile app.
 */
class RouteService
{
    public function __construct(private readonly RouteQuota $quota) {}

    /**
     * @return array{
     *     distance_m: int,
     *     duration_s: int,
     *     points: list<array{0: float, 1: float}>,
     *     bbox: array{0: float, 1: float, 2: float, 3: float}
     * }
     */
    public function route(float $fromLat, float $fromLng, float $toLat, float $toLng, string $mode): array
    {
        $key = config('routing.openrouteservice.key');

        if (! $key) {
            Log::warning('Routing is not configured: ORS_API_KEY is empty');

            throw $this->unavailable();
        }

        $profile = config("routing.profiles.{$mode}");

        // About 11 m of precision: tiny GPS jitter reuses the same cached route.
        $cacheKey = sprintf('route:%s:%.4f,%.4f:%.4f,%.4f', $mode, $fromLat, $fromLng, $toLat, $toLng);

        return Cache::remember(
            $cacheKey,
            (int) config('routing.cache_seconds'),
            fn () => $this->fetch((string) $key, (string) $profile, $fromLat, $fromLng, $toLat, $toLng),
        );
    }

    /**
     * Asks the provider for one short real route, skipping the cache, to see that routing works.
     * Used by `php artisan routing:check --probe`.
     */
    public function probe(): bool
    {
        $key = config('routing.openrouteservice.key');

        if (! $key) {
            Log::warning('Routing is not configured: ORS_API_KEY is empty');

            return false;
        }

        try {
            // Bogor station to Tugu Kujang, on foot.
            $this->fetch((string) $key, (string) config('routing.profiles.walking'), -6.5942, 106.7905, -6.5984, 106.8061);

            return true;
        } catch (ApiException) {
            return false;
        }
    }

    /**
     * @return array{distance_m: int, duration_s: int, points: list<array{0: float, 1: float}>, bbox: array{0: float, 1: float, 2: float, 3: float}}
     */
    private function fetch(string $key, string $profile, float $fromLat, float $fromLng, float $toLat, float $toLng): array
    {
        $url = rtrim((string) config('routing.openrouteservice.base_url'), '/')."/v2/directions/{$profile}/geojson";
        $host = (string) parse_url($url, PHP_URL_HOST);

        // Our own guard: never spend more of the shared free quota than we allow ourselves.
        if (! $this->quota->reserve()) {
            throw $this->unavailable();
        }

        try {
            $response = Http::withHeaders([
                'Authorization' => $key,
                // The GeoJSON endpoint answers with this type. Asking only for
                // "application/json" makes the provider refuse with 406.
                'Accept' => 'application/geo+json, application/json',
            ])
                ->timeout((int) config('routing.openrouteservice.timeout'))
                ->post($url, [
                    // The provider wants longitude first, then latitude.
                    'coordinates' => [[$fromLng, $fromLat], [$toLng, $toLat]],
                    // Let the start and end snap to a road up to 1 km away.
                    'radiuses' => [1000, 1000],
                    'instructions' => false,
                ]);
        } catch (ConnectionException $e) {
            // This is how we find out why routing is down. The key is never logged.
            Log::warning('Routing provider could not be reached', ['host' => $host, 'error' => $e->getMessage()]);

            throw $this->unavailable();
        }

        $this->quota->noteProviderLimits($response);

        // 429 = too many requests a minute, 403 = the daily quota (or the key) is refused.
        // Stop asking for a while instead of hammering a provider that already said no.
        if (in_array($response->status(), [403, 429], true)) {
            $this->quota->coolDown($response->status());
        }

        if ($response->failed()) {
            throw $this->failure($response, $host);
        }

        $feature = $response->json('features.0');
        $coordinates = data_get($feature, 'geometry.coordinates');
        $summary = data_get($feature, 'properties.summary');

        if (! is_array($coordinates) || count($coordinates) < 2 || ! is_array($summary)) {
            Log::warning('Routing provider sent an unexpected answer', [
                'host' => $host,
                'status' => $response->status(),
                'body' => mb_substr($response->body(), 0, 300),
            ]);

            throw $this->unavailable();
        }

        // Our API uses [latitude, longitude] pairs.
        $points = array_map(
            fn (array $c) => [round((float) $c[1], 5), round((float) $c[0], 5)],
            $coordinates,
        );

        $latitudes = array_column($points, 0);
        $longitudes = array_column($points, 1);

        return [
            'distance_m' => (int) round((float) ($summary['distance'] ?? 0)),
            'duration_s' => (int) round((float) ($summary['duration'] ?? 0)),
            'points' => $points,
            'bbox' => [min($longitudes), min($latitudes), max($longitudes), max($latitudes)],
        ];
    }

    private function failure(Response $response, string $host): ApiException
    {
        $providerCode = (int) data_get($response->json(), 'error.code', 0);

        // 2009 / 2010: no road found near a point, or no connection between them.
        if (in_array($providerCode, [2009, 2010], true)) {
            return new ApiException('Rute antara kedua titik ini tidak ditemukan.', 'ROUTE_NOT_FOUND', 422);
        }

        // 2004: the trip is longer than the provider allows.
        if ($providerCode === 2004) {
            return new ApiException('Kedua titik ini terlalu jauh untuk jenis rute ini.', 'ROUTE_TOO_FAR', 422);
        }

        // Quota, key problems and outages are our problem, not the user's.
        Log::warning('Routing provider request failed', [
            'host' => $host,
            'status' => $response->status(),
            'provider_code' => $providerCode,
            'provider_message' => mb_substr((string) data_get($response->json(), 'error.message', ''), 0, 200),
        ]);

        return $this->unavailable();
    }

    private function unavailable(): ApiException
    {
        return new ApiException(
            'Layanan rute sedang tidak tersedia. Coba lagi nanti.',
            'ROUTING_UNAVAILABLE',
            503,
        );
    }
}
