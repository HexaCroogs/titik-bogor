#!/usr/bin/env bash
# Saves a copy of the database in ~/backups and deletes copies older than 14 days.
# Run by hand with: bash ~/titik-bogor/deploy/backup.sh (the nightly job in
# docs/deployment.md runs it for you). Copy the files off the server now and then:
# a backup on the same server does not help if the server is lost.
set -euo pipefail
cd "$(dirname "$0")"

DEST="${BACKUP_DIR:-$HOME/backups}"
mkdir -p "$DEST"
FILE="$DEST/titik-bogor-$(date +%Y-%m-%d-%H%M).dump"

if ! docker compose exec -T db sh -c 'pg_dump -U "$POSTGRES_USER" -Fc "$POSTGRES_DB"' > "$FILE"; then
  rm -f "$FILE"
  echo "Backup failed." >&2
  exit 1
fi

if [ ! -s "$FILE" ]; then
  rm -f "$FILE"
  echo "Backup came out empty." >&2
  exit 1
fi

find "$DEST" -name 'titik-bogor-*.dump' -mtime +14 -delete
echo "$(date '+%F %T') saved $FILE ($(du -h "$FILE" | cut -f1))"
