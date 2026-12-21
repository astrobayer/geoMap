#!/usr/bin/env python3
"""provenance_audit — provenance and honesty checks over the tree.

NAME NOTE: shAnalysis has a tools/dev/attribution_sweep.py that APPENDS the
provenance stamp. This tool CHECKS provenance. Two different jobs under one
name across sibling projects is the aliasing that one-name-per-thing
forbids, so this one was renamed. If a stamp-appending tool is ever needed
here, adopt shAnalysis's rather than re-deriving it.

Static, runtime-free, and therefore in the first CI job. It checks claims
that are cheap to make and expensive to have wrong:

  1. Every MATLAB source carries the authorship/date footer.
  2. Any file still marked PROVISIONAL is listed, loudly. A provisional
     deliverable is one that shipped without ever being executed; it is a
     debt, and a debt that stops being visible stops being paid.
  3. No source claims a number that the frozen acceptance file refutes.
  4. The version string has one authority.

Self-tested: run with --selftest, which the main path invokes first. A
check without a fixture proving it fires is not a check.

geoMap v2.0 | 13-Aug-2026 | Claude Opus 5 (Anthropic)
"""
from __future__ import annotations
import json, pathlib, re, sys

FOOTER = "geoMap v2.0 |"
# The four files of the common options standard are carried word for word
# from ci-admin (options/PINS.txt) and checked there; tOptionsConformance
# pins them. A local rule applied to them would be a second authority.
CARRIED = {"+geo/private/optionsEngine.m", "+geo/+internal/optionsEntry.m",
           "tests/tOptionsEngine.m", "tests/tOptionsConformance.m",
           "+geo/+internal/logbook.m", "tests/tLogbook.m"}


def carried(root, f) -> bool:
    return f.relative_to(root).as_posix() in CARRIED

# A refuted value paired with the corrected one that replaces it.
#
# The rule is NOT a filename allow-list. A file may cite a refuted value
# provided it also cites the correction - that is the signature of
# DOCUMENTING a refutation, as against USING a wrong number. A filename
# list was the first design and was rejected: every future document
# explaining a correction would trip it, and sooner or later somebody
# allow-lists a file that genuinely does cite the wrong value as if it
# were right. This form cannot be defeated by adding a filename.
#
# Prefixes, not full literals: a JSON dump writes more digits than prose
# does, and the check must see both as the same number.
REFUTED = {
    "0.6116372": ("0.34304741",
                  "polar stereographic rho at lat 70, sp 71 - refuted; "
                  "the measured value is 0.3430474163 (finding PV-002)"),
    "0.6304962": ("0.63047769",
                  "LCC cone constant - this is the ELLIPSOIDAL value; the "
                  "spherical value geoMap needs is 0.6304776973 (PV-011)"),
}


def scan(root: pathlib.Path):
    problems, provisional = [], []
    for f in sorted(root.rglob("*.m")):
        if ".git" in f.parts or carried(root, f):
            continue
        txt = f.read_text()
        if FOOTER not in txt:
            problems.append(f"{f.relative_to(root)}: no authorship footer")
        if "PROVISIONAL" in txt:
            provisional.append(str(f.relative_to(root)))

    for f in sorted(root.rglob("*")):
        if not f.is_file() or ".git" in f.parts:
            continue
        if f.suffix not in {".m", ".py", ".md", ".json", ".yml"}:
            continue
        try:
            txt = f.read_text()
        except (UnicodeDecodeError, OSError):
            continue
        for bad, (corrected, why) in REFUTED.items():
            if bad in txt and corrected not in txt:
                problems.append(
                    f"{f.relative_to(root)}: cites refuted value {bad} "
                    f"without the correction beside it - {why}")
    return problems, provisional


def selftest() -> bool:
    import tempfile
    ok = True
    with tempfile.TemporaryDirectory() as d:
        d = pathlib.Path(d)
        (d / "good.m").write_text(f"function f()\n% {FOOTER} date | model\nend\n")
        p, _ = scan(d)
        if p:
            print(f"  SELFTEST FAIL: false positive on a healthy file: {p}")
            ok = False
        (d / "nofooter.m").write_text("function g()\nend\n")
        p, _ = scan(d)
        if not any("no authorship footer" in x for x in p):
            print("  SELFTEST FAIL: footer check did not fire")
            ok = False
        (d / "nofooter.m").unlink()
        # Fires when the refuted value stands alone...
        (d / "cites.md").write_text("the value is 0.6116372 here\n")
        p, _ = scan(d)
        if not any("refuted value" in x for x in p):
            print("  SELFTEST FAIL: refuted-value check did not fire")
            ok = False
        # ...and is silent when the correction stands beside it, which is
        # what documenting a refutation looks like.
        (d / "cites.md").write_text(
            "0.6116372 was refuted; the measured value is 0.3430474163\n")
        p, _ = scan(d)
        if any("refuted value" in x for x in p):
            print("  SELFTEST FAIL: false positive on a documented refutation")
            ok = False
    print(f"  self-test: {'PASS' if ok else 'FAIL'}")
    return ok


def _selftest_changelog(root):
    """Fault injection for CHECK_CHANGELOG_COVERS_VERSION, on an inline
    fixture - never on the real tree, which is the hole V15 closed in
    oracle_sync. It must FIRE on a changelog missing the version and be
    SILENT on one that has it."""
    import tempfile
    ok = True
    with tempfile.TemporaryDirectory() as d:
        d = pathlib.Path(d)
        (d / "Contents.m").write_text("% geoMap\n% Version 2.0.999 01-Jan-2026\n")
        (d / "CHANGELOG.md").write_text("# Changelog\n\n## 2.0.998 - 2026-01-01\n")
        if not check_changelog_covers_version(d):
            print("  SELFTEST FAIL: silent on a changelog missing the version")
            ok = False
        (d / "CHANGELOG.md").write_text(
            "# Changelog\n\n## 2.0.999 - 2026-01-01\n\n## 2.0.998 - 2026-01-01\n")
        if check_changelog_covers_version(d):
            print("  SELFTEST FAIL: fires on a changelog that has the version")
            ok = False
    return ok


def check_changelog_covers_version(root):
    """The changelog must carry an entry for the version that ships.

    DOCUMENTATION_GUIDE Part 7 lists "version literal equals the record's
    revision number" as a check worth building, and this project had the
    half of it that compares Contents.m, CITATION.cff and README.md to
    each other - three surfaces agreeing on a number - while nothing
    asked whether the CHANGELOG had anything to say about it. Found
    22-Aug-2026 at the end of Stage G.1: the version had moved 521 to 532
    to 535 across nine commits, every gate green, and the changelog's
    newest entry was 2.0.521.

    Three agreeing copies of a number are not a record of what changed.
    """
    problems = []
    contents = root / "Contents.m"
    changelog = root / "CHANGELOG.md"
    if not contents.is_file() or not changelog.is_file():
        return problems
    m = re.search(r"^% Version (\d+\.\d+\.\d+)", contents.read_text(
        encoding="utf-8", errors="replace"), re.M)
    if not m:
        return problems
    version = m.group(1)
    text = changelog.read_text(encoding="utf-8", errors="replace")
    if not re.search(r"^## +" + re.escape(version) + r"\b", text, re.M):
        problems.append(
            f"CHANGELOG.md has no entry for {version}, which Contents.m "
            f"declares as the shipping version. Three surfaces agreeing on "
            f"a number is not a record of what changed.")
    return problems


def main():
    root = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else ".")
    print("provenance_audit — provenance and honesty")
    print("=" * 60)
    if not (selftest() and _selftest_changelog(root)):
        print("\nSELF-TEST FAILED. No claim from this run may be believed.")
        return 2

    problems, provisional = scan(root)
    problems += check_changelog_covers_version(root)

    if provisional:
        print(f"\n  PROVISIONAL deliverables ({len(provisional)}) - shipped "
              f"but never executed:")
        for p in provisional:
            print(f"    - {p}")
        print("  This is a visible debt, not a failure. It clears when the")
        print("  suite has run green and the stamps are removed.")

    print(f"\n  problems : {len(problems)}")
    for p in problems:
        print(f"    ! {p}")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
