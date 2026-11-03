<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class PostgisTest extends TestCase
{
    use RefreshDatabase;

    public function test_postgis_is_enabled_by_the_migrations(): void
    {
        $version = DB::selectOne('select postgis_version() as version')->version;

        $this->assertStringStartsWith('3.', $version);
    }

    public function test_geography_distance_check_works(): void
    {
        // Two points in Bogor roughly 75 m apart (longitude first, then latitude).
        $result = DB::selectOne(
            'select ST_DWithin(
                ST_SetSRID(ST_MakePoint(106.7942, -6.5950), 4326)::geography,
                ST_SetSRID(ST_MakePoint(106.7948, -6.5953), 4326)::geography,
                100
            ) as within'
        );

        $this->assertTrue($result->within);
    }
}
