#!/usr/bin/env bash
# Puts the latest code from GitHub (main) live. Run it on the server:
#   bash ~/titik-bogor/deploy/deploy.sh
# Safe to run again; nothing is lost, the database and the certificate live in volumes.
set -euo pipefail
cd "$(dirname "$0")"

if [ ! -f .env ]; then
  echo "deploy/.env is missing. Run: bash make-env.sh" >&2
  exit 1
fi

echo "==> Getting the latest code"
git pull --ff-only

echo "==> Building the images (the first time takes several minutes)"
docker compose build app web

echo "==> Starting"
docker compose up -d --remove-orphans

echo "==> Updating the database"
docker compose exec -T -u www-data app php artisan migrate --force

echo "==> Telling the queue worker to load the new code"
docker compose exec -T -u www-data app php artisan queue:restart

echo "==> Running containers"
docker compose ps
echo "Done."
