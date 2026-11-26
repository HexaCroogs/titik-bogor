<?php

return [
    // The longest review text, in characters.
    'comment_max' => 500,

    'per_page' => [
        'default' => 20,
        'max' => 50,
    ],

    // Writing, editing and deleting reviews, per user.
    'writes_per_minute' => 10,
];
