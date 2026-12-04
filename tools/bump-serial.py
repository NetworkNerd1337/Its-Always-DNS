#!/usr/bin/env python3
"""Bump the SOA serial in a BIND zone file by one.

Usage: bump-serial.py <zone-file> [new-serial]

The serial is the first number on the line above the
"; serial" comment, in the usual date-based YYYYMMDDNN
form. With no second argument the serial is incremented
by one. With a second argument (a 10-digit number) the
serial is set to exactly that value — used by the
capstone fix script, which must set a serial higher
than the one the broken zone reached.

Every other line is kept byte-identical.

Why this exists: BIND secondaries only pull a zone when
the serial goes UP. Editing a zone without bumping the
serial is the single most common DNS mistake there is —
and the capstone's first fault.
"""

import re
import sys
from pathlib import Path

SERIAL_RE = re.compile(r"^(\s*)(\d{10})(\s*;\s*serial\s*)$")


def set_serial(path: Path, new: int) -> int:
    lines = path.read_text().splitlines(keepends=True)
    for i, line in enumerate(lines):
        match = SERIAL_RE.match(line.rstrip("\n"))
        if match:
            lines[i] = f"{match.group(1)}{new}{match.group(3)}\n"
            path.write_text("".join(lines))
            return new
    raise SystemExit(f"no '; serial' line found in {path}")


def read_serial(path: Path) -> int:
    for line in path.read_text().splitlines():
        match = SERIAL_RE.match(line)
        if match:
            return int(match.group(2))
    raise SystemExit(f"no '; serial' line found in {path}")


def main(argv: list[str]) -> int:
    if len(argv) not in (2, 3):
        print(f"usage: {argv[0]} <zone-file> [new-serial]",
              file=sys.stderr)
        return 2
    path = Path(argv[1])
    if len(argv) == 3:
        new = argv[2]
        if not re.fullmatch(r"\d{10}", new):
            print("new-serial must be 10 digits (YYYYMMDDNN)",
                  file=sys.stderr)
            return 2
        set_serial(path, int(new))
    else:
        new = read_serial(path) + 1
        set_serial(path, new)
    print(f"serial is now {new}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
