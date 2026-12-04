#!/usr/bin/env bash
# watch-ttl.sh — watch a cached TTL count down, live.
#
# Usage: bash labs/03-caching-and-ttl/watch-ttl.sh <name>
# Run from the repo root. The queries run inside the
# client container, so this works on any host OS — the
# container's network always reaches the resolver.
# The name must be one the resolver has cached — query
# it once first if the first line shows no TTL.
set -u

NAME="${1:?usage: watch-ttl.sh <name>}"

for i in $(seq 1 70); do
    ttl="$(docker compose exec -T client dig +noall +answer @172.30.0.53 "$NAME" A 2>/dev/null | awk '{print $2}')"
    echo "t=${i}s  TTL=${ttl:-<no answer>}"
    sleep 1
done
