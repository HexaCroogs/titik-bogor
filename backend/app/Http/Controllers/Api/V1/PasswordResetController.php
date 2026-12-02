<?php

namespace App\Http\Controllers\Api\V1;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\ForgotPasswordRequest;
use App\Http\Requests\Auth\ResetPasswordRequest;
use App\Models\User;
use App\Services\Auth\EmailCodes;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;

/**
 * @group Authentication
 */
class PasswordResetController extends Controller
{
    /**
     * Forgot password
     *
     * Emails a 6-digit code to the address if an active account uses it. The answer is the same whether or not the address is known, so nobody can use this to find out who has an account. Returns `204 No Content`.
     *
     * @unauthenticated
     *
     * @bodyParam email string required Example: fauzan@example.com
     *
     * @response 429 {"message":"Terlalu banyak percobaan. Coba lagi nanti.","code":"TOO_MANY_REQUESTS"}
     */
    public function forgot(ForgotPasswordRequest $request, EmailCodes $codes): Response
    {
        $user = User::query()
            ->where('email', $request->validated('email'))
            ->where('is_active', true)
            ->first();

        if ($user !== null) {
            try {
                $codes->send($user->email, EmailCodes::RESET);
            } catch (ApiException) {
                // Asked again too soon, or too often: say nothing, exactly like for an unknown address.
            }
        }

        return response()->noContent();
    }

    /**
     * Reset password
     *
     * Sets a new password with the code from the email, and signs the account out everywhere. A code works once, for 15 minutes, and stops working after 5 wrong tries. Returns `204 No Content`; the app then logs in with the new password.
     *
     * @unauthenticated
     *
     * @bodyParam email string required Example: fauzan@example.com
     * @bodyParam code string required The 6 digits from the email. Example: 482910
     * @bodyParam password string required At least 8 characters, with letters and numbers. Example: brand-new-pass-1
     *
     * @response 422 {"message":"Kode salah atau sudah kedaluwarsa.","code":"INVALID_CODE"}
     */
    public function reset(ResetPasswordRequest $request, EmailCodes $codes): Response
    {
        $user = User::query()
            ->where('email', $request->validated('email'))
            ->where('is_active', true)
            ->first();

        // The same answer for an unknown address and for a wrong code.
        if ($user === null || ! $codes->check($user->email, EmailCodes::RESET, $request->validated('code'))) {
            throw new ApiException('Kode salah atau sudah kedaluwarsa.', 'INVALID_CODE', 422);
        }

        DB::transaction(function () use ($user, $request) {
            $user->password = $request->validated('password');

            // Getting the code proves the address is theirs.
            if (! $user->hasVerifiedEmail()) {
                $user->email_verified_at = now();
            }

            $user->save();

            // Whoever else was signed in (a lost phone, say) is signed out.
            $user->tokens()->delete();
        });

        return response()->noContent();
    }
}
