# Lab 01 — Anatomy of a Lookup

Trace a DNS lookup from the moment you type a name to
the moment an answer comes back: recursive vs
iterative, root to TLD to authoritative, and what
`resolv.conf` actually does.

## Recursive vs iterative

- **Recursive:** "Go and find the answer for me." Your
  laptop asks its resolver once and gets one answer.
  The answer carries flags `rd` (recursion desired)
  and `ra` (recursion available).
- **Iterative:** "I do not know, but here is who might."
  Resolvers ask each other this way. `ns1` is
  authoritative-only — it answers with flag `aa` and
  no `ra`, and refuses names it does not own:

```bash
docker compose exec client dig @ns1 www.corp.lab
docker compose exec client dig @ns1 www.google.com
```

The second returns status `REFUSED`. An
authoritative-only server refusing to do your homework
is correct behaviour.

## Trace the chain

```bash
docker compose exec client dig +trace example.com | head -40
```

Four levels: root (`.`) → TLD (`com.`) →
authoritative (`example.com.`) → answer. Every lookup
for an unseen name follows exactly this path.

```bash
docker compose exec client dig +trace www.corp.lab
```

It fails at the root: `.lab` is not a real TLD, so the
root has no delegation for it. That is why the lab
resolver forwards `.lab` to `ns1` instead of looking
it up on the internet.

## What resolv.conf does

```bash
docker compose exec client cat /etc/resolv.conf
```

One line — `nameserver 172.30.0.53` — is the whole
reason plain `dig www.corp.lab` works inside the
client. Your laptop's `resolv.conf` points somewhere
else entirely, which is why the same name fails there.
Same name, different resolver, different world.

## Read the answer

```bash
docker compose exec client dig @resolver www.example.lab
docker compose exec client dig @resolver www.example.lab | grep "Query time"
```

The first query takes a few milliseconds (the resolver
asked `ns1`); the second takes 0 msec — the answer was
cached. Caching is Lab 03.

Full lab, with every step and the troubleshooting list:
[lab README](../../labs/01-anatomy-of-a-lookup).

Next: [Lab 02 — Records & Zones](Lab-02-Records-and-Zones)
