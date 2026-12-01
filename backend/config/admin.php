<?php

return [
    // A user counts as "online" when the app asked the server for something in this many minutes.
    'online_minutes' => 5,

    // The app is not asked "are you there?": "last seen" is saved on the user's own requests,
    // at most once in this many seconds, so a busy user costs one small write a minute.
    'last_seen_every_seconds' => 60,

    // "Today" and the days on the dashboard follow this clock, not UTC.
    'timezone' => 'Asia/Jakarta',
];
