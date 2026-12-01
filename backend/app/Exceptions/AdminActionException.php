<?php

namespace App\Exceptions;

use RuntimeException;

/** An admin asked for something the admin panel does not allow. The message is shown to them as is. */
class AdminActionException extends RuntimeException
{
    //
}
