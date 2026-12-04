# The Reference Network

One Docker Compose stack for the whole series:
**dnslab**, running on your laptop. Two BIND 9
authoritative name servers, an Unbound recursive
resolver, a client container, an "outside" client, and
a tiny web server.

Why containers and not a VM: DNS servers are just
processes on a network. A container is the honest shape
of a name server, and the whole stack starts in seconds
with one command.

## The containers

| Container | Image | Address | Job |
| --- | --- | --- | --- |
| `dnslab-ns1` | `internetsystemsconsortium/bind9:9.20` | 172.30.0.10 (and 172.31.0.10) | Primary authoritative server for `corp.lab`, `example.lab`, reverse DNS, `dyn.corp.lab` |
| `dnslab-ns2` | `internetsystemsconsortium/bind9:9.20` | 172.30.0.11 | Secondary — transfers zones from `ns1` |
| `dnslab-resolver` | `mvance/unbound:1.22.0` | 172.30.0.53 | Recursive resolver; forwards `.lab` to `ns1`/`ns2`, everything else to the internet |
| `dnslab-client` | built from `docker/client` (Alpine 3.24) | dynamic | The "company laptop": `dig`, `host`, `nslookup`, `curl`. Its resolver is the lab resolver |
| `dnslab-client-outside` | built from `docker/client` (Alpine 3.24) | dynamic (172.31.0.0/24) | Pretends to be the internet — Lab 05 asks `ns1` from here |
| `dnslab-web` | `nginx:1.31.2-alpine` | 172.30.0.80 | The site the lab names point at; published on `127.0.0.1:8080` |

## The networks

- **`dnslab` — 172.30.0.0/24.** The company network.
  Everything except `client-outside` lives here.
- **`outside` — 172.31.0.0/24.** The rest of the world.
  Only `ns1` and `client-outside` are attached, so Lab
  05 can ask `ns1` as a stranger.

DNS port 53 is deliberately **not** published to the
host — most laptops already run a resolver there
(`systemd-resolved`, macOS), and the fight is not worth
it. Two ports are published: the web server on
`127.0.0.1:8080`, and `ns1` on `127.0.0.1:8053` so the
host can ask it as an external client.

## The zones

| Zone | Served by | Notes |
| --- | --- | --- |
| `corp.lab` | ns1 (primary), ns2 (secondary) | Internal names: `www`, `intranet`, `mail`, `files`, `vpn`, `printer`, `old-www` (stale), `temp` (60-second TTL) |
| `example.lab` | ns1 (primary), ns2 (secondary) | Public-facing names: `www`, `api`, `mail`, `blog`/`shop`/`cdn` (CNAMEs) |
| `0.30.172.in-addr.arpa` | ns1, ns2 | Reverse DNS for 172.30.0.0/24 |
| `dyn.corp.lab` | ns1, ns2 | Starts empty; Lab 06 adds records with `nsupdate` |

Zone files live in `dns/ns1/zones/` in the repo.
`ns1`'s config is `dns/ns1/named.conf`; the resolver's
is `dns/resolver/unbound.conf`. The split-horizon
config for Lab 05 is `dns/ns1/views/named.conf.views`,
with its zone files in `dns/ns1/zones/views/`.

## The two clocks

Every DNS change in this series is governed by two
clocks, and the labs return to them again and again:

1. **The serial clock.** A secondary only pulls a zone
   when the serial goes up. Edit a zone without
   bumping the serial and the secondary serves the old
   zone indefinitely. (`tools/bump-serial.py` bumps it.)
2. **The TTL clock.** A cached answer lives until its
   TTL runs out. Change a record and every cache that
   holds the old answer keeps serving it until then.

## Commands you will use everywhere

```bash
docker compose up -d                          # start the stack
docker compose ps                             # is everything running?
docker compose exec client dig @ns1 www.corp.lab
docker compose exec client dig @resolver www.corp.lab
docker compose exec client dig www.corp.lab   # no @server: the client's default path
docker compose exec ns1 rndc reload           # reload named after a zone edit
docker compose logs ns1 --tail 20             # what did named just complain about?
bash tools/reset-lab.sh                       # throw the stack away and start clean
```

Next: [Lab 00 — Setup](Lab-00-Setup)
