#!/bin/zsh
set -euo pipefail

if [[ $# -ne 1 || "$1" != /* ]]; then
  print -u2 'Usage: export-ios-as-library.sh /absolute/clean/output-directory'
  exit 64
fi

script_dir=${0:A:h}
project_dir=${script_dir:h}
unity_app='/Applications/Unity/Hub/Editor/6000.3.22f1/Unity.app/Contents/MacOS/Unity'

if [[ ! -x "$unity_app" ]]; then
  print -u2 "Unity 6000.3.22f1 was not found at $unity_app"
  exit 69
fi

exec "$unity_app" \
  -batchmode \
  -quit \
  -projectPath "$project_dir" \
  -executeMethod TaptionTrainRailWorldIOS.BuildFromCommandLine \
  -taptionTrainOutput "$1" \
  -logFile -
