<?php

return [
    // Push notifications through Firebase Cloud Messaging. Off until the Firebase
    // credentials file is in place (see FIREBASE_CREDENTIALS in .env), so a computer
    // without Firebase never tries to send anything.
    'enabled' => (bool) env('PUSH_ENABLED', false),
];
