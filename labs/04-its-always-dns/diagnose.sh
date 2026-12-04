#!/usr/bin/env bash
# diagnose.sh — answer "is it DNS?" by layer.
#
# Usage: bash labs/04-its-always-dns/diagnose.sh
# Run from the repo root. Checks each layer of the lab
# DNS in order and prints OK or FAIL for each, with a
# hint at the first failure. Exits 0 only if every layer
# passes. Everything runs inside the containers or
# through published ports, so it works on any host OS.
#
# The order matters: check from the bottom up. If ns1
# does not answer, nothing above it can work — and
# blaming the resolver for ns1's failure wastes an hour.

set -u

cd "$(dirname "$0")/../.." || exit 1

FAIL=0
FAILED_LAYERS=""

ok()   { echo "OK   $1"; }
fail() { echo "FAIL $1"; FAIL=1; FAILED_LAYERS="$FAILED_LAYERS $2"; }

# Layer 1: the containers are running.
running="$(docker compose ps --status running --services 2>/dev/null)"
for svc in ns1 ns2 resolver client web; do
    echo "$running" | grep -qx "$svc" || {
        fail "containers: $svc is not running (docker compose ps)" "$svc"
    }
done
[ "$FAIL" -eq 0 ] && ok "containers: ns1, ns2, resolver, client, web are running"

# Layer 2: ns1 answers for its own zone.
if docker compose exec -T client dig +short @ns1 www.corp.lab A 2>/dev/null | grep -qx "172.30.0.80"; then
    ok "ns1 answers: dig @ns1 www.corp.lab -> 172.30.0.80"
else
    fail "ns1 answers: dig @ns1 www.corp.lab did not return 172.30.0.80 — is named running? Check: docker compose logs ns1" "ns1"
fi

# Layer 3: ns2 agrees with ns1 (same answer, same serial).
ns2_answer="$(docker compose exec -T client dig +short @ns2 www.corp.lab A 2>/dev/null | head -n 1)"
serial1="$(docker compose exec -T client dig +short @ns1 corp.lab SOA 2>/dev/null | awk '{print $3}')"
serial2="$(docker compose exec -T client dig +short @ns2 corp.lab SOA 2>/dev/null | awk '{print $3}')"
if [ "$ns2_answer" = "172.30.0.80" ] && [ -n "$serial1" ] && [ "$serial1" = "$serial2" ]; then
    ok "ns2 agrees: same answer, SOA serial $serial1 on both"
else
    fail "ns2 agrees: ns2 answered '${ns2_answer:-<nothing>}' (serial ns1=$serial1 ns2=$serial2) — did someone edit a zone without bumping the serial?" "ns2"
fi

# Layer 4: the resolver answers.
if docker compose exec -T client dig +short @resolver www.corp.lab A 2>/dev/null | grep -qx "172.30.0.80"; then
    ok "resolver answers: dig @resolver www.corp.lab -> 172.30.0.80"
else
    fail "resolver answers: dig @resolver www.corp.lab did not return 172.30.0.80 — check the resolver's forwarding (dns/resolver/unbound.conf) and its log: docker compose logs resolver" "resolver"
fi

# Layer 5: the client's default path works (no @server).
if docker compose exec -T client dig +short www.corp.lab A 2>/dev/null | grep -qx "172.30.0.80"; then
    ok "client default: dig www.corp.lab (no @server) -> 172.30.0.80"
else
    fail "client default: dig www.corp.lab without @server failed — check the client's /etc/resolv.conf: docker compose exec client cat /etc/resolv.conf (it must say 172.30.0.53)" "client"
fi

# Layer 6: the web server answers by name.
if docker compose exec -T client curl -fsS --max-time 5 http://www.corp.lab/ 2>/dev/null | grep -q "Hello from the dnslab web server"; then
    ok "web by name: curl http://www.corp.lab/ returns the welcome page"
else
    fail "web by name: curl http://www.corp.lab/ failed — if layers 1-5 pass, the web server itself is down, not DNS" "web-by-name"
fi

# Layer 7: the web server answers by IP (separates DNS from the app).
if docker compose exec -T client curl -fsS --max-time 5 http://172.30.0.80/ 2>/dev/null | grep -q "Hello from the dnslab web server"; then
    ok "web by IP: curl http://172.30.0.80/ returns the welcome page"
else
    fail "web by IP: curl http://172.30.0.80/ failed — the web server is down; DNS is not the problem" "web-by-ip"
fi

# Layer 8 (advisory, not fatal): the internet resolves.
# This needs internet access from the client; if the
# laptop is offline it warns instead of failing.
if docker compose exec -T client dig +short example.com A 2>/dev/null | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$'; then
    ok "internet: example.com resolves (advisory only)"
else
    echo "WARN internet: example.com did not resolve — the lab does not need the internet, but Lab 01's real-domain steps do"
fi

echo
if [ "$FAIL" -eq 0 ]; then
    echo "ALL LAYERS OK"
    exit 0
fi
echo "FAILED LAYERS:$FAILED_LAYERS"
echo "Start at the FIRST failure and work down — the layers above it cannot be trusted until it passes."
exit 1
