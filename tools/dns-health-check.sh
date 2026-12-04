#!/usr/bin/env bash
# dns-health-check.sh — prove the lab DNS is healthy.
#
# Usage: bash tools/dns-health-check.sh [resolver]
#
# Asks the resolver (default 172.30.0.53) for the names
# that must always resolve, and fails loudly on the first
# one that does not. Lab 06 schedules this with cron;
# the capstone's verify.sh asks the same questions.
#
# Run it on the host (dig must be installed and able to
# reach the lab network — Linux), or inside the client
# container (any host OS):
#   docker compose exec -T client bash /tools/dns-health-check.sh
# The /tools mount in docker-compose.yml makes the script
# available inside the client.
set -euo pipefail

RESOLVER="${1:-172.30.0.53}"

fail=0
check() {
    local name="$1" expected="$2"
    local got
    got="$(dig +short @"$RESOLVER" "$name" A 2>/dev/null | head -n 1)"
    if [ "$got" = "$expected" ]; then
        echo "OK   $name -> $got"
    else
        echo "FAIL $name -> ${got:-<no answer>} (expected $expected)"
        fail=1
    fi
}

check www.corp.lab 172.30.0.80
check www.example.lab 172.30.0.80
check api.example.lab 172.30.0.80
check intranet.corp.lab 172.30.0.80
check ns1.corp.lab 172.30.0.10
check ns2.corp.lab 172.30.0.11

# A name that must NOT resolve — if it does, something
# is answering for zones it does not own.
if dig +short @"$RESOLVER" nosuchname.corp.lab A 2>/dev/null | grep -q .; then
    echo "FAIL nosuchname.corp.lab resolved (expected NXDOMAIN)"
    fail=1
else
    echo "OK   nosuchname.corp.lab -> NXDOMAIN"
fi

if [ "$fail" -ne 0 ]; then
    echo "HEALTH CHECK FAILED"
    exit 1
fi
echo "ALL CHECKS PASSED"
