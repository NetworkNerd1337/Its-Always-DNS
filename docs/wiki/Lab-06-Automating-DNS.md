# Lab 06 — Automating DNS

Stop editing zone files by hand: generate them from a
YAML source of truth, validate them before they ship,
update records with `nsupdate` while the server runs,
and schedule a health check that proves the DNS is
still right.

## Generate, don't hand-edit

Humans edit `labs/06-automating-dns/records.yaml`; a
machine writes the zone file:

```bash
python3 tools/generate-zone.py labs/06-automating-dns/records.yaml /tmp/lab.example.db
docker compose cp /tmp/lab.example.db ns1:/tmp/lab.example.db
docker compose exec ns1 named-checkzone lab.example /tmp/lab.example.db
```

`named-checkzone` is the gate. A zone file that fails
it never reaches a name server — the error is caught
on your laptop instead of in production at 2 a.m.

## Dynamic updates

Some records change too often for the edit-generate-
reload cycle. `dyn.corp.lab` accepts updates from the
lab network (lab-only — real deployments gate this
behind a TSIG key):

```bash
docker compose exec client nsupdate <<'EOF'
server 172.30.0.10
zone dyn.corp.lab
update add laptop.dyn.corp.lab 300 A 172.30.0.99
send
EOF
docker compose exec client dig @ns1 laptop.dyn.corp.lab +short
```

The record exists, and no zone file on disk contains
it. Delete it the same way, with `update delete`.

## A health check that runs itself

```bash
docker compose exec -T client bash /tools/dns-health-check.sh
```

It asks the resolver for the names that must always
resolve, and fails loudly on the first one that does
not. Schedule it with cron (every fifteen minutes) and
it catches drift — Lab 02's stale record — whether or
not anyone is watching. Prove it catches a real fault:
point `www.corp.lab` at the dead `.99` address, restart
the resolver to flush its cache, and watch the check
fail with a non-zero exit code.

One warning the lab teaches twice: a monitoring check
that queries through a cache can mask a fault for the
whole TTL. Restart the resolver (flush the cache)
before you trust a check result after a change.

Full lab, with every step and the troubleshooting list:
[lab README](../../labs/06-automating-dns).

Next: [Capstone](Capstone)
