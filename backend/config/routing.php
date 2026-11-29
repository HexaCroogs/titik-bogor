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

    'attribution' => "openrouteservice.org | \u{00A9} OpenStreetMap contributors",
];
