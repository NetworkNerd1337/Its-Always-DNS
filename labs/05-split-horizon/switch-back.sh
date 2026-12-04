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

# named takes a moment to come up. Wait until it answers
# rndc before declaring success — a fixed sleep is a race,
# and if named dies on a bad config this fails loudly
# instead of handing a dead server to the next step.
ready=0
for _ in $(seq 1 30); do
    if docker compose exec -T ns1 rndc status >/dev/null 2>&1; then
        ready=1
        break
    fi
    sleep 1
done
if [ "$ready" -eq 0 ]; then
    echo "ns1 did not come up after the restart. What named said:"
    docker compose logs ns1 --tail 20
    exit 1
fi

docker compose exec -T ns1 named-checkconf
echo "ns1 is back on the plain config."
