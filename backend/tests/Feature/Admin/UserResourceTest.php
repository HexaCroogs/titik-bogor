<?php

namespace Tests\Feature\Admin;

use App\Enums\BadgeCriteria;
use App\Filament\Resources\Users\Pages\EditUser;
use App\Filament\Resources\Users\Pages\ListUsers;
use App\Filament\Resources\Users\RelationManagers\BadgesRelationManager;
use App\Filament\Resources\Users\RelationManagers\CheckInsRelationManager;
use App\Filament\Resources\Users\UserResource;
use App\Models\AdminLog;
use App\Models\Badge;
use App\Models\CheckIn;
use App\Models\User;
use App\Models\UserBadge;
use Filament\Actions\Testing\TestAction;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class UserResourceTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();

        Filament::setCurrentPanel(Filament::getPanel('admin'));

        $this->admin = User::factory()->admin()->create(['username' => 'boss']);
        $this->actingAs($this->admin);
    }

    public function test_the_list_page_opens_and_shows_users(): void
    {
        $user = User::factory()->create();

        $this->get(UserResource::getUrl('index'))->assertOk();

        Livewire::test(ListUsers::class)
            ->assertCanSeeTableRecords([$user, $this->admin])
            ->searchTable($user->username)
            ->assertCanSeeTableRecords([$user])
            ->assertCanNotSeeTableRecords([$this->admin]);
    }

    public function test_the_online_filter_shows_only_recently_seen_users(): void
    {
        $online = User::factory()->create(['last_seen_at' => now()->subMinute()]);
        $offline = User::factory()->create(['last_seen_at' => now()->subHour()]);
        $never = User::factory()->create(['last_seen_at' => null]);

        Livewire::test(ListUsers::class)
            ->filterTable('online')
            ->assertCanSeeTableRecords([$online])
            ->assertCanNotSeeTableRecords([$offline, $never]);
    }

    public function test_players_cannot_open_the_users_pages(): void
    {
        $player = User::factory()->create();
        $this->actingAs($player);

        $this->get(UserResource::getUrl('index'))->assertForbidden();
        $this->get(UserResource::getUrl('edit', ['record' => $player]))->assertForbidden();
    }

    public function test_the_edit_page_shows_the_user(): void
    {
        $user = User::factory()->create(['username' => 'ngopi_man', 'total_points' => 30]);

        $this->get(UserResource::getUrl('edit', ['record' => $user]))
            ->assertOk()
            ->assertSee('ngopi_man')
            ->assertSee('Never');
    }

    public function test_saving_the_form_updates_the_user_and_logs_it(): void
    {
        $user = User::factory()->create(['username' => 'old_name']);

        Livewire::test(EditUser::class, ['record' => $user->getKey()])
            ->fillForm(['name' => 'New Name', 'username' => 'new_name', 'email' => 'new@example.com'])
            ->call('save')
            ->assertHasNoFormErrors();

        $user->refresh();
        $this->assertSame('New Name', $user->name);
        $this->assertSame('new_name', $user->username);
        $this->assertSame('new@example.com', $user->email);
        $this->assertSame(1, AdminLog::where('action', 'user.updated')->count());
    }

    public function test_the_form_refuses_a_taken_username_and_a_bad_one(): void
    {
        $taken = User::factory()->create(['username' => 'taken_name']);
        $user = User::factory()->create();

        Livewire::test(EditUser::class, ['record' => $user->getKey()])
            ->fillForm(['username' => $taken->username])
            ->call('save')
            ->assertHasFormErrors(['username' => 'unique']);

        Livewire::test(EditUser::class, ['record' => $user->getKey()])
            ->fillForm(['username' => 'Not Valid!'])
            ->call('save')
            ->assertHasFormErrors(['username']);
    }

    public function test_a_user_can_be_blocked_and_unblocked_from_the_table(): void
    {
        $user = User::factory()->create();

        Livewire::test(ListUsers::class)
            ->callAction(TestAction::make('block')->table($user));

        $this->assertFalse($user->fresh()->is_active);

        Livewire::test(ListUsers::class)
            ->callAction(TestAction::make('unblock')->table($user));

        $this->assertTrue($user->fresh()->is_active);
    }

    public function test_a_user_can_be_deleted_from_their_page(): void
    {
        $user = User::factory()->create();

        Livewire::test(EditUser::class, ['record' => $user->getKey()])
            ->callAction('delete')
            ->assertRedirect();

        $this->assertDatabaseMissing('users', ['id' => $user->id]);
        $this->assertDatabaseHas('admin_logs', ['action' => 'user.deleted']);
    }

    public function test_a_check_in_can_be_removed_from_the_users_page(): void
    {
        $user = User::factory()->create(['total_points' => 10, 'total_checkins' => 1]);
        $checkIn = CheckIn::factory()->create(['user_id' => $user->id, 'is_mock_location' => true]);

        Livewire::test(CheckInsRelationManager::class, ['ownerRecord' => $user, 'pageClass' => EditUser::class])
            ->assertCanSeeTableRecords([$checkIn])
            ->callAction(TestAction::make('remove')->table($checkIn));

        $this->assertDatabaseMissing('check_ins', ['id' => $checkIn->id]);
        $this->assertSame(0, $user->fresh()->total_points);
        $this->assertDatabaseHas('admin_logs', ['action' => 'checkin.removed', 'subject_id' => $user->id]);
    }

    public function test_several_check_ins_can_be_removed_at_once(): void
    {
        $user = User::factory()->create(['total_points' => 30, 'total_checkins' => 3]);
        $checkIns = CheckIn::factory()->count(3)->create(['user_id' => $user->id]);

        Livewire::test(CheckInsRelationManager::class, ['ownerRecord' => $user, 'pageClass' => EditUser::class])
            ->selectTableRecords($checkIns->pluck('id')->all())
            ->callAction(TestAction::make('removeSelected')->table()->bulk());

        $this->assertSame(0, CheckIn::where('user_id', $user->id)->count());
        $this->assertSame(0, $user->fresh()->total_points);
        $this->assertSame(3, AdminLog::where('action', 'checkin.removed')->count());
    }

    public function test_a_badge_can_be_taken_back_from_the_users_page(): void
    {
        $user = User::factory()->create();
        $badge = Badge::create([
            'code' => 'test_badge',
            'name' => 'Test badge',
            'description' => 'For tests',
            'icon' => 'x',
            'criteria_type' => BadgeCriteria::TotalCheckins,
            'criteria_value' => 1,
            'sort_order' => 1,
            'is_active' => true,
        ]);
        $userBadge = new UserBadge;
        $userBadge->forceFill(['user_id' => $user->id, 'badge_id' => $badge->id, 'awarded_at' => now()])->save();

        Livewire::test(BadgesRelationManager::class, ['ownerRecord' => $user, 'pageClass' => EditUser::class])
            ->assertCanSeeTableRecords([$userBadge])
            ->callAction(TestAction::make('revoke')->table($userBadge));

        $this->assertDatabaseMissing('user_badges', ['id' => $userBadge->id]);
        $this->assertDatabaseHas('admin_logs', ['action' => 'badge.revoked', 'subject_id' => $user->id]);
    }
}
