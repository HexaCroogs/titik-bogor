<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\Me\DeleteAccountRequest;
use App\Http\Requests\Me\UpdatePasswordRequest;
use App\Http\Requests\Me\UpdateProfileRequest;
use App\Http\Resources\MeResource;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;

class MeController extends Controller
{
    public function show(Request $request): MeResource
    {
        return MeResource::make($request->user());
    }

    public function update(UpdateProfileRequest $request): MeResource
    {
        $user = $request->user();
        $user->update($request->validated());

        return MeResource::make($user);
    }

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

    public function destroy(DeleteAccountRequest $request): Response
    {
        $user = $request->user();

        DB::transaction(function () use ($user) {
            // Sanctum tokens have no foreign key, so remove them explicitly.
            $user->tokens()->delete();
            $user->delete();
        });

        return response()->noContent();
    }
}
