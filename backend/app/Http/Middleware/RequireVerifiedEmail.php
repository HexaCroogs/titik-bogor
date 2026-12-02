<?php

namespace App\Http\Middleware;

use App\Exceptions\ApiException;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Check-ins and reviews are for people who proved their email address. Browsing is not.
 * Admin accounts are made on the server on purpose, so they are not asked.
 */
class RequireVerifiedEmail
{
    public function handle(Request $request, Closure $next): Response
    {
        $user = $request->user();

        if ($user && ! $user->isAdmin() && ! $user->hasVerifiedEmail()) {
            throw new ApiException('Verifikasi emailmu dulu.', 'EMAIL_NOT_VERIFIED', 403);
        }

        return $next($request);
    }
}
