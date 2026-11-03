<?php

namespace Tests\Feature;

use App\Enums\Role;
use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class UserModelTest extends TestCase
{
    use RefreshDatabase;

    public function test_new_users_get_safe_defaults(): void
    {
        $user = User::factory()->create()->refresh();

        $this->assertSame(Role::User, $user->role);
        $this->assertSame(0, $user->total_points);
        $this->assertSame(0, $user->total_checkins);
        $this->assertTrue($user->is_active);
        $this->assertNull($user->points_reached_at);
        $this->assertFalse($user->isAdmin());
    }

    public function test_admin_factory_state_sets_the_admin_role(): void
    {
        $admin = User::factory()->admin()->create()->refresh();

        $this->assertTrue($admin->isAdmin());
    }

    public function test_role_cannot_be_mass_assigned(): void
    {
        $user = User::create([
            'name' => 'Sneaky',
            'username' => 'sneaky_user',
            'email' => 'sneaky@example.com',
            'password' => 'a-strong-password',
            'role' => 'admin',
        ]);

        $this->assertSame(Role::User, $user->refresh()->role);
    }

    public function test_usernames_must_be_unique(): void
    {
        User::factory()->create(['username' => 'taken_name']);

        $this->expectException(UniqueConstraintViolationException::class);

        User::factory()->create(['username' => 'taken_name']);
    }

    public function test_the_database_rejects_unknown_roles(): void
    {
        $this->expectException(QueryException::class);

        // Query builder on purpose: it skips the model, so only the
        // database CHECK constraint can reject this value.
        DB::table('users')->insert([
            'name' => 'Bad Role',
            'username' => 'bad_role',
            'email' => 'bad-role@example.com',
            'password' => 'not-a-real-hash',
            'role' => 'superuser',
        ]);
    }
}
