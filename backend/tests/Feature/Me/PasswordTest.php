<?php

namespace Tests\Feature\Me;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PasswordTest extends TestCase
{
    use RefreshDatabase;

    // The user factory's default password is "password".

    public function test_the_current_password_must_be_correct(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('test')->plainTextToken;

        $this->withToken($token)->putJson('/api/v1/me/password', [
            'current_password' => 'not-my-password',
            'password' => 'brand-new-pass-1',
        ])
            ->assertStatus(422)
            ->assertJsonValidationErrors('current_password');
    }

    public function test_the_new_password_must_meet_the_policy_and_differ(): void
    {
        $user = User::factory()->create();
        $token = $user->createToken('test')->plainTextToken;

        foreach (['short1', 'onlylettersnonumbers', 'password'] as $new) {
            $this->withToken($token)->putJson('/api/v1/me/password', [
                'current_password' => 'password',
                'password' => $new,
            ])
                ->assertStatus(422)
                ->assertJsonValidationErrors('password');

            $this->app['auth']->forgetGuards();
        }
    }

    public function test_changing_the_password_signs_out_other_devices_only(): void
    {
        $user = User::factory()->create(['email' => 'pw@example.com']);
        $phone = $user->createToken('phone')->plainTextToken;
        $tablet = $user->createToken('tablet')->plainTextToken;

        $this->withToken($phone)->putJson('/api/v1/me/password', [
            'current_password' => 'password',
            'password' => 'brand-new-pass-1',
        ])->assertNoContent();

        $this->assertDatabaseCount('personal_access_tokens', 1);

        // The old password no longer works; the new one does.
        $this->postJson('/api/v1/auth/login', ['email' => 'pw@example.com', 'password' => 'password'])
            ->assertUnauthorized();
        $this->postJson('/api/v1/auth/login', ['email' => 'pw@example.com', 'password' => 'brand-new-pass-1'])
            ->assertOk();

        // The device that changed the password stays signed in; the other does not.
        $this->app['auth']->forgetGuards();
        $this->withToken($phone)->getJson('/api/v1/me')->assertOk();

        $this->app['auth']->forgetGuards();
        $this->withToken($tablet)->getJson('/api/v1/me')->assertUnauthorized();
    }
}
