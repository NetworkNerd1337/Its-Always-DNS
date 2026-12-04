# Lab 00 — Setup

Install Docker, start the `dnslab` stack (two BIND 9
name servers, an Unbound resolver, a client, and a web
server), and prove the whole toolchain works before any
other lab assumes it does.

## Install Docker

Docker Engine 24 or newer, with Compose v2 bundled in.

- **Linux:** install Docker Engine from your
  distribution or [docs.docker.com](https://docs.docker.com/engine/install/).
- **macOS / Windows:** install Docker Desktop from
  [docker.com](https://www.docker.com/products/docker-desktop/).

```bash
docker --version
docker compose version
```

## Start the stack

From the repo root:

```bash
git clone https://github.com/NetworkNerd1337/Its-Always-DNS.git
cd Its-Always-DNS
docker compose up -d
docker compose ps
```

Six containers, all `Up`: `ns1`, `ns2`, `resolver`,
`client`, `client-outside`, `web`.

## Prove it works

All DNS work happens inside the `client` container —
the "company laptop":

```bash
docker compose exec client dig @ns1 www.corp.lab
docker compose exec client dig www.corp.lab
docker compose exec client curl http://www.corp.lab/
```

The first asks `ns1` directly; the second asks the
resolver (no `@server`); the third proves the site
loads by name. Then run the check script from the repo
root:

```bash
bash labs/00-setup/check-env.sh
```

You want `10 passed, 0 failed out of 10.`

Full lab, with every step and the troubleshooting list:
[lab README](../../labs/00-setup).

Next: [Lab 01 — Anatomy of a Lookup](Lab-01-Anatomy-of-a-Lookup)
