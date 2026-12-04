# Roadmap

Where It's Always DNS goes next. Nothing here is
promised — these are the directions the series could
grow in, in rough order of usefulness.

## Next

- **DNSSEC validation lab.** Sign `corp.lab`, break the
  chain of trust on purpose, and watch the resolver
  refuse the answers. Teaches why validation failures
  look like "DNS is down" and how to tell the difference.
- **DoT / DoH lab.** Encrypt the path between the client
  and the resolver with DNS-over-TLS, then watch the
  queries disappear from a packet capture — and learn
  what still leaks (SNI, IP addresses, timing).
- **More public records.** Add DKIM/DMARC/SPF records to
  `example.lab` and validate them with real checkers, so
  the mail records in Lab 02 connect to something
  learners will actually deploy.

## Later

- **Secondary failure modes.** What happens when the
  primary is down for longer than the zone's expiry
  timer — the secondary stops answering, by design. A
  lab on SOA timers (`refresh`, `retry`, `expire`) with
  the clock fast-forwarded.
- **Split-brain troubleshooting.** The Lab 05 views
  setup, but as a fault: the wrong view served to the
  wrong network, diagnosed from the client's address.
- **A second site.** A second Compose stack pretending
  to be a branch office, with conditional forwarding
  between the two resolvers.

## Not planned

- **Running a public authoritative server.** The labs
  stay on private `.lab` zones. Operating public DNS is
  a different job, with abuse, DDoS, and registration
  concerns this series does not teach.
- **A deep BIND internals lab.** The series teaches DNS
  as a network engineer uses it. BIND source code and
  custom plugins are out of scope.

Full version: [ROADMAP.md](../../ROADMAP.md).

Next: [Maintaining This Wiki](Maintaining-This-Wiki)
