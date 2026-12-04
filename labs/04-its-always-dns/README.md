# Lab 04 — "It's Always DNS"

## Objective

Learn to answer "is it DNS?" with evidence, not a
guess. You will diagnose by layer — containers, name
server, secondary, resolver, client, web server — and
learn the four answers DNS gives you (NXDOMAIN,
SERVFAIL, timeout, wrong answer), what each one means,
and which layer to blame for each.

## Prerequisites

- Lab 00 done: the stack is up.
- Labs 01–03 done: you can read a `dig` answer, you
  know what a TTL does, and you have edited a zone.

## Steps

### 1. The method: diagnose by layer

Most DNS debugging is not DNS knowledge. It is the
discipline of checking one layer at a time, bottom up,
and stopping at the first layer that fails. The lab
ships a script that does exactly that:

```bash
bash labs/04-its-always-dns/diagnose.sh
```

Example output on a healthy stack:

```
OK   containers: ns1, ns2, resolver, client, web are running
OK   ns1 answers: dig @ns1 www.corp.lab -> 172.30.0.80
OK   ns2 agrees: same answer, SOA serial 2026120303 on both
OK   resolver answers: dig @resolver www.corp.lab -> 172.30.0.80
OK   client default: dig www.corp.lab (no @server) -> 172.30.0.80
OK   web by name: curl http://www.corp.lab/ returns the welcome page
OK   web by IP: curl http://172.30.0.80/ returns the welcome page
OK   internet: example.com resolves (advisory only)

ALL LAYERS OK
```

(The SOA serial in your output will differ — it goes
up every time a zone is edited. What matters is that
`ns1` and `ns2` agree.)

The order is the method. If `ns1` does not answer,
nothing above it can work, and blaming the resolver
wastes an hour. If the web server answers by IP but
not by name, the problem is DNS by elimination — the
app is fine. If it answers by neither, DNS is not the
problem at all, and no amount of staring at zone files
will fix the web server.

Run it now, while everything works, so you know what
healthy looks like. Then break things.

### 2. The four answers

DNS has four ways to say no, and they mean four
different things. Produce each one:

**NXDOMAIN — "this name does not exist."**

```bash
docker compose exec client dig @ns1 nosuchname.corp.lab
```

Status `NXDOMAIN`. The server is up, the zone loaded,
and the name is simply not in it. Check your spelling
before anything else — and remember Lab 03, that a
negative answer is cached for the SOA minimum (60
seconds here), so a name you *just* created can still
answer NXDOMAIN from the resolver.

**SERVFAIL — "I tried, and something is wrong on my side."**

```bash
bash labs/04-its-always-dns/break.sh cname-loop
docker compose exec client dig @ns1 loop1.example.lab
```

Status `SERVFAIL`. A CNAME loop (`loop1` points at
`loop2`, `loop2` points at `loop1`) makes the server
chase its own tail until it gives up. SERVFAIL means
the server is broken or its data is broken — not that
the name is missing. Fix it:

```bash
bash labs/04-its-always-dns/fix.sh
bash labs/04-its-always-dns/diagnose.sh | tail -2
```

**Timeout — "nobody answered at all."**

```bash
bash labs/04-its-always-dns/break.sh ns1-down
docker compose exec client dig @ns1 www.corp.lab
```

`dig` waits, retries, and gives up: `connection timed
out; no servers could be reached`. A timeout means the
server is down, the network path is broken, or a
firewall is dropping the packets — the query never got
an answer of any kind. Distinguish it from SERVFAIL:
SERVFAIL is an answer from a live server, timeout is
silence. Fix it:

```bash
bash labs/04-its-always-dns/fix.sh
```

**Wrong answer — the most dangerous one.**

```bash
bash labs/04-its-always-dns/break.sh stale-cache
docker compose exec client dig @ns1 www.example.lab +short
docker compose exec client dig @resolver www.example.lab +short
```

`@ns1` says `172.30.0.80` (right). `@resolver` says
`172.30.0.99` (wrong — a stale cached answer from
before the zone was fixed). Nothing errors. Nothing
times out. The answer is simply wrong, and every tool
that trusts it goes to the wrong server. The only way
to catch a wrong answer is to compare two sources of
truth: the authoritative server against the resolver.
That comparison is the single most valuable DNS habit
there is. Fix it:

```bash
bash labs/04-its-always-dns/fix.sh
```

### 3. The dead resolver

The client's `resolv.conf` is one line pointing at the
lab resolver. Point it at a dead address and watch the
whole client go blind — while every server stays
healthy:

```bash
bash labs/04-its-always-dns/break.sh dead-resolver
bash labs/04-its-always-dns/diagnose.sh
```

Layers 1–4 pass; layer 5 fails. The servers are fine.
The client is asking the wrong address. This is the
most common "DNS is down" report in real life, and it
is never the DNS server's fault:

```bash
docker compose exec client cat /etc/resolv.conf
```

Fix it:

```bash
bash labs/04-its-always-dns/fix.sh
```

(`fix.sh` restarts the client container, and Docker
rewrites its `resolv.conf` from the compose file.)

### 4. UDP vs TCP: the firewall test

DNS usually travels over UDP, and a firewall that
blocks UDP port 53 while allowing TCP produces a
particular symptom: normal queries time out, but the
same query over TCP works. Test both, on purpose:

```bash
docker compose exec client dig @ns1 www.corp.lab +notcp +short
docker compose exec client dig @ns1 www.corp.lab +tcp +short
```

Both should answer `172.30.0.80`. If one day only the
second one works, you are looking at a UDP block —
check the firewall before you check the zone. The
reverse (TCP blocked, UDP fine) breaks large answers
first: a query whose answer does not fit in a UDP
packet retries over TCP, and fails. If `dig` works for
small names and fails for names with many records,
suspect TCP 53.

### 5. Search domains: the silent suffix

`resolv.conf` can carry a `search` list, and a bare
name gets each suffix tried in turn. Inside the client
there is no search list, so `dig www` fails cleanly.
Add one and watch a bare name resolve to something
you did not type:

```bash
docker compose exec client sh -c 'echo "nameserver 172.30.0.53" > /etc/resolv.conf; echo "search corp.lab" >> /etc/resolv.conf'
docker compose exec client dig www +short
docker compose exec client cat /etc/resolv.conf
```

`www` resolved to `172.30.0.80` because the search list
appended `corp.lab`. Now the same bare name on a laptop
with `search example.com` resolves somewhere else
entirely — and two people typing the same short name
get different servers. That is why runbooks say to use
fully qualified names, and why a bare name in a ticket
is not enough to reproduce a problem. Restore the
client:

```bash
bash labs/04-its-always-dns/fix.sh
```

## Check your work

- [ ] `diagnose.sh` prints `ALL LAYERS OK` on a
      healthy stack.
- [ ] You produced all four answers and can say what
      each one means: NXDOMAIN, SERVFAIL, timeout,
      wrong answer.
- [ ] After `break.sh ns1-down`, `diagnose.sh` fails
      at layer 2 and `fix.sh` restores it.
- [ ] After `break.sh dead-resolver`, `diagnose.sh`
      fails at layer 5 while layers 1–4 pass.
- [ ] After `break.sh stale-cache`, `@ns1` and
      `@resolver` disagree about `www.example.lab`,
      and you can say which one is telling the truth.
- [ ] `dig +tcp` and `dig +notcp` both answer, and
      you know which one to suspect if only TCP works.

## Troubleshooting

- **`diagnose.sh` fails at layer 1:** the stack is not
  up. `docker compose up -d`, wait a few seconds, retry.
- **`diagnose.sh` fails at layer 8 only:** the laptop
  has no internet, or the client's DNS path to the
  internet is broken. Layer 8 is advisory — the lab
  does not need the internet.
- **`fix.sh` did not fix it:** `fix.sh` restarts the
  containers and restores the zone files, but it cannot
  undo a hand edit you made outside `break.sh`. Check
  `git status` in the repo — any modified file under
  `dns/` is a suspect — and restore it with
  `git checkout -- <file>`.
- **You broke something and cannot remember what:**
  `bash tools/reset-lab.sh` throws the whole stack away
  and starts clean. Zone files in the repo are
  untouched by it; restore those with `git checkout`
  if you edited them.

## Next

[Lab 05 — Split Horizon](../05-split-horizon)
