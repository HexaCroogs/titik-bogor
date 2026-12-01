<?php

namespace Tests\Feature\Push;

use App\Jobs\SendPushNotification;
use App\Models\DeviceToken;
use App\Models\User;
use App\Services\Notifications\NotificationService;
use App\Services\Push\FcmPushGateway;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Notifications\DatabaseNotification;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Queue;
use Mockery;
use RuntimeException;
use Tests\TestCase;

class PushDeliveryTest extends TestCase
{
    use RefreshDatabase;

    private function phone(User $user, string $token): void
    {
        DeviceToken::create(['user_id' => $user->id, 'token' => $token, 'platform' => 'android']);
    }

    public function test_nothing_is_queued_while_push_is_switched_off(): void
    {
        Queue::fake();
        $user = User::factory()->create();

        app(NotificationService::class)->checkedIn($user, 3, 'Kopi Satu', 10);

        Queue::assertNothingPushed();
        $this->assertSame(1, DatabaseNotification::count());
    }

    public function test_a_notification_is_queued_as_a_push_when_push_is_on(): void
    {
        config(['push.enabled' => true]);
        Queue::fake();
        $user = User::factory()->create();

        app(NotificationService::class)->checkedIn($user, 3, 'Kopi Satu', 10);

        Queue::assertPushed(SendPushNotification::class, function (SendPushNotification $job) use ($user) {
            return $job->userId === $user->id
                && $job->title === 'Check-in berhasil'
                && str_contains($job->body, 'Kopi Satu')
                && $job->data['kind'] === 'check_in'
                && $job->data['cafe_id'] === '3'
                && $job->data['points'] === '10';
        });

        // The inbox still gets it, as before.
        $this->assertSame(1, DatabaseNotification::count());
    }

    public function test_the_push_carries_the_id_of_the_inbox_notification(): void
    {
        config(['push.enabled' => true]);
        Queue::fake();
        $user = User::factory()->create();

        app(NotificationService::class)->rankChanged($user, null, 8);

        $inboxId = DatabaseNotification::firstOrFail()->id;

        Queue::assertPushed(SendPushNotification::class, function (SendPushNotification $job) use ($inboxId) {
            return $job->data['notification_id'] === $inboxId
                && $job->data['kind'] === 'rank'
                && $job->data['rank'] === '8'
                && $job->data['milestone'] === '10'
                && ! array_key_exists('title', $job->data)
                && ! array_key_exists('body', $job->data);
        });
    }

    public function test_every_kind_of_notification_can_be_pushed(): void
    {
        config(['push.enabled' => true]);
        Queue::fake();
        $user = User::factory()->create();
        $service = app(NotificationService::class);

        $service->checkedIn($user, 1, 'Kopi Satu', 10);
        $service->rankChanged($user, null, 1);

        Queue::assertPushedTimes(SendPushNotification::class, 2);
    }

    public function test_the_job_sends_to_every_phone_of_the_user_and_nobody_elses(): void
    {
        $user = User::factory()->create();
        $other = User::factory()->create();
        $this->phone($user, 'phone-a');
        $this->phone($user, 'phone-b');
        $this->phone($other, 'phone-c');

        $gateway = Mockery::mock(FcmPushGateway::class);
        $gateway->shouldReceive('send')->once()->with('phone-a', 'Judul', 'Isi', ['kind' => 'badge'])->andReturn(true);
        $gateway->shouldReceive('send')->once()->with('phone-b', 'Judul', 'Isi', ['kind' => 'badge'])->andReturn(true);
        $gateway->shouldNotReceive('send')->with('phone-c', Mockery::any(), Mockery::any(), Mockery::any());

        (new SendPushNotification($user->id, 'Judul', 'Isi', ['kind' => 'badge']))->handle($gateway);

        $this->assertSame(3, DeviceToken::count());
    }

    public function test_a_phone_firebase_does_not_know_is_forgotten(): void
    {
        $user = User::factory()->create();
        $this->phone($user, 'gone');
        $this->phone($user, 'still-here');

        $gateway = Mockery::mock(FcmPushGateway::class);
        $gateway->shouldReceive('send')->with('gone', 'Judul', 'Isi', [])->once()->andReturn(false);
        $gateway->shouldReceive('send')->with('still-here', 'Judul', 'Isi', [])->once()->andReturn(true);

        (new SendPushNotification($user->id, 'Judul', 'Isi'))->handle($gateway);

        $this->assertSame(['still-here'], DeviceToken::pluck('token')->all());
    }

    public function test_one_phone_failing_does_not_stop_the_others_or_forget_the_phone(): void
    {
        Log::spy();
        $user = User::factory()->create();
        $this->phone($user, 'broken');
        $this->phone($user, 'fine');

        $gateway = Mockery::mock(FcmPushGateway::class);
        $gateway->shouldReceive('send')->with('broken', 'Judul', 'Isi', [])->once()->andThrow(new RuntimeException('boom'));
        $gateway->shouldReceive('send')->with('fine', 'Judul', 'Isi', [])->once()->andReturn(true);

        (new SendPushNotification($user->id, 'Judul', 'Isi'))->handle($gateway);

        $this->assertEqualsCanonicalizing(['broken', 'fine'], DeviceToken::pluck('token')->all());
        Log::shouldHaveReceived('warning')
            ->withArgs(fn ($message, $context = []) => $message === 'Could not send a push notification' && ($context['error'] ?? null) === 'boom')
            ->once();
    }

    public function test_a_user_without_a_phone_sends_nothing(): void
    {
        $user = User::factory()->create();

        $gateway = Mockery::mock(FcmPushGateway::class);
        $gateway->shouldNotReceive('send');

        (new SendPushNotification($user->id, 'Judul', 'Isi'))->handle($gateway);

        $this->assertSame(0, DeviceToken::count());
    }
}
