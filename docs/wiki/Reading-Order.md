# Reading Order

The labs build on each other. Go in order the first time
through — each lab assumes the stack is in the state the
previous lab left it in.

1. [The Reference Network](The-Reference-Network) — the
   one Compose stack every lab uses, and what runs on it.
2. [Lab 00 — Setup](Lab-00-Setup) — install Docker,
   start `dnslab`, prove it works.
3. [Lab 01 — Anatomy of a Lookup](Lab-01-Anatomy-of-a-Lookup)
   — root, TLD, authoritative; recursive vs iterative;
   `dig +trace`.
4. [Lab 02 — Records & Zones](Lab-02-Records-and-Zones)
   — A/AAAA/CNAME/MX/TXT/NS/SOA/PTR; writing a zone file
   by hand.
5. [Lab 03 — Caching & TTL](Lab-03-Caching-and-TTL) — TTL
   in action, negative caching, why "wait five minutes"
   is real.
6. [Lab 04 — "It's Always DNS"](Lab-04-Its-Always-DNS)
   — troubleshooting by layer: NXDOMAIN vs SERVFAIL vs
   timeout vs wrong answer.
7. [Lab 05 — Split Horizon](Lab-05-Split-Horizon) — BIND
   views: internal vs public answers.
8. [Lab 06 — Automating DNS](Lab-06-Automating-DNS) — zone
   files from YAML, `nsupdate`, a health check on cron.
9. [Capstone — The Internet Is Down (It's DNS)](Capstone)
   — four faults at once, no step-by-step instructions.

After the capstone, the reference pages stand alone:

- [Glossary](Glossary) — every term, defined once.
- [Troubleshooting](Troubleshooting) — real failure
  modes and what to do about them.
- [Roadmap](Roadmap) — planned follow-ups.

If you already know the basics, you can start at Lab 02
and use Lab 00 and Lab 01 as reference — but do not
skip Lab 00's `check-env.sh`. Every later lab assumes
those ten checks pass.

Next: [The Reference Network](The-Reference-Network)
