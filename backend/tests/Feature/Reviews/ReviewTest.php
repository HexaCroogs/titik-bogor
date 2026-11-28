<?php

namespace Tests\Feature\Reviews;

use App\Models\Cafe;
use App\Models\CheckIn;
use App\Models\Review;
use App\Models\User;
use App\Services\Badges\BadgeService;
use Database\Seeders\BadgeSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Tests\TestCase;

class ReviewTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private Cafe $cafe;

    protected function setUp(): void
    {
        parent::setUp();

        config(['gamification.leaderboard.cache_seconds' => 0]);

        $this->user = User::factory()->create();
        $this->cafe = Cafe::factory()->create();
        $this->actAs($this->user);
    }

    /** Sends the next requests as this user. */
    private function actAs(User $user): void
    {
        $this->app['auth']->forgetGuards();
        $this->withToken($user->createToken('test')->plainTextToken);
    }

    /**
     * A check-in at 12:00 in Jakarta, which is 05:00 UTC (times are stored in UTC). It is
     * never a "night" check-in, so the Kopi Malam badge cannot join in, whatever time of
     * day the tests run.
     */
    private function checkInAt(User $user, ?Cafe $cafe = null): void
    {
        CheckIn::factory()->create([
            'user_id' => $user->id,
            'cafe_id' => ($cafe ?? $this->cafe)->id,
            'checked_in_at' => Carbon::parse('2026-11-10 05:00:00', 'UTC'),
            'check_in_date' => '2026-11-10',
        ]);
    }

    private function reviewsUrl(?Cafe $cafe = null): string
    {
        return '/api/v1/cafes/'.($cafe ?? $this->cafe)->id.'/reviews';
    }

    /** Checks in and writes a review as the current user, and returns the new review's id. */
    private function writeReview(int $rating = 5, ?string $comment = null): int
    {
        $this->checkInAt($this->user);

        return $this->postJson($this->reviewsUrl(), ['rating' => $rating, 'comment' => $comment])
            ->assertCreated()
            ->json('data.id');
    }

    public function test_guests_cannot_use_reviews(): void
    {
        $this->app['auth']->forgetGuards();

        $this->withHeaders(['Authorization' => ''])
            ->getJson($this->reviewsUrl())
            ->assertUnauthorized();

        $this->postJson($this->reviewsUrl(), ['rating' => 5])->assertUnauthorized();
    }

    public function test_you_must_check_in_before_you_can_review(): void
    {
        $this->postJson($this->reviewsUrl(), ['rating' => 5])
            ->assertForbidden()
            ->assertJsonPath('code', 'REVIEW_REQUIRES_CHECK_IN');

        $this->assertSame(0, Review::count());
    }

    public function test_someone_elses_check_in_does_not_let_me_review(): void
    {
        $this->checkInAt(User::factory()->create());

        $this->postJson($this->reviewsUrl(), ['rating' => 5])
            ->assertForbidden()
            ->assertJsonPath('code', 'REVIEW_REQUIRES_CHECK_IN');
    }

    public function test_a_review_is_saved_and_the_cafe_rating_is_updated(): void
    {
        $this->checkInAt($this->user);

        // JSON has no decimal point for whole numbers, so an average of 4.0 arrives as 4.
        $this->postJson($this->reviewsUrl(), ['rating' => 4, 'comment' => 'Nyaman untuk kerja'])
            ->assertCreated()
            ->assertJsonPath('data.cafe_id', $this->cafe->id)
            ->assertJsonPath('data.rating', 4)
            ->assertJsonPath('data.comment', 'Nyaman untuk kerja')
            ->assertJsonPath('data.user.username', $this->user->username)
            ->assertJsonPath('data.is_mine', true)
            ->assertJsonPath('data.cafe.id', $this->cafe->id)
            ->assertJsonPath('data.cafe.rating_avg', 4)
            ->assertJsonPath('data.cafe.rating_count', 1)
            ->assertJsonPath('data.new_badges', [])
            ->assertJsonMissingPath('data.user.email');

        $this->cafe->refresh();
        $this->assertSame(4.0, $this->cafe->rating_avg);
        $this->assertSame(1, $this->cafe->rating_count);
    }

    public function test_the_text_is_optional(): void
    {
        $this->checkInAt($this->user);

        $this->postJson($this->reviewsUrl(), ['rating' => 5])
            ->assertCreated()
            ->assertJsonPath('data.comment', null);
    }

    public function test_a_text_of_only_spaces_is_stored_as_no_text(): void
    {
        $this->checkInAt($this->user);

        $this->postJson($this->reviewsUrl(), ['rating' => 5, 'comment' => '   '])
            ->assertCreated()
            ->assertJsonPath('data.comment', null);
    }

    public function test_a_text_can_have_500_characters_but_not_more(): void
    {
        $this->checkInAt($this->user);

        $this->postJson($this->reviewsUrl(), ['rating' => 5, 'comment' => str_repeat('a', 501)])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('comment');

        $this->postJson($this->reviewsUrl(), ['rating' => 5, 'comment' => str_repeat('a', 500)])
            ->assertCreated();
    }

    public function test_the_rating_must_be_a_whole_number_from_1_to_5(): void
    {
        $this->checkInAt($this->user);

        foreach ([0, 6, -1, 4.5, 'abc', null] as $rating) {
            $this->postJson($this->reviewsUrl(), ['rating' => $rating])
                ->assertUnprocessable()
                ->assertJsonValidationErrors('rating');
        }

        $this->postJson($this->reviewsUrl(), [])->assertJsonValidationErrors('rating');

        $this->assertSame(0, Review::count());
    }

    public function test_you_cannot_review_the_same_place_twice(): void
    {
        $first = $this->writeReview(5);

        $this->postJson($this->reviewsUrl(), ['rating' => 1])
            ->assertConflict()
            ->assertJsonPath('code', 'REVIEW_ALREADY_EXISTS')
            ->assertJsonPath('details.review_id', $first);

        $this->assertSame(1, Review::count());
        $this->assertSame(5, Review::firstOrFail()->rating);
    }

    public function test_unknown_and_switched_off_cafes_answer_404(): void
    {
        $this->postJson('/api/v1/cafes/999999/reviews', ['rating' => 5])->assertNotFound();
        $this->getJson('/api/v1/cafes/999999/reviews')->assertNotFound();

        $inactive = Cafe::factory()->inactive()->create();
        $this->checkInAt($this->user, $inactive);

        $this->postJson($this->reviewsUrl($inactive), ['rating' => 5])->assertNotFound();
        $this->getJson($this->reviewsUrl($inactive))->assertNotFound();
    }

    public function test_the_cafe_rating_is_the_average_of_the_visible_reviews(): void
    {
        $this->writeReview(5);

        $other = User::factory()->create();
        $this->checkInAt($other);
        $this->actAs($other);

        $this->postJson($this->reviewsUrl(), ['rating' => 4])
            ->assertCreated()
            ->assertJsonPath('data.cafe.rating_avg', 4.5)
            ->assertJsonPath('data.cafe.rating_count', 2);

        $this->cafe->refresh();
        $this->assertSame(4.5, $this->cafe->rating_avg);
        $this->assertSame(2, $this->cafe->rating_count);
    }

    public function test_hidden_reviews_do_not_count_towards_the_rating(): void
    {
        Review::factory()->hidden()->create(['cafe_id' => $this->cafe->id, 'rating' => 1]);
        $this->checkInAt($this->user);

        $this->postJson($this->reviewsUrl(), ['rating' => 5])
            ->assertCreated()
            ->assertJsonPath('data.cafe.rating_avg', 5)
            ->assertJsonPath('data.cafe.rating_count', 1);
    }

    public function test_a_review_can_be_edited(): void
    {
        $id = $this->writeReview(5, 'Mantap');

        $this->putJson("/api/v1/reviews/{$id}", ['rating' => 2, 'comment' => 'Berubah pikiran'])
            ->assertOk()
            ->assertJsonPath('data.id', $id)
            ->assertJsonPath('data.rating', 2)
            ->assertJsonPath('data.comment', 'Berubah pikiran')
            ->assertJsonPath('data.cafe.rating_avg', 2)
            ->assertJsonPath('data.cafe.rating_count', 1)
            ->assertJsonPath('data.new_badges', []);

        $this->assertSame(1, Review::count());
        $this->assertSame('Berubah pikiran', Review::findOrFail($id)->comment);
        $this->assertSame(2.0, $this->cafe->refresh()->rating_avg);
    }

    public function test_editing_without_a_text_removes_the_text(): void
    {
        $id = $this->writeReview(5, 'Mantap');

        $this->putJson("/api/v1/reviews/{$id}", ['rating' => 3])
            ->assertOk()
            ->assertJsonPath('data.comment', null);

        $this->assertNull(Review::findOrFail($id)->comment);
    }

    public function test_an_edit_is_checked_like_a_new_review(): void
    {
        $id = $this->writeReview(5);

        $this->putJson("/api/v1/reviews/{$id}", ['rating' => 9])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('rating');

        $this->assertSame(5, Review::findOrFail($id)->rating);
    }

    public function test_only_the_author_can_edit_a_review(): void
    {
        $id = $this->writeReview(5);

        $this->actAs(User::factory()->create());

        $this->putJson("/api/v1/reviews/{$id}", ['rating' => 1])
            ->assertForbidden()
            ->assertJsonPath('code', 'FORBIDDEN');

        $this->assertSame(5, Review::findOrFail($id)->rating);
    }

    public function test_editing_an_unknown_review_answers_404(): void
    {
        $this->putJson('/api/v1/reviews/999999', ['rating' => 3])->assertNotFound();
    }

    public function test_deleting_a_review_updates_the_rating_and_lets_the_author_write_a_new_one(): void
    {
        $id = $this->writeReview(5);

        $this->deleteJson("/api/v1/reviews/{$id}")->assertNoContent();

        $this->assertSoftDeleted('reviews', ['id' => $id]);
        $this->cafe->refresh();
        $this->assertSame(0.0, $this->cafe->rating_avg);
        $this->assertSame(0, $this->cafe->rating_count);

        $this->postJson($this->reviewsUrl(), ['rating' => 3])
            ->assertCreated()
            ->assertJsonPath('data.cafe.rating_avg', 3)
            ->assertJsonPath('data.cafe.rating_count', 1);
    }

    public function test_only_the_author_or_an_admin_can_delete_a_review(): void
    {
        $id = $this->writeReview(5);

        $this->actAs(User::factory()->create());
        $this->deleteJson("/api/v1/reviews/{$id}")
            ->assertForbidden()
            ->assertJsonPath('code', 'FORBIDDEN');
        $this->assertSame(1, Review::count());

        $this->actAs(User::factory()->admin()->create());
        $this->deleteJson("/api/v1/reviews/{$id}")->assertNoContent();

        $this->assertSame(0, Review::count());
        $this->assertSame(0, $this->cafe->refresh()->rating_count);
    }

    public function test_deleting_an_unknown_review_answers_404(): void
    {
        $this->deleteJson('/api/v1/reviews/999999')->assertNotFound();
    }

    public function test_the_list_shows_visible_reviews_newest_first(): void
    {
        $old = Review::factory()->create(['cafe_id' => $this->cafe->id, 'created_at' => now()->subDay()]);
        $new = Review::factory()->create(['cafe_id' => $this->cafe->id, 'created_at' => now()]);
        Review::factory()->hidden()->create(['cafe_id' => $this->cafe->id]);
        Review::factory()->create(['cafe_id' => $this->cafe->id])->delete();
        Review::factory()->create();

        $response = $this->getJson($this->reviewsUrl())
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('meta.total', 2)
            ->assertJsonPath('data.0.is_mine', false)
            ->assertJsonMissingPath('data.0.user.email');

        $this->assertSame([$new->id, $old->id], $response->json('data.*.id'));
        $this->assertNotNull($response->json('data.0.user.username'));
    }

    public function test_the_list_marks_my_own_review(): void
    {
        Review::factory()->create(['cafe_id' => $this->cafe->id, 'created_at' => now()->subDay()]);
        $this->writeReview(5);

        $response = $this->getJson($this->reviewsUrl())->assertOk();

        $this->assertSame([true, false], $response->json('data.*.is_mine'));
    }

    public function test_the_list_is_paginated(): void
    {
        Review::factory()->count(3)->create(['cafe_id' => $this->cafe->id]);

        $this->getJson($this->reviewsUrl().'?per_page=2')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('meta.last_page', 2)
            ->assertJsonPath('meta.total', 3);

        $this->getJson($this->reviewsUrl().'?per_page=500')
            ->assertUnprocessable()
            ->assertJsonValidationErrors('per_page');
    }

    public function test_the_cafe_detail_says_whether_i_can_review(): void
    {
        $url = '/api/v1/cafes/'.$this->cafe->id;

        $this->getJson($url)
            ->assertOk()
            ->assertJsonPath('data.review.can_review', false)
            ->assertJsonPath('data.review.my_review', null);

        $this->checkInAt($this->user);

        $this->getJson($url)
            ->assertJsonPath('data.review.can_review', true)
            ->assertJsonPath('data.review.my_review', null);

        $id = $this->postJson($this->reviewsUrl(), ['rating' => 4, 'comment' => 'Oke'])->json('data.id');

        $this->getJson($url)
            ->assertJsonPath('data.review.can_review', true)
            ->assertJsonPath('data.review.my_review.id', $id)
            ->assertJsonPath('data.review.my_review.rating', 4)
            ->assertJsonPath('data.review.my_review.is_mine', true)
            ->assertJsonPath('data.rating_avg', 4)
            ->assertJsonPath('data.rating_count', 1);
    }

    public function test_the_cafe_detail_never_shows_someone_elses_review_as_mine(): void
    {
        Review::factory()->create(['cafe_id' => $this->cafe->id]);

        $this->getJson('/api/v1/cafes/'.$this->cafe->id)
            ->assertOk()
            ->assertJsonPath('data.review.my_review', null);
    }

    public function test_the_rating_filter_and_sort_use_the_real_reviews(): void
    {
        $unrated = Cafe::factory()->create();
        $this->writeReview(5);

        $this->getJson('/api/v1/cafes?min_rating=4')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $this->cafe->id);

        $ids = $this->getJson('/api/v1/cafes?sort=rating')->json('data.*.id');

        $this->assertSame([$this->cafe->id, $unrated->id], $ids);
    }

    public function test_the_third_review_unlocks_pengulas(): void
    {
        $this->seed(BadgeSeeder::class);

        foreach ([1, 2, 3] as $number) {
            $cafe = Cafe::factory()->create();
            $this->checkInAt($this->user, $cafe);

            $response = $this->postJson($this->reviewsUrl($cafe), ['rating' => 5])->assertCreated();

            $this->assertSame($number === 3 ? ['reviewer'] : [], $response->json('data.new_badges.*.code'));
        }
    }

    public function test_hidden_and_deleted_reviews_do_not_count_towards_pengulas(): void
    {
        $this->seed(BadgeSeeder::class);

        Review::factory()->count(2)->create(['user_id' => $this->user->id]);
        Review::factory()->hidden()->create(['user_id' => $this->user->id]);
        Review::factory()->create(['user_id' => $this->user->id])->delete();

        $badges = app(BadgeService::class);

        $this->assertNotContains('reviewer', $badges->evaluate($this->user)->pluck('code')->all());

        Review::query()->where('is_hidden', true)->update(['is_hidden' => false]);

        $this->assertContains('reviewer', $badges->evaluate($this->user)->pluck('code')->all());
    }

    public function test_deleting_an_account_deletes_its_reviews_and_fixes_the_cafe_rating(): void
    {
        $this->writeReview(5);

        $other = User::factory()->create();
        $this->checkInAt($other);
        $this->actAs($other);
        $this->postJson($this->reviewsUrl(), ['rating' => 3])->assertCreated();

        $this->actAs($this->user);
        $this->deleteJson('/api/v1/me', ['password' => 'password'])->assertNoContent();

        $this->assertSame(1, Review::withTrashed()->count());
        $this->cafe->refresh();
        $this->assertSame(3.0, $this->cafe->rating_avg);
        $this->assertSame(1, $this->cafe->rating_count);
    }

    public function test_writing_reviews_is_rate_limited(): void
    {
        $id = $this->writeReview(5);

        // The review itself was the first of ten writes this minute.
        foreach (range(1, 9) as $i) {
            $this->putJson("/api/v1/reviews/{$id}", ['rating' => 4])->assertOk();
        }

        $this->putJson("/api/v1/reviews/{$id}", ['rating' => 3])
            ->assertStatus(429)
            ->assertJsonPath('code', 'TOO_MANY_REQUESTS');
    }
}
