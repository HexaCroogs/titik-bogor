<?php

namespace App\Support;

use Illuminate\Validation\Rule;

final class UsernameRules
{
    /**
     * Validation rules for a username (lowercase letters, digits, underscore).
     *
     * @return array<int, mixed>
     */
    public static function make(?int $ignoreUserId = null): array
    {
        return [
            'string',
            'min:3',
            'max:20',
            'regex:/^[a-z0-9_]+$/',
            'not_in:admin,administrator,root,support,titik_bogor',
            Rule::unique('users', 'username')->ignore($ignoreUserId),
        ];
    }
}
