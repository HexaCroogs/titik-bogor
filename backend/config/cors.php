<?php

return [
    // Cross-origin rules matter only to browsers. The mobile app is not a browser and sends a
    // token in a header, so no website needs to call the API. By default no origin is allowed;
    // list one in CORS_ALLOWED_ORIGINS (comma-separated) if a website ever has to.
    'paths' => ['api/*'],

    'allowed_methods' => ['*'],

    'allowed_origins' => array_values(array_filter(array_map('trim', explode(',', (string) env('CORS_ALLOWED_ORIGINS', ''))))),

    'allowed_origins_patterns' => [],

    'allowed_headers' => ['*'],

    'exposed_headers' => [],

    'max_age' => 0,

    // The API uses tokens, not cookies, so credentials are never needed.
    'supports_credentials' => false,
];
