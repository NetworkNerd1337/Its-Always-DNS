#!/usr/bin/env bash
# reset-lab.sh — throw the lab stack away and start clean.
#
# Usage: bash tools/reset-lab.sh
#
# Stops the stack, deletes the containers and the named
# volumes (which hold the secondary's transferred zones
# and the dynamic zone's journal, so Lab 06 records go
# away too), and brings it all back up. Zone files in
# the repo are never touched — if you edited one by hand
# and want the original back, use git checkout on the
# file instead.
set -euo pipefail

cd "$(dirname "$0")/.."

docker compose down -v
docker compose up -d
echo "Stack is back up. Give named a few seconds, then:"
echo "  docker compose exec client dig @resolver www.corp.lab"
