<?php

namespace App\Support;

use Illuminate\Http\JsonResponse;

final class ApiError
{
    /**
     * Build the standard error envelope.
     *
     * @param  array<string, mixed>  $errors  Field-level validation errors.
     * @param  array<string, mixed>  $details  Extra machine-readable context.
     * @param  array<string, string>  $headers
     */
    public static function response(
        string $message,
        string $code,
        int $status,
        array $errors = [],
        array $details = [],
        array $headers = [],
    ): JsonResponse {
        $body = ['message' => $message, 'code' => $code];

        if ($errors !== []) {
            $body['errors'] = $errors;
        }

        if ($details !== []) {
            $body['details'] = $details;
        }

        return response()->json($body, $status, $headers);
    }
}
