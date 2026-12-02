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

    // Sign-up checks that the email's domain really receives mail (so "a@asdf.xyz" is refused).
    // Needs working DNS on the server. Set EMAIL_DNS_CHECK=false in .env to switch it off.
    // Off while running tests, which have no network.
    'check_dns' => (bool) env('EMAIL_DNS_CHECK', env('APP_ENV') !== 'testing'),

    // A sign-up that was never confirmed with its code is forgotten after this many hours.
    'pending_registration_hours' => 24,

    // Accounts that never verified their email are deleted after this many days
    // (php artisan accounts:prune-unverified, scheduled daily).
    'unverified_account_days' => 7,

];
