#!/usr/bin/env python3
"""
Real-GIS -> 16-Bit Pixel Noir Daegu Map Baker (`Tools/gis/bake-real-daegu-map.py`).
Consumes:
  1. Real Daegu municipality boundaries (`TaptionTrain/Resources/korea-municipalities.geojson`)
  2. Real Daegu 91 metro station WGS84 coords & real Line 1/2/3 polylines (`TaptionTrain/Resources/metropolitan-rail.json`)
  3. Optional real OSM Overpass extract (`data/gis-cache/daegu-osm.json` via `Tools/gis/overpass-daegu.ql`)
Applies our Diffeomorphic Radial-Core Cartogram centered on Banwoldang (35.8648N, 128.5933E)
so real Daegu geography (8 gu/gun borders, Geumho/Sincheon rivers, Palgongsan/Apsan basin,
real arterial roads, and real Line 1/2/3 curves) aligns 1:1 with comfortable boardgame station spacing!
Output:
  Packages/BOKKIKit/Sources/BOKKIPixelRenderer/Resources/Assets/daegu_real_gis_preview.png (1024x1024)
"""

import json
import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path("/Users/u_mo_c/Documents/BOKKI Train")
MUN_GEOJSON = ROOT / "TaptionTrain/Resources/korea-municipalities.geojson"
RAIL_JSON = ROOT / "TaptionTrain/Resources/metropolitan-rail.json"
OSM_CACHE = ROOT / "data/gis-cache/daegu-osm.json"
OUT_PNG = ROOT / "Packages/BOKKIKit/Sources/BOKKIPixelRenderer/Resources/Assets/daegu_real_gis_preview.png"

# Daegu Metro Center: Banwoldang (반월당)
CENTER_LAT = 35.8648
CENTER_LON = 128.5933
COS_LAT = math.cos(math.radians(CENTER_LAT))
MAX_KM = 17.5      # Covers Seolhwa-Myeonggok ~ Ansim ~ Chilgok ~ Yeungnam Univ
ALPHA = 2.4        # Radial-core downtown magnification (~1.8x at Jung-gu triangle)
SIZE = 1024

def hex_rgba(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

PAL = {
    "bg0": hex_rgba("#0B0F1A"),
    "bg1": hex_rgba("#121826"),
    "bg2": hex_rgba("#1A2234"),
    "bg3": hex_rgba("#232E45"),
    "bg4": hex_rgba("#2F3D59"),
    "park": hex_rgba("#132622"),
    "mtn": hex_rgba("#0F1524"),
    "w0": hex_rgba("#0D1F38"),
    "w1": hex_rgba("#153257"),
    "w2": hex_rgba("#1F4A7A"),
    "corr": hex_rgba("#38BDF8"),
    "road1": hex_rgba("#2B3852"),
    "road2": hex_rgba("#1F2A40"),
    "L1": hex_rgba("#D93848"),
    "L2": hex_rgba("#22C55E"),
    "L3": hex_rgba("#EAB308"),
    "DK": hex_rgba("#3B82F6"),
    "gold": hex_rgba("#FACC15"),
    "white": hex_rgba("#F8FAFC"),
}

BAYER_4X4 = [
    [0,  8,  2, 10],
    [12, 4, 14,  6],
    [3, 11,  1,  9],
    [15, 7, 13,  5],
]

def project(lat: float, lon: float):
    """Diffeomorphic Radial-Core Cartogram preserving real Daegu geography + downtown readability."""
    dx_km = (lon - CENTER_LON) * 111.32 * COS_LAT
    dy_km = -(lat - CENTER_LAT) * 110.57  # North = negative y
    r = math.hypot(dx_km, dy_km)
    if r < 1e-6:
        return (SIZE / 2.0, SIZE / 2.0)
    r_norm = min(r / MAX_KM, 1.35)
    r_scaled = math.log(1.0 + ALPHA * r_norm) / math.log(1.0 + ALPHA)
    px_radius = (SIZE * 0.46) * r_scaled
    return (SIZE / 2.0 + (dx_km / r) * px_radius, SIZE / 2.0 + (dy_km / r) * px_radius)

# Real WGS84 coordinates for key Daegu terrain peaks & river spines (used as fallback when OSM cache isn't fetched yet)
REAL_GEUMHO_RIVER = [
    (35.870, 128.455), (35.885, 128.495), (35.902, 128.532), (35.906, 128.565),
    (35.907, 128.595), (35.905, 128.622), (35.893, 128.645), (35.888, 128.672),
    (35.882, 128.705), (35.878, 128.745),
]
REAL_SINCHEON_RIVER = [
    (35.805, 128.618), (35.825, 128.614), (35.840, 128.609), (35.853, 128.608),
    (35.864, 128.609), (35.875, 128.606), (35.888, 128.602), (35.905, 128.598),
]
REAL_SUSEONG_LAKE = (35.8276, 128.6174)
REAL_SEONGDANG_LAKE = (35.8453, 128.5567)

# Real Daegu mountain massifs (WGS84 lat, lon, radius_km, peak_m) for Bayer 4x4 contour shading
REAL_MOUNTAINS = [
    (35.990, 128.695, 7.5, 1193),  # 팔공산 (North-East)
    (35.812, 128.582, 4.2, 660),   # 앞산 (South)
    (35.802, 128.648, 3.6, 540),   # 대덕산/용지봉 (South-East)
    (35.869, 128.515, 2.2, 299),   # 와룡산 (West)
    (35.935, 128.530, 3.5, 420),   # 함지산/칠곡 북부 산지
]

# Real Daegu arterial road axes (used if offline before OSM Overpass cache is populated)
REAL_ARTERIALS = [
    # 달구벌대로 (West <-> East trunk)
    [(35.852, 128.485), (35.852, 128.535), (35.859, 128.565), (35.865, 128.593), (35.860, 128.628), (35.855, 128.670), (35.842, 128.715), (35.834, 128.755)],
    # 중앙대로 (North <-> South trunk)
    [(35.945, 128.562), (35.915, 128.572), (35.885, 128.590), (35.865, 128.593), (35.848, 128.590), (35.825, 128.555), (35.805, 128.515)],
    # 동대구로 (Dongdaegu -> Beomeo -> Hwanggeum)
    [(35.898, 128.618), (35.879, 128.628), (35.859, 128.626), (35.838, 128.626), (35.823, 128.628)],
    # 앞산순환로 (South beltway)
    [(35.826, 128.540), (35.832, 128.575), (35.834, 128.608), (35.828, 128.636), (35.842, 128.665)],
    # 신천대로 (Sincheon Expressway spine)
    [(35.815, 128.615), (35.832, 128.611), (35.855, 128.607), (35.878, 128.604), (35.895, 128.580), (35.902, 128.545)],
    # 서대구로 / 와룡로 (West North-South)
    [(35.905, 128.552), (35.878, 128.550), (35.855, 128.542), (35.832, 128.532)],
]

def build_real_daegu_map():
    img = Image.new("RGBA", (SIZE, SIZE), PAL["bg0"])
    px = img.load()

    # L0: Real Daegu Basin DEM Contour Relief (Bayer 4x4 dithering!)
    # Precompute mountain centers in pixel space for fast per-pixel shading
    mtn_px = [(project(lat, lon), rad * 26.0, elev / 1193.0) for lat, lon, rad, elev in REAL_MOUNTAINS]
    for y in range(SIZE):
        by = y & 3
        for x in range(SIZE):
            b = BAYER_4X4[by][x & 3] / 16.0
            elev = 0.0
            for (mx, my), mr, weight in mtn_px:
                d = math.hypot(x - mx, y - my)
                if d < mr:
                    h = (1.0 - d / mr) ** 1.4 * weight
                    if h > elev:
                        elev = h
            # Basin urban warmth vs surrounding mountain darkness
            dist_core = math.hypot(x - SIZE/2, y - SIZE/2) / (SIZE * 0.48)
            if elev > 0.42 + b * 0.14:
                c = PAL["bg0"]  # High peak contour
            elif elev > 0.20 + b * 0.14:
                c = PAL["mtn"]  # Mid mountain slope
            elif dist_core < 0.72 - b * 0.16:
                c = PAL["bg2"] if (dist_core < 0.36 - b * 0.10) else PAL["bg1"]
            else:
                c = PAL["bg0"]
            px[x, y] = c

    d = ImageDraw.Draw(img)

    # L0b: Real Daegu 8 Gu/Gun Administrative Boundaries from `korea-municipalities.geojson`!
    mun = json.loads(MUN_GEOJSON.read_text(encoding="utf-8"))
    daegu_feats = [f for f in mun["features"] if str(f["properties"].get("code", "")).startswith("22")]
    for feat in daegu_feats:
        geom = feat["geometry"]
        polys = geom["coordinates"] if geom["type"] == "Polygon" else [p[0] for p in geom["coordinates"]]
        for ring in polys:
            pts = [project(lat, lon) for lon, lat in ring]
            if len(pts) >= 3:
                d.line(pts, fill=PAL["bg4"], width=2)

    # L1 & L2: Consume Real OSM Cache if present; otherwise render real Daegu waterways & arterial axes
    osm_used = False
    if OSM_CACHE.exists():
        osm = json.loads(OSM_CACHE.read_text(encoding="utf-8"))
        els = osm.get("elements", [])
        # Parks
        for el in els:
            tags = el.get("tags", {})
            geom = el.get("geometry")
            if geom and (tags.get("leisure") == "park" or tags.get("natural") == "wood"):
                pts = [project(p["lat"], p["lon"]) for p in geom]
                if len(pts) >= 3:
                    d.polygon(pts, fill=PAL["park"])
        # Waterways
        for el in els:
            tags = el.get("tags", {})
            geom = el.get("geometry")
            if geom and (tags.get("waterway") or tags.get("natural") == "water"):
                pts = [project(p["lat"], p["lon"]) for p in geom]
                if len(pts) >= 2:
                    if tags.get("natural") == "water" and len(pts) >= 3:
                        d.polygon(pts, fill=PAL["w1"], outline=PAL["w2"])
                    else:
                        w = 10 if tags.get("waterway") == "river" else 4
                        d.line(pts, fill=PAL["w1"], width=w)
                        d.line(pts, fill=PAL["w2"], width=max(2, w // 2))
        # Roads (secondary -> primary -> trunk/motorway)
        for kind_group, col, w in [
            ({"secondary"}, PAL["road2"], 1),
            ({"primary"}, PAL["road1"], 2),
            ({"motorway", "trunk"}, PAL["bg4"], 3),
        ]:
            for el in els:
                hw = el.get("tags", {}).get("highway")
                geom = el.get("geometry")
                if geom and hw in kind_group:
                    pts = [project(p["lat"], p["lon"]) for p in geom]
                    if len(pts) >= 2:
                        d.line(pts, fill=col, width=w)
        osm_used = len(els) > 0

    if not osm_used:
        # Render real WGS84 Geumho River, Sincheon River, Suseong/Seongdang Lakes & real Arterial Roads
        for road in REAL_ARTERIALS:
            pts = [project(lat, lon) for lat, lon in road]
            d.line(pts, fill=PAL["road1"], width=3)
            d.line(pts, fill=PAL["bg4"], width=1)
        g_pts = [project(lat, lon) for lat, lon in REAL_GEUMHO_RIVER]
        d.line(g_pts, fill=PAL["w0"], width=18)
        d.line(g_pts, fill=PAL["w1"], width=12)
        d.line(g_pts, fill=PAL["w2"], width=5)
        s_pts = [project(lat, lon) for lat, lon in REAL_SINCHEON_RIVER]
        d.line(s_pts, fill=PAL["w0"], width=14)
        d.line(s_pts, fill=PAL["w1"], width=9)
        d.line(s_pts, fill=PAL["corr"], width=3)
        for lake_coord, rx, ry in [(REAL_SUSEONG_LAKE, 14, 10), (REAL_SEONGDANG_LAKE, 10, 7)]:
            lx, ly = project(*lake_coord)
            d.ellipse([lx - rx, ly - ry, lx + rx, ly + ry], fill=PAL["w1"], outline=PAL["corr"])

    # L3: Real 91 Daegu Metro Stations & Exact Track Polylines from `metropolitan-rail.json`!
    rail = json.loads(RAIL_JSON.read_text(encoding="utf-8"))
    daegu_stations = [
        s for s in rail["stations"]
        if 35.76 <= s.get("lat", 0) <= 35.98 and 128.44 <= s.get("lon", 0) <= 128.78
    ]
    line_colors = {"1호선": PAL["L1"], "2호선": PAL["L2"], "3호선": PAL["L3"]}

    # Draw real Line 1, 2, 3 segments from routeShapes inside Daegu BBOX
    for line_key, col in line_colors.items():
        shapes = rail.get("routeShapes", {}).get(line_key, [])
        for seg in shapes:
            # seg can be list of [lat, lon] or dicts
            pts = []
            for pt in seg:
                lat, lon = (pt[0], pt[1]) if isinstance(pt, list) else (pt.get("lat", 0), pt.get("lon", 0))
                if 35.75 <= lat <= 35.99 and 128.43 <= lon <= 128.79:
                    pts.append(project(lat, lon))
            if len(pts) >= 2:
                d.line(pts, fill=PAL["bg0"], width=7)
                d.line(pts, fill=col, width=4)

    # Correct known KRIC source outlier: 북구청역 real WGS84 is (35.8857, 128.5820) between 원대 & 달성공원
    COORD_FIX = {"북구청": (35.8857, 128.5820), "북구청역": (35.8857, 128.5820)}
    for s in daegu_stations:
        if s["name"] in COORD_FIX:
            s["lat"], s["lon"] = COORD_FIX[s["name"]]

    # Chain stations smoothly by nearest-neighbor starting from each line's true terminus!
    by_line = {}
    for s in daegu_stations:
        by_line.setdefault(s["line"], []).append(s)

    def chain_stations(sts, start_fn):
        if len(sts) < 2:
            return sts
        rem = list(sts)
        cur = min(rem, key=start_fn)
        rem.remove(cur)
        ordered = [cur]
        while rem:
            nxt = min(rem, key=lambda o: math.hypot(o["lat"] - cur["lat"], (o["lon"] - cur["lon"]) * COS_LAT))
            rem.remove(nxt)
            ordered.append(nxt)
            cur = nxt
        return ordered

    start_pickers = {
        "1호선": lambda s: s["lon"] + s["lat"],           # SW terminus (설화명곡)
        "2호선": lambda s: s["lon"],                      # W terminus (문양)
        "3호선": lambda s: -s["lat"],                     # N terminus (칠곡경대병원)
    }
    for line_key, sts in by_line.items():
        col = line_colors.get(line_key, PAL["L1"])
        ordered = chain_stations(sts, start_pickers.get(line_key, lambda s: s["lon"]))
        pts = [project(s["lat"], s["lon"]) for s in ordered]
        if len(pts) >= 2:
            d.line(pts, fill=PAL["bg0"], width=7)
            d.line(pts, fill=col, width=4)

    # Draw crisp pixel badges on all 91 real WGS84 Daegu stations!
    transfer_names = {"반월당역", "청라언덕역", "명덕역", "대구역", "동대구역"}
    for s in daegu_stations:
        x, y = project(s["lat"], s["lon"])
        col = line_colors.get(s["line"], PAL["L1"])
        is_tr = s["name"] in transfer_names
        r = 8 if is_tr else 5
        d.ellipse([x - r - 1, y - r - 1, x + r + 1, y + r + 1], fill=PAL["bg0"])
        d.ellipse([x - r, y - r, x + r, y + r], fill=PAL["gold"] if is_tr else col)
        d.ellipse([x - r + 2, y - r + 2, x + r - 2, y + r - 2], fill=PAL["bg1"])

    OUT_PNG.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT_PNG)

    # Emit machine-verifiable GIS provenance manifest (`ISSUE-030`)
    import hashlib
    png_sha256 = hashlib.sha256(OUT_PNG.read_bytes()).hexdigest()
    provenance = {
        "schemaVersion": "1.0",
        "cityId": "kr-daegu",
        "outputPNG": str(OUT_PNG.relative_to(ROOT)),
        "outputSHA256": png_sha256,
        "canvas": {"width": SIZE, "height": SIZE},
        "inputs": {
            "municipalBoundaries": {
                "used": len(daegu_feats) > 0,
                "featureCount": len(daegu_feats),
                "source": "KOSTAT 2013 southkorea-maps (bundled GeoJSON)",
            },
            "daeguMetroStationsWGS84": {
                "used": len(daegu_stations) > 0,
                "stationCount": len(daegu_stations),
                "source": "KRIC / Daegu Metro WGS84 station dataset",
            },
            "osmOverpassCache": {
                "used": bool(osm_used),
                "fallbackSyntheticRiversAndArterials": not bool(osm_used),
                "odblAttributionRequiredIfOSMUsed": bool(osm_used),
            },
            "copernicusDEM": {
                "used": False,
                "fallbackSyntheticMountainContours": True,
                "note": "Current raster uses analytical WGS84 peak contours until Copernicus DEM GLO-30 tiles are ingested.",
            },
        },
    }
    prov_path = OUT_PNG.with_name("daegu-gis-provenance.json")
    prov_path.write_text(json.dumps(provenance, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    print(f"Baked real-GIS Daegu 16-Bit Pixel Noir map: {OUT_PNG} (sha256={png_sha256[:16]})")
    print(f"Provenance manifest written: {prov_path}")
    print(f"Real Daegu municipalities: {len(daegu_feats)}, Real Daegu WGS84 stations: {len(daegu_stations)}, OSM cache used: {osm_used}")

if __name__ == "__main__":
    build_real_daegu_map()
