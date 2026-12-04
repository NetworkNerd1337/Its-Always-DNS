#!/usr/bin/env bash
# switch-back.sh — restore ns1's plain config.
#
# Usage: bash labs/05-split-horizon/switch-back.sh
# Run from the repo root. Restores named.conf from the
# backup switch-to-views.sh made, validates it, and
# restarts ns1. Safe to run when the plain config is
# already in place.
set -euo pipefail

cd "$(dirname "$0")/../.."

if [ -f dns/ns1/named.conf.plain ]; then
    cp dns/ns1/named.conf.plain dns/ns1/named.conf
    rm -f dns/ns1/named.conf.plain
    echo "Plain config restored."
else
    echo "No backup found — the plain config is already in place (or was never backed up)."
fi

docker compose restart ns1
sleep 2
docker compose exec -T ns1 named-checkconf
echo "ns1 is back on the plain config."
