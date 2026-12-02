<?php

namespace Tests\Feature\Routing;

use App\Models\Cafe;
use App\Models\User;
use App\Services\Routing\RouteQuota;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class RouteQuotaTest extends TestCase
{
    use RefreshDatabase;

    private const LAT = -6.5950;

    private const LNG = 106.7942;

    protected function setUp(): void
    {
        parent::setUp();

        config(['routing.openrouteservice.key' => 'test-key']);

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

    /** A different trip every time, so the cache never answers it. */
    private function trip(int $number): string
    {
        $cafe = Cafe::factory()->at(-6.5953 - $number * 0.001, 106.7948)->create();

        return "/api/v1/cafes/{$cafe->id}/route?lat=".self::LAT.'&lng='.self::LNG;
    }

    public function test_the_guard_stops_requests_over_the_minute_limit(): void
    {
        Http::fake(['api.heigit.org/*' => Http::response($this->providerRoute())]);
        config(['routing.limits.per_minute' => 2]);

        $this->getJson($this->trip(1))->assertOk();
        $this->getJson($this->trip(2))->assertOk();
        $this->getJson($this->trip(3))
            ->assertStatus(503)
            ->assertJsonPath('code', 'ROUTING_UNAVAILABLE');

        Http::assertSentCount(2);
    }

    public function test_the_guard_stops_requests_over_the_day_limit(): void
    {
        Http::fake(['api.heigit.org/*' => Http::response($this->providerRoute())]);
        config(['routing.limits.per_day' => 1]);

        $this->getJson($this->trip(1))->assertOk();
        $this->getJson($this->trip(2))->assertStatus(503)->assertJsonPath('code', 'ROUTING_UNAVAILABLE');

        Http::assertSentCount(1);
    }

    public function test_a_trip_answered_from_the_cache_does_not_use_quota(): void
    {
        Http::fake(['api.heigit.org/*' => Http::response($this->providerRoute())]);
        $url = $this->trip(1);

        $this->getJson($url)->assertOk();
        $this->getJson($url)->assertOk();

        $this->assertSame(1, app(RouteQuota::class)->usedToday());
    }

    public function test_refused_requests_are_not_counted(): void
    {
        Http::fake();
        config(['routing.limits.per_day' => 1]);
        $quota = app(RouteQuota::class);

        $this->assertTrue($quota->reserve());
        $this->assertFalse($quota->reserve());
        $this->assertFalse($quota->reserve());

        $this->assertSame(1, $quota->usedToday());
    }

    public function test_a_too_many_requests_answer_pauses_routing_for_a_while(): void
    {
        Http::fake(['api.heigit.org/*' => Http::response(['error' => 'Rate limit exceeded'], 429)]);

        $this->getJson($this->trip(1))->assertStatus(503);
        $this->assertTrue(app(RouteQuota::class)->isCoolingDown());

        // The next trip is refused without asking the provider again.
        $this->getJson($this->trip(2))->assertStatus(503)->assertJsonPath('code', 'ROUTING_UNAVAILABLE');

        Http::assertSentCount(1);
    }

    public function test_a_refused_quota_or_key_pauses_routing_too(): void
    {
        Http::fake(['api.heigit.org/*' => Http::response(['error' => 'Quota exceeded'], 403)]);

        $this->getJson($this->trip(1))->assertStatus(503);

        $this->assertTrue(app(RouteQuota::class)->isCoolingDown());
    }

    public function test_a_normal_routing_error_does_not_pause_routing(): void
    {
        Http::fake([
            'api.heigit.org/*' => Http::response(['error' => ['code' => 2010, 'message' => 'Could not find routable point']], 404),
        ]);

        $this->getJson($this->trip(1))->assertStatus(422)->assertJsonPath('code', 'ROUTE_NOT_FOUND');

        $this->assertFalse(app(RouteQuota::class)->isCoolingDown());
    }

    public function test_the_providers_own_allowance_is_remembered(): void
    {
        Http::fake([
            'api.heigit.org/*' => Http::response($this->providerRoute(), 200, [
                'x-ratelimit-limit' => '2000',
                'x-ratelimit-remaining' => '1500',
            ]),
        ]);

        $this->getJson($this->trip(1))->assertOk();

        $limits = app(RouteQuota::class)->providerLimits();

        $this->assertSame(2000, $limits['limit']);
        $this->assertSame(1500, $limits['remaining']);
    }

    public function test_the_check_command_reports_usage_and_succeeds_when_it_is_low(): void
    {
        config(['routing.limits.per_day' => 10]);

        $this->artisan('routing:check')
            ->expectsOutputToContain('0 of 10')
            ->assertSuccessful();
    }

    public function test_the_check_command_complains_when_most_of_the_day_is_used(): void
    {
        config(['routing.limits.per_day' => 10, 'routing.limits.warn_at' => 0.8]);
        $quota = app(RouteQuota::class);

        for ($i = 0; $i < 8; $i++) {
            $quota->reserve();
        }

        $this->artisan('routing:check')
            ->expectsOutputToContain('8 of 10')
            ->expectsOutputToContain('Usage is high')
            ->assertFailed();
    }

    public function test_the_check_command_complains_while_routing_is_paused(): void
    {
        app(RouteQuota::class)->coolDown(429);

        $this->artisan('routing:check')
            ->expectsOutputToContain('paused')
            ->assertFailed();
    }

    public function test_the_probe_succeeds_when_the_provider_answers(): void
    {
        Http::fake(['api.heigit.org/*' => Http::response($this->providerRoute())]);

        $this->artisan('routing:check --probe')
            ->expectsOutputToContain('answered a test route')
            ->assertSuccessful();

        Http::assertSentCount(1);
    }

    public function test_the_probe_fails_when_the_provider_does_not_answer(): void
    {
        Http::fake(['api.heigit.org/*' => Http::response('boom', 500)]);

        $this->artisan('routing:check --probe')
            ->expectsOutputToContain('did not answer')
            ->assertFailed();
    }

    public function test_the_probe_fails_without_a_key_and_asks_nothing(): void
    {
        Http::fake();
        config(['routing.openrouteservice.key' => null]);

        $this->artisan('routing:check --probe')->assertFailed();

        Http::assertNothingSent();
    }
}
