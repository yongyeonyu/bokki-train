#!/bin/zsh
set -euo pipefail

script_dir=${0:A:h}
project_dir=${script_dir:h}
rail_bundle=${1:-"${project_dir:h:h}/TaptionTrain/Resources/metropolitan-rail.json"}
pixel_train_svg="${project_dir}/Assets/StreamingAssets/PixelTrain.svg"
terrain_payload="${project_dir}/Assets/Resources/Map/korea-natural-earth-terrain-2026-08-16.json"
terrain_relief="${project_dir}/Assets/Resources/Map/korea-relief-srtm-natural-earth-2026-08-16.png"
yeouido_island="${project_dir}/Assets/Resources/Map/yeouido-island-osm-2026-08-16.json"

if [[ ! -f "$rail_bundle" ]]; then
  print -u2 "Rail bundle not found: $rail_bundle"
  exit 66
fi

if [[ ! -f "$pixel_train_svg" ]] || ! rg -q '<svg ' "$pixel_train_svg" ||
   [[ $(rg -c 'data-role=' "$pixel_train_svg") -lt 7 ]]; then
  print -u2 "Pixel train SVG is missing or malformed: $pixel_train_svg"
  exit 65
fi

if [[ ! -f "$terrain_payload" ]] || [[ ! -f "$terrain_relief" ]]; then
  print -u2 "Terrain context payload or relief raster is missing."
  exit 63
fi

if [[ ! -f "$yeouido_island" ]]; then
  print -u2 "Yeouido island source polygon is missing."
  exit 62
fi

jq -e '
  (.source | contains("OpenStreetMap")) and
  (.sourceURL | contains("18367968")) and
  (.license | contains("ODbL")) and
  ((.islands | length) >= 1) and
  ((.islands[0].points | length) >= 4) and
  ([.islands[0].points[] | .lat] | min) > 37.515 and
  ([.islands[0].points[] | .lat] | max) < 37.537 and
  ([.islands[0].points[] | .lon] | min) > 126.909 and
  ([.islands[0].points[] | .lon] | max) < 126.945
' "$yeouido_island" >/dev/null

jq -e '
  (.source | contains("Natural Earth")) and
  (.license | length > 0) and
  (.bbox.minLon < .bbox.maxLon) and (.bbox.minLat < .bbox.maxLat) and
  ((.coastline | length) > 0) and ((.rivers | length) > 0) and
  ((.mountains | length) > 0)
' "$terrain_payload" >/dev/null

jq -e '
  . as $root |
  ($root.lines | length == 24) and
  ($root.routeShapes | keys | length == ($root.lines | length)) and
  ($root.routeLabels | keys | length == ($root.lines | length)) and
  ($root.routeShapeSources | keys | length == ($root.lines | length)) and
  ($root.shapeSource | contains("OpenStreetMap")) and
  ($root.license | contains("ODbL")) and
  all($root.lines[]; .id as $id |
    (($id | length) > 0) and
    (($root.routeLabels[$id] | length) > 1) and
    all($root.routeLabels[$id][]; type == "string" and (length > 0)) and
    (($root.routeShapes[$id] | length) > 0) and
    (($root.routeShapeSources[$id] | length) > 0) and
    all($root.routeShapes[$id][][];
      (length == 2) and
      (.[0] >= 33 and .[0] <= 40) and
      (.[1] >= 124 and .[1] <= 132)
    )
  )
' "$rail_bundle" >/dev/null

# This is an internal consistency gate, not proof that the seed order is the
# current operator order.  It catches accidental omissions/duplicates before
# an operator comparison is performed.  Korean suffixes and spacing are
# normalized only for matching the bundled station seed.
route_order_issues=$(jq -r '
  def norm: gsub("역"; "") | gsub("[[:space:]·]"; "") | ascii_downcase;
  . as $root |
  [ $root.lines[] | .id as $id |
    ($root.routeLabels[$id] // []) as $labels |
    ([ $root.stations[] | select(.line == $id) | .name | norm ]) as $stations |
    ([ $labels[] | norm ] | group_by(.) | map(select(length > 1) | .[0])) as $duplicates |
    ([ $labels[] | norm ] - $stations) as $missing |
    select(($duplicates | length) > 0 or ($labels | length) == 0 or ($stations | length) == 0) |
    "\($id): missing=\(($missing | join(",")) // "none"), duplicate=\(($duplicates | join(",")) // "none")"
  ] | .[]
' "$rail_bundle")
if [[ -n "$route_order_issues" ]]; then
  print -u2 "FAIL: routeLabels do not match bundled station seed:"
  print -u2 "$route_order_issues"
  exit 64
fi

line_count=$(jq '.lines | length' "$rail_bundle")
segment_count=$(jq '[.routeShapes[] | length] | add' "$rail_bundle")
point_count=$(jq '[.routeShapes[][] | length] | add' "$rail_bundle")
print "PASS: ${line_count} lines, ${segment_count} OSM segments, ${point_count} coordinate points, ODbL attribution present."
print "PASS: bundled PixelTrain.svg has $(rg -c 'data-role=' "$pixel_train_svg") pixel rectangles for the two-car Unity renderer."
print "PASS: Natural Earth terrain payload and SRTM relief raster are present for the Unity tourist-map layer."
print "PASS: Yeouido island ring is source-backed by OSM relation 18367968 and bounded to the Han corridor."
print "PASS: every routeLabels entry is non-empty, duplicate-free, and has a same-line station seed."
print "PENDING: unmatched route labels remain an explicit station-seed coverage gap; inspect before claiming complete order coverage."
print "PENDING: official station-order verification remains required by the bundle metadata; this validator does not claim current operator-order accuracy."
