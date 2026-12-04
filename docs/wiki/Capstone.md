# Capstone — The Internet Is Down (It's DNS)

Monday morning, four things wrong at once. The
tickets are piling up. Diagnose by layer, fix all four
faults, prove every check passes, and write the
incident report.

## The four reports

1. **"files.corp.lab works for some people and not
   others."** Half the office gets `172.30.0.99` — an
   address nothing answers on.
2. **"Nothing in corp.lab resolves, but example.lab is
   fine."** Every internal name fails. The public zone
   is untouched.
3. **"blog.example.lab is down."** The blog is
   unreachable by name. The site itself is up.
4. **"www.example.lab shows the old answer even though
   we fixed it."** The zone was corrected an hour ago.
   The wrong answer is still being served.

## The run

```bash
bash labs/capstone/verify.sh        # must pass first
bash labs/capstone/break-it.sh      # four faults live
bash labs/capstone/verify.sh        # must fail now
bash labs/04-its-always-dns/diagnose.sh   # diagnose by layer
# ... fix each fault by hand ...
bash labs/capstone/verify.sh        # must pass again
```

Work the faults in this order — each one teaches a
different comparison:

- **Fault 1 — compare ns1 against ns2.** When two
  authoritative servers disagree, one has data the
  other does not, and the serial tells you which is
  behind.
- **Fault 2 — compare the resolver against ns1.** When
  the server answers and the resolver does not, the
  fault is in the path between them — the resolver's
  forwarding.
- **Fault 3 — read the status code.** SERVFAIL means
  the server chased something it cannot resolve.
  Follow the CNAME chain by hand until it loops.
- **Fault 4 — compare the cache against the authority.**
  When the authority is right and the cache is wrong,
  the zone is already fixed — flush the cache, do not
  edit the zone again.

Fault 4 will still be failing after you fix faults
1–3, and it will look like your fixes did not work.
They did. The cache is a separate fault with a
separate fix, and it is the last one to clear.

Stuck? `bash labs/capstone/fix-it.sh` restores
everything — that is the recovery procedure, and
knowing it exists is part of the job. But try the
manual fixes first.

## The incident report

Fill in `labs/capstone/incident-report-template.md`
and save it as `incident-report.md`. For each fault:
what users saw, the evidence, the root cause, the fix,
and what would have caught it earlier. The last
question matters most: a fault you can detect in
fifteen minutes with a health check is a fault that
never becomes an incident.

Full capstone, with every step and the troubleshooting
list: [capstone README](../../labs/capstone).

Next: [Glossary](Glossary)
