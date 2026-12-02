<?php

namespace Tests\Feature\Admin;

use App\Enums\BadgeCriteria;
use App\Filament\Resources\Badges\BadgeResource;
use App\Filament\Resources\Badges\Pages\CreateBadge;
use App\Filament\Resources\Badges\Pages\EditBadge;
use App\Filament\Resources\Badges\Pages\ListBadges;
use App\Models\AdminLog;
use App\Models\Badge;
use App\Models\Category;
use App\Models\User;
use App\Services\Admin\BadgeCode;
use App\Services\Badges\BadgeService;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Livewire\Livewire;
use Tests\TestCase;

class BadgeResourceTest extends TestCase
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

    /** @param  array<string, mixed>  $overrides */
    private function badge(array $overrides = []): Badge
    {
        return Badge::create([
            'code' => 'test_badge',
            'name' => 'Test badge',
            'description' => '3 check-in',
            'icon' => "\u{2615}",
            'criteria_type' => BadgeCriteria::TotalCheckins,
            'criteria_value' => 3,
            'sort_order' => 1,
            'is_active' => true,
            ...$overrides,
        ]);
    }

    public function test_the_list_page_opens_and_shows_active_and_switched_off_badges(): void
    {
        $on = $this->badge();
        $off = $this->badge(['code' => 'old_badge', 'name' => 'Old badge', 'is_active' => false]);

        $this->get(BadgeResource::getUrl('index'))->assertOk();

        Livewire::test(ListBadges::class)->assertCanSeeTableRecords([$on, $off]);
    }

    public function test_the_list_shows_how_many_people_earned_a_badge(): void
    {
        $badge = $this->badge();
        $user = User::factory()->create(['total_checkins' => 3]);

        app(BadgeService::class)->evaluate($user);

        Livewire::test(ListBadges::class)
            ->assertCanSeeTableRecords([$badge])
            ->assertTableColumnStateSet('user_badges_count', 1, $badge);
    }

    public function test_an_admin_can_make_a_badge(): void
    {
        Livewire::test(CreateBadge::class)
            ->fillForm([
                'name' => 'Jagoan Malam',
                'icon' => "\u{1F989}",
                'description' => '5 check-in malam',
                'criteria_type' => BadgeCriteria::NightCheckins->value,
                'criteria_value' => 5,
                'sort_order' => 20,
                'is_active' => true,
            ])
            ->call('create')
            ->assertHasNoFormErrors();

        $badge = Badge::where('name', 'Jagoan Malam')->firstOrFail();

        $this->assertSame('jagoan_malam', $badge->code);
        $this->assertSame(BadgeCriteria::NightCheckins, $badge->criteria_type);
        $this->assertSame(5, $badge->criteria_value);
        $this->assertNull($badge->category_id);
        $this->assertTrue($badge->is_active);

        $log = AdminLog::where('action', 'badge.created')->firstOrFail();
        $this->assertSame('boss', $log->admin_name);
        $this->assertSame($badge->id, $log->subject_id);
        $this->assertSame('Jagoan Malam', $log->subject_label);
        $this->assertSame('night_checkins >= 5', $log->getAttribute('changes')['rule']);
    }

    public function test_a_category_badge_needs_a_category_and_keeps_it(): void
    {
        $category = Category::factory()->create();

        $data = [
            'name' => 'Raja Kategori',
            'icon' => "\u{1F451}",
            'description' => '5 check-in',
            'criteria_type' => BadgeCriteria::CategoryCheckins->value,
            'criteria_value' => 5,
            'sort_order' => 1,
        ];

        Livewire::test(CreateBadge::class)
            ->fillForm([...$data, 'category_id' => null])
            ->call('create')
            ->assertHasFormErrors(['category_id' => 'required']);

        $this->assertSame(0, Badge::count());

        Livewire::test(CreateBadge::class)
            ->fillForm([...$data, 'category_id' => $category->id])
            ->call('create')
            ->assertHasNoFormErrors();

        $this->assertSame($category->id, Badge::firstOrFail()->category_id);
    }

    public function test_other_rules_never_keep_a_category(): void
    {
        $category = Category::factory()->create();

        Livewire::test(CreateBadge::class)
            ->fillForm([
                'name' => 'Penulis',
                'icon' => "\u{270D}",
                'description' => '4 ulasan',
                'criteria_type' => BadgeCriteria::Reviews->value,
                'criteria_value' => 4,
                'category_id' => $category->id,
                'sort_order' => 1,
            ])
            ->call('create')
            ->assertHasNoFormErrors();

        $this->assertNull(Badge::firstOrFail()->category_id);
    }

    public function test_the_form_refuses_bad_input(): void
    {
        $this->badge();

        Livewire::test(CreateBadge::class)
            ->fillForm([
                'name' => '',
                'icon' => str_repeat('a', 17),
                'description' => str_repeat('a', 161),
                'criteria_type' => BadgeCriteria::Reviews->value,
                'criteria_value' => 0,
                'sort_order' => 1,
            ])
            ->call('create')
            ->assertHasFormErrors(['name' => 'required', 'icon', 'description', 'criteria_value']);

        // The name must be new: two badges with one name would confuse players.
        Livewire::test(CreateBadge::class)
            ->fillForm([
                'name' => 'Test badge',
                'icon' => "\u{2615}",
                'description' => 'x',
                'criteria_type' => BadgeCriteria::Reviews->value,
                'criteria_value' => 1,
                'sort_order' => 1,
            ])
            ->call('create')
            ->assertHasFormErrors(['name']);

        $this->assertSame(1, Badge::count());
    }

    public function test_a_new_badge_goes_last_by_default(): void
    {
        $this->badge(['sort_order' => 7]);

        Livewire::test(CreateBadge::class)->assertFormSet(['sort_order' => 8, 'is_active' => true]);
    }

    public function test_editing_changes_the_badge_logs_it_and_keeps_the_code(): void
    {
        $badge = $this->badge();

        Livewire::test(EditBadge::class, ['record' => $badge->getRouteKey()])
            ->assertFormSet(['name' => 'Test badge', 'code' => 'test_badge'])
            ->fillForm(['name' => 'Better name', 'criteria_value' => 4])
            ->call('save')
            ->assertHasNoFormErrors();

        $badge->refresh();

        $this->assertSame('Better name', $badge->name);
        $this->assertSame(4, $badge->criteria_value);
        $this->assertSame('test_badge', $badge->code);

        $log = AdminLog::where('action', 'badge.updated')->firstOrFail();
        $this->assertEquals(
            ['name' => ['from' => 'Test badge', 'to' => 'Better name'], 'criteria_value' => ['from' => 3, 'to' => 4]],
            $log->getAttribute('changes'),
        );
    }

    public function test_changing_a_category_badge_to_another_rule_drops_its_category(): void
    {
        $category = Category::factory()->create();
        $badge = $this->badge([
            'criteria_type' => BadgeCriteria::CategoryCheckins,
            'category_id' => $category->id,
        ]);

        Livewire::test(EditBadge::class, ['record' => $badge->getRouteKey()])
            ->assertFormSet(['category_id' => $category->id])
            ->fillForm(['criteria_type' => BadgeCriteria::TotalCheckins->value])
            ->call('save')
            ->assertHasNoFormErrors();

        $badge->refresh();

        $this->assertSame(BadgeCriteria::TotalCheckins, $badge->criteria_type);
        $this->assertNull($badge->category_id);
    }

    public function test_switching_a_badge_off_is_logged(): void
    {
        $badge = $this->badge();

        // The switch in the list does exactly this.
        $badge->update(['is_active' => false]);

        $log = AdminLog::where('action', 'badge.updated')->firstOrFail();
        $this->assertSame('Test badge', $log->subject_label);
        $this->assertEquals(['is_active' => ['from' => true, 'to' => false]], $log->getAttribute('changes'));
        $this->assertSame('is_active: yes -> no', $log->summary());
    }

    public function test_badges_cannot_be_deleted_from_the_panel(): void
    {
        $badge = $this->badge();

        $this->assertFalse(BadgeResource::canDelete($badge));
        $this->assertFalse(BadgeResource::canDeleteAny());
    }

    public function test_a_badge_made_in_the_panel_is_given_out_and_shown_in_the_app(): void
    {
        Livewire::test(CreateBadge::class)
            ->fillForm([
                'name' => 'Tiga Kali',
                'icon' => "\u{1F31F}",
                'description' => '3 check-in',
                'criteria_type' => BadgeCriteria::TotalCheckins->value,
                'criteria_value' => 3,
                'sort_order' => 1,
            ])
            ->call('create')
            ->assertHasNoFormErrors();

        $almost = User::factory()->create(['total_checkins' => 2]);
        $enough = User::factory()->create(['total_checkins' => 3]);

        $this->assertCount(0, app(BadgeService::class)->evaluate($almost));
        $this->assertCount(1, app(BadgeService::class)->evaluate($enough));

        $this->actingAs($enough)
            ->getJson('/api/v1/badges')
            ->assertOk()
            ->assertJsonPath('data.0.name', 'Tiga Kali')
            ->assertJsonPath('data.0.earned', true)
            ->assertJsonPath('meta.total', 1);
    }

    public function test_a_switched_off_badge_is_not_given_out_or_shown(): void
    {
        $badge = $this->badge();
        $badge->update(['is_active' => false]);

        $user = User::factory()->create(['total_checkins' => 5]);

        $this->assertCount(0, app(BadgeService::class)->evaluate($user));

        $this->actingAs($user)
            ->getJson('/api/v1/badges')
            ->assertOk()
            ->assertJsonPath('meta.total', 0);
    }

    public function test_a_badge_switched_off_keeps_what_players_already_earned(): void
    {
        $badge = $this->badge();
        $user = User::factory()->create(['total_checkins' => 3]);

        app(BadgeService::class)->evaluate($user);
        $badge->update(['is_active' => false]);

        $this->assertDatabaseHas('user_badges', ['user_id' => $user->id, 'badge_id' => $badge->id]);
    }

    public function test_players_cannot_open_the_badges_page(): void
    {
        $this->actingAs(User::factory()->create());

        $this->get('/admin/badges')->assertForbidden();
    }

    public function test_the_code_is_made_from_the_name_and_stays_unique(): void
    {
        $this->assertSame('jagoan_malam', BadgeCode::forName('Jagoan Malam'));

        $this->badge(['code' => 'jagoan_malam']);
        $this->assertSame('jagoan_malam_2', BadgeCode::forName('Jagoan Malam'));

        $this->badge(['code' => 'jagoan_malam_2', 'name' => 'Another']);
        $this->assertSame('jagoan_malam_3', BadgeCode::forName('Jagoan Malam'));
    }

    public function test_a_name_without_letters_still_gets_a_code(): void
    {
        $this->assertSame('badge', BadgeCode::forName('???'));
    }

    public function test_a_very_long_name_gets_a_code_that_fits(): void
    {
        $code = BadgeCode::forName(str_repeat('abc ', 30));
        $this->badge(['code' => $code]);

        $second = BadgeCode::forName(str_repeat('abc ', 30));

        $this->assertLessThanOrEqual(40, strlen($code));
        $this->assertLessThanOrEqual(40, strlen($second));
        $this->assertNotSame($code, $second);
    }
}
