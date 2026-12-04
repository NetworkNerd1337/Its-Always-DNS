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
sleep 2
docker compose exec -T ns1 named-checkconf
echo "ns1 is now serving views: internal for 172.30.0.0/24, external for everyone else."
echo "Try: docker compose exec client dig @172.30.0.10 www.corp.lab"
echo "And: docker compose exec client-outside dig @172.31.0.10 www.corp.lab"
