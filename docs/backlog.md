# Backlog

Things we decided to do later, or noticed along the way. Move an item to done by deleting it and mentioning it in the pull request.

## Next up

| Item | Why | Planned |
|---|---|---|
| Route preview inside the app: route line from the user to the cafe, camera fits the route, distance and time, walking or driving. Calculated by our backend through OpenRouteService (free plan) | Wanted by the project owner; not in the brief | Step 30 |
| Live route following: moving blue dot, the route shrinks as the user advances (trimmed on the phone, no server call), recalculated when the user leaves the route | Makes the route feel dynamic at no extra cost | Step 31 |
| Marker clustering (client-side, as in the brief) | A zoomed-out map has hundreds of overlapping pins | After Step 31 |

## Decided: not now

| Item | Why | When |
|---|---|---|
| Voice and step-by-step turn-by-turn navigation inside the app | A large feature of its own. "Buka di Google Maps" covers it | Maybe later |
| Rating filter on the explore screen (FR-MAP-4) | Every rating is 0 until reviews exist, so it would hide everything | Milestone 6 |
| Points box ("+10") on the cafe detail | The points value should come from the server | Milestone 4 |
| Check-in button on the cafe detail | Check-in does not exist yet | Milestone 4 |
| Reviews list and "Tulis ulasan" on the cafe detail | Reviews do not exist yet | Milestone 6 |
| Peringkat and Badge tabs in the bottom bar | Leaderboard and badges do not exist yet | Milestone 5 |
| Device push tokens, notifications | Needs Firebase | Milestone 7 |

## Before release (Milestone 9)

- Switch map tiles from OpenStreetMap's public servers to a tile provider with a key (`TILE_URL_TEMPLATE`), and add its credit (`TILE_ATTRIBUTION`).
- Check the routing provider's free quota against real usage (OpenRouteService: about 2,000 directions requests a day, shared by all users). Switch provider or self-host if needed; the backend hides the provider from the app.
- Review the public API documentation (`backend/public/docs`) before exposing it.
- A page with credits (OpenStreetMap contributors, routing provider).
- Check `android:allowBackup`, the INTERNET permission and other release settings.

## Smaller items

- Translate server error messages (validation errors, "email or password is incorrect") into Indonesian. Today they are English.
- Password reset by email and email verification (needs a mail provider).
- Avatar upload (needs a file storage decision).
- "Open now" badge: needs a real parser for the OpenStreetMap opening hours (only about 10 places have hours).
- Show times in the admin panel in Asia/Jakarta instead of UTC.
- Review the 76 places flagged `needs_review` in `backend/database/data/cafes.csv`, then run `php artisan cafes:import --update`.
- Give the 7 unnamed places a name in the admin panel, then make them visible.
- The README setup uses port 8000; on Windows machines where ports 8000-8010 are reserved, use `php artisan serve --port=9000`.
- Run `flutter analyze` and `flutter test` before every push: CI fails on any analyzer message, even informational ones.
