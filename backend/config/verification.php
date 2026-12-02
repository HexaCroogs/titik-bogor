<?php

/*
| The 6-digit codes the app emails for "verify my email" and "I forgot my password".
*/
return [

    // How long a code works, in minutes.
    'ttl_minutes' => 15,

    // Wrong guesses allowed per code. After that the code is dead and a new one is needed.
    'max_attempts' => 5,

    // Seconds to wait before another code can be sent to the same address.
    'resend_after_seconds' => 60,

    // Codes sent to one address per hour (for each purpose). Together with the guess limit this
    // keeps guessing a code from being worth anybody's time.
    'max_codes_per_hour' => 5,

];
