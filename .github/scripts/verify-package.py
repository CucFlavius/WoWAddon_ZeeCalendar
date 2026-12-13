"""Verify the ZIP contains exactly the tracked installable addon files."""
import argparse
from pathlib import Path, PurePosixPath
from tempfile import TemporaryDirectory
import xml.etree.ElementTree as ET
import re
import subprocess
from zipfile import ZipFile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--lua", help="Path to a Lua 5.1 compiler for syntax checks")
args = parser.parse_args()
ROOT = Path(__file__).resolve().parents[2]
ADDON = "ZeeCalendar"
archives = sorted((ROOT / ".release").glob("*.zip"))
if len(archives) != 1:
    raise SystemExit(f"Expected one package, found {archives}")
tracked = subprocess.check_output(
    ["git", "ls-files", "-z", "--", ADDON], cwd=ROOT, text=True
).rstrip("\0").split("\0")
expected = set(tracked) | {f"{ADDON}/LICENSE"}
with ZipFile(archives[0]) as package:
    entries = [member.filename for member in package.infolist() if not member.is_dir()]
    if len(entries) != len(set(entries)) or set(entries) != expected:
        raise SystemExit(f"Unexpected layout: extra={set(entries) - expected}, missing={expected - set(entries)}")
    if package.testzip() is not None:
        raise SystemExit("Package failed CRC validation")
    for entry in expected:
        source = ROOT / ("LICENSE" if entry == f"{ADDON}/LICENSE" else entry)
        packaged = package.read(entry)
        original = source.read_bytes()
        if source.suffix in {".lua", ".xml", ".toc"} or source.name == "LICENSE":
            packaged = packaged.replace(b"\r\n", b"\n")
            original = original.replace(b"\r\n", b"\n")
        if packaged != original:
            raise SystemExit(f"Packaged content differs from source: {entry}")
    toc = package.read(f"{ADDON}/{ADDON}.toc").decode("utf-8-sig")
    match = re.search(r"^## Interface:\s*([^\r\n]+)", toc, re.MULTILINE)
    if not match or "120107" not in set(map(str.strip, match[1].split(","))):
        raise SystemExit("Retail 12.1.7 interface 120107 is missing")
    if not re.search(r"^## X-Curse-Project-ID: 1468575\r?$", toc, re.MULTILINE):
        raise SystemExit("Wrong CurseForge project ID")
    for reference in (line.strip() for line in toc.splitlines()):
        if reference and not reference.startswith("#"):
            target = f"{ADDON}/{reference.replace(chr(92), '/')}"
            if target not in expected:
                raise SystemExit(f"TOC references a missing file: {target}")
    for entry in expected:
        if entry.endswith(".xml"):
            for node in ET.fromstring(package.read(entry)).iter():
                if node.tag.rsplit("}", 1)[-1] in {"Include", "Script"} and "file" in node.attrib:
                    target = str(PurePosixPath(entry).parent / node.attrib["file"].replace(chr(92), "/"))
                    if target not in expected:
                        raise SystemExit(f"{entry} references a missing file: {target}")
    if args.lua:
        with TemporaryDirectory() as temp:
            for entry in sorted(expected):
                if entry.endswith(".lua"):
                    source = Path(package.extract(entry, temp))
                    subprocess.run([args.lua, "-p", str(source)], check=True)
print(f"Verified {archives[0].name}: {len(entries)} installable files, including LICENSE")
