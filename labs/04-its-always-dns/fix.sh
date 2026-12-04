#!/usr/bin/env bash
# fix.sh — undo everything break.sh can do.
#
# Usage: bash labs/04-its-always-dns/fix.sh
# Run from the repo root. Restarts any stopped
# containers, restores zone files from the backup,
# bumps the serials so the secondary re-transfers,
# restarts the resolver (which flushes its cache) and
# the client (which restores its resolv.conf).
# Safe to run when nothing is broken.
set -u

cd "$(dirname "$0")/../.." || exit 1

BACKUP=/tmp/lab04-backup

docker compose start ns1 ns2 resolver client web 2>/dev/null || docker compose up -d

if [ -d "$BACKUP" ]; then
    cp "$BACKUP/db.corp.lab" "$BACKUP/db.example.lab" dns/ns1/zones/
    python3 tools/bump-serial.py dns/ns1/zones/db.corp.lab >/dev/null
    python3 tools/bump-serial.py dns/ns1/zones/db.example.lab >/dev/null
    rm -rf "$BACKUP"
    echo "Zone files restored from backup."
fi

docker compose exec -T ns1 rndc reload 2>/dev/null || docker compose restart ns1
docker compose restart resolver client
sleep 3
echo "Fixed. Run diagnose.sh to confirm every layer passes."
