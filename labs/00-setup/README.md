# Lab 00 — Setup

## Objective

Install Docker, start the `dnslab` stack (two BIND 9
name servers, an Unbound resolver, a client, and a web
server), and prove the whole toolchain works before any
other lab assumes it does. By the end, your own name
server answers a query for a name you own.

## Prerequisites

- A laptop running macOS 14 or later, Windows 10 or 11,
  or Linux.
- About 2 GB of free disk and an internet connection for
  the one-time image downloads (a few hundred MB total).
- Nothing else. No cloud account, no prior DNS
  experience.

## Steps

### 1. Install Docker

Docker Engine 24 or newer, with Compose v2 bundled in.
Install it for your host OS:

**Linux** — install Docker Engine from your
distribution's packages or from
[docs.docker.com](https://docs.docker.com/engine/install/).
On Ubuntu:

```bash
sudo apt-get update
sudo apt-get install -y docker.io docker-compose-v2
sudo usermod -aG docker "$USER"
```

Log out and back in after the `usermod`, or run the
commands below with `sudo`.

**macOS** — install Docker Desktop from
[docker.com](https://www.docker.com/products/docker-desktop/).
It includes Compose v2.

**Windows** — install Docker Desktop from
[docker.com](https://www.docker.com/products/docker-desktop/).
It includes Compose v2. You need Windows 10 or 11 with
WSL 2 enabled; the installer walks you through it.

Check the install on any OS:

```bash
docker --version
docker compose version
```

Example output:

```
Docker version 28.0.0, build 1234567
Docker Compose version v2.34.0
```

(Your versions will be newer — the shape is what
matters: a `docker` that answers, and a `docker compose`
that answers.)

### 2. Clone the repo

```bash
git clone https://github.com/NetworkNerd1337/Its-Always-DNS.git
cd Its-Always-DNS
```

### 3. Start the stack

One command, from the repo root:

```bash
docker compose up -d
```

Example output:

```
[+] Running 6/6
 ✔ Network dnslab            Created
 ✔ Container dnslab-ns1      Started
 ✔ Container dnslab-ns2      Started
 ✔ Container dnslab-resolver Started
 ✔ Container dnslab-web      Started
 ✔ Container dnslab-client   Started
```

The first start downloads the images, so it takes a
minute. Later starts reuse them.

Check everything is running:

```bash
docker compose ps
```

Example output:

```
NAME                 STATUS
dnslab-client        Up
dnslab-client-outside Up
dnslab-ns1           Up
dnslab-ns2           Up
dnslab-resolver      Up
dnslab-web           Up
```

Six containers: `ns1` and `ns2` are the authoritative
name servers, `resolver` is the recursive resolver,
`client` is the machine you work from,
`client-outside` pretends to be the internet (Lab 05),
and `web` is the site the lab names point at.

### 4. Ask your own name server a question

All DNS work happens inside the `client` container —
that is the "company laptop". Ask `ns1` directly:

```bash
docker compose exec client dig @ns1 www.corp.lab
```

Example output (trimmed):

```
;; ANSWER SECTION:
www.corp.lab.           300     IN      A       172.30.0.80
```

That answer came from a name server running on your
laptop, for a zone you own. `www.corp.lab` does not
exist on the internet — it exists because your `ns1`
says it does.

Now ask the resolver, the way a normal client would —
no `@server`, just the name:

```bash
docker compose exec client dig www.corp.lab
```

Example output (trimmed):

```
;; ANSWER SECTION:
www.corp.lab.           300     IN      A       172.30.0.80
```

The client asks the resolver, the resolver asks `ns1`,
and the answer comes back. That chain is Lab 01.

### 5. Prove the site loads by name

```bash
docker compose exec client curl http://www.corp.lab/
```

Example output:

```
<h1>Hello from the dnslab web server</h1>
```

And from your laptop's own browser (not the container):

```bash
curl http://127.0.0.1:8080/
```

That works too — the web server is published on
`127.0.0.1:8080`. But `curl http://www.corp.lab/` from
your laptop will fail: your laptop does not use the lab
resolver, so it has no idea what `www.corp.lab` is.
That difference — same name, works in one place, fails
in another — is the whole subject of this series.

### 6. Run the check script

From the repo root, on your laptop:

```bash
bash labs/00-setup/check-env.sh
```

Example output:

```
PASS: Docker is installed (docker --version)
PASS: Docker daemon is responding (docker info)
PASS: Docker Compose v2 is installed (docker compose version)
PASS: curl is installed
PASS: dig is installed on the host (or available in the client container)
PASS: git is installed
PASS: python3 is installed
PASS: Compose file validates (docker compose config -q)
PASS: Port 8080 is free on localhost
PASS: At least 2 GB free disk
10 passed, 0 failed out of 10.
```

## Check your work

- [ ] `docker compose ps` shows six containers, all `Up`.
- [ ] `docker compose exec client dig @ns1 www.corp.lab`
      answers `172.30.0.80`.
- [ ] `docker compose exec client dig www.corp.lab`
      (no `@server`) answers `172.30.0.80`.
- [ ] `docker compose exec client curl http://www.corp.lab/`
      returns the dnslab welcome page.
- [ ] `check-env.sh` prints `10 passed, 0 failed`.

## Troubleshooting

- **`docker: command not found`:** Docker is not
  installed, or not on your `PATH`. Reinstall Docker
  Desktop / Engine and open a fresh terminal.
- **`Cannot connect to the Docker daemon`:** the Docker
  engine is not running. Start Docker Desktop, or on
  Linux run `sudo systemctl start docker`.
- **`docker compose up` fails with a port conflict:**
  something already uses port 8080 on your laptop. Find
  it (`lsof -i :8080` on macOS/Linux) and stop it, or
  change the published port in `docker-compose.yml`.
- **`dig @ns1` says `connection timed out`:** the
  containers are still starting. Wait a few seconds and
  retry — `named` takes a moment to load its zones.
- **`dig www.corp.lab` from the client says NXDOMAIN
  or SERVFAIL:** the resolver is not up yet, or the
  client container started before the resolver did.
  `docker compose restart client resolver`, wait a few
  seconds, retry.
- **Out of disk:** the images are a few hundred MB.
  Free space on the host, or prune unused images
  (`docker image prune`).

## Next

[Lab 01 — Anatomy of a Lookup](../01-anatomy-of-a-lookup)
