<?php

return [
    // How long data is kept. The `data:prune` command (run every night) applies these.

    // Read notifications are deleted this many days after they were read. Unread ones stay.
    'read_notifications_days' => 90,

    // A phone that has not told the server it exists for this long no longer gets pushes.
    // The app registers its phone every time it starts, so an active phone comes back.
    'device_token_days' => 60,

    // The exact position of a check-in (what the phone reported) is only needed to check the
    // visit and to look into cheating. After this many days it is rounded, so it no longer
    // shows where the user stood. The distance and the cafe stay.
    'check_in_coordinates_days' => 90,

    // Two decimals is about 1 km: the neighbourhood, not the building.
    'coordinate_decimals' => 2,
];
