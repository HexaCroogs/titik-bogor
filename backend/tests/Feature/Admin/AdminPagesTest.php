<?php

namespace Tests\Feature\Admin;

use App\Enums\Role;
use App\Filament\Widgets\ActivityStats;
use App\Filament\Widgets\CheckInsChart;
use App\Filament\Widgets\TopCafes;
use App\Filament\Widgets\TopUsers;
use App\Filament\Widgets\UserStats;
use App\Models\Cafe;
use App\Models\CheckIn;
use App\Models\User;
use App\Services\Admin\AdminLogger;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class AdminPagesTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();

        $this->admin = User::factory()->create(['role' => Role::Admin]);
        Filament::setCurrentPanel(Filament::getPanel('admin'));
    }

    public function test_the_dashboard_shows_our_widgets_and_not_the_welcome_ones(): void
    {
        $this->actingAs($this->admin)
            ->get('/admin')
            ->assertOk()
            ->assertSee('Online now')
            ->assertSee('Check-ins per day')
            ->assertSee('Most visited cafes')
            ->assertDontSee('Documentation');
    }

    public function test_the_user_numbers_are_shown(): void
    {
        User::factory()->count(2)->create(['last_seen_at' => now()->subMinute()]);

        $this->actingAs($this->admin);

        Livewire::test(UserStats::class)
            ->assertSee('Users')
            ->assertSee('Online now')
            ->assertSee('Active today')
            ->assertSee('Active this week');
    }

    public function test_the_activity_numbers_are_shown(): void
    {
        $this->actingAs($this->admin);

        Livewire::test(ActivityStats::class)
            ->assertSee('Cafes')
            ->assertSee('Check-ins today')
            ->assertSee('Reviews')
            ->assertSee('No reviews yet');
    }

    public function test_the_chart_is_shown(): void
    {
        $this->actingAs($this->admin);

        Livewire::test(CheckInsChart::class)->assertSee('Check-ins per day');
    }

    public function test_the_top_tables_list_cafes_and_users(): void
    {
        $cafe = Cafe::factory()->create(['name' => 'Kopi Terlaris']);
        $user = User::factory()->create(['username' => 'juara_satu', 'total_points' => 40, 'points_reached_at' => now()]);
        CheckIn::factory()->create([
            'user_id' => $user->id,
            'cafe_id' => $cafe->id,
            'checked_in_at' => now(),
            'check_in_date' => now('Asia/Jakarta')->format('Y-m-d'),
        ]);

        $this->actingAs($this->admin);

        Livewire::test(TopCafes::class)->assertSee('Kopi Terlaris');
        Livewire::test(TopUsers::class)->assertSee('juara_satu');
    }

    public function test_the_admin_log_lists_entries_and_cannot_be_edited(): void
    {
        app(AdminLogger::class)->record(
            'cafe.updated',
            'cafe',
            1,
            'Kopi Satu',
            ['name' => ['from' => 'Kopi Lama', 'to' => 'Kopi Satu']],
            $this->admin,
        );

        $this->actingAs($this->admin)
            ->get('/admin/admin-logs')
            ->assertOk()
            ->assertSee('cafe.updated')
            ->assertSee('Kopi Satu')
            ->assertSee('name: Kopi Lama -&gt; Kopi Satu', false)
            ->assertDontSee('New log entry');
    }

    public function test_normal_users_are_kept_out(): void
    {
        $this->actingAs(User::factory()->create());

        $this->get('/admin')->assertForbidden();
        $this->get('/admin/admin-logs')->assertForbidden();
    }
}
