/*
 * BOKKI Train — Real Daegu OpenStreetMap (OSM) Overpass Extraction Query
 * License: ODbL 1.0 (Produced Work: 16-Bit Pixel Noir baked map tiles with © OpenStreetMap contributors attribution)
 * Usage:
 *   curl -s -X POST https://overpass-api.de/api/interpreter \
 *     --data-urlencode "data@Tools/gis/overpass-daegu.ql" \
 *     -o data/gis-cache/daegu-osm.json
 */
[out:json][timeout:90][bbox:35.78,128.46,35.96,128.75];
(
  // 1. Major & Arterial Daegu Road Network (신천대로, 달구벌대로, 앞산순환로, 동대구로, 중앙대로 등)
  way["highway"~"^(motorway|trunk|primary|secondary)$"];

  // 2. Real Waterways & Lakes (금호강, 신천, 낙동강, 수성못, 성당못)
  way["waterway"~"^(river|stream|canal)$"];
  way["natural"="water"];
  relation["natural"="water"];

  // 3. Real Parks & Mountain Forests (두류공원, 앞산공원, 팔공산 자락, 수성유원지)
  way["leisure"="park"]["name"];
  way["natural"="wood"];

  // 4. Real Daegu Metro & Rail Tracks (1·2·3호선 모노레일 · 경부선/대경선)
  way["railway"~"^(subway|monorail|rail)$"];

  // 5. Named Sincheon & Geumho Bridges (신천교, 수성교, 대봉교, 상동교, 아양교 등)
  way["bridge"="yes"]["name"];
);
out body geom;
