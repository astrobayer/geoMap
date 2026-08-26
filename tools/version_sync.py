#!/usr/bin/env python3
"""version_sync - one version, three surfaces, checked mechanically.

The R-049 gap made real: the 2.0.603 and 2.0.610 bumps were silent
no-op replaces in Contents.m and CITATION.cff while the CHANGELOG
walked ahead, and nothing compared the three. This gate reads all
three surfaces and fails on any disagreement.

Exit: 0 clean, 1 disagreements, 2 self-test failure.
"""
import re
import sys
import tempfile
import shutil
from pathlib import Path


def read_three(root: Path):
    c = (root / "Contents.m").read_text(encoding="utf-8")
    m1 = re.search(r"^% Version (\d+\.\d+\.\d+)\b", c, re.M)
    f = (root / "CITATION.cff").read_text(encoding="utf-8")
    m2 = re.search(r'^version: "(\d+\.\d+\.\d+)"', f, re.M)
    g = (root / "CHANGELOG.md").read_text(encoding="utf-8")
    m3 = re.search(r"^## (\d+\.\d+\.\d+)\b", g, re.M)
    return (m1.group(1) if m1 else None,
            m2.group(1) if m2 else None,
            m3.group(1) if m3 else None)


def check(root: Path):
    contents, citation, changelog = read_three(root)
    out = []
    if contents is None:
        out.append("Contents.m carries no '% Version x.y.z' line.")
    if citation is None:
        out.append("CITATION.cff carries no 'version: \"x.y.z\"' line.")
    if changelog is None:
        out.append("CHANGELOG.md opens with no '## x.y.z' entry.")
    if out:
        return out
    if contents != changelog:
        out.append(f"Contents.m says {contents} while the CHANGELOG's "
                   f"top entry is {changelog}. An unchecked replace is "
                   f"a silent no-op - this is how 603 and 610 were "
                   f"lost.")
    if citation != contents:
        out.append(f"CITATION.cff says {citation} while Contents.m "
                   f"says {contents}.")
    return out


def self_test(root: Path) -> bool:
    """Fault injection: a scratch copy with a walked-ahead CHANGELOG
    must fire, and the healthy tree must not."""
    with tempfile.TemporaryDirectory() as td:
        s = Path(td)
        for name in ("Contents.m", "CITATION.cff", "CHANGELOG.md"):
            shutil.copyfile(root / name, s / name)
        g = (s / "CHANGELOG.md").read_text(encoding="utf-8")
        (s / "CHANGELOG.md").write_text(
            "## 9.9.999 \u2014 2099-01-01\n\nplanted.\n\n" + g,
            encoding="utf-8")
        if not check(s):
            print("  SELF-TEST FAILED: the planted drift did not fire.")
            return False
    return True


def main() -> int:
    root = Path(sys.argv[1] if len(sys.argv) > 1 else ".").resolve()
    print("version_sync - one version across Contents, CITATION and "
          "the CHANGELOG")
    print("=" * 60)
    if not self_test(root):
        return 2
    findings = check(root)
    print()
    print(f"  disagreements : {len(findings)}")
    for f in findings:
        print(f"    ! {f}")
    return 1 if findings else 0


if __name__ == "__main__":
    sys.exit(main())
