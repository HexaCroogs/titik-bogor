<?php

namespace App\Events;

use App\Models\CheckIn;
use Illuminate\Foundation\Events\Dispatchable;

class CheckInCompleted
{
    use Dispatchable;

    public function __construct(public readonly CheckIn $checkIn)
    {
        //
    }
}
