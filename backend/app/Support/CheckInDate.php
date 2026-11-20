<?php

namespace App\Support;

final class CheckInDate
{
    /** Today's date (Y-m-d) in the timezone that decides "one check-in per day". */
    public static function today(): string
    {
        return now(config('checkin.timezone'))->toDateString();
    }
}
