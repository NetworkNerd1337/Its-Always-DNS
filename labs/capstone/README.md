# Capstone — The Internet Is Down (It's DNS)

## Objective

It is Monday morning, and four things are wrong at
once. The tickets are already piling up. Your job:
diagnose by layer, fix all four faults, prove every
check passes, and write the incident report. Nothing
here is new — every fault is something a previous lab
taught you to find. The capstone tests whether you can
find them when they all happen at the same time, under
pressure, with users watching.

## Prerequisites

- Labs 00–06 done, in order. In particular: Lab 03
  (serials and TTLs), Lab 04 (diagnose by layer), and
  Lab 06 (the health check).

## The situation

Four reports came in within ten minutes:

1. **"files.corp.lab works for some people and not
   others."** Half the office can reach the file server,
   half cannot. The ones who cannot get `172.30.0.99`
   — an address nothing answers on.
2. **"Nothing in corp.lab resolves, but example.lab is
   fine."** Every internal name fails. The public zone
   is untouched.
3. **"blog.example.lab is down."** The blog is
   unreachable by name. The site itself is up.
4. **"www.example.lab shows the old answer even though
   we fixed it."** The zone was corrected an hour ago.
   The wrong answer is still being served.

## Steps

### 1. Prove the healthy state first

Before you break anything, confirm the lab is healthy:

```bash
bash labs/capstone/verify.sh
```

Expected: `ALL CHECKS PASSED`. If it does not pass
now, fix the lab first — `bash tools/reset-lab.sh`
throws the stack away and starts clean, and
`git checkout -- dns/` restores any zone file you
edited by hand.

### 2. Break it

```bash
bash labs/capstone/break-it.sh
```

Four faults are applied to the live stack. Every file
the script touches is backed up to
`/tmp/dnslab-capstone-backup` first.

### 3. See it fail

```bash
bash labs/capstone/verify.sh; echo "exit code: $?"
```

Expected: several `FAIL` lines and a non-zero exit
code. Read the failures — each one names a fault.

### 4. Diagnose, one fault at a time

Run the Lab 04 diagnostic and read it layer by layer:

```bash
bash labs/04-its-always-dns/diagnose.sh
```

Work the faults in this order — each one teaches a
different comparison:

- **Fault 1 — compare ns1 against ns2.** Ask both
  servers for `files.corp.lab`, and compare their SOA
  serials. When two authoritative servers disagree
  about the same zone, one of them has data the other
  does not — and the serial tells you which one is
  behind. The fix is in the zone file on `ns1`.
- **Fault 2 — compare the resolver against ns1.** Ask
  `ns1` directly for a `corp.lab` name, then ask the
  resolver. When the server answers and the resolver
  does not, the fault is in the path between them — the
  resolver's forwarding. The fix is in
  `dns/resolver/unbound.conf`.
- **Fault 3 — read the status code.** Ask for
  `blog.example.lab` and read the status, not just the
  answer. SERVFAIL means the server chased something
  it cannot resolve. Follow the CNAME chain by hand,
  one hop at a time, until it loops. The fix is in the
  `example.lab` zone file.
- **Fault 4 — compare the cache against the authority.**
  Ask `ns1` for `www.example.lab`, then ask the
  resolver. When the authority is right and the cache
  is wrong, the zone is already fixed — the cache just
  has not expired yet. The fix is to flush the cache
  (restart the resolver), not to edit the zone again.

A note on order: fault 4 will still be failing after
you fix faults 1–3, and it will look like your fixes
did not work. They did. The cache is a separate fault
with a separate fix, and it is the last one to clear.

### 5. Fix, then prove

Fix each fault by hand — edit the files, reload the
servers — and run `verify.sh` after each fix to watch
the failures clear one at a time. When you have fixed
all four, `verify.sh` prints `ALL CHECKS PASSED`.

If you get stuck, `fix-it.sh` restores everything the
break script changed:

```bash
bash labs/capstone/fix-it.sh
bash labs/capstone/verify.sh
```

Using `fix-it.sh` is not failing — it is the recovery
procedure, and knowing it exists is part of the job.
But try the manual fixes first: the incident report
asks what you did, and "I ran the restore script" is a
shorter story than "I found the serial, the forward,
the loop, and the cache".

### 6. Write the incident report

Fill in `labs/capstone/incident-report-template.md`
and save your copy as `incident-report.md` in this
directory. (It is git-ignored — your report is yours.)
A good report names, for each fault: what the users
saw, what the evidence was, what the root cause was,
what the fix was, and what would have caught it
earlier. The last question is the one that matters
most: a fault you can detect in fifteen minutes with
a health check is a fault that never becomes an
incident.

## Check your work

- [ ] `verify.sh` prints `ALL CHECKS PASSED` before
      breaking, fails after `break-it.sh`, and passes
      again after your fixes.
- [ ] You diagnosed all four faults from evidence —
      `dig` output, serials, status codes — not by
      reading `break-it.sh`.
- [ ] You can explain, for each fault, why the fix
      works and what would have caught it earlier.
- [ ] `incident-report.md` is written, with a root
      cause and a detection improvement for each fault.

## Troubleshooting

- **`break-it.sh` refuses to run:** a backup already
  exists — `fix-it.sh` has not run since the last
  break. Run it, then break again.
- **`verify.sh` still fails after your fixes:** run
  `diagnose.sh` and read the first failing layer. The
  most common leftover is the cache: restart the
  resolver (`docker compose restart resolver`) and
  re-run `verify.sh`.
- **The serials disagree after a fix:** you edited a
  zone without bumping the serial, and `ns2` is still
  serving the old copy. Bump it with
  `tools/bump-serial.py` and `rndc reload`.
- **Everything is broken and you want a clean slate:**
  `bash labs/capstone/fix-it.sh`, then
  `bash tools/reset-lab.sh`, then `verify.sh`.

## Next

You are done with the labs. What comes next is in the
[Roadmap](../../ROADMAP.md) — and, more importantly, in
whatever name server breaks next at work.
