"""Structure checks for the lab tree: every lab has a README
with a Check-your-work list, every script has a shebang and
passes bash -n, every zone file parses, the Compose file
names the whole stack, and the tree is clean of
placeholders and attribution."""
import ipaddress
import re
import subprocess
import tempfile
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
LABS = sorted((ROOT / "labs").iterdir())
FORBIDDEN = ["TODO", "FIXME", "XXX", "lorem ipsum"]
# Assembled from parts so this file itself does not contain the
# literal strings it is checking for.
ATTRIBUTION = ["Built by " + "Muse", "Co-authored-by", "Muse"]

ZONE_DIR = ROOT / "dns" / "ns1" / "zones"
SOA_RE = re.compile(r"(\d{10})\s*;\s*serial")
RECORD_RE = re.compile(
    r"^(?:(\S+)\s+)?(?:(\d+)\s+)?IN\s+(A|AAAA|CNAME|MX|NS|TXT|PTR|SOA)\s+(.*)$"
)


def parse_zone(path):
    """Minimal zone-file parser: returns (records, soa_serial).

    Understands $TTL/$ORIGIN lines, comments, the SOA
    block, and one record per line. It is a structural
    check, not a replacement for named-checkzone — CI
    runs the real validator inside the name servers.
    """
    records = []
    serial = None
    origin = ""
    in_soa = False
    for raw in path.read_text().splitlines():
        line = raw.split(";")[0].rstrip()
        if not line.strip():
            continue
        if line.startswith("$ORIGIN"):
            origin = line.split()[1]
            continue
        if line.startswith("$TTL"):
            continue
        if in_soa:
            match = SOA_RE.search(raw)
            if match:
                serial = match.group(1)
            if ")" in line:
                in_soa = False
            continue
        match = RECORD_RE.match(line.strip())
        if not match:
            continue
        name, ttl, rtype, rdata = match.groups()
        if rtype == "SOA":
            in_soa = True
            serial_match = SOA_RE.search(raw)
            if serial_match:
                serial = serial_match.group(1)
                in_soa = ")" in line
            continue
        records.append((name, rtype, rdata.strip()))
    return records, serial, origin


def test_every_lab_has_a_readme_with_check_your_work():
    for lab in LABS:
        readme = lab / "README.md"
        assert readme.is_file(), f"{lab.name} has no README.md"
        assert "Check your work" in readme.read_text(), (
            f"{lab.name}/README.md has no 'Check your work' section"
        )


def test_shell_scripts_have_shebangs_and_parse():
    scripts = [p for p in ROOT.rglob("*.sh") if ".git" not in p.parts]
    assert scripts, "no shell scripts found"
    for script in scripts:
        first = script.read_text().splitlines()[0]
        assert first.startswith("#!"), f"{script} has no shebang"
        result = subprocess.run(
            ["bash", "-n", str(script)], capture_output=True, text=True
        )
        assert result.returncode == 0, (
            f"bash -n failed for {script}: {result.stderr}"
        )


def test_python_compiles():
    files = [
        p
        for p in ROOT.rglob("*.py")
        if ".git" not in p.parts and "tests" not in p.parts
    ]
    assert files, "no Python files found"
    for path in files:
        result = subprocess.run(
            ["python3", "-m", "py_compile", str(path)],
            capture_output=True,
            text=True,
        )
        assert result.returncode == 0, (
            f"py_compile failed for {path}: {result.stderr}"
        )


def test_zone_files_parse():
    zones = sorted(ZONE_DIR.glob("db.*"))
    assert len(zones) >= 4, f"expected at least 4 zone files, found {len(zones)}"
    for zone in zones:
        records, serial, origin = parse_zone(zone)
        assert serial and re.fullmatch(r"\d{10}", serial), (
            f"{zone.name} has no date-based SOA serial"
        )
        types = {rtype for _, rtype, _ in records}
        assert "NS" in types, f"{zone.name} has no NS record"
        # The reverse zone has PTRs, not As; the dynamic
        # zone starts empty on purpose (Lab 06 fills it).
        assert "A" in types or zone.name in (
            "db.172.30.0",
            "db.dyn.corp.lab",
        ), f"{zone.name} has no A record"
        for name, rtype, rdata in records:
            if rtype == "A":
                ipaddress.IPv4Address(rdata.split()[0])
            if rtype == "AAAA":
                ipaddress.IPv6Address(rdata.split()[0])
            if rtype in ("CNAME", "NS"):
                target = rdata.split()[0]
                assert target.endswith("."), (
                    f"{zone.name}: {rtype} target {target} has no trailing dot"
                )


def test_view_zone_files_parse():
    views = sorted((ZONE_DIR / "views").glob("db.*"))
    assert len(views) == 4, f"expected 4 view zone files, found {len(views)}"
    for zone in views:
        records, serial, origin = parse_zone(zone)
        assert serial, f"{zone.name} has no SOA serial"
        assert "NS" in {rtype for _, rtype, _ in records}


def test_named_conf_braces_balance():
    for conf in [
        ROOT / "dns" / "ns1" / "named.conf",
        ROOT / "dns" / "ns2" / "named.conf",
        ROOT / "dns" / "ns1" / "views" / "named.conf.views",
    ]:
        text = conf.read_text()
        assert text.count("{") == text.count("}"), (
            f"{conf} has unbalanced braces"
        )
        assert "rndc.key" in text, f"{conf} does not include the rndc key"


def test_every_named_conf_has_options_with_directory():
    # Regression test for the first CI failure: the views
    # config shipped with no options block at all, so
    # named had no writable working directory for its
    # DNSSEC files and the container died seconds after
    # starting. Every named.conf must carry the block.
    for conf in [
        ROOT / "dns" / "ns1" / "named.conf",
        ROOT / "dns" / "ns2" / "named.conf",
        ROOT / "dns" / "ns1" / "views" / "named.conf.views",
    ]:
        text = conf.read_text()
        assert re.search(r"options\s*\{", text), (
            f"{conf} has no options block"
        )
        assert 'directory "/var/cache/bind"' in text, (
            f"{conf} has no writable directory option"
        )


def test_compose_file_names_the_whole_stack():
    compose = yaml.safe_load((ROOT / "docker-compose.yml").read_text())
    services = compose["services"]
    for name in ("ns1", "ns2", "resolver", "client", "client-outside", "web"):
        assert name in services, f"compose is missing service {name}"
    assert "bind9:9.20" in services["ns1"]["image"]
    assert "unbound:1.22.0" in services["resolver"]["image"]
    assert "nginx:1.31.2-alpine" in services["web"]["image"]
    # The client sets dns: to the lab resolver, which
    # replaces Docker's embedded DNS — so the bare
    # service names used by every dig @ns1 / @resolver
    # in the labs must come from /etc/hosts instead.
    client_hosts = services["client"].get("extra_hosts", [])
    assert any(h.startswith("ns1:") for h in client_hosts)
    assert any(h.startswith("resolver:") for h in client_hosts)
    networks = compose["networks"]
    assert networks["dnslab"]["ipam"]["config"][0]["subnet"] == "172.30.0.0/24"


def test_dynamic_zone_journal_can_be_written():
    # Regression test for two Lab 06 CI failures. First
    # the zone file lived in the read-only zones mount,
    # so named could not create its journal and nsupdate
    # failed with SERVFAIL. Then ns1 was run as root to
    # work around that — and the server stopped
    # answering at all. The fix: the dynamic zone's file
    # is mounted singly into /var/lib/bind, a volume the
    # image owns, so the journal can be written there
    # while named still runs as the unprivileged `bind`
    # user and the zones directory stays read-only.
    named_conf = (ROOT / "dns/ns1/named.conf").read_text()
    assert 'file "/var/lib/bind/db.dyn.corp.lab";' in named_conf
    compose = yaml.safe_load((ROOT / "docker-compose.yml").read_text())
    ns1 = compose["services"]["ns1"]
    assert "command" not in ns1, "ns1 must run the image's own command (named as bind)"
    zone_mounts = [v for v in ns1["volumes"] if "dns/ns1/zones" in v]
    assert zone_mounts and all(v.endswith(":ro") for v in zone_mounts), (
        f"zones directory mount must stay read-only: {zone_mounts}"
    )
    dyn_mounts = [v for v in ns1["volumes"] if "db.dyn.corp.lab" in v]
    assert any(v.endswith("/var/lib/bind/db.dyn.corp.lab:ro") for v in dyn_mounts), (
        f"dynamic zone file is not mounted into /var/lib/bind: {dyn_mounts}"
    )
    text = (ROOT / "dns" / "resolver" / "unbound.conf").read_text()
    for zone in ('"corp.lab"', '"example.lab"'):
        assert f'name: {zone}' in text, f"no forward-zone for {zone}"
    assert 'domain-insecure: "corp.lab"' in text
    assert 'domain-insecure: "example.lab"' in text
    assert "172.30.0.10" in text and "172.30.0.11" in text


def test_bump_serial_increments():
    import importlib.util

    spec = importlib.util.spec_from_file_location(
        "bump_serial", ROOT / "tools" / "bump-serial.py"
    )
    bump_serial = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(bump_serial)
    with tempfile.NamedTemporaryFile(
        "w", suffix=".db", delete=False
    ) as tmp:
        tmp.write(
            "@ IN SOA ns1.corp.lab. admin.corp.lab. (\n"
            "  2026120301 ; serial\n"
            "  3600 600 604800 60 )\n"
        )
        tmp_path = Path(tmp.name)
    assert bump_serial.read_serial(tmp_path) == 2026120301
    bump_serial.set_serial(tmp_path, 2026120302)
    assert bump_serial.read_serial(tmp_path) == 2026120302
    tmp_path.unlink()


def test_generate_zone_produces_parseable_zone():
    import importlib.util

    spec = importlib.util.spec_from_file_location(
        "generate_zone", ROOT / "tools" / "generate-zone.py"
    )
    generate_zone = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(generate_zone)

    out = generate_zone.generate(ROOT / "labs" / "06-automating-dns" / "records.yaml")
    with tempfile.NamedTemporaryFile(
        "w", suffix=".db", delete=False
    ) as tmp:
        tmp.write(out)
        tmp_path = Path(tmp.name)
    records, serial, origin = parse_zone(tmp_path)
    assert serial and re.fullmatch(r"\d{10}", serial)
    assert ("www", "A", "172.30.0.80") in records
    assert ("blog", "CNAME", "www.lab.example.") in records
    # Glue: the nameserver lives inside its own zone,
    # so the generated file must carry an A record for
    # it — without one, named-checkzone refuses to load
    # the zone (found by CI in the Lab 06 drill).
    assert ("ns1", "A", "172.30.0.10") in records
    tmp_path.unlink()


def test_no_placeholders_or_attribution():
    bad = []
    for path in ROOT.rglob("*"):
        if not path.is_file() or ".git" in path.parts:
            continue
        if path.suffix in {".pyc"} or "tests" in path.parts:
            continue
        try:
            text = path.read_text()
        except UnicodeDecodeError:
            continue
        for needle in FORBIDDEN + ATTRIBUTION:
            if needle in text:
                bad.append(f"{path}: {needle}")
    assert not bad, f"forbidden strings found: {bad}"
