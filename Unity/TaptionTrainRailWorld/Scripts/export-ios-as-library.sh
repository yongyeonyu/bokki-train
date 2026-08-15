#!/bin/zsh
set -euo pipefail

if [[ $# -ne 1 || "$1" != /* ]]; then
  print -u2 'Usage: export-ios-as-library.sh /absolute/clean/output-directory'
  exit 64
fi

script_dir=${0:A:h}
project_dir=${script_dir:h}
unity_app='/Applications/Unity/Hub/Editor/6000.3.22f1/Unity.app/Contents/MacOS/Unity'
output_dir=${1:A}

if [[ "$output_dir" == "$project_dir" || ( "$output_dir" == "$project_dir"/* && "$output_dir" != "$project_dir/Builds"/* ) ]]; then
  print -u2 "Export output must be outside the Unity source tree or under $project_dir/Builds: $output_dir"
  exit 65
fi

if [[ -e "$output_dir" && -n "$(find "$output_dir" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ]]; then
  print -u2 "Export output must be an empty directory: $output_dir"
  exit 65
fi

if [[ ! -x "$unity_app" ]]; then
  print -u2 "Unity 6000.3.22f1 was not found at $unity_app"
  exit 69
fi

"$unity_app" \
  -batchmode \
  -quit \
  -projectPath "$project_dir" \
  -executeMethod TaptionTrainRailWorldIOS.BuildFromCommandLine \
  -taptionTrainOutput "$output_dir" \
  -logFile -

required_paths=(
  "$output_dir/Unity-iPhone.xcodeproj/project.pbxproj"
  "$output_dir/UnityFramework"
  "$output_dir/UnityFramework/UnityFramework.h"
  "$output_dir/UnityFramework/UnityFramework.tbd"
  "$output_dir/Data"
)
for required_path in $required_paths; do
  if [[ ! -e "$required_path" ]]; then
    print -u2 "Unity iOS export is incomplete; missing $required_path"
    exit 70
  fi
done

print "PASS: Unity 6000.3.22f1 iOS-as-a-Library export verified at $output_dir"
