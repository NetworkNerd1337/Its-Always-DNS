# It's Always DNS

A learning lab for teaching DNS and networking
fundamentals, from your first `dig` to diagnosing a
four-fault outage with evidence instead of guesses.

[![Labs](https://img.shields.io/badge/labs-8-brightgreen)](https://github.com/NetworkNerd1337/Its-Always-DNS)
[![Cost](https://img.shields.io/badge/cost-%240-blue)](https://github.com/NetworkNerd1337/Its-Always-DNS)
[![License](https://img.shields.io/badge/license-Apache--2.0-blue)](https://github.com/NetworkNerd1337/Its-Always-DNS/blob/main/LICENSE)
[![CI](https://github.com/NetworkNerd1337/Its-Always-DNS/actions/workflows/ci.yml/badge.svg)](https://github.com/NetworkNerd1337/Its-Always-DNS/actions/workflows/ci.yml)

## Pick a path

| If you… | Start here |
| --- | --- |
| Have never run a name server | [Lab 00: Setup](Lab-00-Setup), then go in order |
| Can use `dig` but have never fixed DNS | [Lab 04: "It's Always DNS"](Lab-04-Its-Always-DNS) |
| Want to see the whole stack at once | [The Reference Network](The-Reference-Network) |
| Are stuck on something | [Troubleshooting](Troubleshooting) |
| Want the terms defined | [Glossary](Glossary) |

## The labs

| Lab | Title | What you will do |
| --- | --- | --- |
| 00 | [Setup](Lab-00-Setup) | Install Docker, start `dnslab`, prove it works |
| 01 | [Anatomy of a Lookup](Lab-01-Anatomy-of-a-Lookup) | Root, TLD, authoritative; recursive vs iterative; `dig +trace` |
| 02 | [Records & Zones](Lab-02-Records-and-Zones) | Write a zone file by hand; break it with one typo and read the log |
| 03 | [Caching & TTL](Lab-03-Caching-and-TTL) | Watch a TTL count down; negative caching; why "wait five minutes" is real |
| 04 | ["It's Always DNS"](Lab-04-Its-Always-DNS) | Troubleshooting by layer: NXDOMAIN vs SERVFAIL vs timeout vs wrong answer |
| 05 | [Split Horizon](Lab-05-Split-Horizon) | BIND views: internal vs public answers, "works in the office, fails at home" |
| 06 | [Automating DNS](Lab-06-Automating-DNS) | Zone files from YAML, `nsupdate`, a health check on cron |
| Capstone | [The Internet Is Down (It's DNS)](Capstone) | Four faults at once: diagnose, fix, prove, write it up |

## The reference network

One Docker Compose stack for the whole series:
`dnslab`, two BIND 9 authoritative servers (`ns1`
primary, `ns2` secondary), an Unbound recursive
resolver, a client container with `dig` and `curl`, and
a tiny web server. Two lab zones: `corp.lab` and
`example.lab`.

```mermaid
flowchart LR
    classDef box fill:#1A1A1A,stroke:#4ADE80,color:#F5F1E8
    classDef svc fill:#1B2A4A,stroke:#38BDF8,color:#F5F1E8
    A[Your laptop] --> B[Docker Compose] --> C[dnslab<br/>172.30.0.0/24]
    C --> D[ns1, BIND 9<br/>172.30.0.10]:::svc
    C --> E[ns2, BIND 9<br/>172.30.0.11]:::svc
    C --> F[resolver, Unbound<br/>172.30.0.53]:::svc
    C --> G[client, dig/curl]:::svc
    C --> H[web, nginx<br/>172.30.0.80]:::svc
    class A,B,C box
```

## Current state

| Item | State |
| --- | --- |
| Labs | 8 (00 to 06 + capstone) |
| Reference stack | BIND 9.20 + Unbound 1.22.0, Docker Compose |
| Cost | $0, everything runs on your laptop |
| License | Apache 2.0 |

## Where this wiki comes from

These pages live in the repository under `docs/wiki/`
and are published here automatically on every push to
`main`. To change a page, edit the file in the repo and
open a pull request, never edit pages directly in the
wiki editor, because the next publish overwrites them.
See [Maintaining This Wiki](Maintaining-This-Wiki).

## Why this is free and not for sale

The whole series is $0 and runs on a laptop. BIND,
Unbound, nginx and Alpine are free, and there is
nothing to buy. The labs are here to teach, not to sell.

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

Next: [The Reference Network](The-Reference-Network)
