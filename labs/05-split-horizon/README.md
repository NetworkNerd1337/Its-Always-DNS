# Lab 05 — Split Horizon

## Objective

Serve different answers to different networks from the
same name server, using BIND views. You will see the
inside of the company get the real internal addresses
while the outside world gets the public ones — and
watch an internal-only name simply not exist from
outside. Then you will see the classic failure: the
wrong view served to the wrong network.

## Prerequisites

- Lab 00 done: the stack is up.
- Lab 02 done: you can read a zone file and reload
  `named`.

## Steps

### 1. What split horizon is

One name, two answers, depending on who is asking.
Inside the company, `www.corp.lab` is the internal
server at `172.30.0.80`. From the internet, the same
name is the public server at `203.0.113.80`. And
`intranet.corp.lab` exists inside and does not exist at
all outside — there is no public address for it, by
design.

BIND does this with **views**: each view is a whole
configuration — its own zones, its own answers — and
`named` picks the first view whose `match-clients`
matches the address the query came from. Views are
matched in order, so the internal view must come first:
`match-clients { any; }` matches everyone, and if the
external view came first, nobody would ever reach the
internal one.

The views configuration is already written, at
`dns/ns1/views/named.conf.views`. Read it before you
load it:

- The `internal` view matches `172.30.0.0/24` — the
  lab network — plus localhost.
- The `external` view matches `any`.
- Each view has its own `corp.lab` and `example.lab`
  zone files, under `dns/ns1/zones/views/`.
- The `options` block is the same as the plain
  config's, and it is not optional garnish. `directory
  "/var/cache/bind"` gives named a writable working
  directory for its DNSSEC files; named runs as the
  `bind` user, and without it the container starts and
  dies within seconds. If you ever write a `named.conf`
  from scratch, the `options` block comes first.
- The external zone files use `203.0.113.0/24` —
  TEST-NET-3, an address range reserved for
  documentation. Those are stand-in "public" addresses,
  not real servers.

### 2. Switch ns1 to views

The switch script backs up the plain config, copies
the views config over `named.conf`, and restarts `ns1`:

```bash
bash labs/05-split-horizon/switch-to-views.sh
```

Now ask the same question from inside and from outside.
Inside — the client container, on the lab network:

```bash
docker compose exec client dig @172.30.0.10 www.corp.lab +short
docker compose exec client dig @172.30.0.10 intranet.corp.lab +short
```

Expected: `172.30.0.80` for both.

Outside — the `client-outside` container, on the
`outside` network, asking `ns1` on its outside address:

```bash
docker compose exec client-outside dig @172.31.0.10 www.corp.lab +short
docker compose exec client-outside dig @172.31.0.10 intranet.corp.lab
```

Expected: `www.corp.lab` answers `203.0.113.80`, and
`intranet.corp.lab` answers NXDOMAIN. Same server,
same zone name, different answers — because the query
came from a different network.

Check the public zone too:

```bash
docker compose exec client dig @172.30.0.10 www.example.lab +short
docker compose exec client-outside dig @172.31.0.10 www.example.lab +short
```

Expected: `172.30.0.80` inside, `203.0.113.80` outside.

### 3. What the resolver sees

The lab resolver lives on the lab network, so it
matches the internal view:

```bash
docker compose exec client dig @resolver www.corp.lab +short
docker compose exec client dig @resolver intranet.corp.lab +short
```

Expected: `172.30.0.80` for both. This is the whole
point of the design: the company's own resolver gets
internal answers, because it asks from inside. If the
resolver sat outside the company network, it would get
the external view — and every internal name would stop
resolving for everyone. When an internal name "stops
working for the whole office at once", check where the
resolver sits before you check the zone.

### 4. Break it: the backwards view

The classic split-horizon failure is an ordering
mistake: the view that matches everyone comes first,
so nobody ever reaches the view behind it. Simulate it
by editing the views config — move the `external` view
above the `internal` view:

```bash
cp dns/ns1/views/named.conf.views /tmp/views.good
python3 - <<'EOF'
from pathlib import Path
p = Path("dns/ns1/views/named.conf.views")
text = p.read_text()
start = text.index('view "internal"')
end = text.index('view "external"')
internal = text[start:end]
external = text[end:]
head = text[:start]
p.write_text(head + external + internal)
print("views swapped: external is now first")
EOF
bash labs/05-split-horizon/switch-to-views.sh
docker compose exec client dig @172.30.0.10 intranet.corp.lab
```

`intranet.corp.lab` now answers NXDOMAIN even from
inside — the external view matched first, and the
internal view is unreachable. Every internal name is
"down" at once, the zone files are fine, and `named`
is running happily. The only evidence is the order of
two blocks in a config file. Restore the good copy and
switch back:

```bash
cp /tmp/views.good dns/ns1/views/named.conf.views
bash labs/05-split-horizon/switch-to-views.sh
docker compose exec client dig @172.30.0.10 intranet.corp.lab +short
```

Expected: `172.30.0.80` again.

### 5. Switch back to the plain config

The rest of the series uses the plain (single-view)
config. Restore it:

```bash
bash labs/05-split-horizon/switch-back.sh
docker compose exec client dig @ns1 www.corp.lab +short
```

Expected: `172.30.0.80`.

## Check your work

- [ ] From the client, `www.corp.lab` answers
      `172.30.0.80` and `intranet.corp.lab` resolves.
- [ ] From `client-outside`, `www.corp.lab` answers
      `203.0.113.80` and `intranet.corp.lab` answers
      NXDOMAIN.
- [ ] The resolver answers internal addresses for both
      names.
- [ ] With the views swapped, `intranet.corp.lab`
      answers NXDOMAIN from inside — and you can say
      why.
- [ ] `switch-back.sh` restores the plain config and
      `www.corp.lab` answers `172.30.0.80` again.

## Troubleshooting

- **`switch-to-views.sh` fails with "no backup":**
  it keeps the plain config at
  `dns/ns1/named.conf.plain`. If that file is missing,
  someone deleted it — restore the plain config from
  git (`git checkout -- dns/ns1/named.conf`) and retry.
- **`named-checkconf` fails after switching:** the
  views file has a syntax error, or a zone file path is
  wrong. `docker compose logs ns1` names the line.
  Restore with `switch-back.sh`.
- **The ns1 container exits right after switching:**
  it starts, then stops within seconds, and every
  `docker compose exec` says the service "is not
  running". That means named itself died on startup —
  the usual cause is a `named.conf` with no `options`
  block, so named has no writable working directory
  for its DNSSEC files. `docker compose logs ns1`
  shows the error. Restore with `switch-back.sh` and
  check the `options` block is present in the views
  config.
- **The outside client gets the INTERNAL answer:** the
  query went to the wrong address. The outside client
  must ask `@172.31.0.10` (ns1's outside address), not
  `@172.30.0.10` — the lab-network address always
  matches the internal view.
- **The resolver still answers external addresses
  after switching back:** the resolver cached the
  external answers. Restart it
  (`docker compose restart resolver`) to flush the
  cache — that is Lab 03, again.

## Next

[Lab 06 — Automating DNS](../06-automating-dns)
