# Lab 06 — Automating DNS

## Objective

Stop editing zone files by hand. You will generate a
zone file from a YAML source of truth, validate it
before it ever reaches a name server, add and remove
records with `nsupdate` while the server is running,
and schedule a health check that proves the DNS is
still right — every fifteen minutes, whether or not
anyone is watching.

## Prerequisites

- Lab 00 done: the stack is up.
- Lab 02 done: you can read a zone file.
- Lab 03 done: you know what a TTL does.

## Steps

### 1. The source of truth

Hand-edited zone files drift. Two people edit the same
file, one of them forgets the serial, and the secondary
serves last month's zone — Lab 03's second clock, and
the capstone's first fault. The fix is the same one
every other part of infrastructure learned years ago:
humans edit a simple data file, and a machine generates
the real config from it.

The source of truth for this lab is
`labs/06-automating-dns/records.yaml`. Open it:

```yaml
zone: lab.example
ttl: 300
nameserver: ns1.lab.example.
nameserver_ip: 172.30.0.10
admin: admin.lab.example.
records:
  - { name: www, type: A, value: 172.30.0.80 }
  - { name: api, type: A, value: 172.30.0.80 }
  - { name: blog, type: CNAME, value: www.lab.example. }
```

`nameserver_ip` is the glue record: `ns1` lives
inside its own zone, so the zone has to carry an
address for it — a zone whose nameserver has no A
record will not load at all, and `named-checkzone`
will tell you so.

Add a record of your own — a name, a type, an address:

```yaml
  - { name: status, type: A, value: 172.30.0.80 }
```

### 2. Generate the zone, then validate it before it ships

Run the generator:

```bash
python3 tools/generate-zone.py labs/06-automating-dns/records.yaml /tmp/lab.example.db
cat /tmp/lab.example.db
```

The output is a complete zone file: SOA with today's
date as the serial, NS, and one line per record from
the YAML. Read it once, end to end — the generator is
only as good as its input, and the input is yours.

Now validate it the way a pipeline would — inside
`ns1`, with the same tool BIND itself uses:

```bash
docker compose cp /tmp/lab.example.db ns1:/tmp/lab.example.db
docker compose exec ns1 named-checkzone lab.example /tmp/lab.example.db
```

Example output:

```
zone lab.example/IN: loaded serial 2026120301
OK
```

`named-checkzone` is the gate. A zone file that fails
it never reaches a name server. Try breaking the YAML
— delete a value, or put a word where an address goes
— regenerate, and watch `named-checkzone` refuse it.
That refusal is the whole point: the error is caught
here, on your laptop, instead of in production at
2 a.m.

Fix the YAML and regenerate until it passes.

### 3. Load the generated zone

Add the zone to `ns1`, the same way Lab 02 did:

```
zone "lab.example" {
        type primary;
        file "/etc/bind/zones/db.lab.example";
};
```

Copy the generated file into the zones directory and
reload:

```bash
cp /tmp/lab.example.db dns/ns1/zones/db.lab.example
docker compose exec ns1 rndc reload
docker compose exec client dig @ns1 www.lab.example +short
docker compose exec client dig @ns1 status.lab.example +short
```

Expected: `172.30.0.80` for both — including the
record you added. The YAML is now the truth, and the
zone file is just its output. If the two ever disagree,
regenerate; never hand-edit the output.

### 4. Dynamic updates with nsupdate

Some records change too often for the edit-generate-
reload cycle — a laptop that gets a new address, a
service that registers itself. For those, BIND accepts
updates over the DNS protocol itself, with `nsupdate`.

The `dyn.corp.lab` zone accepts updates from the lab
network (see the `allow-update` line in
`dns/ns1/named.conf` — and note the comment above it:
this is a lab-only setting, never a production one).
Add a record without touching any file:

```bash
docker compose exec client nsupdate <<'EOF'
server 172.30.0.10
zone dyn.corp.lab
update add laptop.dyn.corp.lab 300 A 172.30.0.99
send
EOF
docker compose exec client dig @ns1 laptop.dyn.corp.lab +short
```

Expected: `172.30.0.99`. The record exists, and no
zone file on disk contains it — it lives in `ns1`'s
journal (`dns/ns1/zones/db.dyn.corp.lab.jnl`) until
the zone is dumped. The journal file is git-ignored;
on Linux it is owned by root inside the container, so
if you ever need to remove it by hand, do it from
inside the container
(`docker compose exec ns1 rm -f /etc/bind/zones/*.jnl`)
or run `tools/reset-lab.sh`, which does that for you.
Check that the resolver sees it too:

```bash
docker compose exec client dig @resolver laptop.dyn.corp.lab +short
```

Expected: `172.30.0.99`. Now delete it, the same way:

```bash
docker compose exec client nsupdate <<'EOF'
server 172.30.0.10
zone dyn.corp.lab
update delete laptop.dyn.corp.lab A
send
EOF
docker compose exec client dig @ns1 laptop.dyn.corp.lab
```

Status `NXDOMAIN`. Dynamic updates are powerful and
dangerous in exactly equal measure: anyone who can
reach the server can change the zone. That is why real
deployments gate `allow-update` behind a TSIG key, and
why this lab's open update rule is marked lab-only.

### 5. A health check that runs itself

A zone that nobody checks will drift — Lab 02's stale
record proved that. The repo ships a health check,
`tools/dns-health-check.sh`: it asks the resolver for
the names that must always resolve, and fails loudly
on the first one that does not. Run it:

```bash
docker compose exec -T client bash /tools/dns-health-check.sh
```

Example output:

```
OK   www.corp.lab -> 172.30.0.80
OK   www.example.lab -> 172.30.0.80
OK   api.example.lab -> 172.30.0.80
OK   intranet.corp.lab -> 172.30.0.80
OK   ns1.corp.lab -> 172.30.0.10
OK   ns2.corp.lab -> 172.30.0.11
OK   nosuchname.corp.lab -> NXDOMAIN
ALL CHECKS PASSED
```

Now schedule it. On the host (Linux or macOS), add a
cron job that runs it every fifteen minutes and logs
the result:

```bash
crontab -e
```

Add this line (adjust the path to where you cloned the
repo):

```
*/15 * * * * docker compose -f /home/you/Its-Always-DNS/docker-compose.yml exec -T client bash /tools/dns-health-check.sh >> /home/you/Its-Always-DNS/dns-health.log 2>&1
```

(Windows: Task Scheduler can run the same command on
the same schedule. The lab works without the cron step
— the point is the check, not the scheduler.)

Prove the check catches a real fault. Break a record
on purpose — point `www` at the dead `.99` address —
and run the check by hand:

```bash
sed -i -E 's/^www[[:space:]]+IN[[:space:]]+A[[:space:]]+172\.30\.0\.80/www     IN      A       172.30.0.99/' dns/ns1/zones/db.corp.lab
python3 tools/bump-serial.py dns/ns1/zones/db.corp.lab
docker compose exec ns1 rndc reload
docker compose restart resolver
sleep 5
docker compose exec -T client bash /tools/dns-health-check.sh; echo "exit code: $?"
```

(Restarting the resolver flushes its cache — Lab 03
again. Without the restart, the check would keep
seeing the cached good answer for up to 300 seconds,
and a monitoring check that queries through a cache
can mask a fault for exactly that long. That is worth
knowing before you trust any DNS monitor.)

Expected: `FAIL www.corp.lab -> 172.30.0.99 (expected
172.30.0.80)` and a non-zero exit code. The check
caught it. Fix the record:

```bash
sed -i -E 's/^www[[:space:]]+IN[[:space:]]+A[[:space:]]+172\.30\.0\.99/www     IN      A       172.30.0.80/' dns/ns1/zones/db.corp.lab
python3 tools/bump-serial.py dns/ns1/zones/db.corp.lab
docker compose exec ns1 rndc reload
docker compose restart resolver
sleep 5
docker compose exec -T client bash /tools/dns-health-check.sh | tail -1
```

Expected: `ALL CHECKS PASSED`.

## Check your work

- [ ] `generate-zone.py` produces a zone file from
      `records.yaml`, including a record you added.
- [ ] `named-checkzone` passes on the generated file,
      and fails on a deliberately broken one.
- [ ] `www.lab.example` and your added record resolve
      from `ns1`.
- [ ] `nsupdate` adds `laptop.dyn.corp.lab`, the
      resolver sees it, and `nsupdate delete` removes
      it.
- [ ] `dns-health-check.sh` prints `ALL CHECKS PASSED`
      on a healthy stack, and fails with a non-zero
      exit code when `www.corp.lab` points at `.99`.
- [ ] A cron entry (or scheduled task) runs the health
      check every fifteen minutes.

## Troubleshooting

- **`named-checkzone` says `loading from master file
  /tmp/lab.example.db failed`:** read the error line —
  it names the record and the problem. Usually a
  missing value in the YAML, or a CNAME target without
  its trailing dot.
- **`nsupdate` says `update failed: REFUSED`:** the
  `server` line must be `172.30.0.10` (ns1), and the
  `zone` line must be `dyn.corp.lab`. Other zones do
  not accept updates.
- **The health check fails right after a fix:** the
  resolver cached the broken answer. Wait out the TTL
  (65 seconds covers the 60-second records) or restart
  the resolver to flush the cache.
- **Cron runs the check but the log is empty:** cron's
  `PATH` is minimal and `docker` may not be on it. Use
  the full path to `docker` in the crontab line (find
  it with `command -v docker`), or run the check by
  hand to confirm it works before scheduling it.

## Next

[Capstone — The Internet Is Down (It's DNS)](../capstone)
