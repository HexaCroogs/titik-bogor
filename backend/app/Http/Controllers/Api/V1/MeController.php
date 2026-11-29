<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Me\DeleteAccountRequest;
use App\Http\Requests\Me\UpdatePasswordRequest;
use App\Http\Requests\Me\UpdateProfileRequest;
use App\Http\Resources\MeResource;
use App\Services\Reviews\ReviewService;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;

/**
 * @group Profile
 *
 * @authenticated
 */
class MeController extends Controller
{
    /**
     * Get my profile
     *
     * Returns the signed-in user's own account.
     *
     * @response 200 {"data":{"id":1,"name":"Muhammad Fauzan","username":"fauzan_ngopi","email":"fauzan@example.com","role":"user","total_points":27,"total_checkins":4,"created_at":"2026-11-03T10:00:00+00:00"}}
     * @response 401 {"message":"Unauthenticated.","code":"UNAUTHENTICATED"}
     * @response 403 {"message":"This account has been disabled.","code":"ACCOUNT_DISABLED"}
     */
    public function show(Request $request): MeResource
    {
        return MeResource::make($request->user());
    }

    /**
     * Update my profile
     *
     * Changes the name and/or username. Email, role and points cannot be changed here.
     *
     * @bodyParam name string The user's full name. Example: Muhammad Fauzan
     * @bodyParam username string Lowercase letters, numbers and underscores, 3-20 characters. Example: fauzan_ngopi
     *
     * @response 200 {"data":{"id":1,"name":"Muhammad Fauzan","username":"fauzan_ngopi","email":"fauzan@example.com","role":"user","total_points":27,"total_checkins":4,"created_at":"2026-11-03T10:00:00+00:00"}}
     * @response 422 {"message":"The given data was invalid.","code":"VALIDATION_FAILED","errors":{"username":["The username has already been taken."]}}
     */
    public function update(UpdateProfileRequest $request): MeResource
    {
        $user = $request->user();
        $user->update($request->validated());

        return MeResource::make($user);
    }

    /**
     * Change my password
     *
     * Signs out every other device; the device that made the request stays signed in. Returns `204 No Content`.
     *
     * @bodyParam current_password string required Example: secret-pass-123
     * @bodyParam password string required At least 8 characters, with letters and numbers, different from the current one. Example: brand-new-pass-1
     *
     * @response 422 {"message":"The given data was invalid.","code":"VALIDATION_FAILED","errors":{"current_password":["The password is incorrect."]}}
     * @response 429 {"message":"Too Many Attempts.","code":"TOO_MANY_REQUESTS"}
     */
    public function updatePassword(UpdatePasswordRequest $request): Response
    {
        $user = $request->user();
        $user->update(['password' => $request->validated('password')]);

        // Sign out every other device; keep the one used for this request.
        $user->tokens()
            ->whereKeyNot($user->currentAccessToken()->getKey())
            ->delete();

        return response()->noContent();
    }

    /**
     * Delete my account
     *
     * Permanently deletes the account, all of its tokens, its reviews (the rating of each reviewed place is recalculated) and its notifications. Returns `204 No Content`.
     *
     * @bodyParam password string required The current password, as confirmation. Example: secret-pass-123
     *
     * @response 422 {"message":"The given data was invalid.","code":"VALIDATION_FAILED","errors":{"password":["The password is incorrect."]}}
     */
    public function destroy(DeleteAccountRequest $request, ReviewService $reviews): Response
    {
        $user = $request->user();

        DB::transaction(function () use ($user, $reviews) {
            // Sanctum tokens have no foreign key, so remove them explicitly.
            $user->tokens()->delete();

            // Take the reviews out first, so each cafe's rating is recalculated without them.
            $reviews->removeAllFor($user);

            // Notifications point at the user without a foreign key, so remove them explicitly.
            $user->notifications()->delete();

            $user->delete();
        });

        return response()->noContent();
    }
}
