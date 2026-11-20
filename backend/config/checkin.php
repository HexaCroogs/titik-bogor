<?php

return [
    // How close the user must be to the cafe, in meters.
    'radius_m' => (int) env('CHECKIN_RADIUS_M', 100),

    // Points for one check-in.
    'points' => (int) env('CHECKIN_POINTS', 10),

    // A GPS reading worse than this (accuracy radius in meters) is refused.
    'max_accuracy_m' => 100,

    // How old, and how far in the future, the reading's timestamp may be.
    // A little slack covers phone clocks that are slightly off.
    'max_age_seconds' => 120,
    'max_future_seconds' => 60,

    // "One check-in per cafe per day" is counted in this timezone.
    'timezone' => 'Asia/Jakarta',

    // Android can tell us a location was faked. Fakers can hide it, so by
    // default it is only recorded. Set to true to refuse flagged readings.
    'reject_mock_locations' => (bool) env('CHECKIN_REJECT_MOCK', false),
];
