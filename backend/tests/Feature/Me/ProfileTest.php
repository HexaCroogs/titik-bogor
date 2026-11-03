<?php

namespace Tests\Feature\Me;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ProfileTest extends TestCase
{
    use RefreshDatabase;

    public function test_profile_requires_authentication(): void
    {
        $this->getJson('/api/v1/me')
            ->assertUnauthorized()
            ->assertJsonPath('code', 'UNAUTHENTICATED');
    }

    public function test_a_user_can_view_their_own_profile(): void
    {
        $user = User::factory()->create(['email' => 'me@example.com', 'username' => 'me_user']);
        $token = $user->createToken('test')->plainTextToken;

        $this->withToken($token)->getJson('/api/v1/me')
            ->assertOk()
            ->assertJsonPath('data.email', 'me@example.com')
            ->assertJsonPath('data.username', 'me_user')
            ->assertJsonPath('data.role', 'user')
            ->assertJsonMissingPath('data.password');
    }

    public function test_a_user_can_update_their_name_and_username(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('test')->plainTextToken;

        $this->withToken($token)->patchJson('/api/v1/me', [
            'name' => 'New Name',
            'username' => 'New_Handle',
        ])
            ->assertOk()
            ->assertJsonPath('data.name', 'New Name')
            ->assertJsonPath('data.username', 'new_handle');

        $this->assertDatabaseHas('users', ['id' => $user->id, 'username' => 'new_handle']);
    }

    public function test_a_username_taken_by_someone_else_is_rejected_but_keeping_your_own_is_fine(): void
    {
        User::factory()->create(['username' => 'already_taken']);
        $user = User::factory()->create(['username' => 'my_own_name']);
        $token = $user->createToken('test')->plainTextToken;

        $this->withToken($token)->patchJson('/api/v1/me', ['username' => 'already_taken'])
            ->assertStatus(422)
            ->assertJsonValidationErrors('username');

        $this->app['auth']->forgetGuards();

        $this->withToken($token)->patchJson('/api/v1/me', ['username' => 'my_own_name'])
            ->assertOk();
    }

    public function test_email_role_and_points_cannot_be_changed_through_the_profile(): void
    {
        $user = User::factory()->create(['email' => 'original@example.com']);
        $token = $user->createToken('test')->plainTextToken;

        $this->withToken($token)->patchJson('/api/v1/me', [
            'name' => 'Still Me',
            'email' => 'hacker@example.com',
            'role' => 'admin',
            'total_points' => 999,
        ])->assertOk();

        $user->refresh();

        $this->assertSame('Still Me', $user->name);
        $this->assertSame('original@example.com', $user->email);
        $this->assertFalse($user->isAdmin());
        $this->assertSame(0, $user->total_points);
    }
}
