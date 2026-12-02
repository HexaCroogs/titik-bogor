<?php

namespace App\Http\Controllers\Api\V1;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\ConfirmRegistrationRequest;
use App\Http\Requests\Auth\RegisterRequest;
use App\Http\Requests\Auth\ResendRegistrationCodeRequest;
use App\Http\Resources\MeResource;
use App\Models\PendingRegistration;
use App\Models\User;
use App\Services\Auth\EmailCodes;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Throwable;

/**
 * Signing up in two steps: the details are checked and a code is emailed, and the account is
 * made only when the code is entered. Nothing is saved as an account before that.
 *
 * @group Authentication
 */
class RegistrationController extends Controller
{
    /**
     * Register
     *
     * Checks the details and emails a 6-digit code to the address. No account exists yet: it is made by "Confirm registration" when the code is entered. Registering again with the same email replaces the earlier details and keeps the code that was already sent. Usernames and emails are stored in lowercase.
     *
     * @unauthenticated
     *
     * @bodyParam name string required The user's full name. Example: Muhammad Fauzan
     * @bodyParam username string required Lowercase letters, numbers and underscores, 3-20 characters. Example: fauzan_ngopi
     * @bodyParam email string required Must be unique. Example: fauzan@example.com
     * @bodyParam password string required At least 8 characters, with letters and numbers. Example: secret-pass-123
     * @bodyParam device_name string A label for this device, shown with the token. Example: Pixel 8
     *
     * @response 202 {"data":{"email":"fauzan@example.com","resend_after_seconds":60}}
     * @response 422 {"message":"Data yang dikirim tidak valid.","code":"VALIDATION_FAILED","errors":{"username":["Username ini sudah dipakai."]}}
     * @response 429 {"message":"Terlalu banyak percobaan. Coba lagi nanti.","code":"TOO_MANY_REQUESTS"}
     */
    public function register(RegisterRequest $request, EmailCodes $codes): JsonResponse
    {
        $data = $request->safe()->only(['name', 'username', 'email', 'password']);

        PendingRegistration::query()->updateOrCreate(
            ['email' => $data['email']],
            [
                'name' => $data['name'],
                'username' => $data['username'],
                'password' => $data['password'],
                'device_name' => $request->validated('device_name'),
            ],
        );

        try {
            $codes->send($data['email'], EmailCodes::VERIFY);
        } catch (ApiException $e) {
            // A code went out a moment ago (for example "Daftar" was tapped twice): that one still
            // works. Too many codes in an hour is something the person has to be told.
            if ($e->errorCode() !== 'CODE_COOLDOWN') {
                throw $e;
            }
        } catch (Throwable $e) {
            // The mail server is down. The app offers "send the code again".
            report($e);
        }

        return response()->json([
            'data' => [
                'email' => $data['email'],
                'resend_after_seconds' => (int) config('verification.resend_after_seconds'),
            ],
        ], 202);
    }

    /**
     * Confirm registration
     *
     * Checks the code from the email. If it is right, the account is made (with the email already verified) and the user is signed in. Send the token as `Authorization: Bearer <token>`.
     *
     * @unauthenticated
     *
     * @bodyParam email string required The address the code was sent to. Example: fauzan@example.com
     * @bodyParam code string required The 6-digit code. Example: 482910
     * @bodyParam device_name string A label for this device, shown with the token. Example: Pixel 8
     *
     * @response 201 {"data":{"token":"1|abcdef123456","token_type":"Bearer","user":{"id":1,"name":"Muhammad Fauzan","username":"fauzan_ngopi","email":"fauzan@example.com","email_verified":true,"role":"user","total_points":0,"total_checkins":0,"created_at":"2026-11-03T10:00:00+00:00"}}}
     * @response 409 {"message":"Username atau email ini baru saja dipakai orang lain. Daftar lagi dengan data yang lain.","code":"REGISTRATION_CONFLICT"}
     * @response 422 {"message":"Kode salah atau sudah kedaluwarsa.","code":"INVALID_CODE"}
     */
    public function confirm(ConfirmRegistrationRequest $request, EmailCodes $codes): JsonResponse
    {
        $email = $request->validated('email');

        $pending = PendingRegistration::query()->where('email', $email)->first();

        if ($pending === null || ! $codes->check($email, EmailCodes::VERIFY, $request->validated('code'))) {
            throw new ApiException('Kode salah atau sudah kedaluwarsa.', 'INVALID_CODE', 422);
        }

        // Somebody else may have taken the username or email while this one was waiting.
        $conflict = new ApiException(
            'Username atau email ini baru saja dipakai orang lain. Daftar lagi dengan data yang lain.',
            'REGISTRATION_CONFLICT',
            409,
        );

        if (User::query()->where('email', $pending->email)->orWhere('username', $pending->username)->exists()) {
            $pending->delete();

            throw $conflict;
        }

        try {
            $user = DB::transaction(function () use ($pending) {
                $user = new User([
                    'name' => $pending->name,
                    'username' => $pending->username,
                    'email' => $pending->email,
                    // Already hashed; the model keeps a hash as it is.
                    'password' => $pending->password,
                ]);

                // The code was just proven, so the email is verified from the start.
                $user->email_verified_at = now();
                $user->save();

                $pending->delete();

                return $user;
            });
        } catch (UniqueConstraintViolationException) {
            $pending->delete();

            throw $conflict;
        }

        $deviceName = $request->validated('device_name') ?: $pending->device_name;

        return response()->json([
            'data' => [
                'token' => $user->createToken($deviceName ?: 'mobile')->plainTextToken,
                'token_type' => 'Bearer',
                'user' => MeResource::make($user)->resolve(),
            ],
        ], 201);
    }

    /**
     * Send the registration code again
     *
     * Emails a new code for a sign-up that is waiting for its code. The old code stops working. Wait at least a minute between requests. The answer is the same whether or not there is such a sign-up.
     *
     * @unauthenticated
     *
     * @bodyParam email string required Example: fauzan@example.com
     *
     * @response 204
     * @response 429 {"message":"Tunggu sebentar sebelum meminta kode baru.","code":"CODE_COOLDOWN"}
     */
    public function resend(ResendRegistrationCodeRequest $request, EmailCodes $codes): Response
    {
        $email = $request->validated('email');

        if (PendingRegistration::query()->where('email', $email)->exists()) {
            try {
                $codes->send($email, EmailCodes::VERIFY);
            } catch (ApiException $e) {
                throw $e;
            } catch (Throwable $e) {
                report($e);
            }
        }

        return response()->noContent();
    }
}
