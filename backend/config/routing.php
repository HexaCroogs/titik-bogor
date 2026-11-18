<?php

return [
    'openrouteservice' => [
        'key' => env('ORS_API_KEY'),
        'base_url' => env('ORS_BASE_URL', 'https://api.openrouteservice.org'),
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

    'attribution' => 'openrouteservice.org | © OpenStreetMap contributors',
];
