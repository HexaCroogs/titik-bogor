<?php

namespace Tests\Feature\Cafes;

use App\Models\Cafe;
use App\Models\Category;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MapRatingFilterTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        $this->withToken(User::factory()->create()->createToken('test')->plainTextToken);
    }

    /** @return list<int> */
    private function pinIds(string $query = ''): array
    {
        return collect($this->getJson('/api/v1/cafes/map'.$query)->assertOk()->json('data'))
            ->pluck('id')
            ->sort()
            ->values()
            ->all();
    }

    private function rated(float $average, int $count = 3, ?Category $category = null): Cafe
    {
        return Cafe::factory()->create([
            'rating_avg' => $average,
            'rating_count' => $count,
            ...($category === null ? [] : ['category_id' => $category->id]),
        ]);
    }

    public function test_the_map_can_show_only_well_rated_places(): void
    {
        $great = $this->rated(4.8);
        $fine = $this->rated(4.0);
        $poor = $this->rated(2.5);
        $unrated = Cafe::factory()->create();

        $this->assertSame([$great->id, $fine->id], $this->pinIds('?min_rating=4'));
        $this->assertSame([$great->id], $this->pinIds('?min_rating=4.5'));

        $everyone = collect([$great, $fine, $poor, $unrated])->pluck('id')->sort()->values()->all();
        $this->assertSame($everyone, $this->pinIds());
    }

    public function test_places_nobody_has_reviewed_are_left_out_of_any_rating_filter(): void
    {
        $unrated = Cafe::factory()->create();

        $this->assertNotContains($unrated->id, $this->pinIds('?min_rating=1'));
    }

    public function test_a_minimum_of_zero_keeps_every_place(): void
    {
        $unrated = Cafe::factory()->create();
        $rated = $this->rated(3.0);

        $this->assertEqualsCanonicalizing([$unrated->id, $rated->id], $this->pinIds('?min_rating=0'));
    }

    public function test_the_rating_filter_works_together_with_the_other_filters(): void
    {
        $kafe = Category::factory()->create();
        $warkop = Category::factory()->create();

        $kafeGreat = $this->rated(4.9, category: $kafe);
        $this->rated(4.9, category: $warkop);
        $this->rated(2.0, category: $kafe);

        $this->assertSame(
            [$kafeGreat->id],
            $this->pinIds('?min_rating=4&category_id='.$kafe->id),
        );
    }

    public function test_the_map_and_the_list_agree_on_which_places_pass_the_filter(): void
    {
        $this->rated(4.8);
        $this->rated(4.2);
        $this->rated(1.5);
        Cafe::factory()->count(2)->create();

        $listed = collect($this->getJson('/api/v1/cafes?min_rating=4&per_page=50')->assertOk()->json('data'))
            ->pluck('id')
            ->sort()
            ->values()
            ->all();

        $this->assertSame($listed, $this->pinIds('?min_rating=4'));
        $this->assertCount(2, $listed);
    }

    public function test_the_minimum_must_be_a_number_from_0_to_5(): void
    {
        foreach (['6', '-1', 'abc'] as $value) {
            $this->getJson('/api/v1/cafes/map?min_rating='.$value)
                ->assertUnprocessable()
                ->assertJsonValidationErrors('min_rating');
        }
    }
}
