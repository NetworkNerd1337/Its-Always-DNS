#!/usr/bin/env bash
# break.sh — break the lab in one specific way, for practice.
#
# Usage: bash labs/04-its-always-dns/break.sh <scenario>
# Run from the repo root. Scenarios:
#   ns1-down      stop the primary name server
#   dead-resolver point the client's resolv.conf at a dead IP
#   cname-loop    add a CNAME loop to example.lab (SERVFAIL)
#   stale-cache   seed the resolver cache with a wrong answer
#
# Run diagnose.sh after breaking it: the failing layer
# tells you what kind of fault it is. Run fix.sh to
# put everything back.
set -u

cd "$(dirname "$0")/../.." || exit 1

SCENARIO="${1:-}"
BACKUP=/tmp/lab04-backup

backup_zones() {
    if [ ! -d "$BACKUP" ]; then
        mkdir -p "$BACKUP"
        cp dns/ns1/zones/db.corp.lab dns/ns1/zones/db.example.lab "$BACKUP/"
        echo "Backed up zone files to $BACKUP"
    fi
}

case "$SCENARIO" in
    ns1-down)
        docker compose stop ns1
        echo "ns1 is stopped. diagnose.sh should fail at layer 2."
        ;;
    dead-resolver)
        docker compose exec -T client sh -c 'echo "nameserver 172.30.0.250" > /etc/resolv.conf'
        echo "Client resolv.conf now points at dead 172.30.0.250. diagnose.sh should fail at layer 5."
        ;;
    cname-loop)
        backup_zones
        {
            echo "loop1   IN      CNAME   loop2.example.lab."
            echo "loop2   IN      CNAME   loop1.example.lab."
        } >> dns/ns1/zones/db.example.lab
        python3 tools/bump-serial.py dns/ns1/zones/db.example.lab
        docker compose exec -T ns1 rndc reload
        echo "CNAME loop added to example.lab. dig @ns1 loop1.example.lab should now answer SERVFAIL."
        ;;
    stale-cache)
        backup_zones
        sed -i -E 's/^www[[:space:]]+IN[[:space:]]+A[[:space:]]+172\.30\.0\.80/www 3600 IN A 172.30.0.99/' dns/ns1/zones/db.example.lab
        python3 tools/bump-serial.py dns/ns1/zones/db.example.lab
        docker compose exec -T ns1 rndc reload
        docker compose exec -T client dig +short @resolver www.example.lab >/dev/null
        sed -i -E 's/^www[[:space:]]+3600[[:space:]]+IN[[:space:]]+A[[:space:]]+172\.30\.0\.99/www     IN      A       172.30.0.80/' dns/ns1/zones/db.example.lab
        python3 tools/bump-serial.py dns/ns1/zones/db.example.lab
        docker compose exec -T ns1 rndc reload
        echo "Resolver cache now holds the WRONG answer for www.example.lab (172.30.0.99) for up to an hour."
        echo "dig @ns1 says .80; dig @resolver says .99. diagnose.sh should fail at layer 4."
        ;;
    *)
        echo "usage: break.sh <ns1-down|dead-resolver|cname-loop|stale-cache>" >&2
        exit 2
        ;;
esac
