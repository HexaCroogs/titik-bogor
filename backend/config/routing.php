<?php

return [
    'openrouteservice' => [
        'key' => env('ORS_API_KEY'),
        // The provider moved here from api.openrouteservice.org, which was removed on
        // 24 November 2026. Requests go to {base_url}/v2/directions/{profile}/geojson.
        'base_url' => env('ORS_BASE_URL', 'https://api.heigit.org/openrouteservice'),
        'timeout' => 10,
    ],

    // Our travel modes and the provider profile behind each one.
    'profiles' => [
        'walking' => 'foot-walking',
        'driving' => 'driving-car',
    ],

    // Beyond this straight-line distance, walking directions are refused.
    'walking_max_m' => 10000,

    // The same trip asked again within this time is answered from the cache.
    'cache_seconds' => 300,

    // Our own guard in front of the provider's free quota (2,000 directions a day and 40 a
    // minute for all users together). Trips answered from the cache do not count.
    'limits' => [
        'per_minute' => 35,
        'per_day' => 1900,
        // `routing:check` complains when this share of the day's allowance is used.
        'warn_at' => 0.8,
    ],

    // How long we stop asking the provider after it refuses us: too many requests per minute
    // (429), or the daily quota / the key is refused (403).
    'cooldown_seconds' => [
        'rate_limited' => 60,
        'quota_exceeded' => 1800,
    ],

    'attribution' => "openrouteservice.org | \u{00A9} OpenStreetMap contributors",
];
