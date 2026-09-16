#!/usr/bin/env bash
#
# Type-check the Unity C# scripts and editor scripts without the Unity Editor.
#
# Unity projects are just source folders until an Editor builds them, so a typo
# or a wrong Unity API call can sit undetected until someone opens Unity. This
# compiles the real sources against hand-written UnityEngine / UnityEditor
# stubs and fails on any C# error.
#
# It is a COMPILE check, not a runtime check: rendering, scene wiring, asset
# references and player behaviour are still only verifiable in the Editor.
#
# The scripts branch on UNITY_IOS and UNITY_EDITOR, so one build cannot cover
# them all; each configuration below is compiled separately.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERIFY_DIR="$PROJECT_DIR/.workbuddy-ai/verify"

# Prefer the managed, isolated SDK; fall back to whatever is on PATH.
DOTNET="${DOTNET:-$HOME/.workbuddy-ai/binaries/dotnet/dotnet}"
if [ ! -x "$DOTNET" ]; then
    if command -v dotnet >/dev/null 2>&1; then
        DOTNET="$(command -v dotnet)"
    else
        echo "error: no .NET SDK found." >&2
        echo "Install one into the managed location with:" >&2
        echo "  curl -sSL https://dot.net/v1/dotnet-install.sh -o /tmp/dotnet-install.sh" >&2
        echo "  chmod +x /tmp/dotnet-install.sh" >&2
        echo "  /tmp/dotnet-install.sh --channel 8.0 --install-dir \"\$HOME/.workbuddy-ai/binaries/dotnet\" --no-path" >&2
        exit 127
    fi
fi

status=0

run_configuration() {
    local label="$1"
    local project="$2"
    local defines="${3:-}"

    local args=(build "$project" --nologo -t:Rebuild)
    if [ -n "$defines" ]; then
        # MSBuild splits an unescaped ';' into separate command-line
        # properties, so `UNITY_IOS;UNITY_EDITOR` makes MSBuild abort with
        # MSB1006 and never compile anything. %3B is the escaped separator.
        args+=("-p:ExtraDefines=${defines//;/%3B}")
    fi

    local out rc
    if out="$("$DOTNET" "${args[@]}" 2>&1)"; then
        rc=0
    else
        rc=$?
    fi

    local errors
    errors="$(printf '%s\n' "$out" | grep -c "error CS" || true)"

    # A non-zero exit with no C# error is a harness/build failure, not a pass.
    # Counting only "error CS" lines would report exactly that case as success.
    if [ "$rc" -eq 0 ] && [ "$errors" -eq 0 ]; then
        printf '  PASS  %s\n' "$label"
        return 0
    fi

    printf '  FAIL  %s  (exit %s, %s C# error(s))\n' "$label" "$rc" "$errors"
    if [ "$errors" -eq 0 ]; then
        printf '          build failed without a C# diagnostic:\n'
        printf '%s\n' "$out" | tail -15 | sed 's/^/          /'
    else
        printf '%s\n' "$out" | grep "error CS" | sort -u | head -20 | sed 's/^/          /'
    fi
    status=1
    return 1
}

echo "Unity C# compile check"
echo

run_configuration "runtime scripts (player)"             "$VERIFY_DIR/unity/Unity.csproj" ""                       || true
run_configuration "runtime scripts (UNITY_IOS)"          "$VERIFY_DIR/unity/Unity.csproj" "UNITY_IOS"              || true
run_configuration "runtime scripts (UNITY_STANDALONE)"   "$VERIFY_DIR/unity/Unity.csproj" "UNITY_STANDALONE"       || true
run_configuration "runtime scripts (UNITY_IOS + EDITOR)" "$VERIFY_DIR/unity/Unity.csproj" "UNITY_IOS;UNITY_EDITOR" || true
run_configuration "editor + export scripts"              "$VERIFY_DIR/unityeditor/UnityEditor.csproj" ""           || true

echo
if [ "$status" -eq 0 ]; then
    echo "All configurations compile clean."
else
    echo "Compile check FAILED." >&2
fi
exit "$status"
