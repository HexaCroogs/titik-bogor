<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Devices\DeviceTokenRequest;
use App\Models\DeviceToken;
use Illuminate\Http\Response;

/**
 * @group Devices
 *
 * @authenticated
 */
class DeviceController extends Controller
{
    /**
     * Register this phone for push notifications
     *
     * Call it after sign-in and whenever Firebase gives the phone a new token. Sending a token that is already known updates it, and a token that belonged to another user moves to the signed-in user (the phone changed hands). Returns `204 No Content`.
     *
     * @bodyParam token string required The Firebase registration token of the phone, 20 to 512 characters. Example: fcm-registration-token-of-this-phone
     * @bodyParam platform string `android` (the default) or `ios`. Example: android
     *
     * @response 422 {"message":"Data yang dikirim tidak valid.","code":"VALIDATION_FAILED","errors":{"token":["The token field is required."]}}
     */
    public function store(DeviceTokenRequest $request): Response
    {
        DeviceToken::query()->updateOrCreate(
            ['token' => $request->validated('token')],
            [
                'user_id' => $request->user()->id,
                'platform' => $request->validated('platform') ?? 'android',
                'last_seen_at' => now(),
            ],
        );

        return response()->noContent();
    }

    /**
     * Stop push notifications on this phone
     *
     * Call it when the user signs out. Only the signed-in user's own tokens are removed; any other token is ignored. Returns `204 No Content`.
     *
     * @bodyParam token string required The Firebase registration token of the phone. Example: fcm-registration-token-of-this-phone
     */
    public function destroy(DeviceTokenRequest $request): Response
    {
        DeviceToken::query()
            ->where('user_id', $request->user()->id)
            ->where('token', $request->validated('token'))
            ->delete();

        return response()->noContent();
    }
}
