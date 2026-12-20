#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
# Exercise the actual frame gate and delta calculation, replacing only UIKit state.
python3 - "$temp/main.swift" <<'PY'
from pathlib import Path
import sys
src=Path('Sources/App.swift').read_text()
a=src.index('        guard let g=game,!shopping,!placing')
b=src.index('        if g.outcome != nil',a)
step=src[a:b].replace('UIApplication.shared.applicationState == .active','active')
assert 'touches.isEmpty' in step and 'advanceWallTime' in step
template=Path('Arena/clock_check.swift.txt').read_text()
Path(sys.argv[1]).write_text(template.replace('// FRAME_GATE',step))
PY
swiftc -O Sources/{Chase,Strategy,Replay,Alley,Rivals}.swift "$temp/main.swift" -o "$temp/check"
"$temp/check"
