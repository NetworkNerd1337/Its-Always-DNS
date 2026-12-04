# Lab 02 — Records & Zones

## Objective

Write a zone file by hand, load it into `ns1`, and
prove every record resolves. You will use the record
types that make up 99% of real DNS — A, AAAA, CNAME,
MX, TXT, NS, SOA, PTR — and you will break a zone with
one typo and find the mistake in the log, the way a
real outage starts.

## Prerequisites

- Lab 00 done: the stack is up.
- Lab 01 done: you can tell an authoritative answer
  from a recursive one.

## Steps

### 1. Read the zone you already have

The `corp.lab` zone lives at
`dns/ns1/zones/db.corp.lab` in the repo, mounted into
`ns1` at `/etc/bind/zones/`. Open it and find each
record type:

| Type | What it says | Example in `corp.lab` |
| --- | --- | --- |
| `SOA` | Who owns this zone, and its timers | `ns1.corp.lab. admin.corp.lab. ( 2026120301 ... )` |
| `NS` | Which servers are authoritative | `ns1.corp.lab.`, `ns2.corp.lab.` |
| `A` | A name → an IPv4 address | `www → 172.30.0.80` |
| `AAAA` | A name → an IPv6 address | `www → 2001:db8::80` |
| `CNAME` | A name → another name | (in `example.lab`: `blog → www.example.lab.`) |
| `MX` | Where mail for this zone goes | `10 mail.corp.lab.` |
| `TXT` | Free-form text (SPF lives here) | `"v=spf1 mx -all"` |
| `PTR` | An IP → a name (reverse DNS) | (in `db.172.30.0`: `80 → web.corp.lab.`) |

Three rules that catch everyone exactly once:

1. **A name in a zone file that does not end in a dot
   gets the origin appended.** `www` means
   `www.corp.lab.` because of `$ORIGIN corp.lab.` at
   the top. `www.example.lab.` (with the dot) means
   exactly that. Forgetting the dot on a CNAME target
   is the classic typo: `blog CNAME www.example.lab`
   (no dot) would create `www.example.lab.corp.lab.`
2. **The SOA serial must go up on every edit**, or the
   secondary never picks the change up. The serial here
   is date-based: `2026120301` is 2026-12-03, change 01.
3. **TTL is per-record, in seconds.** `$TTL 300` at the
   top is the default; a record can override it
   (`temp 60 IN A ...` lives for 60 seconds).

Verify what is actually loaded, record by record:

```bash
docker compose exec client dig @ns1 www.corp.lab +short
docker compose exec client dig @ns1 www.corp.lab AAAA +short
docker compose exec client dig @ns1 blog.example.lab +short
docker compose exec client dig @ns1 corp.lab MX +short
docker compose exec client dig @ns1 corp.lab TXT +short
docker compose exec client dig @ns1 -x 172.30.0.80 +short
```

Expected answers: `172.30.0.80`, `2001:db8::80`,
`www.example.lab.` then `172.30.0.80` (a CNAME answer
has two lines — the alias, then the address it points
at), `10 mail.corp.lab.`, `"v=spf1 mx -all"`,
`web.corp.lab.`.

### 2. Find the stale record

`corp.lab` has a record that points at a server that
no longer exists. Find it:

```bash
docker compose exec client dig @ns1 old-www.corp.lab +short
```

It answers `172.30.0.200` — and nothing answers at
that address:

```bash
docker compose exec client curl --max-time 3 http://172.30.0.200/ || echo "nothing there"
```

A stale record is not an error to DNS. The server
answers it happily, forever, until a human notices.
This is the kind of thing Lab 06's health check exists
to catch.

### 3. Write your own zone

You are going to add a zone of your own:
`practice.lab`. A starter file is in this lab's
directory — copy it into the zones directory, fill in
the blanks, and load it.

```bash
cp labs/02-records-and-zones/starter.db.practice.lab dns/ns1/zones/db.practice.lab
```

Open `dns/ns1/zones/db.practice.lab` and fill in:

- Your name as the admin contact (`admin` → your name,
  with dots instead of `@`: `ryan.example.` means
  `ryan@example.` — the `@` in an SOA is written as a
  dot, which confuses everyone exactly once).
- An `A` record for `www` pointing at the web server
  (`172.30.0.80`).
- A `CNAME` for `blog` pointing at `www.practice.lab.`
  (with the trailing dot).
- An `MX` record pointing at `mail.practice.lab.`, and
  an `A` record for `mail`.
- A `TXT` record of your own choosing.

Then tell `ns1` about the new zone. Add this block to
`dns/ns1/named.conf`, after the `example.lab` zone:

```
zone "practice.lab" {
        type primary;
        file "/etc/bind/zones/db.practice.lab";
};
```

Reload the config (no restart needed — this is what
`rndc` is for):

```bash
docker compose exec ns1 rndc reload
docker compose exec client dig @ns1 www.practice.lab +short
```

Expected: `172.30.0.80`. Now prove the whole zone:

```bash
docker compose exec client dig @ns1 blog.practice.lab +short
docker compose exec client dig @ns1 practice.lab MX +short
docker compose exec client dig @ns1 practice.lab TXT +short
```

### 4. Break it with one typo, then read the log

This is the most useful ten minutes in the series.
Remove the trailing dot from your CNAME:

```bash
sed -i 's/www.practice.lab\./www.practice.lab/' dns/ns1/zones/db.practice.lab
docker compose exec ns1 rndc reload
docker compose exec client dig @ns1 blog.practice.lab +short
```

`blog` now answers with an address — but for the wrong
name. Ask for the full answer and read it:

```bash
docker compose exec client dig @ns1 blog.practice.lab
```

The CNAME now points at
`www.practice.lab.practice.lab.` — the origin got
appended, because the name did not end in a dot. DNS
did exactly what you wrote. It always does.

Fix it (put the dot back), bump the serial with the
helper script, and reload:

```bash
sed -i 's/www.practice.lab$/www.practice.lab./' dns/ns1/zones/db.practice.lab
python3 tools/bump-serial.py dns/ns1/zones/db.practice.lab
docker compose exec ns1 rndc reload
docker compose exec client dig @ns1 blog.practice.lab +short
```

Expected: `www.practice.lab.` then `172.30.0.80`.

Now break the zone file itself — delete a closing
parenthesis from the SOA and reload:

```bash
cp dns/ns1/zones/db.practice.lab /tmp/practice.lab.good
sed -i '/minimum (negative cache TTL)/d' dns/ns1/zones/db.practice.lab
docker compose exec ns1 rndc reload
```

`rndc reload` will report an error, and the old zone
keeps serving — BIND refuses to load a broken zone
rather than serve half of one. Read the error in the
log:

```bash
docker compose logs ns1 --tail 20
```

You will see a `loading from master file ... failed`
line naming the zone and the line number. That log line
is the first thing to read in any "DNS just broke"
incident.

Restore the good copy and reload:

```bash
cp /tmp/practice.lab.good dns/ns1/zones/db.practice.lab
docker compose exec ns1 rndc reload
docker compose exec client dig @ns1 www.practice.lab +short
```

### 5. Clean up (or keep it)

Your `practice.lab` zone is yours. If you keep it, add
it to the resolver's forwarding in
`dns/resolver/unbound.conf` (a `forward-zone` for
`practice.lab`, like the ones for `corp.lab`) and
restart the resolver — otherwise only `@ns1` queries
can see it, because the resolver does not know where
`practice.lab` lives. If you do not want it, remove the
zone block from `named.conf`, delete the zone file, and
`rndc reload`.

## Check your work

- [ ] `dig @ns1 www.corp.lab` → `172.30.0.80`;
      `AAAA` → `2001:db8::80`.
- [ ] `dig @ns1 blog.example.lab` returns two lines:
      the CNAME and the A record it points at.
- [ ] `dig @ns1 corp.lab MX` → `10 mail.corp.lab.`;
      `TXT` → `"v=spf1 mx -all"`.
- [ ] `dig @ns1 -x 172.30.0.80` → `web.corp.lab.`.
- [ ] Your `practice.lab` zone loads and
      `www.practice.lab` resolves to `172.30.0.80`.
- [ ] You saw the CNAME-without-a-dot misdirect, and
      the broken-zone error in `docker compose logs ns1`.

## Troubleshooting

- **`rndc reload` says `connection refused`:** `named`
  is not running, or the controls key does not match.
  `docker compose restart ns1`, wait a few seconds,
  retry.
- **Your zone loads but `dig` says NXDOMAIN:** the
  zone block in `named.conf` has a typo in the zone
  name, or the `$ORIGIN` in the file does not match the
  zone name. The two must agree exactly.
- **`dig` answers with the OLD record after your edit:**
  you edited the file but did not `rndc reload`, or
  you are asking the resolver, which cached the old
  answer — ask `@ns1` directly to see the authoritative
  truth, and remember Lab 03.
- **Serial confusion:** `dig @ns1 corp.lab SOA` and
  `dig @ns2 corp.lab SOA` print the serials. After a
  reload with a bumped serial, `ns2` should match `ns1`
  within seconds (NOTIFY + transfer). If they differ
  and you did NOT bump the serial, that is the bug —
  see the capstone.

## Next

[Lab 03 — Caching & TTL](../03-caching-and-ttl)
