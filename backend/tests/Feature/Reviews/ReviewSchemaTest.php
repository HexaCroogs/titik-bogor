<?php

namespace Tests\Feature\Reviews;

use App\Models\Cafe;
use App\Models\Review;
use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class ReviewSchemaTest extends TestCase
{
    use RefreshDatabase;

    /**
     * A row for the reviews table, written straight to the database
     * so the database's own rules are what gets tested.
     *
     * @param  array<string, mixed>  $overrides
     * @return array<string, mixed>
     */
    private function row(array $overrides = []): array
    {
        return [
            'user_id' => User::factory()->create()->id,
            'cafe_id' => Cafe::factory()->create()->id,
            'rating' => 5,
            'created_at' => now(),
            'updated_at' => now(),
            ...$overrides,
        ];
    }

    public function test_the_database_refuses_a_rating_above_5(): void
    {
        $this->expectException(QueryException::class);

        DB::table('reviews')->insert($this->row(['rating' => 6]));
    }

    public function test_the_database_refuses_a_rating_below_1(): void
    {
        $this->expectException(QueryException::class);

        DB::table('reviews')->insert($this->row(['rating' => 0]));
    }

    public function test_the_database_itself_allows_one_live_review_per_user_and_cafe(): void
    {
        $row = $this->row();

        DB::table('reviews')->insert($row);

        $this->expectException(UniqueConstraintViolationException::class);

        DB::table('reviews')->insert($row);
    }

    public function test_a_deleted_review_does_not_block_a_new_one(): void
    {
        $row = $this->row();

        DB::table('reviews')->insert([...$row, 'deleted_at' => now()]);
        DB::table('reviews')->insert($row);

        $this->assertSame(2, DB::table('reviews')->count());
    }

    public function test_the_same_user_can_review_different_cafes(): void
    {
        $user = User::factory()->create();

        Review::factory()->create(['user_id' => $user->id]);
        Review::factory()->create(['user_id' => $user->id]);

        $this->assertSame(2, Review::count());
    }

    public function test_deleting_a_user_removes_their_reviews(): void
    {
        $review = Review::factory()->create();

        $review->user->delete();

        $this->assertSame(0, Review::withTrashed()->count());
    }

    public function test_a_cafe_with_reviews_cannot_be_hard_deleted(): void
    {
        $review = Review::factory()->create();

        $this->expectException(QueryException::class);

        $review->cafe()->withTrashed()->first()->forceDelete();
    }
}
