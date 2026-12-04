#!/usr/bin/env bash
# fix-it.sh — undo everything break-it.sh did.
#
# Usage: bash labs/capstone/fix-it.sh
# Run from the repo root. Restores the zone files and
# the resolver config from the backup, sets the serials
# HIGHER than the broken zones reached (a secondary
# ignores a zone whose serial went backwards), reloads
# ns1, and restarts the resolver to flush its cache.
# Safe to run when nothing is broken — it just restores
# and restarts.
set -euo pipefail

cd "$(dirname "$0")/../.."

BACKUP=/tmp/dnslab-capstone-backup
if [ ! -d "$BACKUP" ]; then
    echo "No capstone backup found at $BACKUP."
    echo "Either break-it.sh never ran, or fix-it.sh already ran."
    exit 0
fi

# Read the serials the BROKEN zones reached, before the
# restore overwrites them. The restored zones must come
# back with a serial above these, or ns2 will ignore
# the transfer as a step backwards.
corp_serial="$(grep -m1 '; serial' dns/ns1/zones/db.corp.lab | awk '{print $1}')"
example_serial="$(grep -m1 '; serial' dns/ns1/zones/db.example.lab | awk '{print $1}')"

cp "$BACKUP/db.corp.lab" "$BACKUP/db.example.lab" dns/ns1/zones/
cp "$BACKUP/unbound.conf" dns/resolver/unbound.conf
rm -rf "$BACKUP"
echo "Zone files and resolver config restored from backup."

# Bump past the broken serials so the secondary transfers.
python3 tools/bump-serial.py dns/ns1/zones/db.corp.lab "$((corp_serial + 1))" >/dev/null
python3 tools/bump-serial.py dns/ns1/zones/db.example.lab "$((example_serial + 1))" >/dev/null

docker compose exec -T ns1 rndc reload
docker compose restart resolver
sleep 3
echo "Fixed. Run verify.sh to confirm every check passes."
