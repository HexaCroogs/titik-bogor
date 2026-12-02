<?php

namespace App\Http\Controllers\Api\V1;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Requests\Auth\RegisterRequest;
use App\Http\Resources\MeResource;
use App\Models\User;
use App\Services\Auth\EmailCodes;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Hash;
use Throwable;

/**
 * @group Authentication
 */
class AuthController extends Controller
{
    /**
     * A real hash of nothing in particular. Checked when the email is unknown, so the answer
     * takes as long as for a wrong password and the timing does not say which emails exist.
     */
    private const UNKNOWN_USER_HASH = '$2y$12$PymUga2BeIXt0j5kNJuVC.qb5wzkpFJc3POZqH3V/JjoG0S7oCbxW';

    /**
     * Register
     *
     * Creates an account, signs the user in, and emails a 6-digit code to verify the address (see "Verify my email"). Until the email is verified the user can look around, but cannot check in or write reviews. Usernames and emails are stored in lowercase.
     *
     * @unauthenticated
     *
     * @bodyParam name string required The user's full name. Example: Muhammad Fauzan
     * @bodyParam username string required Lowercase letters, numbers and underscores, 3-20 characters. Example: fauzan_ngopi
     * @bodyParam email string required Must be unique. Example: fauzan@example.com
     * @bodyParam password string required At least 8 characters, with letters and numbers. Example: secret-pass-123
     * @bodyParam device_name string A label for this device, shown with the token. Example: Pixel 8
     *
     * @response 201 {"data":{"token":"1|abcdef123456","token_type":"Bearer","user":{"id":1,"name":"Muhammad Fauzan","username":"fauzan_ngopi","email":"fauzan@example.com","email_verified":false,"role":"user","total_points":0,"total_checkins":0,"created_at":"2026-11-03T10:00:00+00:00"}}}
     * @response 422 {"message":"Data yang dikirim tidak valid.","code":"VALIDATION_FAILED","errors":{"username":["Username ini sudah dipakai."]}}
     * @response 429 {"message":"Terlalu banyak percobaan. Coba lagi nanti.","code":"TOO_MANY_REQUESTS"}
     */
    public function register(RegisterRequest $request, EmailCodes $codes): JsonResponse
    {
        $user = User::create($request->safe()->only(['name', 'username', 'email', 'password']));

        try {
            $codes->send($user->email, EmailCodes::VERIFY);
        } catch (Throwable $e) {
            // Signing up must work even when the mail server is down. The app offers "send the code again".
            report($e);
        }

        return $this->tokenResponse($user, $request->validated('device_name'), 201);
    }

    /**
     * Log in
     *
     * Exchanges an email and password for an API token. Send the token as `Authorization: Bearer <token>`.
     *
     * @unauthenticated
     *
     * @bodyParam email string required Example: fauzan@example.com
     * @bodyParam password string required Example: secret-pass-123
     * @bodyParam device_name string A label for this device, shown with the token. Example: Pixel 8
     *
     * @response 200 {"data":{"token":"2|abcdef123456","token_type":"Bearer","user":{"id":1,"name":"Muhammad Fauzan","username":"fauzan_ngopi","email":"fauzan@example.com","email_verified":false,"role":"user","total_points":0,"total_checkins":0,"created_at":"2026-11-03T10:00:00+00:00"}}}
     * @response 401 {"message":"Email atau password salah.","code":"INVALID_CREDENTIALS"}
     * @response 403 {"message":"Akun ini dinonaktifkan.","code":"ACCOUNT_DISABLED"}
     * @response 429 {"message":"Terlalu banyak percobaan. Coba lagi nanti.","code":"TOO_MANY_REQUESTS"}
     */
    public function login(LoginRequest $request): JsonResponse
    {
        $user = User::where('email', $request->validated('email'))->first();

        // Same error, and the same time, for "unknown email" and "wrong password" on purpose.
        $passwordMatches = Hash::check($request->validated('password'), $user->password ?? self::UNKNOWN_USER_HASH);

        if (! $user || ! $passwordMatches) {
            throw new ApiException('Email atau password salah.', 'INVALID_CREDENTIALS', 401);
        }

        if (! $user->is_active) {
            throw new ApiException('Akun ini dinonaktifkan.', 'ACCOUNT_DISABLED', 403);
        }

        return $this->tokenResponse($user, $request->validated('device_name'), 200);
    }

    /**
     * Log out
     *
     * Revokes the token used for this request (this device only). Returns `204 No Content`.
     *
     * @authenticated
     *
     * @response 401 {"message":"Kamu belum masuk. Silakan masuk dulu.","code":"UNAUTHENTICATED"}
     */
    public function logout(Request $request): Response
    {
        // Revokes only the token used for this request (this device).
        $request->user()->currentAccessToken()->delete();

        return response()->noContent();
    }

    private function tokenResponse(User $user, ?string $deviceName, int $status): JsonResponse
    {
        $token = $user->createToken($deviceName ?: 'mobile')->plainTextToken;

        return response()->json([
            'data' => [
                'token' => $token,
                'token_type' => 'Bearer',
                'user' => MeResource::make($user)->resolve(),
            ],
        ], $status);
    }
}
