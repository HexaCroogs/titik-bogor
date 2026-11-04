<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use Illuminate\Http\JsonResponse;

/**
 * @group Health
 */
class HealthController extends Controller
{
    /**
     * Health check
     *
     * Returns `ok` while the API is running. Public, and safe to poll.
     *
     * @unauthenticated
     *
     * @response 200 {"data":{"status":"ok"}}
     */
    public function __invoke(): JsonResponse
    {
        return response()->json([
            'data' => ['status' => 'ok'],
        ]);
    }
}
