<?php

namespace Database\Seeders;

use App\Models\Category;
use Illuminate\Database\Seeder;

class CategorySeeder extends Seeder
{
    /**
     * The four categories from the design. Safe to run repeatedly.
     */
    public function run(): void
    {
        $categories = [
            ['name' => 'Kafe', 'slug' => 'kafe', 'sort_order' => 1],
            ['name' => 'Warkop', 'slug' => 'warkop', 'sort_order' => 2],
            ['name' => 'Warmindo', 'slug' => 'warmindo', 'sort_order' => 3],
            ['name' => 'Lainnya', 'slug' => 'lainnya', 'sort_order' => 4],
        ];

        foreach ($categories as $category) {
            Category::updateOrCreate(['slug' => $category['slug']], $category);
        }
    }
}
