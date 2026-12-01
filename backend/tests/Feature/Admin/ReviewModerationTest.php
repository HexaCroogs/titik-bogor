<?php

namespace Tests\Feature\Admin;

use App\Filament\Resources\Reviews\Pages\ListReviews;
use App\Models\AdminLog;
use App\Models\Cafe;
use App\Models\Review;
use App\Models\User;
use App\Services\Admin\ReviewAdmin;
use Filament\Actions\Testing\TestAction;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class ReviewModerationTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    private Cafe $cafe;

    private Review $five;

    private Review $three;

    protected function setUp(): void
    {
        parent::setUp();

        Filament::setCurrentPanel(Filament::getPanel('admin'));

        $this->admin = User::factory()->admin()->create(['username' => 'boss']);
        $this->actingAs($this->admin);

        $this->cafe = Cafe::factory()->create(['rating_avg' => 4, 'rating_count' => 2]);
        $this->five = Review::factory()->create(['cafe_id' => $this->cafe->id, 'rating' => 5, 'comment' => 'Mantap']);
        $this->three = Review::factory()->create(['cafe_id' => $this->cafe->id, 'rating' => 3, 'comment' => 'Biasa saja']);
        // Creating the cafe above was logged too (an admin is signed in). Start each test clean.
        AdminLog::query()->delete();
    }

    private function rating(): array
    {
        $cafe = $this->cafe->fresh();

        return [(float) $cafe->rating_avg, $cafe->rating_count];
    }

    public function test_hiding_a_review_takes_it_out_of_the_rating_and_the_app(): void
    {
        app(ReviewAdmin::class)->hide($this->three);

        $this->assertTrue($this->three->fresh()->is_hidden);
        $this->assertEquals([5.0, 1], $this->rating());

        // The cafe page of the app no longer lists it.
        $this->actingAs(User::factory()->create())
            ->getJson("/api/v1/cafes/{$this->cafe->id}/reviews")
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $this->five->id);
    }

    public function test_showing_a_review_again_puts_it_back(): void
    {
        $admin = app(ReviewAdmin::class);

        $admin->hide($this->three);
        $admin->unhide($this->three);

        $this->assertFalse($this->three->fresh()->is_hidden);
        $this->assertEquals([4.0, 2], $this->rating());
    }

    public function test_deleting_a_review_updates_the_rating_and_lets_the_author_write_again(): void
    {
        app(ReviewAdmin::class)->delete($this->five);

        $this->assertSoftDeleted('reviews', ['id' => $this->five->id]);
        $this->assertEquals([3.0, 1], $this->rating());

        // Same rule as when users delete their own review: a new one fits the unique index.
        Review::factory()->create(['user_id' => $this->five->user_id, 'cafe_id' => $this->cafe->id, 'rating' => 4]);
        $this->assertSame(2, Review::where('cafe_id', $this->cafe->id)->count());
    }

    public function test_moderation_is_logged(): void
    {
        $admin = app(ReviewAdmin::class);

        $admin->hide($this->three);
        $admin->unhide($this->three);
        $admin->delete($this->three);

        $this->assertSame(
            ['review.deleted', 'review.hidden', 'review.unhidden'],
            AdminLog::query()->orderBy('action')->pluck('action')->all(),
        );

        $log = AdminLog::where('action', 'review.hidden')->firstOrFail();
        $this->assertSame('review', $log->subject_type);
        $this->assertSame($this->three->id, $log->subject_id);
        $this->assertSame($this->three->user->username.' on '.$this->cafe->name, $log->subject_label);
        $this->assertSame('Biasa saja', $log->getAttribute('changes')['comment']);
    }

    public function test_repeating_an_action_changes_and_logs_nothing(): void
    {
        $admin = app(ReviewAdmin::class);

        $admin->unhide($this->three);      // not hidden
        $admin->delete($this->three);
        $admin->delete($this->three);      // already deleted
        $admin->hide($this->three);        // deleted reviews cannot be hidden

        $this->assertSame(1, AdminLog::count());
        $this->assertFalse($this->three->fresh()->is_hidden);
    }

    public function test_the_list_shows_reviews_and_the_filters_work(): void
    {
        app(ReviewAdmin::class)->hide($this->three);

        $this->get('/admin/reviews')->assertOk();

        Livewire::test(ListReviews::class)
            ->assertCanSeeTableRecords([$this->five, $this->three])
            ->filterTable('is_hidden', true)
            ->assertCanSeeTableRecords([$this->three])
            ->assertCanNotSeeTableRecords([$this->five]);
    }

    public function test_deleted_reviews_only_show_with_the_deleted_filter(): void
    {
        app(ReviewAdmin::class)->delete($this->three);

        Livewire::test(ListReviews::class)
            ->assertCanSeeTableRecords([$this->five])
            ->assertCanNotSeeTableRecords([$this->three])
            ->filterTable('trashed', true)
            ->assertCanSeeTableRecords([$this->three]);
    }

    public function test_the_table_actions_hide_show_and_delete(): void
    {
        Livewire::test(ListReviews::class)
            ->callAction(TestAction::make('hide')->table($this->three));

        $this->assertTrue($this->three->fresh()->is_hidden);

        Livewire::test(ListReviews::class)
            ->callAction(TestAction::make('unhide')->table($this->three));

        $this->assertFalse($this->three->fresh()->is_hidden);

        Livewire::test(ListReviews::class)
            ->callAction(TestAction::make('remove')->table($this->three));

        $this->assertSoftDeleted('reviews', ['id' => $this->three->id]);
        $this->assertEquals([5.0, 1], $this->rating());
    }

    public function test_several_reviews_can_be_hidden_at_once(): void
    {
        Livewire::test(ListReviews::class)
            ->selectTableRecords([$this->five->id, $this->three->id])
            ->callAction(TestAction::make('hideSelected')->table()->bulk());

        $this->assertSame(2, Review::where('is_hidden', true)->count());
        $this->assertEquals([0.0, 0], $this->rating());
    }

    public function test_players_cannot_open_the_reviews_page(): void
    {
        $this->actingAs(User::factory()->create());

        $this->get('/admin/reviews')->assertForbidden();
    }
}
