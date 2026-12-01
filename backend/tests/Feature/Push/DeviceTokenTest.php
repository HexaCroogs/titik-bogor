<?php

namespace Tests\Feature\Push;

use App\Models\DeviceToken;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class DeviceTokenTest extends TestCase
{
    use RefreshDatabase;

    private const TOKEN = 'fcm-registration-token-of-this-phone-1234567890';

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();

        $this->user = User::factory()->create();
        $this->actAs($this->user);
    }

    /** Sends the next requests as this user. */
    private function actAs(User $user): void
    {
        $this->app['auth']->forgetGuards();
        $this->withToken($user->createToken('test')->plainTextToken);
    }

    public function test_guests_cannot_register_or_remove_a_phone(): void
    {
        $this->app['auth']->forgetGuards();
        $this->flushHeaders();

        $this->postJson('/api/v1/me/devices', ['token' => self::TOKEN])->assertUnauthorized();
        $this->deleteJson('/api/v1/me/devices', ['token' => self::TOKEN])->assertUnauthorized();
    }

    public function test_a_phone_is_registered_for_the_signed_in_user(): void
    {
        $this->postJson('/api/v1/me/devices', ['token' => self::TOKEN])->assertNoContent();

        $device = DeviceToken::firstOrFail();
        $this->assertSame($this->user->id, $device->user_id);
        $this->assertSame(self::TOKEN, $device->token);
        $this->assertSame('android', $device->platform);
        $this->assertNotNull($device->last_seen_at);
    }

    public function test_the_platform_can_be_given(): void
    {
        $this->postJson('/api/v1/me/devices', ['token' => self::TOKEN, 'platform' => 'ios'])->assertNoContent();

        $this->assertSame('ios', DeviceToken::firstOrFail()->platform);
    }

    public function test_registering_the_same_token_twice_keeps_one_row_and_refreshes_it(): void
    {
        $this->postJson('/api/v1/me/devices', ['token' => self::TOKEN])->assertNoContent();
        DeviceToken::query()->update(['last_seen_at' => now()->subDays(10)]);

        $this->postJson('/api/v1/me/devices', ['token' => self::TOKEN])->assertNoContent();

        $this->assertSame(1, DeviceToken::count());
        $this->assertTrue(DeviceToken::firstOrFail()->last_seen_at->isAfter(now()->subMinute()));
    }

    public function test_a_user_can_have_several_phones(): void
    {
        $this->postJson('/api/v1/me/devices', ['token' => self::TOKEN])->assertNoContent();
        $this->postJson('/api/v1/me/devices', ['token' => self::TOKEN.'-second-phone'])->assertNoContent();

        $this->assertSame(2, DeviceToken::where('user_id', $this->user->id)->count());
    }

    public function test_a_phone_that_changes_hands_moves_to_the_new_user(): void
    {
        $this->postJson('/api/v1/me/devices', ['token' => self::TOKEN])->assertNoContent();

        $other = User::factory()->create();
        $this->actAs($other);
        $this->postJson('/api/v1/me/devices', ['token' => self::TOKEN])->assertNoContent();

        $this->assertSame(1, DeviceToken::count());
        $this->assertSame($other->id, DeviceToken::firstOrFail()->user_id);
    }

    public function test_the_token_is_checked(): void
    {
        foreach ([null, '', 'short', str_repeat('a', 513), ['array']] as $token) {
            $this->postJson('/api/v1/me/devices', ['token' => $token])
                ->assertUnprocessable()
                ->assertJsonValidationErrors('token');
        }

        $this->postJson('/api/v1/me/devices', ['token' => self::TOKEN, 'platform' => 'windows'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('platform');

        $this->assertSame(0, DeviceToken::count());
    }

    public function test_signing_out_removes_the_phone(): void
    {
        $this->postJson('/api/v1/me/devices', ['token' => self::TOKEN])->assertNoContent();
        $this->postJson('/api/v1/me/devices', ['token' => self::TOKEN.'-second-phone'])->assertNoContent();

        $this->deleteJson('/api/v1/me/devices', ['token' => self::TOKEN])->assertNoContent();

        $this->assertSame([self::TOKEN.'-second-phone'], DeviceToken::pluck('token')->all());
    }

    public function test_someone_elses_phone_cannot_be_removed(): void
    {
        $other = User::factory()->create();
        DeviceToken::create(['user_id' => $other->id, 'token' => self::TOKEN, 'platform' => 'android']);

        $this->deleteJson('/api/v1/me/devices', ['token' => self::TOKEN])->assertNoContent();

        $this->assertSame(1, DeviceToken::count());
    }

    public function test_deleting_an_account_removes_its_phones(): void
    {
        $other = User::factory()->create();
        DeviceToken::create(['user_id' => $other->id, 'token' => self::TOKEN.'-other', 'platform' => 'android']);
        $this->postJson('/api/v1/me/devices', ['token' => self::TOKEN])->assertNoContent();

        $this->deleteJson('/api/v1/me', ['password' => 'password'])->assertNoContent();

        $this->assertSame([self::TOKEN.'-other'], DeviceToken::pluck('token')->all());
    }
}
