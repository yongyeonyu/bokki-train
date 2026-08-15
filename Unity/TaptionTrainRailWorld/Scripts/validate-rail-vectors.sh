#!/bin/zsh
set -euo pipefail

script_dir=${0:A:h}
project_dir=${script_dir:h}
rail_bundle=${1:-"${project_dir:h:h}/TaptionTrain/Resources/metropolitan-rail.json"}
pixel_train_svg="${project_dir}/Assets/StreamingAssets/PixelTrain.svg"

if [[ ! -f "$rail_bundle" ]]; then
  print -u2 "Rail bundle not found: $rail_bundle"
  exit 66
fi

if [[ ! -f "$pixel_train_svg" ]] || ! rg -q '<svg ' "$pixel_train_svg" ||
   [[ $(rg -c 'data-role=' "$pixel_train_svg") -lt 7 ]]; then
  print -u2 "Pixel train SVG is missing or malformed: $pixel_train_svg"
  exit 65
fi

jq -e '
  . as $root |
  ($root.lines | length == 24) and
  ($root.routeShapes | keys | length == ($root.lines | length)) and
  ($root.routeShapeSources | keys | length == ($root.lines | length)) and
  ($root.shapeSource | contains("OpenStreetMap")) and
  ($root.license | contains("ODbL")) and
  all($root.lines[]; .id as $id |
    (($id | length) > 0) and
    (($root.routeShapes[$id] | length) > 0) and
    (($root.routeShapeSources[$id] | length) > 0) and
    all($root.routeShapes[$id][][];
      (length == 2) and
      (.[0] >= 33 and .[0] <= 40) and
      (.[1] >= 124 and .[1] <= 132)
    )
  )
' "$rail_bundle" >/dev/null

line_count=$(jq '.lines | length' "$rail_bundle")
segment_count=$(jq '[.routeShapes[] | length] | add' "$rail_bundle")
point_count=$(jq '[.routeShapes[][] | length] | add' "$rail_bundle")
print "PASS: ${line_count} lines, ${segment_count} OSM segments, ${point_count} coordinate points, ODbL attribution present."
print "PASS: bundled PixelTrain.svg has $(rg -c 'data-role=' "$pixel_train_svg") pixel rectangles for the two-car Unity renderer."
print "PENDING: official station-order verification remains required by the bundle metadata; this validator does not claim otherwise."
