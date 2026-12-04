# Lab 04 — "It's Always DNS"

Learn to answer "is it DNS?" with evidence, not a
guess: diagnose by layer, and learn the four answers
DNS gives you.

## The method

Check one layer at a time, bottom up, and stop at the
first layer that fails. The lab ships a script that
does exactly that:

```bash
bash labs/04-its-always-dns/diagnose.sh
```

Containers → `ns1` answers → `ns2` agrees → resolver
answers → client default path → web by name → web by
IP. If the web server answers by IP but not by name,
the problem is DNS by elimination. If it answers by
neither, DNS is not the problem at all.

## The four answers

- **NXDOMAIN** — "this name does not exist." The
  server is up, the zone loaded, the name is not in
  it. Check your spelling first.
- **SERVFAIL** — "I tried, and something is wrong on
  my side." A CNAME loop makes the server chase its
  own tail until it gives up. The server or its data
  is broken — not the name.
- **Timeout** — silence. The server is down, the path
  is broken, or a firewall is dropping packets.
  SERVFAIL is an answer from a live server; timeout is
  no answer at all.
- **Wrong answer** — the most dangerous one. Nothing
  errors, nothing times out, the answer is simply
  wrong. Catch it only by comparing two sources of
  truth: the authoritative server against the resolver.

## Practice

```bash
bash labs/04-its-always-dns/break.sh ns1-down
bash labs/04-its-always-dns/break.sh dead-resolver
bash labs/04-its-always-dns/break.sh cname-loop
bash labs/04-its-always-dns/break.sh stale-cache
bash labs/04-its-always-dns/fix.sh
```

One scenario at a time: break it, run `diagnose.sh`,
read which layer fails, fix it. The dead-resolver
scenario is the most common "DNS is down" report in
real life — the client is asking the wrong address
while every server stays healthy.

## UDP vs TCP

DNS usually travels over UDP. If normal queries time
out but `dig +tcp` works, you are looking at a UDP
block — check the firewall before the zone. If `dig`
works for small names and fails for names with many
records, suspect TCP 53: large answers retry over TCP.

Full lab, with every step and the troubleshooting list:
[lab README](../../labs/04-its-always-dns).

Next: [Lab 05 — Split Horizon](Lab-05-Split-Horizon)
