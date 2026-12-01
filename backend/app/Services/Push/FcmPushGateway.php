<?php

namespace App\Services\Push;

use Kreait\Firebase\Contract\Messaging;
use Kreait\Firebase\Exception\Messaging\NotFound;
use Kreait\Firebase\Messaging\CloudMessage;
use Kreait\Firebase\Messaging\Notification;

/**
 * The one place that talks to Firebase. Everything else asks this class, so the
 * tests never need Firebase.
 */
class FcmPushGateway
{
    /**
     * Sends one push to one phone.
     *
     * @param  array<string, string>  $data  Extra values for the app; Firebase only takes strings.
     * @return bool False when Firebase no longer knows the token (the app was removed or
     *              reinstalled), so the caller can forget it. True otherwise.
     */
    public function send(string $token, string $title, string $body, array $data = []): bool
    {
        $message = CloudMessage::new()
            ->withNotification(Notification::create($title, $body))
            ->withData($data)
            ->toToken($token);

        try {
            app(Messaging::class)->send($message);
        } catch (NotFound) {
            return false;
        }

        return true;
    }
}
