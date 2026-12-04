#!/usr/bin/env bash
# reset-lab.sh — throw the lab stack away and start clean.
#
# Usage: bash tools/reset-lab.sh
#
# Stops the stack, deletes the containers and the named
# volumes (which hold the secondary's transferred zones),
# and brings it all back up. Zone files in the repo are
# never touched — if you edited one by hand and want the
# original back, use git checkout on the file instead.
set -euo pipefail

cd "$(dirname "$0")/.."

# Drop the dynamic zone's journal first, from inside
# the container (it runs as root there): otherwise the
# records Lab 06 added with nsupdate would survive the
# reset — the journal lives on disk next to the zone
# file. Zone files themselves are never touched — if
# you edited one by hand and want the original back,
# use git checkout on the file instead.
docker compose exec -T ns1 rm -f /etc/bind/zones/*.jnl 2>/dev/null || true

docker compose down -v
docker compose up -d
echo "Stack is back up. Give named a few seconds, then:"
echo "  docker compose exec client dig @resolver www.corp.lab"
