<?php

return [
    'per_page' => [
        'default' => 20,
        'max' => 50,
    ],

    // A rank notification is sent when the user reaches one of these groups for
    // the first time, or a better one: #1, the top 10, the top 50. A move of one
    // place inside a group is not worth a notification.
    'rank_milestones' => [1, 10, 50],
];
