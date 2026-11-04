<?php

namespace Tests\Feature\Cafes;

use App\Models\Cafe;
use Illuminate\Database\QueryException;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class CafeSchemaTest extends TestCase
{
    use RefreshDatabase;

    private function point(int $cafeId): object
    {
        return DB::selectOne(
            'select ST_Y(location::geometry) as lat, ST_X(location::geometry) as lng from cafes where id = ?',
            [$cafeId],
        );
    }

    public function test_the_location_is_generated_from_latitude_and_longitude(): void
    {
        $cafe = Cafe::factory()->at(-6.5950, 106.7942)->create();

        $point = $this->point($cafe->id);

        $this->assertEqualsWithDelta(-6.5950, (float) $point->lat, 0.000001);
        $this->assertEqualsWithDelta(106.7942, (float) $point->lng, 0.000001);
    }

    public function test_the_location_follows_when_the_coordinates_change(): void
    {
        $cafe = Cafe::factory()->at(-6.5950, 106.7942)->create();

        $cafe->update(['latitude' => -6.6000, 'longitude' => 106.8000]);

        $point = $this->point($cafe->id);
        $this->assertEqualsWithDelta(-6.6000, (float) $point->lat, 0.000001);
        $this->assertEqualsWithDelta(106.8000, (float) $point->lng, 0.000001);
    }

    public function test_a_radius_query_finds_only_nearby_cafes(): void
    {
        // The same check the check-in feature will make: within 100 m of the user.
        $near = Cafe::factory()->at(-6.5953, 106.7948)->create(); // about 75 m away
        Cafe::factory()->at(-6.6200, 106.8200)->create(); // several km away

        $ids = DB::table('cafes')
            ->whereRaw('ST_DWithin(location, ST_SetSRID(ST_MakePoint(106.7942, -6.5950), 4326)::geography, 100)')
            ->pluck('id')
            ->all();

        $this->assertEquals([$near->id], $ids);
    }

    public function test_the_database_rejects_an_impossible_latitude(): void
    {
        $this->expectException(QueryException::class);

        Cafe::factory()->at(91, 106.8)->create();
    }

    public function test_an_import_source_can_only_be_used_once(): void
    {
        $first = Cafe::factory()->create();
        $first->forceFill(['source_type' => 'node', 'source_id' => 123])->save();

        $second = Cafe::factory()->create();

        $this->expectException(UniqueConstraintViolationException::class);

        $second->forceFill(['source_type' => 'node', 'source_id' => 123])->save();
    }

    public function test_cafes_without_a_source_and_same_id_with_another_type_are_allowed(): void
    {
        Cafe::factory()->count(2)->create();

        $node = Cafe::factory()->create();
        $node->forceFill(['source_type' => 'node', 'source_id' => 5])->save();

        $way = Cafe::factory()->create();
        $way->forceFill(['source_type' => 'way', 'source_id' => 5])->save();

        $this->assertSame(4, Cafe::count());
    }

    public function test_cafes_are_soft_deleted(): void
    {
        $cafe = Cafe::factory()->create();

        $cafe->delete();

        $this->assertSame(0, Cafe::count());
        $this->assertSame(1, Cafe::withTrashed()->count());
        $this->assertTrue(Cafe::withTrashed()->find($cafe->id)->trashed());
    }

    public function test_new_cafes_start_with_safe_defaults_and_hide_the_raw_location(): void
    {
        $cafe = Cafe::factory()->create()->refresh();

        $this->assertSame(0.0, $cafe->rating_avg);
        $this->assertSame(0, $cafe->rating_count);
        $this->assertTrue($cafe->is_active);
        $this->assertArrayNotHasKey('location', $cafe->toArray());
    }

    public function test_a_category_with_cafes_cannot_be_deleted(): void
    {
        $cafe = Cafe::factory()->create();

        $this->expectException(QueryException::class);

        $cafe->category->delete();
    }

    public function test_the_active_scope_skips_inactive_cafes(): void
    {
        Cafe::factory()->create();
        Cafe::factory()->inactive()->create();

        $this->assertSame(1, Cafe::active()->count());
    }
}
