# Lab 03 — Caching & TTL

## Objective

Watch DNS caching happen in real time. You will see a
TTL count down second by second, change a record and
watch the old answer linger until the TTL expires, and
learn why negative answers (NXDOMAIN) are cached too —
and why "wait five minutes" is real advice, not a
brush-off.

## Prerequisites

- Lab 00 done: the stack is up.
- Lab 02 done: you know what a TTL is and where it
  lives in a zone file.

## Steps

### 1. Watch a TTL count down

The resolver caches answers, and every cached answer
carries the seconds it has left. Ask for the same name
twice, a few seconds apart:

```bash
docker compose exec client dig @resolver temp.corp.lab +noall +answer
sleep 10
docker compose exec client dig @resolver temp.corp.lab +noall +answer
```

Example output — first query, then ten seconds later:

```
temp.corp.lab.          60      IN      A       172.30.0.80
temp.corp.lab.          50      IN      A       172.30.0.80
```

The TTL on `temp` is 60 seconds, and it ticks down.
When it hits zero, the resolver asks `ns1` again. Run
the helper script to watch it happen live:

```bash
bash labs/03-caching-and-ttl/watch-ttl.sh temp.corp.lab
```

It queries once a second for 70 seconds and prints the
TTL each time. You will see it fall from 60 to 0, then
jump back to 60 as the resolver re-fetches. That jump
is the cache refilling.

Now compare with a 300-second record:

```bash
docker compose exec client dig @resolver www.corp.lab +noall +answer
sleep 10
docker compose exec client dig @resolver www.corp.lab +noall +answer
```

The TTL falls from 300, ten seconds at a time. The
number is the same idea at a different scale — and it
is why a bad record with a long TTL is a much bigger
problem than a bad record with a short one.

### 2. Change a record, then watch the old answer linger

This is the experiment that makes TTL real. Change
`temp` to a different address:

```bash
sed -i '/^temp[[:space:]]/s/172.30.0.80/172.30.0.99/' dns/ns1/zones/db.corp.lab
python3 tools/bump-serial.py dns/ns1/zones/db.corp.lab
docker compose exec ns1 rndc reload
```

Now ask the authoritative server — it has the new
answer immediately:

```bash
docker compose exec client dig @ns1 temp.corp.lab +short
```

Expected: `172.30.0.99`.

And ask the resolver:

```bash
docker compose exec client dig @resolver temp.corp.lab +short
```

Expected: `172.30.0.80` — the OLD answer. The zone is
fixed, the primary serves the fix, and the resolver
still lies to you, because the TTL has not expired.
Nothing is broken. This is caching working exactly as
designed, and it is the reason every DNS change comes
with a "wait for propagation" warning.

Wait out the TTL (60 seconds at most) and ask again:

```bash
sleep 65
docker compose exec client dig @resolver temp.corp.lab +short
```

Expected: `172.30.0.99`. The cache expired, the
resolver re-fetched, and the new answer arrived.

Put the record back the way you found it:

```bash
sed -i '/^temp[[:space:]]/s/172.30.0.99/172.30.0.80/' dns/ns1/zones/db.corp.lab
python3 tools/bump-serial.py dns/ns1/zones/db.corp.lab
docker compose exec ns1 rndc reload
sleep 65
docker compose exec client dig @resolver temp.corp.lab +short
```

Expected: `172.30.0.80`.

### 3. Negative caching: wrong answers get cached too

Ask for a name that does not exist:

```bash
docker compose exec client dig @resolver nosuchname.corp.lab
```

Example output (trimmed):

```
;; ->>HEADER<<- opcode: QUERY, status: NXDOMAIN
```

NXDOMAIN — the name does not exist. Now ask again and
look at the authority section:

```bash
docker compose exec client dig @resolver nosuchname.corp.lab
```

The second answer comes from cache (query time 0 msec)
and carries the zone's SOA record with the `minimum`
timer (60 seconds) as its TTL. The resolver cached the
fact that the name does NOT exist, for 60 seconds.
During that minute, even if you create the record on
`ns1`, the resolver will keep saying NXDOMAIN.

Prove it. Create the record:

```bash
docker compose exec client nsupdate <<'EOF'
server 172.30.0.10
zone dyn.corp.lab
update add testme.dyn.corp.lab 60 A 172.30.0.80
send
EOF
```

(That is Lab 06's `nsupdate` — here it is just a way to
create a record quickly. The `dyn.corp.lab` zone
accepts updates from the lab network.)

Ask the authoritative server — the record is there:

```bash
docker compose exec client dig @ns1 testme.dyn.corp.lab +short
```

Expected: `172.30.0.80`.

Ask the resolver for a name in the SAME zone that does
not exist, twice, then create it and ask again:

```bash
docker compose exec client dig @resolver ghost.dyn.corp.lab | grep status
docker compose exec client nsupdate <<'EOF'
server 172.30.0.10
zone dyn.corp.lab
update add ghost.dyn.corp.lab 60 A 172.30.0.80
send
EOF
docker compose exec client dig @resolver ghost.dyn.corp.lab | grep status
```

The first `grep` prints `status: NXDOMAIN`. The second
also prints `status: NXDOMAIN` — the negative answer
was cached, and the record you just created is
invisible to the resolver until the negative TTL
expires. Wait 65 seconds and ask a third time:

```bash
sleep 65
docker compose exec client dig @resolver ghost.dyn.corp.lab +short
```

Expected: `172.30.0.80`.

Clean up the two records you made:

```bash
docker compose exec client nsupdate <<'EOF'
server 172.30.0.10
zone dyn.corp.lab
update delete testme.dyn.corp.lab A
update delete ghost.dyn.corp.lab A
send
EOF
```

### 4. The rule this lab teaches

When you change DNS, two clocks start:

1. **The TTL clock.** The old answer lives in every
   cache that holds it until its TTL runs out. Lower
   the TTL *before* a change you know is coming — a
   migration, a failover — and the wait shrinks from
   hours to minutes.
2. **The serial clock.** The secondary only picks up a
   change when the serial goes up. No bump, no transfer
   — the secondary serves the old zone indefinitely,
   no matter what the TTL says.

A DNS change is not done when the zone file is edited.
It is done when the TTL has expired everywhere that
matters, and the serial has gone up.

## Check your work

- [ ] `watch-ttl.sh temp.corp.lab` shows the TTL
      falling from 60 to 0, then jumping back to 60.
- [ ] After changing `temp` to `.99`, `@ns1` answers
      `.99` while `@resolver` still answers `.80` —
      and you can say why.
- [ ] After 65 seconds, `@resolver` answers `.99`.
- [ ] A second query for a missing name comes from
      cache (`Query time: 0 msec`) with status NXDOMAIN.
- [ ] `ghost.dyn.corp.lab` answers NXDOMAIN from the
      resolver right after you create it, then resolves
      after the negative TTL expires.

## Troubleshooting

- **The TTL does not count down:** you are asking
  `@ns1`, not `@resolver`. Authoritative servers always
  report the full TTL from the zone file — only the
  resolver's cached copy ticks down.
- **The TTL jumps back to 60 immediately:** something
  else queried the name and refreshed the cache, or you
  waited past expiry and the resolver re-fetched. Run
  `watch-ttl.sh` and watch one continuous run.
- **The resolver still answers `.80` after 65 seconds:**
  the TTL on the record you changed was 300, not 60 —
  check the zone file. The `temp` record is the only
  one with a 60-second TTL on purpose.
- **`nsupdate` says `update failed: REFUSED`:** you
  aimed it at the wrong server, or the zone in the
  `zone` line does not match. The dynamic zone is
  `dyn.corp.lab`, on `172.30.0.10`.

## Next

[Lab 04 — "It's Always DNS"](../04-its-always-dns)
