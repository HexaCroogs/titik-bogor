<?php

namespace Tests\Feature\Admin;

use App\Enums\Role;
use App\Models\AdminLog;
use App\Models\Cafe;
use App\Models\User;
use App\Services\Admin\AdminLogger;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AdminLogTest extends TestCase
{
    use RefreshDatabase;

    private User $admin;

    protected function setUp(): void
    {
        parent::setUp();

        $this->admin = User::factory()->create(['role' => Role::Admin]);
    }

    private function signInAsAdmin(): void
    {
        $this->actingAs($this->admin);
    }

    public function test_an_edit_by_an_admin_is_logged_with_what_changed(): void
    {
        $cafe = Cafe::factory()->create(['name' => 'Kopi Lama', 'is_active' => true]);
        $this->signInAsAdmin();

        $cafe->update(['name' => 'Kopi Baru', 'is_active' => false]);

        $entry = AdminLog::query()->sole();
        $this->assertSame('cafe.updated', $entry->action);
        $this->assertSame($this->admin->id, $entry->admin_id);
        $this->assertSame($this->admin->username, $entry->admin_name);
        $this->assertSame('cafe', $entry->subject_type);
        $this->assertSame($cafe->id, $entry->subject_id);
        $this->assertSame('Kopi Baru', $entry->subject_label);
        // jsonb does not keep the order of keys, so compare without it.
        $this->assertEquals(['from' => 'Kopi Lama', 'to' => 'Kopi Baru'], $entry->changes['name']);
        $this->assertEquals(['from' => true, 'to' => false], $entry->changes['is_active']);
        $this->assertArrayNotHasKey('updated_at', $entry->changes);
    }

    public function test_the_summary_reads_as_one_line(): void
    {
        $cafe = Cafe::factory()->create(['name' => 'Kopi Lama', 'is_active' => true]);
        $this->signInAsAdmin();

        $cafe->update(['name' => 'Kopi Baru', 'is_active' => false]);

        $summary = AdminLog::query()->sole()->summary();

        $this->assertStringContainsString('name: Kopi Lama -> Kopi Baru', $summary);
        $this->assertStringContainsString('is_active: yes -> no', $summary);
        $this->assertStringContainsString('; ', $summary);
    }

    public function test_creating_deleting_and_restoring_are_logged(): void
    {
        $this->signInAsAdmin();

        $cafe = Cafe::factory()->create(['name' => 'Kopi Satu']);
        $cafe->delete();
        $cafe->restore();

        $this->assertSame(
            ['cafe.created', 'cafe.deleted', 'cafe.restored'],
            AdminLog::query()->orderBy('id')->pluck('action')->all(),
        );
    }

    public function test_deleting_for_good_is_logged_once(): void
    {
        $this->signInAsAdmin();
        $cafe = Cafe::factory()->create(['name' => 'Kopi Satu']);

        $cafe->forceDelete();

        $this->assertSame(
            ['cafe.created', 'cafe.purged'],
            AdminLog::query()->orderBy('id')->pluck('action')->all(),
        );
    }

    public function test_a_touch_or_a_restore_does_not_log_an_empty_edit(): void
    {
        $cafe = Cafe::factory()->create();
        $this->signInAsAdmin();

        $cafe->touch();
        $cafe->delete();
        $cafe->restore();

        $this->assertSame(
            ['cafe.deleted', 'cafe.restored'],
            AdminLog::query()->orderBy('id')->pluck('action')->all(),
        );
    }

    public function test_long_texts_are_cut(): void
    {
        $cafe = Cafe::factory()->create();
        $this->signInAsAdmin();

        $cafe->update(['description' => str_repeat('a', 500)]);

        $this->assertLessThan(210, mb_strlen(AdminLog::query()->sole()->changes['description']['to']));
    }

    public function test_nothing_is_logged_when_no_admin_is_signed_in(): void
    {
        $cafe = Cafe::factory()->create();

        $cafe->update(['name' => 'Dari impor']);
        $cafe->delete();

        $this->assertSame(0, AdminLog::count());
    }

    public function test_a_normal_user_is_not_logged(): void
    {
        $this->actingAs(User::factory()->create());

        Cafe::factory()->create()->update(['name' => 'Bukan admin']);

        $this->assertSame(0, AdminLog::count());
    }

    public function test_the_entry_stays_readable_after_the_admin_is_gone(): void
    {
        $entry = app(AdminLogger::class)->record('cafe.updated', 'cafe', 1, 'Kopi Satu', [], $this->admin);

        $this->admin->delete();

        $entry->refresh();
        $this->assertNull($entry->admin_id);
        $this->assertSame($this->admin->username, $entry->admin_name);
    }

    public function test_nothing_is_written_when_the_caller_is_not_an_admin(): void
    {
        $this->actingAs(User::factory()->create());

        $this->assertNull(app(AdminLogger::class)->record('cafe.updated', 'cafe', 1, 'Kopi Satu'));
        $this->assertSame(0, AdminLog::count());
    }
}
