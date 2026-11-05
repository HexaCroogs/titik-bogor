<?php

namespace Tests\Feature\Admin;

use App\Filament\Resources\Cafes\Pages\CreateCafe;
use App\Filament\Resources\Cafes\Pages\EditCafe;
use App\Filament\Resources\Cafes\Pages\ListCafes;
use App\Models\Cafe;
use App\Models\Category;
use App\Models\User;
use Filament\Actions\DeleteAction;
use Filament\Actions\RestoreAction;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Livewire\Livewire;
use Tests\TestCase;

class CafeResourceTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        Filament::setCurrentPanel(Filament::getPanel('admin'));
    }

    private function signInAsAdmin(): User
    {
        $admin = User::factory()->admin()->create();
        $this->actingAs($admin);

        return $admin;
    }

    public function test_guests_are_sent_to_the_login_page(): void
    {
        $this->get('/admin/cafes')->assertRedirect('/admin/login');
    }

    public function test_regular_users_cannot_open_the_panel(): void
    {
        $this->actingAs(User::factory()->create())
            ->get('/admin/cafes')
            ->assertForbidden();
    }

    public function test_disabled_admins_cannot_open_the_panel(): void
    {
        $this->actingAs(User::factory()->admin()->create(['is_active' => false]))
            ->get('/admin/cafes')
            ->assertForbidden();
    }

    public function test_admins_can_open_the_cafe_list(): void
    {
        $this->signInAsAdmin();

        $this->get('/admin/cafes')->assertOk();
    }

    public function test_the_list_shows_cafes_but_not_deleted_ones(): void
    {
        $this->signInAsAdmin();
        $visible = Cafe::factory()->create();
        $deleted = Cafe::factory()->create();
        $deleted->delete();

        Livewire::test(ListCafes::class)
            ->assertCanSeeTableRecords([$visible])
            ->assertCanNotSeeTableRecords([$deleted]);
    }

    public function test_an_admin_can_create_a_cafe(): void
    {
        $this->signInAsAdmin();
        $category = Category::factory()->create();

        Livewire::test(CreateCafe::class)
            ->fillForm([
                'name' => 'Kopi Baru',
                'category_id' => $category->id,
                'latitude' => -6.595,
                'longitude' => 106.794,
                'phone' => '+6281234567890',
            ])
            ->call('create')
            ->assertHasNoFormErrors();

        $this->assertDatabaseHas('cafes', [
            'name' => 'Kopi Baru',
            'category_id' => $category->id,
            'is_active' => true,
        ]);
    }

    public function test_coordinates_outside_bogor_are_rejected(): void
    {
        $this->signInAsAdmin();
        $category = Category::factory()->create();

        Livewire::test(CreateCafe::class)
            ->fillForm([
                'name' => 'Nowhere Cafe',
                'category_id' => $category->id,
                'latitude' => 0,
                'longitude' => 0,
            ])
            ->call('create')
            ->assertHasFormErrors(['latitude', 'longitude']);

        $this->assertSame(0, Cafe::count());
    }

    public function test_editing_a_cafe_updates_it_and_moves_its_map_point(): void
    {
        $this->signInAsAdmin();
        $cafe = Cafe::factory()->at(-6.5950, 106.7942)->create();

        Livewire::test(EditCafe::class, ['record' => $cafe->getRouteKey()])
            ->fillForm([
                'name' => 'Renamed Cafe',
                'is_active' => false,
                'latitude' => -6.6000,
                'longitude' => 106.8000,
            ])
            ->call('save')
            ->assertHasNoFormErrors();

        $cafe->refresh();
        $this->assertSame('Renamed Cafe', $cafe->name);
        $this->assertFalse($cafe->is_active);

        $point = DB::selectOne(
            'select ST_Y(location::geometry) as lat, ST_X(location::geometry) as lng from cafes where id = ?',
            [$cafe->id],
        );
        $this->assertEqualsWithDelta(-6.6000, (float) $point->lat, 0.000001);
        $this->assertEqualsWithDelta(106.8000, (float) $point->lng, 0.000001);
    }

    public function test_an_admin_can_delete_and_restore_a_cafe(): void
    {
        $this->signInAsAdmin();
        $cafe = Cafe::factory()->create();

        Livewire::test(EditCafe::class, ['record' => $cafe->getRouteKey()])
            ->callAction(DeleteAction::class);

        $this->assertSoftDeleted('cafes', ['id' => $cafe->id]);

        Livewire::test(EditCafe::class, ['record' => $cafe->getRouteKey()])
            ->callAction(RestoreAction::class);

        $this->assertNotSoftDeleted('cafes', ['id' => $cafe->id]);
    }
}
