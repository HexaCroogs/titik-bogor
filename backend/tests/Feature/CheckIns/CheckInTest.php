<?php

namespace Tests\Feature\CheckIns;

use App\Events\CheckInCompleted;
use App\Models\Cafe;
use App\Models\CheckIn;
use App\Models\PointTransaction;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Event;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class CheckInTest extends TestCase
{
    use RefreshDatabase;

    // The user stands here; "Near" is about 75 m away, "Far" about 4 km.
    private const LAT = -6.5950;

    private const LNG = 106.7942;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();

        // 10:00 in Jakarta, so every test starts at a known moment.
        Carbon::setTestNow(Carbon::parse('2026-11-10 03:00:00', 'UTC'));

        $this->user = User::factory()->create();
        $this->withToken($this->user->createToken('test')->plainTextToken);
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();

        parent::tearDown();
    }

    /**
     * @param  array<string, mixed>  $overrides
     * @return array<string, mixed>
     */
    private function payload(array $overrides = []): array
    {
        return array_merge([
            'lat' => self::LAT,
            'lng' => self::LNG,
            'accuracy' => 12,
            'captured_at' => now()->toIso8601String(),
        ], $overrides);
    }

    private function near(): Cafe
    {
        return Cafe::factory()->at(-6.5953, 106.7948)->create(['name' => 'Near']);
    }

    /**
     * @param  array<string, mixed>  $overrides
     */
    private function checkIn(Cafe $cafe, array $overrides = []): TestResponse
    {
        return $this->postJson("/api/v1/cafes/{$cafe->id}/check-ins", $this->payload($overrides));
    }

    public function test_guests_cannot_check_in(): void
    {
        $cafe = $this->near();
        $this->withHeaders(['Authorization' => '']);
        $this->app['auth']->forgetGuards();

        $this->postJson("/api/v1/cafes/{$cafe->id}/check-ins", $this->payload())
            ->assertUnauthorized()
            ->assertJsonPath('code', 'UNAUTHENTICATED');
    }

    public function test_a_check_in_inside_the_radius_awards_points(): void
    {
        Event::fake([CheckInCompleted::class]);
        $cafe = $this->near();

        $response = $this->checkIn($cafe)
            ->assertCreated()
            ->assertJsonPath('data.cafe.name', 'Near')
            ->assertJsonPath('data.points_awarded', 10)
            ->assertJsonPath('data.total_points', 10)
            ->assertJsonPath('data.check_in_date', '2026-11-10');

        $this->assertIsInt($response->json('data.distance_m'));
        $this->assertLessThan(100, $response->json('data.distance_m'));

        $this->assertDatabaseHas('check_ins', [
            'user_id' => $this->user->id,
            'cafe_id' => $cafe->id,
            'points_awarded' => 10,
            'check_in_date' => '2026-11-10',
            'is_mock_location' => false,
        ]);

        $checkIn = CheckIn::firstOrFail();
        $this->assertDatabaseHas('point_transactions', [
            'user_id' => $this->user->id,
            'points' => 10,
            'reason' => 'check_in',
            'reference_id' => $checkIn->id,
        ]);

        $this->user->refresh();
        $this->assertSame(10, $this->user->total_points);
        $this->assertSame(1, $this->user->total_checkins);
        $this->assertNotNull($this->user->points_reached_at);

        Event::assertDispatched(CheckInCompleted::class, 1);
    }

    public function test_the_submitted_position_is_kept_as_a_postgis_point(): void
    {
        $this->checkIn($this->near())->assertCreated();

        $point = DB::selectOne(
            'select ST_Y(user_location::geometry) as lat, ST_X(user_location::geometry) as lng from check_ins',
        );

        $this->assertEqualsWithDelta(self::LAT, (float) $point->lat, 0.000001);
        $this->assertEqualsWithDelta(self::LNG, (float) $point->lng, 0.000001);
    }

    public function test_a_check_in_outside_the_radius_is_refused_and_changes_nothing(): void
    {
        Event::fake([CheckInCompleted::class]);
        $far = Cafe::factory()->at(-6.6200, 106.8200)->create();

        $this->checkIn($far)
            ->assertStatus(422)
            ->assertJsonPath('code', 'CHECKIN_OUT_OF_RANGE')
            ->assertJsonPath('details.radius_m', 100);

        $this->assertSame(0, CheckIn::count());
        $this->assertSame(0, PointTransaction::count());
        $this->assertSame(0, $this->user->refresh()->total_points);
        Event::assertNotDispatched(CheckInCompleted::class);
    }

    public function test_the_radius_is_configurable(): void
    {
        $cafe = $this->near(); // about 75 m away

        config(['checkin.radius_m' => 50]);
        $this->checkIn($cafe)->assertStatus(422)->assertJsonPath('code', 'CHECKIN_OUT_OF_RANGE');

        config(['checkin.radius_m' => 200]);
        $this->checkIn($cafe)->assertCreated();
    }

    public function test_the_points_are_configurable(): void
    {
        config(['checkin.points' => 25]);

        $this->checkIn($this->near())
            ->assertCreated()
            ->assertJsonPath('data.points_awarded', 25);
    }

    public function test_only_one_check_in_per_cafe_per_day(): void
    {
        $cafe = $this->near();

        $this->checkIn($cafe)->assertCreated();

        $this->checkIn($cafe)
            ->assertStatus(409)
            ->assertJsonPath('code', 'ALREADY_CHECKED_IN');

        $this->assertSame(1, CheckIn::count());
        $this->assertSame(10, $this->user->refresh()->total_points);
    }

    public function test_the_next_day_the_same_cafe_counts_again(): void
    {
        $cafe = $this->near();
        $this->checkIn($cafe)->assertCreated();

        Carbon::setTestNow(Carbon::parse('2026-11-11 03:00:00', 'UTC'));

        $this->checkIn($cafe)->assertCreated();
        $this->assertSame(20, $this->user->refresh()->total_points);
    }

    public function test_the_day_changes_at_midnight_in_jakarta_not_in_utc(): void
    {
        $cafe = $this->near();

        // 23:30 in Jakarta on the 10th.
        Carbon::setTestNow(Carbon::parse('2026-11-10 16:30:00', 'UTC'));
        $this->checkIn($cafe)->assertCreated();

        // 00:30 in Jakarta on the 11th, still the 10th in UTC.
        Carbon::setTestNow(Carbon::parse('2026-11-10 17:30:00', 'UTC'));
        $this->checkIn($cafe)->assertCreated();

        $dates = CheckIn::orderBy('id')->get()->map(fn ($c) => $c->check_in_date->toDateString())->all();
        $this->assertSame(['2026-11-10', '2026-11-11'], $dates);
    }

    public function test_different_cafes_can_be_visited_on_the_same_day(): void
    {
        $this->checkIn($this->near())->assertCreated();
        $second = Cafe::factory()->at(-6.5951, 106.7943)->create();

        $this->checkIn($second)->assertCreated();

        $this->assertSame(20, $this->user->refresh()->total_points);
    }

    public function test_a_stale_or_future_reading_is_refused(): void
    {
        $cafe = $this->near();

        $this->checkIn($cafe, ['captured_at' => now()->subMinutes(5)->toIso8601String()])
            ->assertStatus(422)
            ->assertJsonPath('code', 'CHECKIN_STALE_LOCATION');

        $this->checkIn($cafe, ['captured_at' => now()->addMinutes(5)->toIso8601String()])
            ->assertStatus(422)
            ->assertJsonPath('code', 'CHECKIN_STALE_LOCATION');

        // A little clock drift is fine.
        $this->checkIn($cafe, ['captured_at' => now()->subSeconds(30)->toIso8601String()])
            ->assertCreated();
    }

    public function test_a_poor_gps_accuracy_is_refused(): void
    {
        $cafe = $this->near();

        $this->checkIn($cafe, ['accuracy' => 150])
            ->assertStatus(422)
            ->assertJsonPath('code', 'CHECKIN_ACCURACY_TOO_LOW')
            ->assertJsonPath('details.max_accuracy_m', 100);

        $this->assertSame(0, CheckIn::count());
    }

    public function test_the_accuracy_is_optional(): void
    {
        $this->checkIn($this->near(), ['accuracy' => null])->assertCreated();
    }

    public function test_the_mock_flag_is_recorded_but_not_enforced_by_default(): void
    {
        $this->checkIn($this->near(), ['is_mock' => true])->assertCreated();

        $this->assertTrue(CheckIn::firstOrFail()->is_mock_location);
    }

    public function test_mock_locations_can_be_refused_by_setting(): void
    {
        config(['checkin.reject_mock_locations' => true]);

        $this->checkIn($this->near(), ['is_mock' => true])
            ->assertStatus(422)
            ->assertJsonPath('code', 'CHECKIN_MOCK_LOCATION');

        $this->checkIn($this->near(), ['is_mock' => false])->assertCreated();
    }

    public function test_hidden_deleted_and_unknown_cafes_are_not_found(): void
    {
        $hidden = Cafe::factory()->at(-6.5953, 106.7948)->inactive()->create();
        $deleted = Cafe::factory()->at(-6.5953, 106.7948)->create();
        $deleted->delete();

        foreach ([$hidden->id, $deleted->id, 999999] as $id) {
            $this->postJson("/api/v1/cafes/{$id}/check-ins", $this->payload())
                ->assertNotFound()
                ->assertJsonPath('code', 'NOT_FOUND');
        }

        $this->assertSame(0, CheckIn::count());
    }

    public function test_the_payload_is_validated(): void
    {
        $cafe = $this->near();

        $this->postJson("/api/v1/cafes/{$cafe->id}/check-ins", [])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['lat', 'lng', 'captured_at']);

        $this->checkIn($cafe, ['lat' => 95])
            ->assertStatus(422)
            ->assertJsonValidationErrors('lat');
    }

    public function test_the_ledger_always_adds_up_to_the_users_total(): void
    {
        foreach ([[-6.5951, 106.7943], [-6.5952, 106.7944], [-6.5953, 106.7945]] as [$lat, $lng]) {
            $this->checkIn(Cafe::factory()->at($lat, $lng)->create())->assertCreated();
        }

        $this->user->refresh();
        $this->assertSame(30, $this->user->total_points);
        $this->assertSame(3, $this->user->total_checkins);
        $this->assertSame(30, (int) PointTransaction::where('user_id', $this->user->id)->sum('points'));
    }

    public function test_check_in_attempts_are_rate_limited(): void
    {
        $cafe = $this->near();

        for ($i = 0; $i < 10; $i++) {
            $this->checkIn($cafe); // the first succeeds, the rest are "already checked in"
        }

        $this->checkIn($cafe)
            ->assertStatus(429)
            ->assertJsonPath('code', 'TOO_MANY_REQUESTS');
    }

    public function test_deleting_the_account_deletes_its_check_ins_and_points(): void
    {
        $this->checkIn($this->near())->assertCreated();
        $this->assertSame(1, PointTransaction::count());

        $this->deleteJson('/api/v1/me', ['password' => 'password'])->assertNoContent();

        $this->assertSame(0, CheckIn::count());
        $this->assertSame(0, PointTransaction::count());
    }
}
