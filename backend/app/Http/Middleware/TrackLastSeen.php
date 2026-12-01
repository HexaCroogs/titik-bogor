<?php

namespace App\Http\Middleware;

use App\Models\User;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Remembers when a signed-in user last used the app, for "users online" on the admin
 * dashboard. It writes at most once per `admin.last_seen_every_seconds` per user.
 */
class TrackLastSeen
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if ($user instanceof User && $this->isDue($user)) {
            // A plain query: no model events, and `updated_at` stays what it was.
            User::query()->whereKey($user->getKey())->toBase()->update([
                'last_seen_at' => now()->utc()->format('Y-m-d H:i:s.u'),
            ]);
        }

        return $next($request);
    }

    private function isDue(User $user): bool
    {
        $seen = $user->last_seen_at;

        return $seen === null
            || $seen->lt(now()->subSeconds((int) config('admin.last_seen_every_seconds')));
    }
}
