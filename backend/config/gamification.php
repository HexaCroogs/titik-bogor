<?php

return [
    'leaderboard' => [
        // How many players the board shows.
        'size' => 50,

        // The board is remembered for this long (and cleared by every check-in).
        // 0 turns the cache off.
        'cache_seconds' => 30,
    ],

    // What counts as a "night" check-in, in the check-in timezone:
    // from 19:00 up to, but not including, 05:00.
    'night' => [
        'from_hour' => 19,
        'until_hour' => 5,
    ],
];
