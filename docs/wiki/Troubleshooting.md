# Troubleshooting

Real failure modes from the labs, and what to do about
them. Start with `bash labs/04-its-always-dns/diagnose.sh`
— it checks every layer in order and names the first
one that fails.

## "connection timed out; no servers could be reached"

Nobody answered at all. The server is down, the path
is broken, or a firewall is dropping the packets.

- Check the containers: `docker compose ps`. Start
  them: `docker compose up -d`.
- Check the server's log: `docker compose logs ns1
  --tail 20`. A config error at startup is the usual
  cause.
- Check you are asking the right address: `@ns1`
  inside the client, `@172.30.0.10` from the host
  network, `@127.0.0.1 -p 8053` from the laptop.

## "status: REFUSED"

The server is up and refusing to do the work. `ns1`
is authoritative-only: it answers for zones it owns
and refuses everything else. If you expected an
answer, you asked the wrong server — ask the resolver
instead.

## "status: SERVFAIL"

The server tried and something on its side is wrong.
Follow the CNAME chain by hand, one hop at a time, and
look for a loop. Check the zone loaded at all:
`docker compose logs ns1` shows load errors with line
numbers. SERVFAIL from the resolver for a lab name
usually means the forward is broken — check
`dns/resolver/unbound.conf` and restart the resolver.

## "status: NXDOMAIN" for a name that should exist

- Check your spelling, including the trailing dot on
  CNAME targets (Lab 02).
- Check the zone actually loaded: `rndc reload` after
  every edit, and read the log if it reports an error.
- Check the negative cache: if you asked for the name
  before creating it, the resolver cached the NXDOMAIN
  for the SOA `minimum` (60 seconds). Wait it out or
  restart the resolver.
- Check the view: with the Lab 05 config active, an
  internal-only name answers NXDOMAIN from outside.

## The answer is wrong, and nothing errors

Compare two sources of truth: `dig @ns1` (the
authority) against `dig @resolver` (the cache). If
they disagree, one of them is stale — check the serial
on both servers (`dig @ns1 corp.lab SOA` vs `dig @ns2
corp.lab SOA`) and the TTL on the cached answer. A
wrong answer with a long TTL is the hardest DNS fault
there is, and the only cure is waiting it out or
flushing the cache.

## The site loads by IP but not by name

That is DNS by elimination: the web server is fine.
Work the layers from the bottom — `ns1`, `ns2`,
resolver, client — with `diagnose.sh`.

## The site loads by neither IP nor name

DNS is not the problem. Check the web container:
`docker compose ps`, `docker compose logs web`, and
`curl http://127.0.0.1:8080/` from the laptop.

## `rndc reload` says "connection refused"

`named` is not running, or the controls key does not
match. `docker compose restart ns1`, wait a few
seconds, retry. If it still fails, the config has a
syntax error — `docker compose logs ns1` names it.

## `nsupdate` says "update failed: REFUSED"

The `server` line must be `172.30.0.10` (ns1), and the
`zone` line must be `dyn.corp.lab`. Other zones do not
accept updates, and no other server in the stack does
either.

## `docker compose up` fails with a port conflict

Something already uses port 8080 (web) or 8053 (ns1)
on your laptop. Find it (`lsof -i :8080` on macOS /
Linux) and stop it, or change the published port in
`docker-compose.yml`.

## Everything is broken and you want a clean slate

```bash
bash labs/capstone/fix-it.sh   # undo any capstone break
bash tools/reset-lab.sh        # throw the stack away, start clean
git checkout -- dns/           # restore any zone file you edited by hand
bash labs/capstone/verify.sh   # prove it is healthy again
```

Next: [Contributing](Contributing)
