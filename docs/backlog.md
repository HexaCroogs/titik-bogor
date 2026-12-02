# Backlog

Things we decided to do later, or noticed along the way. Move an item to done by deleting it and mentioning it in the pull request.

## Next up

| Item | Why | Planned |
|---|---|---|
| Makes the route feel dynamic at no extra cost | Step 31 |
| Marker clustering (client-side, as in the brief) | A zoomed-out map has hundreds of overlapping pins | After Step 31 |

## Decided: not now

| Item | Why | When |
|---|---|---|
| Voice and step-by-step turn-by-turn navigation inside the app | A large feature of its own. "Buka di Google Maps" covers it | Maybe later |
| Device push tokens, notifications | Needs Firebase | Milestone 7 |

## Before release (Milestone 9)
.
- A page with credits (OpenStreetMap contributors, routing provider).
- Check `android:allowBackup`, the INTERNET permission and other release settings.
- Deployment (Step 52): set TRUSTED_PROXIES behind a reverse proxy, or every rate limit sees only the proxy's address. Run `php artisan security:check` on the server; it must pass.
- API docs (public/docs) are public on purpose; regenerate them with `php artisan scribe:generate` after changing endpoints.
- Registering tells whether an email or username is already taken (422). Accepted for now.
- Not done: Larastan/PHPStan in CI (the brief suggests it) and 2FA for admins (post-MVP in the brief).
- Merge the weekly Dependabot PRs; the Security workflow runs `composer audit` every Monday.

## Smaller items

- Password reset by email and email verification (needs a mail provider).
- Avatar upload (needs a file storage decision).
- "Open now" badge: needs a real parser for the OpenStreetMap opening hours (only about 10 places have hours).
- Show times in the admin panel in Asia/Jakarta instead of UTC.
- Review the 76 places flagged `needs_review` in `backend/database/data/cafes.csv`, then run `php artisan cafes:import --update`.
- Give the 7 unnamed places a name in the admin panel, then make them visible.
- The README setup uses port 8000; on Windows machines where ports 8000-8010 are reserved, use `php artisan serve --port=9000`.
- Run `flutter analyze` and `flutter test` before every push: CI fails on any analyzer message, even informational ones.
- Keep the screen awake while following a route (needs a wake-lock package); today the phone may dim during a long trip.
- Follow-mode extras: rotate the map to the heading, and a "recenter" animation instead of a jump.
- Tune the check-in rules (100 m radius, 100 m accuracy cap) with real-device tests in Bogor; consider allowing `distance - accuracy <= radius` with a cap.
- First-visit bonus or per-category points: open in the brief, not built.
- Flag impossible travel (two check-ins too far apart in too little time) for admin review (post-MVP in the brief).
- Success screen extras from the design: "Badge baru" card and "Peringkat kamu" card, and the "Lihat badge" button (arrive with Milestone 5).
- Check-in history: infinite scroll instead of the "Muat lebih banyak" button.
- Real-device tuning of the check-in rules (radius, accuracy cap, timeout of the GPS reading) in Bogor.
- Monthly leaderboard ("Bulan ini") from the design: not in the brief, so only the all-time board exists.
- Admin screens (Filament) to edit badges (names, thresholds, switching on and off).
- Leaderboard decision to revisit: users who never reached 1 point and admins are hidden.
- Reviews: decide whether a review should earn points (the brief leaves it open). Today a review earns none.
- Rating sort: weight the average by the number of reviews (a Bayesian average) once there are enough reviews, so one 5-star review does not beat 40 reviews averaging 4.8.
- Badges "Raja Warmindo" and "Pemburu Jajanan" are switched off (the dataset has one warmindo, and "lainnya" is a catch-all). Switch them on again (set `is_active` on the badge) when there are enough places.
- Hidden reviews: the author still sees a hidden review as their own. Tell them when it was hidden, together with the admin moderation in Milestone 8.
- Review writes use `throttle:10,1` (set in `config/reviews.php`). Move it to a named limiter next to the other limiters.
- After a review is written, edited or deleted, the explore list reloads from page 1 so its cards show the new rating. Patch the one card in place instead.
- The review form counts characters as the user sees them, and the server counts code points, so a text full of emoji can pass the form and be refused by the server. The form then says the text is too long.
- Routing: OpenRouteService has already changed its address once (api.openrouteservice.org was removed on 24 November 2026). Watch its announcements (ask.openrouteservice.org, section Announcements), and add a scheduled check that asks the provider for one test route, so a change is noticed before a user hits it.
- Routing quota: the free key allows about 2,000 directions requests a day. It is now managed at account.heigit.org.
- Notifications are created inside the request that causes them. When push arrives (Step 42), send the push from a queued job so the request does not wait for it.
- Notification titles and texts are fixed Indonesian strings in `app/Notifications`. Move them to translation files if the app gets more than one language.
- Tell a user when they are overtaken on the leaderboard? Not in the brief; the inbox only reports rank improvements.
- The bell count refreshes when the app returns to the foreground and after the user's own actions. When push arrives (Step 42), refresh it when a push is received too.
- Notifications cannot be deleted or swiped away yet; the inbox only grows. Add that together with the server-side cleanup of old ones.
- Pushes show in the system tray only while the app is closed or in the background. While it's open, the bell updates silently, so a check-in doesn't get a second popup on top of the badge toast.
- The notification permission is asked right after sign-in. A friendlier moment (after the first check-in) is not done yet.
- iOS push needs an Apple developer account and an APNs key in Firebase. Not done, Android only.
- google-services.json is not in git. A fresh clone must copy it in before flutter run.
- Pushes use Android's default channel. A custom channel with higher importance (pop-up banners) needs native code.
- "Online now" means the app asked the server for something in the last 5 minutes. A user reading a screen without a request shows as offline after that. Add a heartbeat only if real use shows it matters.
- The admin log is written by observers, so it only sees changes made through Eloquent models (the panel). Raw SQL and cafes:import are not logged, on purpose.
- Dashboard numbers are computed live on each load and refresh every 30 to 60 seconds. If the data grows large, cache them.
- Move the other admin-panel times to Jakarta, as the new screens already are.
- Admin: removing a check-in does not notify the user, and a review stays even if its only check-in was removed.
- Admin: roles and passwords can only be changed in the database; admin accounts cannot be blocked or deleted from the panel.
- Announcements: sent immediately to every active account (no draft, schedule or audience choice); tapping one only opens the inbox.
- Reviews: the author is not told when an admin hides or deletes their review.
- Retention (config/retention.php, run nightly by data:prune): read notifications are deleted 90 days after reading, push tokens unseen for 60 days are deleted, check-in coordinates older than 90 days are rounded to 2 decimals (about 1 km).
- Notifications still cannot be deleted or swiped away by the user; only the nightly cleanup removes them
- Check whether badge names/descriptions and category names in the database are all Indonesian
- Admin panel stays English on purpose (Filament's built-in labels); revisit only if non-English-speaking staff join
- API docs (Scribe) text is English; only the example responses were translated
- Show routing usage (routing:check) as a card on the admin dashboard.
- Watch the Geoapify dashboard (3,000 credits a day); the key ships inside the app.
- Before a public Play Store release, move the API from the free DuckDNS name to a domain of your own (docs/deployment.md, "Change the domain"), then rebuild the app.
- Switch on push notifications on the server: copy the Firebase credentials file there and set PUSH_ENABLED=true (docs/deployment.md, "Switch on push notifications").
- Copy database backups off the server regularly (scp), and add a free uptime monitor on https://YOUR-DOMAIN/up.
Dependabot for the Docker base images (php:8.3-fpm-alpine, caddy:2, postgis), and update Scribe's docs locally and commit public/docs, since the server image has no Scribe.
- Check whether the Biznet portal offers server snapshots or backups, and what they cost.
