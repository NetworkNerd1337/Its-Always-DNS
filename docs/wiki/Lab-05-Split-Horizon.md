# Lab 05 — Split Horizon

Serve different answers to different networks from the
same name server, using BIND views.

## What split horizon is

One name, two answers, depending on who is asking.
Inside the company, `www.corp.lab` is the internal
server at `172.30.0.80`. From the internet, the same
name is the public server at `203.0.113.80` (TEST-NET-3,
a documentation range). And `intranet.corp.lab` exists
inside and does not exist at all outside.

BIND does this with **views**: each view is a whole
configuration, and `named` picks the first view whose
`match-clients` matches the address the query came
from. Views are matched in order, so the internal view
must come first — `match-clients { any; }` matches
everyone.

## Switch ns1 to views

```bash
bash labs/05-split-horizon/switch-to-views.sh
docker compose exec client dig @172.30.0.10 www.corp.lab +short
docker compose exec client dig @172.30.0.10 intranet.corp.lab +short
docker compose exec client-outside dig @172.31.0.10 www.corp.lab +short
docker compose exec client-outside dig @172.31.0.10 intranet.corp.lab
```

Inside: `172.30.0.80` for both. Outside:
`203.0.113.80` for `www`, and NXDOMAIN for `intranet`.
Same server, same zone name, different answers —
because the query came from a different network.

The lab resolver lives on the lab network, so it gets
the internal view. If the resolver sat outside, every
internal name would stop resolving for everyone — when
an internal name "stops working for the whole office
at once", check where the resolver sits before you
check the zone.

## Break it: the backwards view

Move the `external` view above the `internal` view
and every internal name goes dark at once — the zone
files are fine, `named` is running happily, and the
only evidence is the order of two blocks in a config
file. Restore with `switch-to-views.sh` after putting
the file back, then switch back to the plain config:

```bash
bash labs/05-split-horizon/switch-back.sh
```

Full lab, with every step and the troubleshooting list:
[lab README](../../labs/05-split-horizon).

Next: [Lab 06 — Automating DNS](Lab-06-Automating-DNS)
