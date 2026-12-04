#!/usr/bin/env bash
# break-it.sh — break the lab in four ways at once.
#
# Usage: bash labs/capstone/break-it.sh
# Run from the repo root. Applies four faults to the
# live stack and backs up every file it touches to
# /tmp/dnslab-capstone-backup. Run fix-it.sh to put it
# all back. Refuses to run twice without a fix in
# between, so a second run cannot destroy the backup.
#
# The four faults (symptoms only — the causes are yours
# to find):
#   1. files.corp.lab works for some people and not others.
#   2. Nothing in corp.lab resolves, but example.lab is fine.
#   3. blog.example.lab is down.
#   4. www.example.lab shows the old answer even though
#      the zone was fixed.
set -euo pipefail

cd "$(dirname "$0")/../.."

BACKUP=/tmp/dnslab-capstone-backup
if [ -d "$BACKUP" ]; then
    echo "A capstone backup already exists at $BACKUP."
    echo "Run fix-it.sh first — break-it.sh refuses to run twice."
    exit 1
fi

mkdir -p "$BACKUP"
cp dns/ns1/zones/db.corp.lab dns/ns1/zones/db.example.lab dns/resolver/unbound.conf "$BACKUP/"
echo "Backed up zone files and resolver config to $BACKUP"

# Fault 1: a zone edit with no serial bump. ns1 serves
# the new answer, ns2 keeps serving the old one.
sed -i -E 's/^files[[:space:]]+IN[[:space:]]+A[[:space:]]+172\.30\.0\.80/files   IN      A       172.30.0.99/' dns/ns1/zones/db.corp.lab
docker compose exec -T ns1 rndc reload
echo "Fault 1 applied: files.corp.lab works for some people and not others."

# Fault 2: the resolver forwards corp.lab to a dead address.
cp dns/resolver/unbound.conf.broken dns/resolver/unbound.conf
docker compose restart resolver
sleep 3
echo "Fault 2 applied: nothing in corp.lab resolves, but example.lab is fine."

# Fault 3: a CNAME loop in example.lab.
{
    echo "loop1   IN      CNAME   loop2.example.lab."
    echo "loop2   IN      CNAME   loop1.example.lab."
} >> dns/ns1/zones/db.example.lab
python3 tools/bump-serial.py dns/ns1/zones/db.example.lab >/dev/null
docker compose exec -T ns1 rndc reload
echo "Fault 3 applied: blog.example.lab is down."

# Fault 4: a stale cached answer. First put a wrong
# answer in the zone with a long TTL, let the resolver
# cache it, then fix the zone — the cache keeps lying.
sed -i -E 's/^www[[:space:]]+IN[[:space:]]+A[[:space:]]+172\.30\.0\.80/www 3600 IN A 172.30.0.99/' dns/ns1/zones/db.example.lab
python3 tools/bump-serial.py dns/ns1/zones/db.example.lab >/dev/null
docker compose exec -T ns1 rndc reload
docker compose exec -T client dig +short @resolver www.example.lab >/dev/null
sed -i -E 's/^www[[:space:]]+3600[[:space:]]+IN[[:space:]]+A[[:space:]]+172\.30\.0\.99/www     IN      A       172.30.0.80/' dns/ns1/zones/db.example.lab
python3 tools/bump-serial.py dns/ns1/zones/db.example.lab >/dev/null
docker compose exec -T ns1 rndc reload
echo "Fault 4 applied: www.example.lab shows the old answer even though the zone was fixed."

echo
echo "All four faults are live. Run verify.sh to see them fail,"
echo "then diagnose by layer (Lab 04), fix each one, and run"
echo "verify.sh again until it passes."
