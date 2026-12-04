#!/usr/bin/env bash
# verify.sh — prove the lab DNS is fully healthy.
#
# Usage: bash labs/capstone/verify.sh
# Run from the repo root. Asks the same questions the
# health check asks, plus the ones that catch each
# capstone fault specifically. Prints PASS/FAIL per
# check and exits non-zero if any fail. All queries run
# inside the client container, so it works on any host
# OS. Run it before breaking anything (it must pass),
# after break-it.sh (it must fail), and after fixing
# (it must pass again).
set -u

cd "$(dirname "$0")/../.." || exit 1

FAIL=0

dig_client() {
    docker compose exec -T client dig +short "$@" 2>/dev/null
}

check() {
    local name="$1" expected="$2"
    shift 2
    local got
    got="$(dig_client "$@" | head -n 1)"
    if [ "$got" = "$expected" ]; then
        echo "PASS $name -> $got"
    else
        echo "FAIL $name -> ${got:-<no answer>} (expected $expected)"
        FAIL=1
    fi
}

# Fault 1: ns1 and ns2 must agree on files.corp.lab.
check "ns1 files.corp.lab" "172.30.0.80" @ns1 files.corp.lab A
check "ns2 files.corp.lab" "172.30.0.80" @ns2 files.corp.lab A
serial1="$(dig_client @ns1 corp.lab SOA | awk '{print $3}')"
serial2="$(dig_client @ns2 corp.lab SOA | awk '{print $3}')"
if [ -n "$serial1" ] && [ "$serial1" = "$serial2" ]; then
    echo "PASS SOA serials agree: $serial1 on ns1 and ns2"
else
    echo "FAIL SOA serials differ: ns1=$serial1 ns2=$serial2"
    FAIL=1
fi

# Fault 2: the resolver must answer for corp.lab.
check "resolver www.corp.lab" "172.30.0.80" @resolver www.corp.lab A

# Fault 3: blog.example.lab must resolve through its CNAME.
blog="$(dig_client @resolver blog.example.lab A | tr '\n' ' ')"
if echo "$blog" | grep -q "www.example.lab." && echo "$blog" | grep -q "172.30.0.80"; then
    echo "PASS resolver blog.example.lab -> CNAME www.example.lab. -> 172.30.0.80"
else
    echo "FAIL resolver blog.example.lab -> ${blog:-<no answer>} (expected CNAME to www.example.lab. -> 172.30.0.80)"
    FAIL=1
fi

# Fault 4: the resolver's cached answer must be current.
check "resolver www.example.lab" "172.30.0.80" @resolver www.example.lab A

# End to end: the site loads by name through the resolver.
if docker compose exec -T client curl -fsS --max-time 5 http://www.corp.lab/ 2>/dev/null | grep -q "Hello from the dnslab web server"; then
    echo "PASS curl http://www.corp.lab/ returns the welcome page"
else
    echo "FAIL curl http://www.corp.lab/ did not return the welcome page"
    FAIL=1
fi

echo
if [ "$FAIL" -eq 0 ]; then
    echo "ALL CHECKS PASSED"
    exit 0
fi
echo "CHECKS FAILED — diagnose by layer (Lab 04), fix, and re-run."
exit 1
