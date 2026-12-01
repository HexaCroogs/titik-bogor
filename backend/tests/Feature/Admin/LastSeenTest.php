<?php

namespace Tests\Feature\Admin;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class LastSeenTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();

        $this->user = User::factory()->create();
        Sanctum::actingAs($this->user);
    }

    private function seenAt(?string $time): void
    {
        User::query()->whereKey($this->user->id)->toBase()->update(['last_seen_at' => $time]);

        // The signed-in user must know about it, like a real request would.
        Sanctum::actingAs($this->user->fresh());
    }

    public function test_a_user_who_was_never_seen_is_marked_on_the_first_request(): void
    {
        $this->assertNull($this->user->fresh()->last_seen_at);

        $this->getJson('/api/v1/me')->assertOk();

        $this->assertTrue($this->user->fresh()->last_seen_at->isAfter(now()->subMinute()));
    }

    public function test_a_second_request_within_a_minute_writes_nothing(): void
    {
        $this->seenAt(now()->subSeconds(30)->utc()->format('Y-m-d H:i:s.u'));
        $before = $this->user->fresh()->last_seen_at;

        $this->getJson('/api/v1/me')->assertOk();

        $this->assertTrue($this->user->fresh()->last_seen_at->equalTo($before));
    }

    public function test_a_request_after_a_minute_refreshes_it(): void
    {
        $this->seenAt(now()->subMinutes(2)->utc()->format('Y-m-d H:i:s.u'));

        $this->getJson('/api/v1/me')->assertOk();

        $this->assertTrue($this->user->fresh()->last_seen_at->isAfter(now()->subMinute()));
    }

    public function test_it_does_not_touch_the_updated_at_column(): void
    {
        $updatedAt = $this->user->fresh()->updated_at;

        $this->getJson('/api/v1/me')->assertOk();

        $this->assertTrue($this->user->fresh()->updated_at->equalTo($updatedAt));
    }
}
