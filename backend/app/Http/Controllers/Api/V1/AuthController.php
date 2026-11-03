<?php

namespace App\Http\Controllers\Api\V1;

use App\Exceptions\ApiException;
use App\Http\Controllers\Controller;
use App\Http\Requests\Auth\LoginRequest;
use App\Http\Requests\Auth\RegisterRequest;
use App\Http\Resources\MeResource;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    public function register(RegisterRequest $request): JsonResponse
    {
        $user = User::create($request->safe()->only(['name', 'username', 'email', 'password']));

        return $this->tokenResponse($user, $request->validated('device_name'), 201);
    }

    public function login(LoginRequest $request): JsonResponse
    {
        $user = User::where('email', $request->validated('email'))->first();

        // Same error for "unknown email" and "wrong password" on purpose.
        if (! $user || ! Hash::check($request->validated('password'), $user->password)) {
            throw new ApiException('The email or password is incorrect.', 'INVALID_CREDENTIALS', 401);
        }

        if (! $user->is_active) {
            throw new ApiException('This account has been disabled.', 'ACCOUNT_DISABLED', 403);
        }

        return $this->tokenResponse($user, $request->validated('device_name'), 200);
    }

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
