# Project Brief: Bogor Cafe Discovery & Check-In Platform

> **Status:** Draft v0.1 — planning phase. No implementation has started.
> **Purpose:** Primary development reference for scope, architecture, data model, API, workflows, security, and milestones.
> **Convention:** Items marked **(Proposed)** are my recommendations and need your confirmation. Items marked **(Open)** are unresolved questions listed in [Section 15](#15-open-questions--missing-requirements).

---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Goals and Objectives](#2-goals-and-objectives)
3. [Scope](#3-scope)
4. [Functional Requirements](#4-functional-requirements)
5. [Non-Functional Requirements](#5-non-functional-requirements)
6. [System Architecture](#6-system-architecture)
7. [Database Design](#7-database-design)
8. [API Structure](#8-api-structure)
9. [Roles and Authorization](#9-roles-and-authorization)
10. [Main Workflows](#10-main-workflows)
11. [Geospatial Implementation Strategy](#11-geospatial-implementation-strategy)
12. [Security Considerations](#12-security-considerations)
13. [Repository, Git, and Environment Practices](#13-repository-git-and-environment-practices)
14. [Milestones and Priorities](#14-milestones-and-priorities)
15. [Open Questions / Missing Requirements](#15-open-questions--missing-requirements)
16. [Technical Challenges and Risks](#16-technical-challenges-and-risks)
17. [Testing and Quality Strategy](#17-testing-and-quality-strategy)
18. [External Resources and Handoff Points](#18-external-resources-and-handoff-points)

---

## 1. Project Overview

A mobile cafe discovery platform focused on **Bogor, Indonesia**. Users find cafes on a map, physically visit them, **check in** (validated server-side by distance), earn points, climb a leaderboard, unlock badges, and leave ratings/reviews.

**Core user journey**

```
Register/Login → Discover Places → Visit a Cafe → Check In (Radius Validation)
      → Earn Points → Climb the Leaderboard → Unlock Badges & Receive Notifications
```

**Tech stack**

| Layer | Technology |
|---|---|
| Mobile frontend | Flutter (Dart) |
| Backend | Laravel (PHP) — REST API |
| Database | PostgreSQL + PostGIS |
| DB tooling | pgAdmin |
| Version control | Git + GitHub (personal repository) |

---

## 2. Goals and Objectives

**Product goals**
- Make it easy to discover cafes in Bogor through map, search, filters, and "nearby".
- Encourage real-world visits through trustworthy, location-verified check-ins.
- Sustain engagement through points, leaderboard, badges, and notifications.
- Give admins the tools to keep cafe data accurate and communicate with users.

**Engineering goals**
- Clean, maintainable, scalable architecture with clear separation of Flutter / Laravel / PostgreSQL.
- Use PostGIS for all distance and radius logic (never trust client-side distance).
- Security by default; no secrets in the repository.
- Well-documented repo that another developer can set up in under 30 minutes.

**Success criteria (Proposed)**
- A user can complete the full journey end-to-end on a real device in Bogor.
- Check-in validation is enforced server-side and cannot be bypassed by editing client requests.
- Duplicate check-ins (same user, cafe, day) are impossible, even under concurrent requests.
- Nearby search and leaderboard respond in < 500 ms at the expected data size (347 cafes, low thousands of users).

---

## 3. Scope

### In scope
All eight feature groups defined in Section 4.

### Out of scope (Proposed — confirm)
- Cafes outside Bogor, multi-city support.
- Cafe-owner accounts / self-service listing claims.
- Payments, vouchers, or redeeming points for real rewards.
- Social features (friends, following, chat, photo uploads by users).
- Weekly/monthly leaderboards (only **all-time** top 50 is required).
- Web client for end-users (admin web panel is discussed in Section 6.4).
- Offline-first mode (basic caching only).

---

## 4. Functional Requirements

IDs are used for traceability in issues, commits, and tests.

### 4.1 Authentication & Account Management (FR-AUTH)
| ID | Requirement |
|---|---|
| FR-AUTH-1 | Register with name, email, password (and unique username if confirmed). |
| FR-AUTH-2 | Login and logout (logout revokes the current token). |
| FR-AUTH-3 | View own profile (name, avatar, total points, rank, badges, check-in count). |
| FR-AUTH-4 | Edit profile (name, username, avatar optional, password change). |
| FR-AUTH-5 | Register/unregister a device push token on login/logout. |

### 4.2 Cafe Data Management (FR-CAFE)
| ID | Requirement |
|---|---|
| FR-CAFE-1 | Store and serve 347 cafes derived from the cleaned dataset. |
| FR-CAFE-2 | Each cafe belongs to exactly one of **four categories**. |
| FR-CAFE-3 | Admin full CRUD on cafes (including location and category). |
| FR-CAFE-4 | Soft-delete cafes so check-in/review history is preserved. |

### 4.3 Map & Discovery (FR-MAP)
| ID | Requirement |
|---|---|
| FR-MAP-1 | Interactive map with cafe markers. |
| FR-MAP-2 | Show the user's current location (with permission handling). |
| FR-MAP-3 | Search cafes by name (and address if available). |
| FR-MAP-4 | Filter by distance, category, and rating. |
| FR-MAP-5 | "Nearby cafes" list/map sorted by distance. |
| FR-MAP-6 | Cafe detail screen (info, rating summary, reviews, check-in button). |

### 4.4 Check-In (FR-CHK)
| ID | Requirement |
|---|---|
| FR-CHK-1 | Server-side PostGIS radius validation against the cafe's coordinates. |
| FR-CHK-2 | Max **one check-in per cafe per user per day**. |
| FR-CHK-3 | Check-in history per user (paginated). |
| FR-CHK-4 | Clear error responses (too far, already checked in today, cafe inactive). |

### 4.5 Leaderboard & Badges (FR-LB)
| ID | Requirement |
|---|---|
| FR-LB-1 | Points awarded automatically after a successful check-in. |
| FR-LB-2 | All-time leaderboard of top 50 users. |
| FR-LB-3 | Deterministic tie-breaking (see Section 7.4). |
| FR-LB-4 | The current user's own rank is shown even if outside the top 50. **(Proposed)** |
| FR-LB-5 | Basic badge system with automatic unlocking. |
| FR-LB-6 | Dedicated badge collection page (earned + locked badges with progress). |

### 4.6 Notifications (FR-NOTIF)
| ID | Requirement |
|---|---|
| FR-NOTIF-1 | Notify on successful check-in. |
| FR-NOTIF-2 | Notify on leaderboard rank improvement. |
| FR-NOTIF-3 | Notify on newly unlocked badge. |
| FR-NOTIF-4 | Deliver admin announcements to users. |
| FR-NOTIF-5 | In-app notification inbox with read/unread state. **(Proposed)** |
| FR-NOTIF-6 | Push delivery via FCM in addition to the in-app inbox. **(Proposed — Open)** |

### 4.7 Ratings & Reviews (FR-REV)
| ID | Requirement |
|---|---|
| FR-REV-1 | 1–5 star rating and short text review. |
| FR-REV-2 | Only users with at least one successful check-in at that cafe may submit. |
| FR-REV-3 | One review per user per cafe, editable afterwards. **(Proposed)** |
| FR-REV-4 | Cafe average rating and review count kept up to date. |

### 4.8 Admin (FR-ADM)
| ID | Requirement |
|---|---|
| FR-ADM-1 | Dashboard with summary statistics (users, cafes, check-ins, reviews, recent activity). |
| FR-ADM-2 | Cafe CRUD. |
| FR-ADM-3 | Create and send announcements to users. |
| FR-ADM-4 | Moderate (hide/delete) reviews. **(Proposed)** |

---

## 5. Non-Functional Requirements

| Area | Requirement |
|---|---|
| **Performance** | Nearby search and check-in < 500 ms p95 on expected data. Leaderboard served from an indexed query, optionally cached for a short TTL. |
| **Scalability** | Stateless API (horizontal scaling), queue-based side effects, GiST/B-tree indexes on hot paths. |
| **Security** | See Section 12. OWASP API Top 10 awareness, least privilege, no secrets in Git. |
| **Reliability** | DB transactions for point-affecting operations; unique constraints as the final guard against duplicates. |
| **Maintainability** | Layered Laravel code, feature-first Flutter structure, linting/formatting enforced in CI, meaningful commits. |
| **Observability** | Structured logs, error tracking (e.g., Sentry, optional), health-check endpoint. |
| **Usability** | Graceful handling of denied location permission, GPS inaccuracy, and poor connectivity. |
| **Localization** | UI language **(Open)** — Indonesian, English, or both. Timezone: `Asia/Jakarta` (WIB, UTC+7). |
| **Compatibility** | Android and iOS **(Open — confirm targets and minimum OS versions)**. |
| **Privacy** | Location data used only for nearby search and check-in validation; minimal retention. Indonesia's data-protection law (UU PDP) should inform the privacy policy. |

---

## 6. System Architecture

### 6.1 High-level view

```
┌────────────────────┐      HTTPS / JSON       ┌─────────────────────────────┐
│  Flutter App       │ ──────────────────────▶ │  Laravel API (REST, v1)     │
│  (Android / iOS)   │ ◀────────────────────── │  - Auth (Sanctum tokens)    │
│  - Map, Discovery  │                         │  - Controllers → Services   │
│  - Check-in        │                         │  - Policies / Middleware    │
│  - Leaderboard     │                         │  - Events → Queued Jobs     │
└─────────┬──────────┘                         └───────┬───────────┬─────────┘
          │ Push (FCM)                                  │           │
          ▼                                             ▼           ▼
┌────────────────────┐                        ┌────────────────┐ ┌──────────────┐
│ Firebase Cloud     │ ◀───────────────────── │ Queue worker   │ │ PostgreSQL   │
│ Messaging          │                        │ (DB/Redis)     │ │ + PostGIS    │
└────────────────────┘                        └────────────────┘ └──────────────┘
```

The Flutter app **never** talks to the database directly. All business rules (radius check, daily limit, points, badges) live in Laravel; all spatial computation lives in PostGIS.

### 6.2 Backend (Laravel)

**Layering (Proposed)**

```
HTTP Request
  → Route (api/v1)
  → Middleware (auth:sanctum, role, throttle)
  → FormRequest (validation)
  → Controller (thin: orchestration only)
  → Service / Action classes (business logic, transactions)
  → Models + query scopes (Eloquent, spatial scopes using raw PostGIS)
  → API Resource (response shaping)
```

- **Services/Actions:** `CheckInService`, `PointService`, `BadgeService`, `LeaderboardService`, `NotificationService`, `ReviewService`.
- **Events/Listeners (queued):** `CheckInCompleted` → award badges, evaluate rank change, create notifications, send push.
- **Policies:** `CafePolicy`, `ReviewPolicy`, etc.; `role:admin` middleware for admin routes.
- **Versioned API:** all routes under `/api/v1`.
- **Config-driven rules:** check-in radius, points per check-in, and leaderboard size live in `config/checkin.php` / `.env`, not hard-coded.
- **Spatial access:** raw PostGIS expressions wrapped in model scopes (`scopeNearby`, `scopeWithinRadius`). The `matanyadaev/laravel-eloquent-spatial` package is an optional helper **(Proposed — evaluate in Milestone 0)**.

### 6.3 Mobile (Flutter)

**Structure (Proposed — feature-first, layered)**

```
lib/
  core/            # api client, error handling, theme, constants, utils, router
  features/
    auth/          # data (api, models, repo) / domain / presentation
    discovery/     # map, search, filters, cafe detail
    checkin/
    leaderboard/
    badges/
    reviews/
    notifications/
    profile/
  shared/          # reusable widgets
main.dart
```

- **State management:** Riverpod (recommended) or Bloc **(Open — pick one before Milestone 1 and stay consistent)**.
- **Networking:** `dio` with interceptors (auth header, error mapping, retry on idempotent calls).
- **Navigation:** `go_router`.
- **Secure storage:** `flutter_secure_storage` for the API token.
- **Location:** `geolocator` (permissions + position + accuracy).
- **Map:** `google_maps_flutter` **or** `flutter_map` + OpenStreetMap tiles **(Open — see Section 15; Google Maps needs an API key and billing, OSM does not, and the Figma design may imply one)**.
- **Push:** `firebase_messaging` + `flutter_local_notifications`.
- **Models:** `freezed` + `json_serializable`.
- **Quality:** `flutter_lints`/`very_good_analysis`, unit + widget tests.

### 6.4 Admin interface — **(Open decision)**
The brief requires an admin dashboard, cafe CRUD, and announcements, but the stack lists only a Flutter mobile frontend. Options:

| Option | Pros | Cons |
|---|---|---|
| **A. Laravel web admin panel (Filament)** — *recommended* | Fastest to build, built-in tables/forms/auth, lives in the same repo, keeps the mobile app focused on end-users. | Adds a web UI that is not Flutter. |
| B. Admin screens inside the Flutter app | Single client. | Slower to build, heavier app, admin tools on a phone are awkward; admin features ship to all users' binaries. |
| C. Separate Flutter Web admin | Reuses Dart skills. | Extra project to maintain. |

Whatever is chosen, **the same admin API/authorization rules apply**; the admin UI is just a client.

### 6.5 Infrastructure and environments (Proposed)
- **Local:** Laravel (`php artisan serve` or Docker/Sail), PostgreSQL + PostGIS (Docker image `postgis/postgis`), pgAdmin.
- **Staging/Production:** a VPS or managed platform with PostgreSQL + PostGIS enabled, HTTPS, queue worker under Supervisor, scheduler via cron. **(Open — hosting choice.)**
- **CI:** GitHub Actions running Laravel tests (with a PostGIS service container), Pint/PHPStan, `flutter analyze`, and `flutter test`.

---

## 7. Database Design

PostgreSQL 15+ with PostGIS 3.x. SRID **4326** (WGS 84) everywhere. Use the `geography(Point, 4326)` type for cafe locations so distances are in meters without projection handling.

> **Dataset caveat:** Cafe columns below are the *minimum needed by the app requirements*. Final columns, category names, and rating source **must be confirmed after reviewing `dataset_cafe_bogor.xlsx`**. No assumptions are made about the dataset's contents.

### 7.1 Entity relationship overview

```
users 1───* check_ins *───1 cafes *───1 categories
  │  │                          │
  │  └──* point_transactions    └──* reviews *───1 users
  │
  ├──* user_badges *───1 badges
  ├──* notifications
  ├──* device_tokens
  └──* personal_access_tokens (Sanctum)

announcements 1───* notifications (type = announcement)
```

### 7.2 Tables

**`users`**
| Column | Type | Notes |
|---|---|---|
| id | bigint PK | (or UUID — Open) |
| name | varchar | |
| username | varchar unique | **(Proposed)** used on leaderboard |
| email | varchar unique | |
| password | varchar | bcrypt/argon2 hash |
| role | varchar | `user` \| `admin` (or roles table if more roles are expected) |
| avatar_path | varchar null | |
| total_points | integer default 0 | denormalized for fast leaderboard |
| points_reached_at | timestamptz null | when `total_points` last changed (tie-break) |
| total_checkins | integer default 0 | denormalized |
| is_active | boolean default true | allows banning |
| email_verified_at, remember_token, timestamps | | |

**`categories`**
| Column | Type | Notes |
|---|---|---|
| id | smallint PK | exactly four rows (names come from the dataset) |
| name | varchar unique | |
| slug | varchar unique | |

**`cafes`**
| Column | Type | Notes |
|---|---|---|
| id | bigint PK | |
| category_id | FK → categories | |
| name | varchar | indexed (search) |
| address | text null | |
| description | text null | |
| location | geography(Point,4326) | **GiST index** |
| latitude, longitude | numeric(10,7) | convenience/derived, kept in sync (or generated columns) |
| phone, website, opening_hours, price_range, image_url | nullable | only if present in the dataset |
| rating_avg | numeric(3,2) default 0 | denormalized from reviews |
| rating_count | integer default 0 | denormalized |
| is_active | boolean default true | inactive cafes cannot be checked in to |
| deleted_at, timestamps | | soft delete |
| *(optional)* source_rating, source_rating_count | | **only if** the dataset contains an external rating — keep separate from in-app ratings |

Indexes: `GIST(location)`, `(category_id)`, `(rating_avg)`, trigram/GIN or `ILIKE` index on `name` for search (`pg_trgm` extension **Proposed**).

**`check_ins`**
| Column | Type | Notes |
|---|---|---|
| id | bigint PK | |
| user_id | FK | |
| cafe_id | FK | |
| checked_in_at | timestamptz | server time (UTC) |
| check_in_date | date | computed in `Asia/Jakarta` at insert time |
| user_location | geography(Point,4326) | submitted position (audit) |
| distance_m | numeric(8,2) | computed by PostGIS |
| accuracy_m | numeric(8,2) null | GPS accuracy reported by device |
| points_awarded | smallint | |
| timestamps | | |

Constraints/indexes: **`UNIQUE (user_id, cafe_id, check_in_date)`** (enforces FR-CHK-2 at the database level), `(user_id, checked_in_at DESC)` for history, `(cafe_id)`.

**`point_transactions`** (ledger — **Proposed**)
| Column | Type | Notes |
|---|---|---|
| id | bigint PK | |
| user_id | FK | |
| points | integer | positive or negative |
| reason | varchar | `check_in`, `badge_bonus`, `admin_adjustment` |
| reference_type / reference_id | nullable | polymorphic link (e.g., the check-in) |
| created_at | timestamptz | |

`users.total_points` is a cache of `SUM(points)`; a nightly consistency check can verify it.

**`reviews`**
| Column | Type | Notes |
|---|---|---|
| id | bigint PK | |
| user_id, cafe_id | FKs | **UNIQUE (user_id, cafe_id)** (Proposed) |
| rating | smallint | `CHECK (rating BETWEEN 1 AND 5)` |
| comment | varchar(500) | "short review"; exact max length **(Open)** |
| is_hidden | boolean default false | moderation |
| timestamps, deleted_at | | |

**`badges`**
| Column | Type | Notes |
|---|---|---|
| id | smallint PK | |
| code | varchar unique | e.g., `first_checkin` |
| name, description, icon | | |
| criteria_type | varchar | `total_checkins`, `unique_cafes`, `category_checkins`, `leaderboard_top`, … |
| criteria_value | integer | threshold |
| criteria_meta | jsonb null | e.g., `{ "category_id": 2 }` |
| is_active | boolean | |

**`user_badges`**: `user_id`, `badge_id`, `unlocked_at`; **UNIQUE (user_id, badge_id)**.

**`notifications`** — either Laravel's built-in `notifications` table (UUID PK, `type`, `notifiable_id`, `data` jsonb, `read_at`) **(recommended)** or a custom table.

**`announcements`**: `id`, `admin_id` FK, `title`, `body`, `sent_at`, `recipient_count`, timestamps.

**`device_tokens`**: `user_id`, `token` (unique), `platform`, `last_used_at`.

**`personal_access_tokens`**: Laravel Sanctum default.

### 7.3 Example badge set (Proposed — to be tuned)
| Code | Criteria |
|---|---|
| `first_checkin` | 1 total check-in |
| `regular_5` / `regular_10` / `regular_25` | 5 / 10 / 25 total check-ins |
| `explorer_5` / `explorer_15` | 5 / 15 unique cafes |
| `category_master_*` | N check-ins in a given category (one per category) |
| `top_10` | Reaches top 10 on leaderboard |
| `reviewer` | First review submitted |

"Basic badge system" is the stated scope; keep criteria types data-driven so new badges are database rows, not code deployments.

### 7.4 Leaderboard & tie-breaking rules (Proposed)
Rank by, in order:
1. `total_points` **DESC**
2. `points_reached_at` **ASC** — whoever reached the score first ranks higher
3. `total_checkins` **DESC**
4. `users.id` **ASC** — final deterministic fallback

```sql
SELECT id, username, total_points,
       RANK() OVER (ORDER BY total_points DESC, points_reached_at ASC, total_checkins DESC, id ASC) AS rank
FROM users
WHERE is_active AND role = 'user'
ORDER BY rank
LIMIT 50;
```

Supporting index: `(total_points DESC, points_reached_at ASC, total_checkins DESC, id ASC)`.
Admins and zero-point users are excluded from the board **(Open — confirm)**.

---

## 8. API Structure

- **Base URL:** `/api/v1`
- **Format:** JSON; `Accept: application/json`.
- **Auth:** Laravel Sanctum personal access tokens (`Authorization: Bearer <token>`). Token-based is simpler for a mobile client than cookie/SPA mode.
- **Conventions:** plural nouns, snake_case JSON keys, ISO-8601 timestamps in UTC, cursor or page-based pagination (`?page=`, `?per_page=`).

**Response envelope (Proposed)**
```json
{ "data": { ... }, "meta": { "page": 1, "per_page": 20, "total": 347 } }
```
**Error envelope**
```json
{ "message": "You are too far from this cafe.", "code": "CHECKIN_OUT_OF_RANGE",
  "errors": { "field": ["..."] }, "details": { "distance_m": 312, "radius_m": 100 } }
```

### 8.1 Endpoint plan

**Auth & profile**
| Method | Endpoint | Auth | Description |
|---|---|---|---|
| POST | `/auth/register` | — | Register |
| POST | `/auth/login` | — | Login, returns token |
| POST | `/auth/logout` | user | Revoke current token |
| GET | `/me` | user | Own profile + stats |
| PUT/PATCH | `/me` | user | Edit profile |
| PUT | `/me/password` | user | Change password |
| POST/DELETE | `/me/device-tokens` | user | Register/remove push token |

**Cafes & discovery**
| Method | Endpoint | Auth | Description |
|---|---|---|---|
| GET | `/cafes` | user | List; `q`, `category_id`, `min_rating`, `lat`, `lng`, `max_distance_m`, `sort` |
| GET | `/cafes/nearby` | user | `lat`, `lng`, `radius_m`, ordered by distance |
| GET | `/cafes/map` | user | Lightweight markers (id, name, lat, lng, category) — optional bbox filter |
| GET | `/cafes/{id}` | user | Detail (+ whether the user can check in / review) |
| GET | `/categories` | user | The four categories |

**Check-in**
| Method | Endpoint | Auth | Description |
|---|---|---|---|
| POST | `/cafes/{id}/check-ins` | user | Body: `lat`, `lng`, `accuracy`, `captured_at` |
| GET | `/me/check-ins` | user | History (paginated) |

**Reviews**
| Method | Endpoint | Auth | Description |
|---|---|---|---|
| GET | `/cafes/{id}/reviews` | user | List reviews |
| POST | `/cafes/{id}/reviews` | user | Create (requires prior check-in) |
| PUT | `/reviews/{id}` | owner | Edit own review |
| DELETE | `/reviews/{id}` | owner/admin | Delete |

**Leaderboard & badges**
| Method | Endpoint | Auth | Description |
|---|---|---|---|
| GET | `/leaderboard` | user | Top 50 + current user's rank |
| GET | `/badges` | user | All badges with earned state/progress |
| GET | `/me/badges` | user | Earned badges |

**Notifications**
| Method | Endpoint | Auth | Description |
|---|---|---|---|
| GET | `/notifications` | user | Inbox (paginated) |
| POST | `/notifications/{id}/read` | user | Mark read |
| POST | `/notifications/read-all` | user | Mark all read |

**Admin** (prefix `/admin`, role `admin`)
| Method | Endpoint | Description |
|---|---|---|
| GET | `/admin/dashboard` | Summary statistics |
| GET/POST | `/admin/cafes` | List / create |
| GET/PUT/DELETE | `/admin/cafes/{id}` | Read / update / delete |
| GET/POST | `/admin/announcements` | List / create & send |
| GET | `/admin/users` | User list **(Proposed)** |
| DELETE/PATCH | `/admin/reviews/{id}` | Moderate **(Proposed)** |

**Utility:** `GET /health` (unauthenticated, no sensitive data).

**Rate limiting (Proposed):** login/register 5–10/min per IP; check-in 10/min per user; general API 60/min per user.

---

## 9. Roles and Authorization

| Role | Capabilities |
|---|---|
| **Guest** | Register, login only. (Browsing without an account is **Open** — the described flow starts with login.) |
| **User** | Discover cafes, check in, review (after check-in), view leaderboard/badges/notifications, manage own profile. |
| **Admin** | Everything a user can do, plus cafe CRUD, announcements, dashboard, moderation. |

**Implementation**
- `users.role` column with a `role:admin` middleware and Laravel Policies for resource-level rules (e.g., users edit only their own reviews).
- Admin accounts are **never created through public registration**; use a seeder/artisan command.
- Authorization is always enforced server-side; the client hiding a button is a UX choice, not a control.

---

## 10. Main Workflows

### 10.1 Registration / Login
1. App sends credentials → API validates, creates user, returns Sanctum token.
2. App stores the token in secure storage and registers the FCM device token.
3. Logout revokes the token and unregisters the device token.

### 10.2 Discover cafes
1. App requests location permission → obtains position.
2. `GET /cafes/map` (markers) and `GET /cafes/nearby` (list) with user coordinates.
3. Filters/search are sent as query params; distance filtering and ordering happen in PostGIS.

### 10.3 Check-in (critical path)
```
App                         API                                  PostgreSQL/PostGIS
 │ POST /cafes/{id}/check-ins │                                          │
 │ {lat,lng,accuracy,...} ──▶ │ validate payload (ranges, freshness)     │
 │                            │ BEGIN TRANSACTION                        │
 │                            │ load cafe (active?)                      │
 │                            │ ST_DWithin(cafe.location, point, R) ───▶ │
 │                            │ ◀── within radius? + ST_Distance         │
 │                            │ INSERT check_in (unique user/cafe/date)  │
 │                            │   └─ on unique violation → 409           │
 │                            │ INSERT point_transaction                 │
 │                            │ UPDATE users totals + points_reached_at  │
 │                            │ COMMIT                                   │
 │                            │ dispatch CheckInCompleted (queued)       │
 │ ◀── 201 {points, distance} │                                          │
                              │ Listener: evaluate badges → rank change  │
                              │   → create notifications → send FCM      │
```

**Validation rules**
- Cafe exists and is active.
- Coordinates within valid ranges (and inside a generous Bogor/Jabodetabek bounding box as a sanity check **(Proposed)**).
- `captured_at` is recent (e.g., within 60 s) to limit replay.
- Distance ≤ configured radius (default **100 m**, **Proposed**; configurable). Consider accounting for GPS accuracy (see Section 11.4).
- No existing check-in for (user, cafe, today in `Asia/Jakarta`).

**Points (Proposed):** default 10 points per check-in, configurable. Whether a first-visit bonus or per-category multiplier applies is **Open**.

### 10.4 Rating & review
1. App shows the review form only if the cafe detail response says `can_review = true`.
2. API re-verifies at least one check-in exists for (user, cafe); otherwise 403.
3. Upsert review; recompute `rating_avg`/`rating_count` (in the same transaction, or via a queued recalculation).

### 10.5 Leaderboard & rank-improvement notification
1. Before awarding points, capture the user's rank (or compute lazily from totals).
2. After commit, compute the new rank; if it improved, create a "rank improved" notification.
3. `GET /leaderboard` returns the top 50 and the requesting user's rank/points.

### 10.6 Badge unlocking
1. After each check-in/review, `BadgeService` evaluates active badges the user has not earned.
2. New rows in `user_badges` (unique constraint prevents duplicates under race conditions).
3. Each unlock creates a notification; optional bonus points **(Open)**.

### 10.7 Admin announcement
1. Admin submits title + body.
2. API stores the announcement and dispatches a queued job that fans out in-app notifications (chunked) and an FCM push (topic or multicast).
3. Dashboard shows the announcement history and recipient count.

---

## 11. Geospatial Implementation Strategy

### 11.1 Principles
- **Store** locations as `geography(Point, 4326)`; **compute** distance/radius in PostGIS only.
- **Never** trust a distance sent by the client.
- **Mind coordinate order:** PostGIS uses `(longitude, latitude)`; most map SDKs and humans use `(lat, lng)`. Centralize conversion in one helper to avoid swapped-coordinate bugs.

### 11.2 Setup
```sql
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS pg_trgm;   -- Proposed, for fuzzy name search

ALTER TABLE cafes ADD COLUMN location geography(Point, 4326) NOT NULL;
CREATE INDEX cafes_location_gix ON cafes USING GIST (location);
```
Laravel migrations will use `DB::statement()` for the extension, the geography column, and the GiST index.

### 11.3 Core queries

**Nearby cafes (radius + distance ordering)**
```sql
SELECT c.*, ST_Distance(c.location, ST_SetSRID(ST_MakePoint(:lng, :lat), 4326)::geography) AS distance_m
FROM cafes c
WHERE c.is_active AND c.deleted_at IS NULL
  AND ST_DWithin(c.location, ST_SetSRID(ST_MakePoint(:lng, :lat), 4326)::geography, :radius_m)
ORDER BY distance_m
LIMIT :limit;
```

**Check-in radius validation**
```sql
SELECT ST_Distance(c.location, :user_point) AS distance_m,
       ST_DWithin(c.location, :user_point, :radius_m) AS within_radius
FROM cafes c WHERE c.id = :cafe_id;
```

`ST_DWithin` is index-assisted; `ST_Distance` is evaluated only on the filtered rows. Always use bound parameters, never string-concatenated coordinates.

### 11.4 GPS accuracy and anti-spoofing considerations
- Urban GPS drift of 10–50 m (more indoors, near tall buildings) is normal. A strict 100 m radius may still reject legitimate users inside large cafes or malls.
- **Proposed policy:** reject if `accuracy_m` is unreasonably poor (e.g., > 100 m); accept if `distance_m ≤ radius_m`. Optionally allow `distance_m − accuracy_m ≤ radius_m` with a cap. Tune with real-device testing in Bogor.
- Client hints (`is_mock_location` from Android's `Location.isMock`) can be sent and logged, but they are **advisory only** — a determined user can fake them. Server-side defenses: store audit data (`user_location`, `accuracy_m`), rate-limit, flag impossible travel (two check-ins too far apart in too little time) for admin review **(Proposed, post-MVP)**.

### 11.5 Search + filter performance
At 347 cafes, performance is a non-issue; the design still uses the GiST index and parameterized queries so it scales. Rating filters use the denormalized `rating_avg`.

### 11.6 Map payload strategy
`GET /cafes/map` returns only lightweight marker data for all 347 cafes (a few tens of KB), cached briefly. Detail is fetched on marker tap. Marker clustering is handled client-side.

---

## 12. Security Considerations

| Area | Measures |
|---|---|
| **Authentication** | Sanctum tokens with optional expiry; password hashing (bcrypt/argon2); minimum password policy; login throttling; revoke tokens on logout/password change. |
| **Authorization** | Role middleware + Policies; guard against IDOR (always scope queries by the authenticated user, e.g., `/me/check-ins`). |
| **Input validation** | `FormRequest` for every endpoint; strict types, ranges, and max lengths; reviews sanitized/escaped on output. |
| **SQL injection** | Eloquent/query builder with bindings; any raw PostGIS SQL uses parameter binding only. |
| **Mass assignment** | Explicit `$fillable`; never allow `role`, `total_points`, etc. from requests. |
| **Check-in integrity** | Server-side radius check, DB unique constraint, transactions, timestamp freshness, audit fields (Section 11.4). |
| **Abuse prevention** | Rate limits on auth, check-in, review, and announcement endpoints; length limits; optional profanity filter for reviews. |
| **Transport** | HTTPS only in staging/production; HSTS; Android cleartext traffic disabled in release builds. |
| **Secrets** | All secrets in `.env` (backend) and build-time config (Flutter); `.env` is git-ignored, `.env.example` is committed with placeholders; GitHub secret scanning enabled. |
| **CORS** | Restrict to known origins (relevant mostly for the admin web panel). |
| **Mobile** | Token in secure storage (Keychain/Keystore); release builds obfuscated (`--obfuscate`); certificate pinning optional. Note: any API key embedded in the app is extractable — restrict Maps keys by package name/bundle ID and API scope. |
| **Data protection** | Collect minimal personal data; store location only for check-ins; define a retention policy; provide account deletion **(Proposed — also required by Apple/Google store policies)**. |
| **Logging** | Log auth failures and admin actions; never log passwords, tokens, or full coordinates in plain application logs. |
| **Dependencies** | Dependabot enabled; `composer audit` and `flutter pub outdated` in CI. |
| **Admin hardening** | Admin routes separate and audited; consider 2FA for admin accounts **(post-MVP)**. |

---

## 13. Repository, Git, and Environment Practices

### 13.1 Repository layout (Proposed monorepo)
```
cafe-bogor/
├── backend/            # Laravel application
├── mobile/             # Flutter application
├── docs/               # brief.md, ERD, API docs, decisions (ADRs)
├── docker/             # compose files for local Postgres+PostGIS, pgAdmin
├── .github/
│   └── workflows/      # CI: backend.yml, mobile.yml
├── .gitignore
├── README.md
└── brief.md
```
A monorepo keeps contract changes (API ↔ app) in one pull request. Separate repos remain an option **(Open)** if you prefer independent deployment pipelines.

### 13.2 Branching and commits
- **Branches:** `main` (stable, protected) ← `develop` (integration, optional) ← `feature/<scope>-<short-desc>`, `fix/…`, `chore/…`.
- **Commit messages:** Conventional Commits, e.g.
  `feat(checkin): validate radius with ST_DWithin`
  `fix(auth): revoke tokens on password change`
  `docs(brief): add leaderboard tie-break rules`
  `chore(ci): add PostGIS service to backend workflow`
- Small, focused commits; pull requests even when working solo (they create a reviewable history and CI gate).

### 13.3 `.gitignore` essentials
- **Laravel:** `/vendor`, `.env`, `.env.*` (except `.env.example`), `/storage/*.key`, `/storage/logs`, `/public/storage`, `/node_modules`, IDE folders.
- **Flutter:** `.dart_tool/`, `build/`, `.flutter-plugins*`, `*.iml`, `local.properties`, `**/ios/Pods/`, `*.jks`, `key.properties`, `google-services.json` / `GoogleService-Info.plist` **(see note)**.
- **General:** `.DS_Store`, `*.log`, `*.sqlite`, database dumps, `/docker/**/data`.
- **Datasets:** do not commit raw `.xlsx` if it contains anything non-public; commit the **import seeder + a cleaned CSV only if you are comfortable it is public data**.

> *Note:* Firebase config files are not strictly secret, but keeping them out of Git (and injecting in CI) avoids accidental key exposure. Decide per your comfort level.

### 13.4 Environment management
- **Backend:** `backend/.env.example` committed with placeholder values: `APP_*`, `DB_*` (pgsql), `QUEUE_CONNECTION`, `FCM_*`, `CHECKIN_RADIUS_M`, `CHECKIN_POINTS`, `LEADERBOARD_SIZE`, `APP_TIMEZONE`.
- **Flutter:** `--dart-define-from-file=env/dev.json` (git-ignored) with `env/example.json` committed (API base URL, Maps key reference).
- **Pre-commit hygiene:** run Pint/PHPStan and `flutter analyze` (e.g., via a Git hook or CI); enable GitHub secret scanning and push protection.

### 13.5 README.md outline
1. Project description and screenshots
2. Features
3. Architecture summary
4. Prerequisites (PHP, Composer, Flutter SDK, Docker/PostgreSQL + PostGIS)
5. Setup: backend (env, migrate, seed, serve, queue), database (PostGIS, pgAdmin connection), mobile (config, run)
6. Running tests
7. API documentation link (OpenAPI/Scribe)
8. Branching/commit conventions
9. Deployment notes
10. License

---

## 14. Milestones and Implementation Priorities

**Priority legend (MoSCoW):** **M** = Must, **S** = Should, **C** = Could.

| # | Milestone | Key deliverables | Priority | Needs from you |
|---|---|---|---|---|
| **0** | **Foundation & setup** | Repo + structure, `.gitignore`, `.env.example`, Docker Postgres+PostGIS, Laravel & Flutter skeletons, CI baseline, README v1, confirm open decisions | M | Answers to Section 15 |
| **1** | **Auth & accounts** | Sanctum auth, register/login/logout, profile view/edit, roles, base API conventions, Flutter auth flow | M | Figma (auth/profile screens) |
| **2** | **Cafe data & admin CRUD** | `categories`, `cafes` schema, **dataset cleaning + import seeder (347 cafes)**, admin CRUD, validation | M | **`dataset_cafe_bogor.xlsx`** |
| **3** | **Map & discovery** | Marker endpoint, nearby, search, filters (distance/category/rating), cafe detail; Flutter map, location permission, search & filter UI | M | Figma (map/discovery screens) |
| **4** | **Check-in & points** | Radius validation, daily limit, transactions, history, point ledger, tests incl. concurrency | M | Figma (check-in flow) |
| **5** | **Leaderboard & badges** | Top 50 with tie-breaks, own rank, badge engine + seed badges, badge collection page | M | Figma (leaderboard/badges) |
| **6** | **Ratings & reviews** | Check-in-gated reviews, rating aggregates, moderation | M | Figma (review UI) |
| **7** | **Notifications** | Inbox, events/listeners, queue, rank/badge/check-in notifications, FCM push, announcements fan-out | M (inbox), S (push) | Firebase project |
| **8** | **Admin dashboard** | Summary statistics, announcements UI, review moderation | M | Admin UI decision |
| **9** | **Hardening & release prep** | Security review, rate limits, performance checks on real data, device testing in Bogor, store assets, privacy policy, deployment | M | Hosting decision |

**Suggested ordering rationale**
- Backend-first per feature, then the Flutter screen for that feature (vertical slices), so every milestone ends with something demoable.
- Dataset arrives at **Milestone 2**; Figma is needed per slice from **Milestone 1** onward (I will ask for it at that point, not before).
- Milestones 4 and 5 are the product's core differentiators and get the strongest test coverage.

**Definition of done (per feature)**
- Code merged via PR with passing CI (lint, static analysis, tests).
- API documented (OpenAPI/Scribe) and example requests added.
- Security checklist reviewed for the touched endpoints.
- README/brief updated if behavior or setup changed.

---

## 15. Open Questions / Missing Requirements

These gaps in the current requirements should be resolved (or consciously deferred) before or during Milestone 0.

**Product / rules**
1. **Check-in radius** — is ~100 m acceptable? Should it vary by cafe size or category?
2. **Points** — how many per check-in? Any first-visit bonus, streaks, review points, or badge bonuses?
3. **Review constraints** — one review per cafe per user (editable)? Max length? Anonymous or username shown?
4. **Leaderboard visibility** — real names vs usernames/nicknames? Should admins and zero-point users be hidden? (Privacy matters here.)
5. **Rank-improvement notification** — triggered by any improvement, or only when entering the top 50 / top 10 or passing a specific user?
6. **Badge list** — is the example set in Section 7.3 acceptable, or do you have specific badges in mind?
7. **Guest browsing** — can unauthenticated users browse the map, or is login mandatory?
8. **Account lifecycle** — email verification, password reset ("forgot password"), social login, account deletion. Password reset and account deletion are practically required for production and store approval.
9. **Rating source** — will the app show only in-app ratings, or also a rating from the dataset (if one exists)? How should the two be combined or distinguished?

**Technical**
10. **Admin interface** — Filament web panel (recommended) vs. in Flutter vs. separate web app (Section 6.4).
11. **Map provider** — Google Maps vs OpenStreetMap-based (cost/key implications; may be implied by the Figma design).
12. **Push notifications** — FCM now, or in-app inbox only for the first release?
13. **Flutter state management** — Riverpod vs Bloc.
14. **Target platforms and min OS versions** — Android only, or Android + iOS?
15. **UI language(s)** — Indonesian, English, or both?
16. **Hosting & budget** — VPS vs PaaS; managed Postgres with PostGIS availability; image/avatar storage (local vs S3-compatible).
17. **Cafe images** — does the dataset include photos, or are they added later? Where are they stored?
18. **Repo layout** — monorepo (recommended) vs separate repos; GitHub repository name and visibility (public/private).
19. **Dataset handling** — is the dataset public data? Can the cleaned version live in the repo?
20. **Analytics/crash reporting** — Firebase Analytics/Crashlytics or Sentry desired?

**Data (to confirm only after reviewing the dataset — no assumptions are being made now)**
- Actual columns, category labels, coordinate format/quality, duplicates, missing values, and how the "347 after cleaning" figure is reached.

---

## 16. Technical Challenges and Risks

| Risk / challenge | Impact | Mitigation |
|---|---|---|
| **GPS inaccuracy / indoor drift** rejects valid check-ins | Frustrated users | Accuracy-aware validation, tunable radius, real-device field tests in Bogor, clear "you are X m away" feedback. |
| **Location spoofing / mock GPS** | Unfair leaderboard | Server-side checks, audit fields, rate limits, impossible-travel flagging, admin tools to void check-ins and adjust points. |
| **Race conditions** (double-tap, parallel requests) | Duplicate check-ins/points | Unique DB constraint + transaction + idempotent handling (return 409 with clear code). |
| **Day boundary / timezone errors** | Wrong "once per day" behavior | Define the day in `Asia/Jakarta`; store `check_in_date` explicitly; test around midnight. |
| **Coordinate order mix-ups (lat/lng vs lng/lat)** | Cafes appear in wrong place; failed validation | Single conversion helper, unit tests with known Bogor coordinates, validate bounding box. |
| **Dataset quality** (duplicates, bad coordinates, inconsistent categories) | Wrong data in production | Review dataset first; write a repeatable import script with validation report; admin CRUD for corrections. |
| **Denormalized counters drifting** (`total_points`, `rating_avg`) | Inconsistent leaderboard/ratings | Ledger as source of truth, transactional updates, scheduled consistency-check command. |
| **Leaderboard ties and fairness** | Disputes | Documented, deterministic tie-break rules (Section 7.4). |
| **Notification volume / push reliability** | Slow API, missed pushes | Queue everything; chunk announcement fan-out; treat push as best-effort with in-app inbox as source of truth. |
| **Map API cost and key exposure** | Unexpected billing | Restrict keys, quotas, or use OSM-based tiles. |
| **Review abuse** | Spam / offensive content | Check-in gating, rate limits, length cap, moderation tools. |
| **Scope creep** | Delays | Keep to the defined features; track extras in a "post-MVP" list. |
| **App-store requirements** (privacy policy, account deletion, background location rules) | Rejection | Foreground-only location use; plan privacy policy and account deletion early. |

---

## 17. Testing and Quality Strategy

**Backend (Laravel)**
- **Feature tests** for every endpoint (PHPUnit/Pest) against a real **PostgreSQL + PostGIS** test database — do not use SQLite for spatial logic.
- **Critical-path tests:** check-in within/outside radius (boundary cases), duplicate same-day check-in, concurrent check-ins, midnight rollover, review gating, tie-break ordering, badge unlock idempotency, authorization (user vs admin, IDOR attempts).
- **Static analysis & style:** Larastan/PHPStan, Laravel Pint.
- **API docs:** generate OpenAPI via Scribe or Scramble.

**Mobile (Flutter)**
- Unit tests for repositories/state logic; widget tests for key screens; a small number of integration tests for the main journey.
- `flutter analyze` and formatting enforced in CI.
- Manual device testing for location, permissions (denied / "while in use" / precise vs approximate on iOS 14+ and Android 12+), and push notifications.

**Data**
- Import script produces a validation report (row counts, rejected rows, duplicates); target count is 347 after cleaning.

**CI (GitHub Actions)**
- Backend job: PHP setup, PostGIS service container, migrate, test, Pint, PHPStan.
- Mobile job: Flutter setup, analyze, test.
- Required status checks on `main`.

---

## 18. External Resources and Handoff Points

| Resource | Status | When it is needed |
|---|---|---|
| `dataset_cafe_bogor.xlsx` | Prepared by you; **not yet reviewed** | **Milestone 2** (schema finalization, cleaning rules, import seeder). I will request it at that point and review it before locking the `cafes`/`categories` schema. |
| Figma high-fidelity designs | Prepared by you; **not yet reviewed** | **Starting Milestone 1** (per-feature slices: auth, map, check-in, leaderboard, etc.). I will request the link when we begin Flutter screen work. Until then, API and data design proceed independently of UI details. |
| Firebase project (FCM) | Not yet created | Milestone 7 |
| Map API key (if Google Maps) | Not yet created | Milestone 3 |
| Hosting / domain | Undecided | Milestone 9 (staging earlier if desired) |
| GitHub repository | To be created under your account | Milestone 0 |

---

### Next step
Confirm or adjust the **(Proposed)** items and answer the high-impact questions in Section 15 (admin interface, map provider, radius/points, platforms, repo layout). Once Milestone 0 decisions are settled, setup can begin — no application code will be written before that.
