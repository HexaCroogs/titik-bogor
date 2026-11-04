<?php

namespace Tests\Feature\Cafes;

use App\Models\Category;
use Database\Seeders\CategorySeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CategorySeederTest extends TestCase
{
    use RefreshDatabase;

    public function test_it_creates_the_four_categories_in_order(): void
    {
        $this->seed(CategorySeeder::class);

        $this->assertSame(
            ['Kafe', 'Warkop', 'Warmindo', 'Lainnya'],
            Category::orderBy('sort_order')->pluck('name')->all(),
        );
    }

    public function test_seeding_twice_does_not_duplicate_anything(): void
    {
        $this->seed(CategorySeeder::class);
        $this->seed(CategorySeeder::class);

        $this->assertSame(4, Category::count());
    }
}
