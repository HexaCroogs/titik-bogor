<?php

return [
    // The longest headline and text of an announcement, in characters. Short on purpose:
    // they also show on the phone's lock screen when push is on.
    'title_max' => 60,
    'body_max' => 240,

    // How many people one queue job puts the announcement in front of.
    'chunk_size' => 200,
];
