# Lab 03 — Caching & TTL

Watch DNS caching happen in real time: a TTL counting
down, an old answer lingering after a fix, and a
negative answer cached too.

## Watch a TTL count down

```bash
docker compose exec client dig @resolver temp.corp.lab +noall +answer
sleep 10
docker compose exec client dig @resolver temp.corp.lab +noall +answer
```

The TTL on `temp` is 60 seconds and it ticks down.
When it hits zero the resolver asks `ns1` again. Or
watch it live:

```bash
bash labs/03-caching-and-ttl/watch-ttl.sh temp.corp.lab
```

## Change a record, watch the old answer linger

Change `temp` to `172.30.0.99`, bump the serial,
reload — then ask both servers:

```bash
docker compose exec client dig @ns1 temp.corp.lab +short
docker compose exec client dig @resolver temp.corp.lab +short
```

`@ns1` says `.99` (new). `@resolver` says `.80`
(old). The zone is fixed and the resolver still lies
to you, because the TTL has not expired. Nothing is
broken — this is caching working as designed, and the
reason every DNS change comes with a "wait for
propagation" warning. Wait out the TTL and ask again.

## Negative caching

```bash
docker compose exec client dig @resolver nosuchname.corp.lab
```

Status `NXDOMAIN` — and the second query comes from
cache (query time 0 msec), with the SOA `minimum`
timer (60 seconds) as its TTL. The resolver cached the
fact that the name does NOT exist. Create a record
during that minute and the resolver still says
NXDOMAIN until the negative TTL expires.

## The rule

Two clocks govern every DNS change: the **TTL clock**
(the old answer lives in every cache until its TTL
runs out) and the **serial clock** (the secondary only
picks up a change when the serial goes up). A DNS
change is not done when the zone file is edited. It is
done when the TTL has expired everywhere that matters.

Full lab, with every step and the troubleshooting list:
[lab README](../../labs/03-caching-and-ttl).

Next: [Lab 04 — "It's Always DNS"](Lab-04-Its-Always-DNS)
