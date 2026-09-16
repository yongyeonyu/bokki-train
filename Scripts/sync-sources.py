#!/usr/bin/env python3
"""Register Swift/ObjC source files with the TaptionTrain app target.

Xcode stores target membership in the .pbxproj, so a new file on disk is
invisible to the build until it is added in three places: a PBXFileReference, a
PBXBuildFile, and the target's Sources build phase. This script performs that
edit idempotently, which keeps adding a screen or module a one-line change
instead of a hand-edited project file.

Usage:
    python3 Scripts/sync-sources.py TaptionTrain/Map/Foo.swift TaptionTrain/UI/Bar.swift
    python3 Scripts/sync-sources.py --list
"""
from __future__ import annotations

import argparse
import hashlib
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROJECT = ROOT / "TaptionTrain.xcodeproj" / "project.pbxproj"

# Each target maps to the group whose `path` its members are relative to, plus
# the Sources build phase that must list them.
TARGETS = {
    "TaptionTrain": {
        "group": "TaptionTrain",
        "group_path": "TaptionTrain",
        "phase_id": "46909C1D8B62DFEDFAEDC730",
        "phase_anchor": "46909C1D8B62DFEDFAEDC730 /* Sources */",
    },
    "TaptionTrainTests": {
        "group": "TaptionTrainTests",
        "group_path": "TaptionTrainTests",
        "phase_id": "35C38E29DA8BCFCFA0D121D3",
        "phase_anchor": "35C38E29DA8BCFCFA0D121D3 /* Sources */",
    },
}


def stable_id(path: str) -> str:
    """A deterministic 24-hex-digit object ID, so re-running is a no-op."""
    digest = hashlib.sha1(f"taption-sync:{path}".encode()).hexdigest()
    return digest[:24].upper()


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("paths", nargs="*", help="paths relative to the repo root")
    parser.add_argument("--target", default="TaptionTrain", choices=sorted(TARGETS))
    parser.add_argument("--list", action="store_true", help="print registered sources")
    args = parser.parse_args()

    config = TARGETS[args.target]
    text = PROJECT.read_text(encoding="utf-8")

    if args.list:
        phase = re.search(
            re.escape(config["phase_anchor"])
            + r" = \{.*?files = \((.*?)\);",
            text,
            re.DOTALL,
        )
        for line in (phase.group(1) if phase else "").splitlines():
            if "in Sources */," in line:
                print(line.strip().rstrip(","))
        return 0

    if not args.paths:
        parser.error("no paths given")

    missing = [p for p in args.paths if not (ROOT / p).exists()]
    if missing:
        print("FAIL: file(s) not found on disk: " + ", ".join(missing), file=sys.stderr)
        return 1

    added: list[str] = []
    for relative in args.paths:
        file_name = Path(relative).name
        if f"/* {file_name} in Sources */" in text:
            continue

        # A group member's path is relative to the group's own `path`.
        group_relative = relative
        prefix = f"{config['group_path']}/"
        if relative.startswith(prefix):
            group_relative = relative[len(prefix):]

        file_ref_id = stable_id(f"ref:{relative}")
        build_file_id = stable_id(f"build:{relative}")

        # 1. PBXBuildFile entry
        text = text.replace(
            "/* End PBXBuildFile section */",
            f"\t\t{build_file_id} /* {file_name} in Sources */ = "
            f"{{isa = PBXBuildFile; fileRef = {file_ref_id} /* {file_name} */; }};\n"
            "/* End PBXBuildFile section */",
            1,
        )

        # 2. PBXFileReference entry
        file_type = "sourcecode.swift" if file_name.endswith(".swift") else "sourcecode.cpp.objcpp"
        text = text.replace(
            "/* End PBXFileReference section */",
            f"\t\t{file_ref_id} /* {file_name} */ = "
            f"{{isa = PBXFileReference; includeInIndex = 1; "
            f"lastKnownFileType = {file_type}; name = {file_name}; "
            f'path = "{group_relative}"; sourceTree = "<group>"; }};\n'
            "/* End PBXFileReference section */",
            1,
        )

        # 3. Membership in the target's group so it appears in the navigator.
        group_pattern = re.compile(
            rf"(\t\t[A-F0-9]{{24}} /\* {config['group']} \*/ = \{{\n"
            rf"\t\t\tisa = PBXGroup;\n"
            rf"\t\t\tchildren = \(\n)"
        )
        text, count = group_pattern.subn(
            rf"\g<1>\t\t\t\t{file_ref_id} /* {file_name} */,\n", text, count=1
        )
        if count != 1:
            print(f"FAIL: could not place {file_name} in the {config['group']} group", file=sys.stderr)
            return 1

        # 4. Membership in the target's Sources phase.
        sources_match = re.search(
            re.escape(config["phase_anchor"])
            + r" = \{\n\t\t\tisa = PBXSourcesBuildPhase;\n"
            r"\t\t\tbuildActionMask = 2147483647;\n"
            r"\t\t\tfiles = \(\n",
            text,
        )
        if sources_match is None:
            print(f"FAIL: could not find the Sources build phase for {args.target}", file=sys.stderr)
            return 1

        text = (
            text[: sources_match.end()]
            + f"\t\t\t\t{build_file_id} /* {file_name} in Sources */,\n"
            + text[sources_match.end():]
        )
        added.append(relative)

    if added:
        PROJECT.write_text(text, encoding="utf-8")

    print(f"registered {len(added)} file(s) in {args.target}")
    for relative in added:
        print(f"  + {relative}")
    if not added:
        print("  (all files were already registered)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
