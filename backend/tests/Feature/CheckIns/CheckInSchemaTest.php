<?php

namespace Tests\Feature\CheckIns;

use App\Models\Cafe;
use App\Models\CheckIn;
use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CheckInSchemaTest extends TestCase
{
    use RefreshDatabase;

    public function test_the_database_itself_allows_one_check_in_per_user_cafe_and_day(): void
    {
        $user = User::factory()->create();
        $cafe = Cafe::factory()->create();

        CheckIn::factory()->create(['user_id' => $user->id, 'cafe_id' => $cafe->id, 'check_in_date' => '2026-11-10']);

        $this->expectException(UniqueConstraintViolationException::class);

        CheckIn::factory()->create(['user_id' => $user->id, 'cafe_id' => $cafe->id, 'check_in_date' => '2026-11-10']);
    }

    public function test_the_same_cafe_on_another_day_is_allowed(): void
    {
        $user = User::factory()->create();
        $cafe = Cafe::factory()->create();

        CheckIn::factory()->create(['user_id' => $user->id, 'cafe_id' => $cafe->id, 'check_in_date' => '2026-11-10']);
        CheckIn::factory()->create(['user_id' => $user->id, 'cafe_id' => $cafe->id, 'check_in_date' => '2026-11-11']);

        $this->assertSame(2, CheckIn::count());
    }

    public function test_awarded_points_can_never_be_negative(): void
    {
        $this->expectException(QueryException::class);

        CheckIn::factory()->create(['points_awarded' => -5]);
    }

    public function test_a_cafe_with_check_ins_cannot_be_hard_deleted(): void
    {
        $checkIn = CheckIn::factory()->create();

        $this->expectException(QueryException::class);

        $checkIn->cafe()->withTrashed()->first()->forceDelete();
    }
}
