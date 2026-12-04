# Contributing to It's Always DNS

Thanks for wanting to help. This is a teaching repo: every
change should make a learner's hands-on time better.

## The rules that matter

1. **Labs stay functional.** A lab where the learner only
   reads is not a lab. Every lab must have the learner run
   real queries against the real name servers and check
   real output.
2. **Keep the numbers real.** Expected output in a lab
   README must be output someone actually observed, or be
   labelled as an example. Do not invent output.
3. **One stack.** All labs run against the same `dnslab`
   Docker Compose stack (BIND 9 + Unbound + client + web).
   Do not add a second environment.
4. **No new paid dependencies.** Everything must run on a
   learner's laptop for $0.
5. **Keep it beginner to intermediate.** If a step needs
   knowledge the earlier labs have not taught yet, either
   teach it in that lab or move the step later.
6. **Zones stay private.** The lab zones (`*.lab`) are
   private to the learner's machine. Never point a lab at
   a real domain the learner does not own, and never
   publish a lab zone to the public internet.
7. **Pin versions, and check them.** Any version number in
   the repo (image tag, action version, package version)
   must have been verified live — Docker Hub, PyPI, or the
   project's own release page — at the time it was written.
   Record it in `VERIFICATION.md`.

## How to contribute

1. Open an issue describing the problem or the lab idea.
2. Fork the repo, make the change, and run the checks:
   `bash -n` on every shell script, `shellcheck` on every
   shell script, `python3 -m pytest tests/ -v`, and
   `docker compose up -d` followed by the lab's own
   "Check your work" steps.
3. Open a pull request. Describe what a learner will do
   differently after your change, and paste the output
   you observed.

## What good looks like

A good pull request is one lab, or one fix, with real
output pasted in the description. A good issue names the
lab, the step number, the command that failed, and the
exact error. A good lab leaves the learner able to answer
"is it DNS?" with evidence, not a guess.
