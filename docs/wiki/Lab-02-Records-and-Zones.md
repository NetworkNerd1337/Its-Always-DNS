# Lab 02 — Records & Zones

Write a zone file by hand, load it into `ns1`, and
prove every record resolves — then break it with one
typo and find the mistake in the log.

## The record types

| Type | What it says |
| --- | --- |
| `SOA` | Who owns this zone, and its timers |
| `NS` | Which servers are authoritative |
| `A` / `AAAA` | A name → an IPv4 / IPv6 address |
| `CNAME` | A name → another name |
| `MX` | Where mail for this zone goes |
| `TXT` | Free-form text (SPF lives here) |
| `PTR` | An IP → a name (reverse DNS) |

Three rules that catch everyone exactly once:

1. **A name without a trailing dot gets the origin
   appended.** `blog CNAME www.example.lab` (no dot)
   creates `www.example.lab.corp.lab.`
2. **The SOA serial must go up on every edit**, or the
   secondary never picks the change up.
3. **TTL is per-record, in seconds.** `$TTL 300` is the
   default; a record can override it.

## Prove the shipped zone

```bash
docker compose exec client dig @ns1 www.corp.lab +short
docker compose exec client dig @ns1 blog.example.lab +short
docker compose exec client dig @ns1 corp.lab MX +short
docker compose exec client dig @ns1 -x 172.30.0.80 +short
```

A CNAME answer has two lines — the alias, then the
address it points at. Also find the stale record:
`old-www.corp.lab` answers `172.30.0.200`, and nothing
answers there. DNS serves stale records happily,
forever, until a human notices.

## Write your own zone

Copy the starter into the zones directory, fill in the
blanks, add the zone block to `dns/ns1/named.conf`,
and reload — no restart needed:

```bash
cp labs/02-records-and-zones/starter.db.practice.lab dns/ns1/zones/db.practice.lab
docker compose exec ns1 rndc reload
docker compose exec client dig @ns1 www.practice.lab +short
```

Then break it: remove the trailing dot from your
CNAME and watch `blog` point at
`www.practice.lab.practice.lab.` — DNS did exactly
what you wrote. Fix it, bump the serial with
`tools/bump-serial.py`, reload. Then delete a line
from the SOA and reload: `rndc` reports an error and
the old zone keeps serving. Read the error in
`docker compose logs ns1` — that log line is the first
thing to read in any "DNS just broke" incident.

Full lab, with every step and the troubleshooting list:
[lab README](../../labs/02-records-and-zones).

Next: [Lab 03 — Caching & TTL](Lab-03-Caching-and-TTL)
