# Titik Bogor

Bogor cafe discovery and check-in platform: browse cafes on a map, check in with a GPS-verified visit, earn points and badges, climb the leaderboard and leave reviews.

> **Status:** The app is feature-complete and in its release milestone: hardening, deployment and real-device tuning. The requirements, data model and roadmap are in [docs/brief.md](docs/brief.md).

## Features

- Browse, search and map the cafes of Bogor, grouped into four categories
- Check-ins verified on the server against the cafe's location (PostGIS)
- Points, badges and a leaderboard
- Reviews, unlocked by a check-in
- In-app notifications and announcements
- Admin panel for managing cafes, users, reviews and announcements

## Architecture

| Part | Technology | Folder |
|---|---|---|
| API | Laravel 13, PHP 8.3+, Sanctum token auth, base path `/api/v1` | `backend/` |
| Database | PostgreSQL 17 + PostGIS 3.5 (Docker) | `docker/` |
| Mobile app | Flutter (Android first), Riverpod, Dio | `mobile/` |
| Admin panel | Filament, at `/admin` | `backend/` |
| Production | Docker Compose: Caddy (https), PHP-FPM, queue worker, scheduler, PostgreSQL | `deploy/` |
| CI | GitHub Actions | `.github/workflows/` |

## Prerequisites

- Git
- PHP 8.3 or newer with these extensions enabled: `curl`, `fileinfo`, `intl`, `mbstring`, `openssl`, `pdo_pgsql`, `pgsql`, `zip`
- Composer 2
- Flutter (stable channel; CI uses 3.38.9) with the Android toolchain
- Docker Desktop
- An Android emulator or a physical Android phone with USB debugging

## Setup

### 1. Database

```bash
cd docker
cp .env.example .env
```

Edit `docker/.env` and set a local `POSTGRES_PASSWORD`. Then start the database:

```bash
docker compose up -d
docker compose ps
```

Wait until the container shows `healthy`. If port 5432 is already used on your machine, set `DB_PORT=5433` in `docker/.env` and use the same port in the backend `.env` below.

### 2. Backend

```bash
cd backend
composer install
cp .env.example .env
php artisan key:generate
```

Edit `backend/.env` and set `DB_PASSWORD` to the password you chose in `docker/.env` (and `DB_PORT` if you changed it). Then:

```bash
php artisan migrate
php artisan serve
```

Check that it works: `http://127.0.0.1:8000/api/v1/health` should return `{"data":{"status":"ok"}}`. On Windows machines where ports 8000-8010 are reserved, use `php artisan serve --port=9000`.

### 3. Mobile app

```bash
cd mobile
cp env/example.json env/dev.json
flutter pub get
flutter run --dart-define-from-file=env/dev.json
```

`env/dev.json` holds the API address and is not committed.

- **Android emulator:** the default `http://10.0.2.2:8000/api/v1` works as is.
- **Physical phone over USB:** forward the port with `adb reverse tcp:8000 tcp:8000` and set `API_BASE_URL` to `http://127.0.0.1:8000/api/v1`. Repeat the `adb reverse` command after reconnecting the phone.

## Creating an admin account

Admins cannot register through the app. Create one from the backend folder; the password is asked interactively and is never stored in your shell history:

```bash
cd backend
php artisan app:create-admin --name="Your Name" --username=your_username --email=you@example.com
```

## API documentation

The API reference is generated with [Scribe](https://scribe.knuckles.wtf/laravel) from the comments in the controllers. To rebuild it after changing an endpoint:

```bash
cd backend
php artisan scribe:generate
```

Open `backend/public/docs/index.html` in a browser. The OpenAPI spec is `backend/public/docs/openapi.yaml`.

## Deployment

The production setup (one small server, Docker Compose, automatic https) and the commands to deploy, back up and troubleshoot it are in [docs/deployment.md](docs/deployment.md). The public privacy policy is served by the API at `/privacy`.

## Credits

Map and cafe data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), available under the ODbL. The app shows this credit on the map. OpenStreetMap's public tile server is for development only: release builds use a tile provider with a key (`TILE_URL_TEMPLATE` in `mobile/env`) and show that provider's credit through `TILE_ATTRIBUTION`.

Routes are calculated by [openrouteservice.org](https://openrouteservice.org) (the credit is shown on the route screen); set `ORS_API_KEY` in `backend/.env`. Without a key, the route screen says routing is unavailable and "Buka di Google Maps" still works.

## Running the tests

Create the test database once (tests never touch your dev data):

```bash
docker exec titik-bogor-db psql -U titik_bogor -d titik_bogor -c "CREATE DATABASE titik_bogor_testing;"
```

Backend (from `backend/`):

```bash
php artisan test
php vendor/bin/pint --test
```

Mobile (from `mobile/`):

```bash
flutter analyze
flutter test
```

The same checks run on every pull request through GitHub Actions. Changes to the Dockerfile or `deploy/` also build and start the whole production stack in CI.

## Workflow

- **Branches:** `main` is stable. Work happens on `feature/...`, `fix/...`, `chore/...` or `docs/...` branches and is merged through pull requests (squash and merge).
- **Commits:** [Conventional Commits](https://www.conventionalcommits.org/), for example `feat(checkin): validate radius with ST_DWithin`.
- **Secrets:** never commit `.env` files. Templates live in `.env.example` and `env/example.json`.
