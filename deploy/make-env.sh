#!/usr/bin/env bash
# Makes deploy/.env from .env.example: sets your domain and creates the two secrets
# (the app key and the database password). Run it once, on the server:
#   bash make-env.sh                  asks for the domain
#   bash make-env.sh api.example.com  takes the domain from the command
set -euo pipefail
cd "$(dirname "$0")"

if [ -f .env ]; then
  echo ".env already exists, so nothing was changed." >&2
  exit 1
fi

DOMAIN="${1:-}"
if [ -z "$DOMAIN" ]; then
  read -rp "Domain for the API (for example titikbogor.duckdns.org): " DOMAIN
fi
if [ -z "$DOMAIN" ]; then
  echo "A domain is needed." >&2
  exit 1
fi

APP_KEY="base64:$(openssl rand -base64 32)"
DB_PASSWORD="$(openssl rand -base64 24 | tr -d '/+=')"

cp .env.example .env
sed -i \
  -e "s|^APP_DOMAIN=.*|APP_DOMAIN=${DOMAIN}|" \
  -e "s|^APP_URL=.*|APP_URL=https://${DOMAIN}|" \
  -e "s|^APP_KEY=.*|APP_KEY=${APP_KEY}|" \
  -e "s|^DB_PASSWORD=.*|DB_PASSWORD=${DB_PASSWORD}|" \
  .env
chmod 600 .env

echo "Made deploy/.env for ${DOMAIN}."
echo "Next: open it with 'nano .env' and fill in CONTACT_EMAIL and ORS_API_KEY."
