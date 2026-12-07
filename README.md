# It's Always DNS

A learning lab for teaching DNS and networking
fundamentals, by running real name servers on your
laptop, breaking them on purpose, and fixing them.

> Every outage is DNS until proven otherwise, and half
> the time, it really is DNS. This series teaches you how
> names actually resolve, how to read what `dig` is
> telling you, and how to prove whether the problem is
> DNS or something else entirely. You run the servers.
> You break the zones. You fix them, and you prove it
> with a query.

[![Labs](https://img.shields.io/badge/labs-8-brightgreen)](https://github.com/NetworkNerd1337/Its-Always-DNS)
[![Cost](https://img.shields.io/badge/cost-%240-blue)](https://github.com/NetworkNerd1337/Its-Always-DNS)
[![License](https://img.shields.io/badge/license-Apache--2.0-blue)](LICENSE)
[![CI](https://github.com/NetworkNerd1337/Its-Always-DNS/actions/workflows/ci.yml/badge.svg)](https://github.com/NetworkNerd1337/Its-Always-DNS/actions/workflows/ci.yml)

## Who this is for

Novice to intermediate learners. You have used the
internet, and you have probably blamed DNS for something
at least once. No prior DNS administration experience is
assumed. Lab 01 starts from the question "what happens
when you type a name into a browser?" and the capstone
expects you to have done the labs in order.

## The reference network

One Docker Compose stack for the whole series:
**dnslab**, running on your laptop. Two BIND 9
authoritative name servers (`ns1` primary, `ns2`
secondary, with zone transfer), an Unbound recursive
resolver (the "company resolver" every client points
at), a client container with `dig`, `host`, `nslookup`
and `curl`, and a tiny web server with a real name in
the zone, so you can prove the site loads when DNS
works, and prove it is DNS when it does not.

Why containers and not a VM: DNS servers are just
processes on a network. A container is the honest shape
of a name server, and the whole stack starts in seconds
with one command.

The stack serves two lab zones: `corp.lab` (the
company's internal names) and `example.lab` (its
public-facing names), plus reverse DNS for the lab
network. Every lab breaks something on that stack and
makes you fix it.

## The labs

| Lab | Title | What you learn |
| --- | --- | --- |
| [00](labs/00-setup) | Setup | Docker, Compose, `dig`, proving the stack works |
| [01](labs/01-anatomy-of-a-lookup) | Anatomy of a Lookup | Root, TLD, authoritative; recursive vs iterative; `dig +trace` |
| [02](labs/02-records-and-zones) | Records & Zones | A/AAAA/CNAME/MX/TXT/NS/SOA/PTR; writing a zone file by hand |
| [03](labs/03-caching-and-ttl) | Caching & TTL | TTL in action, negative caching, why "wait five minutes" is real |
| [04](labs/04-its-always-dns) | "It's Always DNS" | Troubleshooting: NXDOMAIN vs SERVFAIL vs timeout vs wrong answer |
| [05](labs/05-split-horizon) | Split Horizon | BIND views: internal vs public answers, "works in the office, fails at home" |
| [06](labs/06-automating-dns) | Automating DNS | Zone files from YAML, `nsupdate`, a health-check script on cron |
| [Capstone](labs/capstone) | The Internet Is Down (It's DNS) | Four faults at once, a verify script, an incident report |

Each lab README has an objective, prerequisites, steps,
expected output, and a "Check your work" list. Every lab
is functional, you run real queries against real name
servers, not read about them.

## Prerequisites

| Tool | Version | Notes |
| --- | --- | --- |
| Docker Engine / Docker Desktop | 24+ with Compose v2 | `docker compose version` must work |
| Host OS | macOS 14+, Windows 10/11, or Linux | Docker runs on all three |
| Host resources | 2 CPUs, 4 GB RAM, 2 GB disk free | For the six containers; your laptop keeps the rest |
| Python | 3.12 | Only for the repo's own tests and the Lab 06 generator |
| pytest | 9.2.0 | `pip install -r requirements.txt` |
| git | any recent | Cloning and Lab 00's checks |

Cost: **$0**. Everything runs on your laptop. BIND,
Unbound, nginx and Alpine are free, and there is nothing
to buy. The lab zones (`*.lab`) are private to your
machine; nothing here touches real DNS.

## Quick start

```bash
git clone https://github.com/NetworkNerd1337/Its-Always-DNS.git
cd Its-Always-DNS
docker compose up -d
docker compose exec client dig @resolver www.corp.lab
```

Then open [Lab 00](labs/00-setup) and work through the
labs in order. The wiki (same content, arranged as a
reading path) is at
[github.com/NetworkNerd1337/Its-Always-DNS/wiki](https://github.com/NetworkNerd1337/Its-Always-DNS/wiki).

## Answers

**Spoiler warning.** `labs/04-its-always-dns/fix.sh` and `labs/capstone/fix-it.sh` put the lab back the way it was before `break.sh` and `break-it.sh` ran. They are recovery scripts rather than walkthroughs, but reading one tells you exactly what was broken.

`tools/reset-lab.sh` resets the whole lab to its start and is safe to run. Each lab's README walks through its own steps, so reading ahead in a lab can give those away too.

Try each lab on your own first. Using these when you are truly stuck is fine.

## The series

This is one of six labs in the Infrastructure Fundamentals Series. Same formula every time: one thing, built up lab by lab, on your laptop, for $0. Pick any of them, start at Lab 00, and go in order inside that repo. You don't need to have done the others first.

- [Permission Denied](https://github.com/NetworkNerd1337/Permission-Denied): Linux fundamentals on a real Ubuntu VM
- **It's Always DNS** (this repo): DNS and networking with BIND and Unbound
- [Blind Spot](https://github.com/NetworkNerd1337/Blind-Spot): observability with Prometheus, Grafana, Loki and Tempo
- [SELECT \* FROM Chaos](https://github.com/NetworkNerd1337/Select-Star-From-Chaos): databases and SQL, with PostgreSQL in Docker
- [Merge Conflict](https://github.com/NetworkNerd1337/Merge-Conflict): Git and GitHub, untangling a real repo
- [Works On My Machine](https://github.com/NetworkNerd1337/Works-On-My-Machine): self hosting with Docker Compose

More series live on the [Learning Labs](https://ryanthomashuff.com/learning-labs/) page.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). The short version:
keep the labs functional, keep the outputs real, and do not
add a lab that is reading-only.

## License

Apache 2.0, see [LICENSE](LICENSE). Free, and not for sale.

Copyright 2026 Ryan Thomas Huff
