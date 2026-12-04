#!/usr/bin/env bash
# check-env.sh — prove your laptop is ready for the labs.
#
# Usage: bash labs/00-setup/check-env.sh
# Run on your LAPTOP (the host), from the repo root.
# Prints PASS/FAIL for exactly 10 checks and exits non-zero
# if any fail. Every later lab assumes these 10 pass.
#
# Note: check 5 passes if dig exists on the host OR in the
# client container — the labs only need dig somewhere, and
# the container always has it.

set -u

PASS=0
FAIL=0

check() {
    local name="$1"; shift
    if "$@" >/dev/null 2>&1; then
        echo "PASS: $name"; PASS=$((PASS + 1))
    else
        echo "FAIL: $name"; FAIL=$((FAIL + 1))
    fi
}

docker_daemon_up() {
    docker info >/dev/null 2>&1
}

dig_available() {
    command -v dig >/dev/null 2>&1 && return 0
    # Fall back to the client container, if the stack is up.
    docker compose exec -T client command -v dig >/dev/null 2>&1
}

compose_validates() {
    docker compose config -q
}

port_8080_free() {
    python3 -c "
import socket
s = socket.socket()
try:
    s.bind(('127.0.0.1', 8080))
except OSError:
    raise SystemExit(1)
"
}

disk_free_2g() {
    python3 -c "
import shutil
free = shutil.disk_usage('.').free
raise SystemExit(0 if free >= 2 * 1024**3 else 1)
"
}

# 1. Docker is installed.
check "Docker is installed (docker --version)" docker --version

# 2. The Docker daemon is responding.
check "Docker daemon is responding (docker info)" docker_daemon_up

# 3. Docker Compose v2 is installed.
check "Docker Compose v2 is installed (docker compose version)" docker compose version

# 4. curl is installed.
check "curl is installed" command -v curl

# 5. dig is available (host, or client container).
check "dig is installed on the host (or available in the client container)" dig_available

# 6. git is installed.
check "git is installed" command -v git

# 7. python3 is installed.
check "python3 is installed" command -v python3

# 8. The Compose file validates.
check "Compose file validates (docker compose config -q)" compose_validates

# 9. Port 8080 is free on localhost (for the web server).
check "Port 8080 is free on localhost" port_8080_free

# 10. At least 2 GB of free disk.
check "At least 2 GB free disk" disk_free_2g

echo
echo "$PASS passed, $FAIL failed out of 10."
[ "$FAIL" -eq 0 ]
