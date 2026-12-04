# Verification

How this repo was checked, what passed, and what was
*not* checked — so nobody has to take any of it on
trust.

## Pinned versions (all verified live, 2026-12-03)

| Component | Pinned version | Verified how |
| --- | --- | --- |
| BIND 9 image | `internetsystemsconsortium/bind9:9.20` | Docker Hub API tags; ISC README calls 9.20 "current stable" (9.18 is EOL, 9.21 is the development branch) |
| Unbound image | `mvance/unbound:1.22.0` | Docker Hub API tags |
| nginx image | `nginx:1.31.2-alpine` | Docker Hub API tags |
| Alpine (client image) | `alpine:3.24` | Docker Hub API tags; `bind-tools` 9.20.30, `curl` 8.23.0, `bash` 5.3.9 confirmed in the v3.24 APKINDEX |
| `actions/checkout` | `v7` (v7.0.1 latest) | GitHub API releases/latest |
| `actions/setup-python` | `v7` (v7.1.0 latest) | GitHub API tags |
| pytest | `9.2.0` | PyPI |
| PyYAML | `6.0.4` | PyPI |
| Docker Compose | v2 (bundled with Docker) | No release number claimed; CI checks `docker compose version` |

## Verified live in this sandbox

- **pytest: 14 passed** (`python3 -m pytest tests/ -v`) —
  wiki links resolve, Next chain closes the loop, every
  lab has a README with "Check your work", zone files
  parse (SOA serials, NS records, A/AAAA validity,
  CNAME targets with trailing dots), `named.conf` braces
  balance, the Compose file names the whole stack, the
  resolver forwards the lab zones, `bump-serial.py`
  increments, `generate-zone.py` output parses.
- **ShellCheck: clean** (`--severity=warning`) on all
  12 shell scripts.
- **bash -n: clean** on all 12 shell scripts.
- **YAML: 4 files valid** (2 workflows, Compose file,
  Lab 06 `records.yaml`). The CI step installs PyYAML
  first and validates `.github/**` explicitly, because
  Python `**` globs skip hidden directories.
- **py_compile: clean** on both Python tools.
- **`docker compose config -q`: passes** — the Compose
  file validates without a daemon.
- **Real BIND validation** (bind9-utils 9.18.39
  installed locally for this check):
  - `named-checkzone`: all 4 plain zones, all 4 view
    zones, and the Lab 02 starter zone — **all OK**.
    The generated zone from Lab 06 initially FAILED
    `named-checkzone` (see bug 4); it passes now that
    the generator emits the glue record.
  - `named-checkconf`: `ns1`, `ns2`, and the views
    config — **all OK**. The Lab 05 view-swap (external
    view first) also passes `named-checkconf`. Note:
    `named-checkconf` checks syntax only — it did NOT
    catch the missing-`options` startup failure in bug
    3 below, which only shows up when named actually
    runs. The views config now carries the full
    `options` block, and a repo test requires it.
  - `named-checkconf -z`: loads all 4 zones from the
    ns1 config.
- **Every sed the scripts perform was simulated** on
  copies of the real zone files: Lab 03 temp
  break/restore, Lab 04 stale-cache break/restore, Lab
  06 www break/restore, capstone fault 1 (`files`
  record), Lab 02 CNAME typo + restore + SOA break
  (`named-checkzone` fails with exit 1 on the broken
  SOA, as the lab intends).
- **`bump-serial.py` CLI run**: increment and explicit
  `--set` both work. **`generate-zone.py` CLI run**:
  produces a valid zone file from `records.yaml`.
- **`check-env.sh` run here: 9 passed, 1 failed** —
  the only failure is "Docker daemon is responding",
  because this sandbox has no Docker daemon. Every
  other check passes, including Compose validation.
- **grep clean** for placeholders and attribution: the
  only hits are in `tests/test_lab_files.py`, where the
  forbidden-word lists are defined (the test skips its
  own directory, same as the sibling repos).

## Five real bugs found and fixed by validation

1. **Lab 02 starter zone was invalid.** The MX and TXT
   records had no owner name, so they inherited the
   *previous* record's name (`blog`) — and a name with
   a CNAME cannot have any other record.
   `named-checkzone` refused the file ("CNAME and other
   data"). Fixed by giving the MX and TXT explicit `@`
   owners, with a comment explaining the trap. The
   shipped zone files were already correct (their
   ownerless records follow the SOA/NS block, where the
   owner is `@`).
2. **Bare service names would not resolve in the
   client.** The client sets `dns: 172.30.0.53`, which
   replaces Docker's embedded DNS — so `dig @ns1`
   would fail (Unbound knows nothing about bare
   `ns1`). Fixed with `extra_hosts` entries for
   `ns1`/`ns2`/`resolver` in the client (and `ns1` in
   `client-outside`), and a test asserting they exist.
3. **Lab 05 views config killed named on startup
   (found by CI, not by local validation).** The views
   config shipped with no `options` block at all, so
   named had no writable working directory for its
   DNSSEC files — it runs as the `bind` user, and the
   container's working directory is not writable by
   it. The container showed "Started" and died within
   two seconds; every later `docker compose exec`
   failed with "service ns1 is not running", failing
   the Lab 05 drill. `named-checkconf` and
   `named-checkconf -z` both passed on the broken
   config — they check syntax and zone loading, not
   whether named can start. Fixed by giving the views
   config the same `options` block as the plain config
   (`directory "/var/cache/bind"`, listen, recursion,
   transfer to ns2), with a comment explaining why it
   is required. The switch scripts now poll `rndc
   status` for up to 30 seconds instead of a fixed
   `sleep 2`, so a dead name server fails loudly
   instead of handing a dead server to the next step.
   A repo test now requires an `options` block with a
   `directory` in every `named.conf`.
4. **The generator wrote a zone its own nameserver
   could not serve (found by CI, in the Lab 06
   drill).** `generate-zone.py` wrote an SOA and an NS
   pointing at `ns1.lab.example.` but no address
   record for `ns1` itself — and a nameserver that
   lives inside its own zone needs glue, so
   `named-checkzone` refused the file ("NS
   'ns1.lab.example' has no address records"). The
   earlier claim that a generated zone passed
   `named-checkzone` was wrong: only the repo's
   minimal Python parser had checked the output, and
   it does not enforce glue. Fixed by adding
   `nameserver_ip` to `records.yaml` and having the
   generator emit the glue A record whenever the
   nameserver is in-zone. A repo test now asserts the
   glue record is present in the generated output.
5. **Dynamic updates failed with SERVFAIL because
   named could not write the journal (found by CI, in
   the Lab 06 drill).** The dynamic zone's file lived
   in the read-only zones mount, so when `nsupdate`
   added a record, named could not create the journal
   file next to it. The first fix — running named as
   root in the container so it could write into the
   bind-mounted directory — made things worse: the
   server stayed up but stopped answering entirely
   (CI step 11 timed out after 5 minutes of unanswered
   digs; the container was still running at teardown).
   The real fix keeps named unprivileged and moves the
   journal instead: the zone file is mounted singly
   into `/var/lib/bind`, a Docker volume the image
   owns, so the journal is created there. The zones
   directory stays read-only, `ns1` runs the image's
   own command again, the journal disappears with
   `docker compose down -v`, and a repo test pins the
   arrangement (file path in named.conf, single-file
   mount, no command override, zones still `:ro`).

## Not verified here

- **`docker compose up` was never run in this
  sandbox** — it has no Docker daemon. No container
  was started, and no live `dig` query was ever run
  against the stack. That verification lives in CI:
  the workflow brings the stack up in the runner and
  runs real `dig` drills for Labs 02–06 and the
  capstone (including `named-checkconf` and
  `named-checkzone` inside the name servers, zone
  transfer to `ns2`, the views switch, `nsupdate`, and
  the break → verify-fails → fix → verify-passes
  capstone loop).
- **The example outputs in the lab READMEs** are
  labelled as examples. Where a number can change
  (Docker/Compose versions, `example.com`'s address,
  root-server lists in `dig +trace`), the README says
  so.
- **The capstone's fourth fault differs from the
  plan.** The plan listed "firewall blocking UDP 53";
  the shipped fault is a stale cached answer instead.
  A UDP block needs `iptables` inside the name-server
  container, which the stock BIND 9 image does not
  ship and would require a custom image plus
  `NET_ADMIN` — fragile on learner laptops. The stale
  cache exercises the same diagnostic muscle (compare
  the authority against the cache) and is
  deterministic everywhere. Lab 04 still teaches
  UDP-vs-TCP diagnosis (`dig +tcp` vs `+notcp`) as a
  technique.

## Lab notes

- The `rndc` key in `dns/ns1/rndc.key` (shared with
  `ns2`) is a **lab key**: it is the same on every
  learner's laptop, it is checked into the repo on
  purpose, and it must never be used on a real server.
  The file says so.
- `dyn.corp.lab` accepts unauthenticated updates from
  the lab network (`allow-update { 172.30.0.0/24; }`).
  That is also lab-only, and `named.conf` says so.
- The external view zone files use `203.0.113.0/24`
  (TEST-NET-3, reserved for documentation) as stand-in
  "public" addresses. Nothing there is a real server.
