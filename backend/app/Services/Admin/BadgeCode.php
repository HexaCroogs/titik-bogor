<?php

namespace App\Services\Admin;

use App\Models\Badge;
use Illuminate\Support\Str;

/**
 * The short, fixed name a badge goes by in the database (for example "night_owl"). Admins
 * never type it: it is made from the badge's name once, and never changes afterwards.
 */
final class BadgeCode
{
    private const MAX_LENGTH = 40;

    public static function forName(string $name): string
    {
        $base = Str::limit(Str::slug($name, '_'), self::MAX_LENGTH, '');

        // A name made only of emoji or symbols leaves nothing to build a code from.
        if ($base === '') {
            $base = 'badge';
        }

        $code = $base;
        $number = 2;

        while (Badge::query()->where('code', $code)->exists()) {
            $suffix = '_'.$number++;
            $code = Str::limit($base, self::MAX_LENGTH - strlen($suffix), '').$suffix;
        }

        return $code;
    }
}
