# Lab 01 — Anatomy of a Lookup

## Objective

Trace a DNS lookup from the moment you type a name to
the moment an answer comes back. You will tell a
recursive lookup apart from an iterative one, read a
`dig +trace` from root to answer, and learn what
`resolv.conf` actually does — by watching your own
resolver do it.

## Prerequisites

- Lab 00 done: the stack is up and `dig @ns1
  www.corp.lab` answers.
- An internet connection, for steps 4 and 5 only. The
  `.lab` exercises work with no internet at all.

## Steps

### 1. Two kinds of question

Every DNS conversation is one of two kinds:

- **Recursive:** "Go and find the answer for me, and do
  not come back until you have it." This is what your
  laptop asks its resolver. Your laptop does one query
  and gets one answer.
- **Iterative:** "I do not know the answer, but here is
  who might." This is what resolvers ask each other.
  A resolver asks the root, the root points at the TLD,
  the TLD points at the authoritative server, and the
  authoritative server answers.

Run both kinds against your own stack. First, the
recursive question — the client asks the resolver, and
the resolver does all the work:

```bash
docker compose exec client dig www.corp.lab
```

Look at the flags in the answer: `qr rd ra` — `rd`
means "recursion desired" (the client asked for it)
and `ra` means "recursion available" (the resolver
did it).

Now the iterative question — ask `ns1` directly. `ns1`
is authoritative-only, so it will not go and find
anything for you:

```bash
docker compose exec client dig @ns1 www.corp.lab
```

The flags here are just `qr aa` — `aa` means
"authoritative answer", and there is no `ra`, because
`ns1` does not do recursion. Ask it for a name it does
not own and watch what happens:

```bash
docker compose exec client dig @ns1 www.google.com
```

Example output (trimmed):

```
;; ->>HEADER<<- opcode: QUERY, status: REFUSED
```

`REFUSED`, not an answer and not a referral. An
authoritative-only server refuses to do your homework.
That refusal is correct behaviour — and it is the first
thing to check when a server "isn't answering".

### 2. Trace the whole chain

`dig +trace` does the iterative walk itself, starting
at the root, and prints every step. Trace a real domain
first:

```bash
docker compose exec client dig +trace example.com | head -40
```

Example output (trimmed — the exact root server
addresses change over time):

```
.                       518400  IN      NS      a.root-servers.net.
.                       518400  IN      NS      b.root-servers.net.
...
com.                    172800  IN      NS      a.gtld-servers.net.
com.                    172800  IN      NS      b.gtld-servers.net.
...
example.com.            172800  IN      NS      a.iana-servers.net.
example.com.            172800  IN      NS      b.iana-servers.net.
...
example.com.            86400   IN      A       23.215.0.136
```

Four levels: root (`.`) → TLD (`com.`) →
authoritative (`example.com.`) → answer. Every lookup
your resolver does for a name it has never seen follows
exactly this path.

Now trace a lab name:

```bash
docker compose exec client dig +trace www.corp.lab
```

It fails — and the failure is the lesson. `.lab` is not
a real TLD, so the root servers have no delegation for
it. The trace dies at the root with a referral to
nothing. That is why the lab resolver forwards `.lab`
to `ns1` instead of looking it up on the internet: the
internet genuinely does not know these names exist.

### 3. What resolv.conf does

Look at what the client actually uses as its resolver:

```bash
docker compose exec client cat /etc/resolv.conf
```

Example output:

```
nameserver 172.30.0.53
```

One line, and it is the whole reason plain `dig
www.corp.lab` works inside the client: the container
was started with `dns: 172.30.0.53` in
`docker-compose.yml`, so Docker wrote the lab resolver
into its `resolv.conf`. Every tool on the client —
`dig`, `curl`, `getent` — reads this file.

Now look at your laptop's resolver for comparison:

```bash
cat /etc/resolv.conf
```

On macOS or Linux with systemd-resolved you will see
`127.0.0.53` or your router's address — something that
knows nothing about `corp.lab`. That is why `curl
http://www.corp.lab/` fails on your laptop and works in
the client: same name, different resolver, different
world. Lab 04 turns this into a debugging method.

### 4. Read the resolver's work

Ask the resolver for a name and read the whole answer,
not just the IP:

```bash
docker compose exec client dig @resolver www.example.lab
```

The sections, top to bottom:

- **QUESTION SECTION** — what you asked.
- **ANSWER SECTION** — the answer, with its TTL (300:
  the answer is good for 300 seconds).
- **AUTHORITY SECTION** — which servers are
  authoritative for the zone (`ns1.corp.lab.` and
  `ns2.corp.lab.`).
- **ADDITIONAL SECTION** — the IP addresses of those
  servers, so the resolver does not have to look them
  up separately (this is "glue").

Now ask the same question twice and compare the query
time in the footer:

```bash
docker compose exec client dig @resolver www.example.lab | grep "Query time"
docker compose exec client dig @resolver www.example.lab | grep "Query time"
```

The first query takes a few milliseconds — the resolver
had to ask `ns1`. The second takes 0 msec: the answer
was sitting in the resolver's cache. Caching is Lab 03.

### 5. Prove the hierarchy with a real name

Pick a real domain and ask for its name servers:

```bash
docker compose exec client dig NS example.com +short
```

Example output:

```
a.iana-servers.net.
b.iana-servers.net.
```

Then ask one of those authoritative servers directly
for the address — the iterative step, by hand:

```bash
docker compose exec client dig @a.iana-servers.net example.com +short
```

Example output:

```
23.215.0.136
```

You just did, in two commands, what your resolver does
invisibly a thousand times a day: find the authoritative
server, then ask it.

## Check your work

- [ ] `dig @ns1 www.corp.lab` shows flags `qr aa`
      and no `ra`.
- [ ] `dig @ns1 www.google.com` returns status
      `REFUSED`.
- [ ] `dig +trace example.com` shows the root, the
      `com.` TLD, and the `example.com.` name servers.
- [ ] `dig +trace www.corp.lab` fails at the root —
      and you can say why.
- [ ] `cat /etc/resolv.conf` inside the client shows
      `nameserver 172.30.0.53`.
- [ ] The second `dig @resolver www.example.lab`
      reports `Query time: 0 msec` (cached).

## Troubleshooting

- **`dig +trace` hangs:** no internet from the client
  container. The `.lab` steps do not need it, but the
  real-domain steps do. Check the host's internet, then
  `docker compose restart client`.
- **`dig @ns1 www.google.com` returns NOERROR with an
  empty answer instead of REFUSED:** you are running an
  older `ns1` config. `docker compose restart ns1` and
  retry — the shipped config sets `recursion no`.
- **Query time is 0 msec on the FIRST query:** the
  answer was already cached from an earlier lab step.
  Ask for a name you have not queried yet (for
  example `api.example.lab`) to see the uncached time.

## Next

[Lab 02 — Records & Zones](../02-records-and-zones)
