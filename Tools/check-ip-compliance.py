#!/usr/bin/env python3
"""
BOKKI Train — Bilingual (KO/EN) IP Compliance CI Linter (`ISSUE-010`)
Scans user-facing Swift strings, HTML prototypes, and store metadata for forbidden legacy IP terms.
Fails with non-zero exit code if ANY forbidden term appears OR any required input file is missing!
"""
from __future__ import annotations
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))

# Required files that MUST exist and pass 0-hit checks on user-facing strings
TARGET_FILES = [
    "Packages/BOKKIKit/Sources/BOKKICore/BOKKILanguage.swift",
    "Packages/BOKKIKit/Sources/BOKKICore/TutorialScenario.swift",
    "Packages/BOKKIKit/Sources/BOKKICore/RuleMutationDSL.swift",
    "Packages/BOKKIKit/Sources/BOKKICore/AIStrategyMemory.swift",
    "preview/bokki-ui-ux-wireframe.html",
    "preview/bokki-train-playable.html",
    "BOKKIApp/Info.plist",
    "BOKKIApp/Sources/BOKKIApp.swift",
    "BOKKIApp/Sources/Theme/PixelNoirTheme.swift",
    "BOKKIApp/Sources/Theme/L10n.swift",
    "BOKKIApp/Sources/Engine/GameSessionViewModel.swift",
    "BOKKIApp/Sources/Map/DaeguNoirMapScene.swift",
    "BOKKIApp/Sources/Views/HomeView.swift",
    "BOKKIApp/Sources/Views/ScenarioSelectView.swift",
    "BOKKIApp/Sources/Views/MatchView.swift",
    "BOKKIApp/Sources/Views/InspectorPanels.swift",
    "BOKKIApp/Sources/Views/AudioSettingsSheet.swift",
    "BOKKIApp/Sources/Views/CafeTableView.swift",
    "BOKKIApp/Sources/Engine/WatchSessionBridge.swift",
    "BOKKIWatch/Info.plist",
    "BOKKIWatch/Sources/BOKKIWatchApp.swift",
]

# Forbidden legacy IP terms (EN case-insensitive + KO exact)
FORBIDDEN_PATTERNS = [
    (re.compile(r"scotland\s*yard", re.IGNORECASE), "Scotland Yard"),
    (re.compile(r"ravensburger", re.IGNORECASE), "Ravensburger"),
    (re.compile(r"daegu\s*yard", re.IGNORECASE), "Daegu Yard"),
    (re.compile(r"(?<![A-Za-z0-9_-])mr\.?\s+x(?![A-Za-z0-9_-])", re.IGNORECASE), "Mr. X"),
    (re.compile(r"(?<![A-Za-z0-9_-])mister\s+x(?![A-Za-z0-9_-])", re.IGNORECASE), "Mister X"),
    (re.compile(r"괴도\s*x", re.IGNORECASE), "괴도 X"),
    (re.compile(r"블랙\s*티켓"), "블랙 티켓"),
    (re.compile(r"더블\s*무브"), "더블 무브"),
    (re.compile(r"트래블\s*로그"), "트래블 로그"),
    (re.compile(r"보비"), "보비"),
]

# Extract quoted string literals for Swift files (so internal enum cases like `.mrXTurn` or code identifiers aren't false positives,
# while EVERY user-facing string literal in KO/EN is checked strictly!)
SWIFT_STRING_RE = re.compile(r'"((?:[^"\\]|\\.)*)"')


def scan_file(rel_path: str) -> list[str]:
    full = os.path.join(ROOT, rel_path)
    if not os.path.isfile(full):
        return [f"MISSING REQUIRED FILE: {rel_path}"]
    hits: list[str] = []
    with open(full, "r", encoding="utf-8") as f:
        lines = f.readlines()

    is_swift = rel_path.endswith(".swift")
    is_html = rel_path.endswith(".html")

    for lineno, line in enumerate(lines, start=1):
        if is_swift:
            # Skip pure comment lines; check EVERY string literal on code lines
            stripped = line.lstrip()
            if stripped.startswith("//") or stripped.startswith("///"):
                continue
            segments = SWIFT_STRING_RE.findall(line)
        elif is_html:
            # Check visible HTML markup + quoted strings inside <script> (ignore internal JS identifiers like G.mrX or mrXTurn)
            stripped = line.lstrip()
            if stripped.startswith("//") or stripped.startswith("/*"):
                continue
            # Scan HTML text outside tags + quoted strings in JS
            segments = [line] if "<" in line and not stripped.startswith("const ") and not stripped.startswith("let ") and not stripped.startswith("if ") else re.findall(r"['\"`]([^'\"`]+)['\"`]", line)
            if not segments:
                segments = [line]
        else:
            segments = [line]

        for seg in segments:
            # Ignore internal code keys like "mrXTurn" or "mrXAllPoliceStuck"
            for pat, label in FORBIDDEN_PATTERNS:
                if pat.search(seg):
                    hits.append(f"{rel_path}:{lineno}: forbidden '{label}' -> {seg.strip()[:100]}")
    return hits


def main() -> int:
    all_hits: list[str] = []
    for rel in TARGET_FILES:
        all_hits.extend(scan_file(rel))

    if all_hits:
        print(f"IP COMPLIANCE CHECK FAILED ({len(all_hits)} violation(s)):")
        for h in all_hits:
            print("  -", h)
        return 1

    print(f"IP COMPLIANCE CHECK PASSED: {len(TARGET_FILES)} files scanned, 0 violations (KO/EN).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
