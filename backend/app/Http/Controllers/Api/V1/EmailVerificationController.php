<?php

namespace App\Http\Controllers\Api\V1;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\VerifyEmailRequest;
use App\Http\Resources\MeResource;
use App\Services\Auth\EmailCodes;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

/**
 * @group Authentication
 *
 * @authenticated
 */
class EmailVerificationController extends Controller
{
    /**
     * Send a new verification code
     *
     * Emails a new 6-digit code to the signed-in user's address. The old code stops working. Returns `204 No Content`; nothing is sent when the email is already verified.
     *
     * @response 429 {"message":"Tunggu sebentar sebelum meminta kode baru.","code":"CODE_COOLDOWN"}
     */
    public function resend(Request $request, EmailCodes $codes): Response
    {
        $user = $request->user();

        if (! $user->hasVerifiedEmail()) {
            $codes->send($user->email, EmailCodes::VERIFY);
        }

        return response()->noContent();
    }

    /**
     * Verify my email
     *
     * Checks the 6-digit code from the email. A code works once, for 15 minutes, and stops working after 5 wrong tries (ask for a new one then).
     *
     * @bodyParam code string required The 6 digits from the email. Example: 482910
     *
     * @response 200 {"data":{"id":1,"name":"Muhammad Fauzan","username":"fauzan_ngopi","email":"fauzan@example.com","email_verified":true,"role":"user","total_points":0,"total_checkins":0,"created_at":"2026-11-03T10:00:00+00:00"}}
     * @response 422 {"message":"Kode salah atau sudah kedaluwarsa.","code":"INVALID_CODE"}
     */
    public function verify(VerifyEmailRequest $request, EmailCodes $codes): MeResource
    {
        $user = $request->user();

        if ($user->hasVerifiedEmail()) {
            return MeResource::make($user);
        }

        if (! $codes->check($user->email, EmailCodes::VERIFY, $request->validated('code'))) {
            throw new ApiException('Kode salah atau sudah kedaluwarsa.', 'INVALID_CODE', 422);
        }

        $user->forceFill(['email_verified_at' => now()])->save();

        return MeResource::make($user);
    }
}
