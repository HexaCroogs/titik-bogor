<?php

namespace Tests\Feature\Cafes;

use App\Models\Cafe;
use App\Models\Category;
use App\Models\User;
use Database\Seeders\CategorySeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class CafeApiTest extends TestCase
{
    use RefreshDatabase;

    // A user standing in Bogor, and three cafes at growing distances:
    // Near (about 75 m), Mid (about 850 m) and Far (about 4 km).
    private const LAT = -6.5950;

    private const LNG = 106.7942;

    private function signIn(): void
    {
        $this->withToken(User::factory()->create()->createToken('test')->plainTextToken);
    }

    /**
     * @return array{near: Cafe, mid: Cafe, far: Cafe}
     */
    private function threeCafes(): array
    {
        return [
            'near' => Cafe::factory()->at(-6.5953, 106.7948)->create(['name' => 'Near']),
            'mid' => Cafe::factory()->at(-6.6000, 106.8000)->create(['name' => 'Mid']),
            'far' => Cafe::factory()->at(-6.6200, 106.8200)->create(['name' => 'Far']),
        ];
    }

    public function test_guests_cannot_browse_cafes(): void
    {
        $this->getJson('/api/v1/cafes')
            ->assertUnauthorized()
            ->assertJsonPath('code', 'UNAUTHENTICATED');
    }

    public function test_disabled_users_cannot_browse_cafes(): void
    {
        $token = User::factory()->create(['is_active' => false])->createToken('test')->plainTextToken;

        $this->withToken($token)->getJson('/api/v1/cafes')
            ->assertForbidden()
            ->assertJsonPath('code', 'ACCOUNT_DISABLED');
    }

    public function test_the_list_shows_only_active_cafes_with_their_category(): void
    {
        $this->signIn();
        $category = Category::factory()->create(['name' => 'Kafe', 'slug' => 'kafe']);
        Cafe::factory()->create(['name' => 'Kopi Satu', 'category_id' => $category->id]);
        Cafe::factory()->inactive()->create();
        Cafe::factory()->create()->delete();

        $this->getJson('/api/v1/cafes')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Kopi Satu')
            ->assertJsonPath('data.0.category.slug', 'kafe')
            ->assertJsonMissingPath('data.0.distance_m')
            ->assertJsonPath('meta.total', 1);
    }

    public function test_the_list_is_paginated(): void
    {
        $this->signIn();
        Cafe::factory()->count(5)->create();

        $this->getJson('/api/v1/cafes?per_page=2')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('meta.last_page', 3);

        $this->getJson('/api/v1/cafes?per_page=500')
            ->assertStatus(422)
            ->assertJsonValidationErrors('per_page');
    }

    public function test_search_matches_names_and_addresses_and_escapes_wildcards(): void
    {
        $this->signIn();
        Cafe::factory()->create(['name' => 'Kopi Tepi Kali', 'address' => 'Jalan Pajajaran']);
        Cafe::factory()->create(['name' => 'Warung Biasa', 'address' => 'Jalan Suryakencana']);

        $this->getJson('/api/v1/cafes?q=TEPI')->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Kopi Tepi Kali');

        $this->getJson('/api/v1/cafes?q=suryakencana')->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Warung Biasa');

        // A literal percent sign matches nothing; it is not a wildcard.
        $this->getJson('/api/v1/cafes?q=%25')->assertOk()->assertJsonCount(0, 'data');
    }

    public function test_the_list_can_be_filtered_by_category_and_rating(): void
    {
        $this->signIn();
        $kafe = Category::factory()->create(['name' => 'Kafe', 'slug' => 'kafe']);
        $warkop = Category::factory()->create(['name' => 'Warkop', 'slug' => 'warkop']);

        $good = Cafe::factory()->create(['name' => 'Good Kafe', 'category_id' => $kafe->id]);
        $good->forceFill(['rating_avg' => 4.5, 'rating_count' => 10])->save();
        Cafe::factory()->create(['name' => 'Plain Kafe', 'category_id' => $kafe->id]);
        Cafe::factory()->create(['name' => 'Some Warkop', 'category_id' => $warkop->id]);

        $this->getJson("/api/v1/cafes?category_id={$warkop->id}")
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Some Warkop');

        $this->getJson('/api/v1/cafes?min_rating=4')
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Good Kafe');
    }

    public function test_the_list_is_sorted_by_distance_when_a_location_is_given(): void
    {
        $this->signIn();
        $this->threeCafes();

        $response = $this->getJson('/api/v1/cafes?lat='.self::LAT.'&lng='.self::LNG)->assertOk();

        $this->assertSame(['Near', 'Mid', 'Far'], $response->json('data.*.name'));
        $this->assertIsInt($response->json('data.0.distance_m'));
        $this->assertLessThan(150, $response->json('data.0.distance_m'));
        $this->assertGreaterThan(500, $response->json('data.1.distance_m'));
    }

    public function test_the_list_can_be_limited_by_distance(): void
    {
        $this->signIn();
        $this->threeCafes();
        $point = 'lat='.self::LAT.'&lng='.self::LNG;

        $this->getJson("/api/v1/cafes?{$point}&max_distance_m=1000")
            ->assertJsonCount(2, 'data');

        $this->getJson("/api/v1/cafes?{$point}&max_distance_m=300")
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Near');
    }

    public function test_sorting_by_distance_needs_a_location(): void
    {
        $this->signIn();

        $this->getJson('/api/v1/cafes?sort=distance')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['lat', 'lng']);
    }

    public function test_nearby_returns_cafes_within_the_radius_nearest_first(): void
    {
        $this->signIn();
        $this->threeCafes();
        $point = 'lat='.self::LAT.'&lng='.self::LNG;

        $response = $this->getJson("/api/v1/cafes/nearby?{$point}&radius_m=1000")->assertOk();

        $this->assertSame(['Near', 'Mid'], $response->json('data.*.name'));
        $this->assertIsInt($response->json('data.0.distance_m'));

        // Without a radius the default of 3 km applies, which still excludes Far.
        $default = $this->getJson("/api/v1/cafes/nearby?{$point}")->assertOk();
        $this->assertSame(['Near', 'Mid'], $default->json('data.*.name'));
    }

    public function test_nearby_needs_coordinates_and_caps_the_radius(): void
    {
        $this->signIn();

        $this->getJson('/api/v1/cafes/nearby')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['lat', 'lng']);

        $this->getJson('/api/v1/cafes/nearby?lat='.self::LAT.'&lng='.self::LNG.'&radius_m=999999')
            ->assertStatus(422)
            ->assertJsonValidationErrors('radius_m');
    }

    public function test_nearby_respects_the_configured_limit(): void
    {
        $this->signIn();
        $this->threeCafes();
        config(['discovery.nearby.limit' => 2]);

        $this->getJson('/api/v1/cafes/nearby?lat='.self::LAT.'&lng='.self::LNG.'&radius_m=10000')
            ->assertJsonCount(2, 'data');
    }

    public function test_map_markers_are_lightweight(): void
    {
        $this->signIn();
        $this->threeCafes();
        Cafe::factory()->inactive()->create();

        $response = $this->getJson('/api/v1/cafes/map')->assertOk()->assertJsonCount(3, 'data');

        $this->assertEqualsCanonicalizing(
            ['id', 'name', 'latitude', 'longitude', 'category_id'],
            array_keys($response->json('data.0')),
        );
    }

    public function test_map_markers_can_be_limited_to_a_bounding_box(): void
    {
        $this->signIn();
        $this->threeCafes();

        // west, south, east, north: only Near falls inside.
        $this->getJson('/api/v1/cafes/map?bbox=106.790,-6.598,106.797,-6.592')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Near');
    }

    public function test_a_malformed_bounding_box_is_rejected(): void
    {
        $this->signIn();

        $this->getJson('/api/v1/cafes/map?bbox=1,2,3')
            ->assertStatus(422)
            ->assertJsonValidationErrors('bbox');

        // East is west of west.
        $this->getJson('/api/v1/cafes/map?bbox=106.80,-6.60,106.79,-6.59')
            ->assertStatus(422)
            ->assertJsonValidationErrors('bbox');
    }

    public function test_map_markers_can_be_searched_by_name(): void
    {
        $this->signIn();
        Cafe::factory()->create(['name' => 'Kopi Tepi Kali']);
        Cafe::factory()->create(['name' => 'Warung Biasa']);

        $this->getJson('/api/v1/cafes/map?q=tepi')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Kopi Tepi Kali');
    }

    public function test_map_markers_can_be_limited_by_distance(): void
    {
        $this->signIn();
        $this->threeCafes();

        $this->getJson('/api/v1/cafes/map?lat='.self::LAT.'&lng='.self::LNG.'&max_distance_m=1000')
            ->assertOk()
            ->assertJsonCount(2, 'data');
    }

    public function test_the_map_distance_filter_needs_a_location(): void
    {
        $this->signIn();

        $this->getJson('/api/v1/cafes/map?max_distance_m=1000')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['lat', 'lng']);
    }

    public function test_the_detail_shows_everything_about_a_cafe(): void
    {
        $this->signIn();
        $cafe = Cafe::factory()->create([
            'name' => 'Detail Cafe',
            'description' => 'A quiet place.',
            'phone' => '+6281234567890',
            'website' => 'https://example.com',
            'opening_hours' => 'Mo-Su 08:00-22:00',
        ]);

        $this->getJson("/api/v1/cafes/{$cafe->id}")
            ->assertOk()
            ->assertJsonPath('data.name', 'Detail Cafe')
            ->assertJsonPath('data.description', 'A quiet place.')
            ->assertJsonPath('data.phone', '+6281234567890')
            ->assertJsonPath('data.website', 'https://example.com')
            ->assertJsonPath('data.opening_hours', 'Mo-Su 08:00-22:00')
            ->assertJsonPath('data.category.id', $cafe->category_id)
            ->assertJsonMissingPath('data.distance_m');
    }

    public function test_the_detail_includes_the_distance_when_a_location_is_given(): void
    {
        $this->signIn();
        $cafe = Cafe::factory()->at(-6.5953, 106.7948)->create();

        $response = $this->getJson("/api/v1/cafes/{$cafe->id}?lat=".self::LAT.'&lng='.self::LNG)->assertOk();

        $this->assertIsInt($response->json('data.distance_m'));
        $this->assertLessThan(150, $response->json('data.distance_m'));
    }

    public function test_hidden_deleted_and_unknown_cafes_are_not_found(): void
    {
        $this->signIn();
        $hidden = Cafe::factory()->inactive()->create();
        $deleted = Cafe::factory()->create();
        $deleted->delete();

        foreach ([$hidden->id, $deleted->id, 999999, 'abc'] as $id) {
            $this->getJson("/api/v1/cafes/{$id}")
                ->assertNotFound()
                ->assertJsonPath('code', 'NOT_FOUND');
        }
    }

    public function test_categories_are_listed_in_order(): void
    {
        $this->seed(CategorySeeder::class);
        $this->signIn();

        $this->getJson('/api/v1/categories')
            ->assertOk()
            ->assertJsonCount(4, 'data')
            ->assertJsonPath('data.0.name', 'Kafe')
            ->assertJsonPath('data.3.slug', 'lainnya');
    }

    public function test_the_search_indexes_exist(): void
    {
        $indexes = DB::table('pg_indexes')->where('tablename', 'cafes')->pluck('indexname')->all();

        $this->assertContains('cafes_name_trgm', $indexes);
        $this->assertContains('cafes_address_trgm', $indexes);
        $this->assertContains('cafes_location_gist', $indexes);
    }
}
