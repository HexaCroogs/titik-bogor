<?php

namespace Database\Seeders;

use App\Enums\BadgeCriteria;
use App\Models\Badge;
use App\Models\Category;
use Illuminate\Database\Seeder;

class BadgeSeeder extends Seeder
{
    /**
     * The badges from the design, one "master" per category, and the reviewer
     * badge. The warmindo and lainnya masters start switched off, because the
     * dataset has a single warmindo and "lainnya" is a catch-all. Safe to run
     * repeatedly: it updates the definitions but never switches an existing
     * badge on or off.
     */
    public function run(): void
    {
        $categories = Category::pluck('id', 'slug');

        $definitions = [
            ['code' => 'first_checkin', 'name' => 'Check-in Pertama', 'description' => '1 check-in', 'icon' => "\u{2615}", 'criteria_type' => BadgeCriteria::TotalCheckins, 'criteria_value' => 1],
            ['code' => 'coffee_lover', 'name' => 'Penikmat Kopi', 'description' => '5 check-in', 'icon' => "\u{1F525}", 'criteria_type' => BadgeCriteria::TotalCheckins, 'criteria_value' => 5],
            ['code' => 'loyal_regular', 'name' => 'Pelanggan Setia', 'description' => '10 check-in', 'icon' => "\u{2B50}", 'criteria_type' => BadgeCriteria::TotalCheckins, 'criteria_value' => 10],
            ['code' => 'explorer', 'name' => 'Penjelajah', 'description' => '5 tempat berbeda', 'icon' => "\u{1F9ED}", 'criteria_type' => BadgeCriteria::UniqueCafes, 'criteria_value' => 5],
            ['code' => 'night_owl', 'name' => 'Kopi Malam', 'description' => '3 check-in malam', 'icon' => "\u{1F319}", 'criteria_type' => BadgeCriteria::NightCheckins, 'criteria_value' => 3],
            ['code' => 'top_10', 'name' => 'Top 10', 'description' => 'Masuk 10 besar', 'icon' => "\u{1F451}", 'criteria_type' => BadgeCriteria::LeaderboardRank, 'criteria_value' => 10],

            ['code' => 'category_master_kafe', 'name' => 'Pecinta Kafe', 'description' => '5 check-in di kafe', 'icon' => "\u{1F370}", 'criteria_type' => BadgeCriteria::CategoryCheckins, 'criteria_value' => 5, 'category_id' => $categories['kafe'] ?? null],
            ['code' => 'category_master_warkop', 'name' => 'Jagoan Warkop', 'description' => '5 check-in di warkop', 'icon' => "\u{1F375}", 'criteria_type' => BadgeCriteria::CategoryCheckins, 'criteria_value' => 5, 'category_id' => $categories['warkop'] ?? null],

            // Switched off until there are enough places in these categories.
            ['code' => 'category_master_warmindo', 'name' => 'Raja Warmindo', 'description' => '5 check-in di warmindo', 'icon' => "\u{1F35C}", 'criteria_type' => BadgeCriteria::CategoryCheckins, 'criteria_value' => 5, 'category_id' => $categories['warmindo'] ?? null, 'starts_inactive' => true],
            ['code' => 'category_master_lainnya', 'name' => 'Pemburu Jajanan', 'description' => '5 check-in di tempat lainnya', 'icon' => "\u{1F9CB}", 'criteria_type' => BadgeCriteria::CategoryCheckins, 'criteria_value' => 5, 'category_id' => $categories['lainnya'] ?? null, 'starts_inactive' => true],

            ['code' => 'reviewer', 'name' => 'Pengulas', 'description' => '3 ulasan', 'icon' => "\u{270D}\u{FE0F}", 'criteria_type' => BadgeCriteria::Reviews, 'criteria_value' => 3],
        ];

        foreach ($definitions as $index => $definition) {
            // "starts_inactive" is an instruction for this seeder, not a database
            // column. Seeders run unguarded, so it would otherwise be saved as one.
            $startsInactive = $definition['starts_inactive'] ?? false;
            unset($definition['starts_inactive']);

            $badge = Badge::firstOrNew(['code' => $definition['code']]);
            $isNew = ! $badge->exists;

            $badge->fill([
                'category_id' => null,
                ...$definition,
                'sort_order' => $index + 1,
            ]);

            if ($isNew) {
                $badge->is_active = ! $startsInactive;
            }

            $badge->save();
        }
    }
}
