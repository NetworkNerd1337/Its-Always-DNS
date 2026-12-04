#!/usr/bin/env bash
# switch-to-views.sh — put ns1 on the split-horizon config.
#
# Usage: bash labs/05-split-horizon/switch-to-views.sh
# Run from the repo root. Backs up the plain named.conf
# (first run only), copies the views config over it,
# validates it, and restarts ns1. Run switch-back.sh to
# restore the plain config.
set -euo pipefail

cd "$(dirname "$0")/../.."

if [ ! -f dns/ns1/named.conf.plain ]; then
    cp dns/ns1/named.conf dns/ns1/named.conf.plain
    echo "Backed up the plain config to dns/ns1/named.conf.plain"
fi

cp dns/ns1/views/named.conf.views dns/ns1/named.conf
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
echo "ns1 is now serving views: internal for 172.30.0.0/24, external for everyone else."
echo "Try: docker compose exec client dig @172.30.0.10 www.corp.lab"
echo "And: docker compose exec client-outside dig @172.31.0.10 www.corp.lab"
