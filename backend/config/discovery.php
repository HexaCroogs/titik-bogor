<?php

return [
    // GET /cafes/nearby
    'nearby' => [
        'default_radius_m' => 3000,
        'max_radius_m' => 20000,
        'limit' => 50,
    ],

    // GET /cafes
    'per_page' => [
        'default' => 20,
        'max' => 50,
    ],
];
