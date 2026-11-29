<?php

namespace Tests\Feature\Cafes;

use App\Models\Cafe;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Tests\TestCase;

class CafeRouteTest extends TestCase
{
    use RefreshDatabase;

    // The user stands here; "Near" is about 75 m away, "Far" about 25 km.
    private const LAT = -6.5950;

    private const LNG = 106.7942;

    protected function setUp(): void
    {
        parent::setUp();

        // No real provider is ever called in tests.
        config(['routing.openrouteservice.key' => 'test-key']);
    }

    private function signIn(): void
    {
        $this->withToken(User::factory()->create()->createToken('test')->plainTextToken);
    }

    /**
     * @return array<string, mixed>
     */
    private function providerRoute(): array
    {
        return [
            'type' => 'FeatureCollection',
            'features' => [[
                'type' => 'Feature',
                'properties' => ['summary' => ['distance' => 842.7, 'duration' => 604.2]],
                'geometry' => [
                    'type' => 'LineString',
                    'coordinates' => [[106.7942, -6.5950], [106.7945, -6.5948], [106.7948, -6.5953]],
                ],
            ]],
        ];
    }

    private function fakeProvider(): void
    {
        Http::fake(['api.heigit.org/*' => Http::response($this->providerRoute())]);
    }

    private function near(): Cafe
    {
        return Cafe::factory()->at(-6.5953, 106.7948)->create(['name' => 'Near']);
    }

    private function url(Cafe $cafe, string $extra = ''): string
    {
        return "/api/v1/cafes/{$cafe->id}/route?lat=".self::LAT.'&lng='.self::LNG.$extra;
    }

    public function test_guests_cannot_ask_for_routes(): void
    {
        $this->getJson('/api/v1/cafes/1/route?lat=-6.595&lng=106.794')
            ->assertUnauthorized()
            ->assertJsonPath('code', 'UNAUTHENTICATED');
    }

    public function test_it_returns_the_walking_route_in_our_format(): void
    {
        $this->signIn();
        $this->fakeProvider();
        $cafe = $this->near();

        $this->getJson($this->url($cafe))
            ->assertOk()
            ->assertJsonPath('data.mode', 'walking')
            ->assertJsonPath('data.distance_m', 843)
            ->assertJsonPath('data.duration_s', 604)
            ->assertJsonPath('data.points.0', [-6.595, 106.7942])
            ->assertJsonPath('data.bbox', [106.7942, -6.5953, 106.7948, -6.5948])
            ->assertJsonCount(3, 'data.points')
            ->assertJsonPath('data.attribution', config('routing.attribution'));

        Http::assertSent(function (Request $request) {
            return $request->url() === 'https://api.heigit.org/openrouteservice/v2/directions/foot-walking/geojson'
                && $request->hasHeader('Authorization', 'test-key')
                // The provider wants longitude first, then latitude.
                && $request['coordinates'] === [[self::LNG, self::LAT], [106.7948, -6.5953]];
        });
    }

    public function test_driving_uses_the_car_profile(): void
    {
        $this->signIn();
        $this->fakeProvider();

        $this->getJson($this->url($this->near(), '&mode=driving'))
            ->assertOk()
            ->assertJsonPath('data.mode', 'driving');

        Http::assertSent(fn (Request $request) => str_contains($request->url(), '/driving-car/geojson'));
    }

    public function test_the_same_trip_is_answered_from_the_cache(): void
    {
        $this->signIn();
        $this->fakeProvider();
        $cafe = $this->near();

        $this->getJson($this->url($cafe))->assertOk();
        $this->getJson($this->url($cafe))->assertOk();

        Http::assertSentCount(1);
    }

    public function test_walking_to_a_far_place_is_refused_without_calling_the_provider(): void
    {
        $this->signIn();
        Http::fake();
        $far = Cafe::factory()->at(-6.8000, 106.9500)->create();

        $this->getJson($this->url($far))
            ->assertStatus(422)
            ->assertJsonPath('code', 'ROUTE_TOO_FAR')
            ->assertJsonPath('details.mode', 'walking')
            ->assertJsonPath('details.max_m', 10000);

        Http::assertNothingSent();
    }

    public function test_driving_to_a_far_place_is_allowed(): void
    {
        $this->signIn();
        $this->fakeProvider();
        $far = Cafe::factory()->at(-6.8000, 106.9500)->create();

        $this->getJson($this->url($far, '&mode=driving'))->assertOk();
    }

    public function test_hidden_deleted_and_unknown_cafes_are_not_found(): void
    {
        $this->signIn();
        Http::fake();
        $hidden = Cafe::factory()->inactive()->create();
        $deleted = Cafe::factory()->create();
        $deleted->delete();

        foreach ([$hidden->id, $deleted->id, 999999] as $id) {
            $this->getJson("/api/v1/cafes/{$id}/route?lat=".self::LAT.'&lng='.self::LNG)
                ->assertNotFound()
                ->assertJsonPath('code', 'NOT_FOUND');
        }

        Http::assertNothingSent();
    }

    public function test_the_start_point_and_mode_are_validated(): void
    {
        $this->signIn();
        $cafe = $this->near();

        $this->getJson("/api/v1/cafes/{$cafe->id}/route")
            ->assertStatus(422)
            ->assertJsonValidationErrors(['lat', 'lng']);

        $this->getJson($this->url($cafe, '&mode=flying'))
            ->assertStatus(422)
            ->assertJsonValidationErrors('mode');
    }

    public function test_a_point_without_a_nearby_road_gives_a_clear_error(): void
    {
        $this->signIn();
        Http::fake([
            'api.heigit.org/*' => Http::response(
                ['error' => ['code' => 2010, 'message' => 'Could not find routable point']],
                404,
            ),
        ]);

        $this->getJson($this->url($this->near()))
            ->assertStatus(422)
            ->assertJsonPath('code', 'ROUTE_NOT_FOUND');
    }

    public function test_a_trip_longer_than_the_provider_allows_gives_a_clear_error(): void
    {
        $this->signIn();
        Http::fake([
            'api.heigit.org/*' => Http::response(
                ['error' => ['code' => 2004, 'message' => 'Route distance exceeds limit']],
                400,
            ),
        ]);

        $this->getJson($this->url($this->near()))
            ->assertStatus(422)
            ->assertJsonPath('code', 'ROUTE_TOO_FAR');
    }

    public function test_provider_trouble_is_reported_as_unavailable_without_leaking_details(): void
    {
        $this->signIn();
        Http::fake(['api.heigit.org/*' => Http::response('boom', 500)]);

        $response = $this->getJson($this->url($this->near()))
            ->assertStatus(503)
            ->assertJsonPath('code', 'ROUTING_UNAVAILABLE');

        $this->assertStringNotContainsString('test-key', $response->getContent());
    }

    public function test_a_provider_that_cannot_be_reached_is_reported_as_unavailable(): void
    {
        $this->signIn();
        Http::fake(['*' => fn () => throw new ConnectionException('timed out')]);

        $this->getJson($this->url($this->near()))
            ->assertStatus(503)
            ->assertJsonPath('code', 'ROUTING_UNAVAILABLE');
    }

    public function test_without_a_configured_key_routing_is_unavailable(): void
    {
        $this->signIn();
        Http::fake();
        config(['routing.openrouteservice.key' => null]);

        $this->getJson($this->url($this->near()))
            ->assertStatus(503)
            ->assertJsonPath('code', 'ROUTING_UNAVAILABLE');

        Http::assertNothingSent();
    }

    public function test_a_missing_key_is_logged(): void
    {
        $this->signIn();
        Http::fake();
        Log::spy();
        config(['routing.openrouteservice.key' => null]);

        $this->getJson($this->url($this->near()))->assertStatus(503);

        Log::shouldHaveReceived('warning')
            ->withArgs(fn ($message) => str_contains($message, 'not configured'))
            ->once();
    }

    public function test_an_unreachable_provider_is_logged_with_the_reason(): void
    {
        $this->signIn();
        Log::spy();
        Http::fake(['*' => fn () => throw new ConnectionException('cURL error 60: SSL certificate problem')]);

        $this->getJson($this->url($this->near()))->assertStatus(503);

        Log::shouldHaveReceived('warning')
            ->withArgs(fn ($message, $context = []) => str_contains($message, 'could not be reached')
                && str_contains($context['error'] ?? '', 'cURL error 60'))
            ->once();
    }

    public function test_an_unexpected_answer_is_logged(): void
    {
        $this->signIn();
        Log::spy();
        Http::fake(['api.heigit.org/*' => Http::response(['features' => []])]);

        $this->getJson($this->url($this->near()))->assertStatus(503);

        Log::shouldHaveReceived('warning')
            ->withArgs(fn ($message) => str_contains($message, 'unexpected answer'))
            ->once();
    }

    public function test_the_request_accepts_the_geojson_answer_the_provider_sends(): void
    {
        $this->signIn();
        $this->fakeProvider();

        $this->getJson($this->url($this->near()))->assertOk();

        Http::assertSent(function (Request $request) {
            $accept = $request->header('Accept')[0] ?? '';

            return str_contains($accept, 'application/geo+json');
        });
    }

    public function test_the_provider_address_can_be_changed_in_the_settings(): void
    {
        $this->signIn();
        config(['routing.openrouteservice.base_url' => 'https://ors.example.test/api/']);
        Http::fake(['ors.example.test/*' => Http::response($this->providerRoute())]);

        $this->getJson($this->url($this->near()))->assertOk();

        Http::assertSent(fn (Request $request) => $request->url() === 'https://ors.example.test/api/v2/directions/foot-walking/geojson');
    }

    public function test_a_refusal_from_the_provider_is_logged_with_its_status_and_host(): void
    {
        $this->signIn();
        Log::spy();
        Http::fake(['api.heigit.org/*' => Http::response('gone', 410)]);

        $this->getJson($this->url($this->near()))
            ->assertStatus(503)
            ->assertJsonPath('code', 'ROUTING_UNAVAILABLE');

        Log::shouldHaveReceived('warning')
            ->withArgs(fn ($message, $context = []) => str_contains($message, 'request failed')
                && ($context['status'] ?? null) === 410
                && ($context['host'] ?? null) === 'api.heigit.org')
            ->once();
    }

    public function test_route_requests_are_rate_limited(): void
    {
        $this->signIn();
        $this->fakeProvider();
        $url = $this->url($this->near());

        for ($i = 0; $i < 20; $i++) {
            $this->getJson($url)->assertOk();
        }

        $this->getJson($url)
            ->assertStatus(429)
            ->assertJsonPath('code', 'TOO_MANY_REQUESTS');
    }
}
