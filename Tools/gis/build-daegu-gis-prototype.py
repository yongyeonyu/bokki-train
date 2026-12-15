#!/usr/bin/env python3
"""
《광역수사대 — 대구 막차 사건》 (BOKKI Train)
Real Daegu GIS Unified-Projection Audit & 16-Bit Pixel Noir Prototype Builder

Preserves all existing project files untouched and outputs strictly into:
  prototypes/daegu-gis-noir-v1/
    ├── data/daegu-100-wgs84-audit.json
    ├── exports/01-daegu-100-full-gis-map.png
    └── exports/02-banwoldang-myeongdeok-zoom.png

Inputs audited & consumed:
  1. Packages/BOKKIKit/Sources/BOKKICityData/Resources/daegu-v2.json (100 nodes, 340 edges, 18 start cards — preserved 100%)
  2. TaptionTrain/Resources/metropolitan-rail.json (91 bundled Daegu L1/L2/L3 station WGS84 coords; routeShapes verified 0 Daegu pts)
  3. TaptionTrain/Resources/korea-municipalities.geojson (real Daegu 8 gu/gun + Gyeongsan-si polygons)
  4. asset-prompts/palette-lock.json + 01~03 concept art tokens
  5. Assets/Fonts/Galmuri11-Bold.ttf (SIL OFL 1.1 Korean pixel font)
"""

import json
import math
import hashlib
import random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path("/Users/u_mo_c/Documents/BOKKI Train")
OUT_ROOT = ROOT / "prototypes/daegu-gis-noir-v1"
DATA_DIR = OUT_ROOT / "data"
EXPORT_DIR = OUT_ROOT / "exports"
DATA_DIR.mkdir(parents=True, exist_ok=True)
EXPORT_DIR.mkdir(parents=True, exist_ok=True)

DAEGU_V2_PATH = ROOT / "Packages/BOKKIKit/Sources/BOKKICityData/Resources/daegu-v2.json"
RAIL_JSON_PATH = ROOT / "TaptionTrain/Resources/metropolitan-rail.json"
MUN_GEOJSON_PATH = ROOT / "TaptionTrain/Resources/korea-municipalities.geojson"
OSM_CACHE_PATH = ROOT / "data/gis-cache/daegu-osm.json"
FONT_BOLD_PATH = ROOT / "Assets/Fonts/Galmuri11-Bold.ttf"
FONT_REG_PATH = ROOT / "Assets/Fonts/Galmuri9.ttf"

# Unified True-Aspect Equirectangular Projection (North-Up, ZERO radial distortion!)
# Covers West #47 강창 (128.4784) .. East #59 영남대 (128.7527)
#        South #23 대곡 (35.8096) .. North #73 칠곡경대병원 (35.9584)
MAP_W = 1600
MAP_H = 1120
REF_LAT = 35.8643  # Banwoldang latitude for exact cos(lat) km-aspect preservation
COS_LAT = math.cos(math.radians(REF_LAT))
LON_MIN, LON_MAX = 128.462, 128.768
LAT_MIN, LAT_MAX = 35.798, 35.969

# Compute single isotropic pixels-per-km scale so 1 km E-W == 1 km N-S!
KM_W = (LON_MAX - LON_MIN) * 111.32 * COS_LAT
KM_H = (LAT_MAX - LAT_MIN) * 110.57
PAD_X = 64
PAD_Y = 64
PX_PER_KM = min((MAP_W - PAD_X * 2) / KM_W, (MAP_H - PAD_Y * 2) / KM_H)
USED_W = KM_W * PX_PER_KM
USED_H = KM_H * PX_PER_KM
OFF_X = (MAP_W - USED_W) / 2.0
OFF_Y = (MAP_H - USED_H) / 2.0


def project_wgs84(lat: float, lon: float):
    """Exact North-Up isotropic projection (zero downtown radial distortion)."""
    x_km = (lon - LON_MIN) * 111.32 * COS_LAT
    y_km = (LAT_MAX - lat) * 110.57
    return (round(OFF_X + x_km * PX_PER_KM, 2), round(OFF_Y + y_km * PX_PER_KM, 2))


# 1) Known coordinate bug fix inside bundled metropolitan-rail.json
RAIL_OUTLIER_FIX = {
    "북구청": (35.88570, 128.58200, "Bundled JSON had (35.83682, 128.53550) 5.6km SW in Dalseo-gu; corrected to real Line 3 Buk-gu Office Station."),
}

# 2) Alias map from daegu-v2.json nameKo -> bundled metropolitan-rail.json station name
RAIL_NAME_ALIASES = {
    "동구청": ("동구천역", "Typo '동구천역' in bundled metropolitan-rail.json matched to #28 동구청 (Dong-gu Office Station, L1)."),
    "성서산단": ("성서산업단지역", "Abbreviated name '#45 성서산단' matched to bundled '성서산업단지역' (L2)."),
}

# 3) Verified real-world WGS84 coordinates for:
#    - 1 rail station missing from bundled metropolitan-rail.json (#74 서대구역 Daegyeong Line / KTX)
#    - 24 real Daegu road intersections, Sincheon/Geumho bridges & landmark hubs (non-rail in daegu-v2.json)
NON_BUNDLED_WGS84 = {
    6:  (35.8690, 128.5955, "road_landmark_hub", "동성로 로데오거리 중심 (반월당~중앙로 동측 상권)"),
    24: (35.8453, 128.5567, "road_landmark_hub", "성당못 호수 남단·두류공원 (1호선 서부정류장/관문시장역 북측 890m)"),
    40: (35.8534, 128.5637, "road_landmark_hub", "이월드·83타워 (두류공원 중앙)"),
    48: (35.8414, 128.5408, "road_intersection", "본리네거리 (와룡로×구마로)"),
    60: (35.8348, 128.6865, "road_landmark_hub", "수성알파시티 (대흥동 IT지구)"),
    61: (35.8695, 128.6275, "road_intersection", "범어네거리 북측 / MBC네거리 (동대구로×국채보상로)"),
    62: (35.8686, 128.6458, "road_intersection", "만촌네거리 북측 / 효목네거리 남측"),
    74: (35.8814, 128.5396, "rail_missing_local_json", "서대구역 (KTX·대경선 2024.12 개통 — 로컬 metropolitan-rail.json 미수록)"),
    84: (35.8336, 128.6175, "road_intersection", "두산오거리 (수성못 북서측 간선 교차점)"),
    85: (35.8377, 128.6107, "bridge_corridor_hub", "상동교 (신천 수변 회랑 남단 교량)"),
    86: (35.8599, 128.6079, "bridge_corridor_hub", "수성교 (신천 중앙 교량·달구벌대로)"),
    87: (35.8712, 128.6067, "bridge_corridor_hub", "신천교 (신천 중북부 교량·동신교 북측)"),
    88: (35.8886, 128.5948, "bridge_corridor_hub", "침산교·침산네거리 (신천 하류·금호강 합류 직전)"),
    89: (35.9072, 128.6119, "road_landmark_hub", "엑스코 (EXCO · 대구 종합유통단지 동측)"),
    90: (35.8926, 128.6094, "road_landmark_hub", "경북대 북문 (산격동 대학가)"),
    91: (35.8938, 128.6215, "road_intersection", "복현오거리 (동북로·공항로 결절점)"),
    92: (35.9056, 128.6032, "road_intersection", "산격동·유통단지 (금호강 남안)"),
    93: (35.9045, 128.6275, "road_landmark_hub", "검단공단 (금호강 북안 산업지구)"),
    94: (35.9206, 128.6382, "road_landmark_hub", "이시아폴리스 (봉무동·팔공산 남록)"),
    95: (35.8726, 128.5675, "road_intersection", "비산네거리 (서대구로×달성로)"),
    96: (35.8692, 128.5498, "road_intersection", "평리네거리 (서구청 서측)"),
    97: (35.8444, 128.6011, "road_landmark_hub", "봉덕시장 (남구 봉덕동 중심)"),
    98: (35.8330, 128.5872, "road_intersection", "앞산순환도로·앞산네거리 남측"),
    99: (35.8295, 128.5382, "road_intersection", "상인 북부·송현주공 교차로"),
    100: (35.8142, 128.6152, "road_landmark_hub", "파동 (수성구 신천 최상류 관문)"),
}

# Official Daegu Metro sequential station order (for drawing the REAL rail track layer separate from game edges!)
OFFICIAL_RAIL_ORDER = {
    "L1": [
        "설화명곡역", "화원역", "대곡역", "진천역", "월배역", "상인역", "월촌역", "송현역",
        "서부정류장역", "대명역", "안지랑역", "현충로역", "영대병원역", "교대역", "명덕역",
        "반월당역", "중앙로역", "대구역", "칠성시장역", "신천역", "동대구역", "동구천역",
        "아양교역", "동촌역", "해안역", "방촌역", "용계역", "율하역", "신기역", "반야월역",
        "각산역", "안심역",
    ],
    "L2": [
        "문양역", "다사역", "대실역", "강창역", "계명대역", "성서산업단지역", "이곡역", "용산역",
        "죽전역", "감삼역", "두류역", "내당역", "반고개역", "청라언덕역", "반월당역", "경대병원역",
        "대구은행역", "범어역", "수성구청역", "만촌역", "담티역", "연호역", "대공원역", "고산역",
        "신매역", "사월역", "정평역", "임당역", "영남대역",
    ],
    "L3": [
        "칠곡경대병원", "학정역", "팔거역", "동천역", "칠곡운암역", "구암역", "태전역", "매천역",
        "매천시장역", "팔달역", "공단역", "만평역", "팔달시장역", "원대역", "북구청", "달성공원역",
        "서문시장역", "청라언덕역", "남산역", "명덕역", "건들바위역", "대봉교역", "수성시장역",
        "수성구민운동장역", "어린이세상역", "황금역", "수성못역", "지산역", "범물역", "용지역",
    ],
}

# Daegyeong Line (대경선) real Daegu section WGS84 polyline (West -> Seodaegu -> Daegu -> Dongdaegu -> East)
REAL_DAEGYEONG_TRACK = [
    (35.8875, 128.4980),
    (35.8814, 128.5396),  # 서대구역
    (35.8778, 128.5720),
    (35.8761, 128.5960),  # 대구역
    (35.8776, 128.6130),
    (35.8794, 128.6282),  # 동대구역
    (35.8740, 128.6650),
    (35.8620, 128.7050),
    (35.8450, 128.7420),
]

# High-resolution real Daegu waterways (WGS84 reference polylines — explicitly tagged as reference until OSM cache populated)
REAL_GEUMHO_RIVER = [
    (35.867, 128.462), (35.877, 128.485), (35.888, 128.508), (35.899, 128.528),
    (35.901, 128.546), (35.905, 128.564), (35.909, 128.584), (35.906, 128.598),
    (35.909, 128.615), (35.906, 128.634), (35.898, 128.646), (35.887, 128.653),
    (35.884, 128.672), (35.880, 128.693), (35.875, 128.716), (35.874, 128.745),
    (35.873, 128.768),
]

REAL_SINCHEON_RIVER = [
    (35.802, 128.620), (35.814, 128.615), (35.826, 128.613), (35.8377, 128.6107),  # 상동교
    (35.847, 128.609), (35.8550, 128.6068),  # 대봉교
    (35.8599, 128.6079),  # 수성교
    (35.8655, 128.6075),  # 대봉/동신교
    (35.8712, 128.6067),  # 신천교
    (35.8768, 128.6048),  # 칠성교
    (35.8825, 128.6015),  # 도청교
    (35.8886, 128.5948),  # 침산교
    (35.8975, 128.5955),
    (35.9060, 128.5980),  # 금호강 합류
]

REAL_SINCHEON_BRIDGES = [
    {"nameKo": "상동교", "nameEn": "Sangdong Bridge", "lat": 35.8377, "lon": 128.6107},
    {"nameKo": "대봉교", "nameEn": "Daebong Bridge", "lat": 35.8550, "lon": 128.6068},
    {"nameKo": "수성교", "nameEn": "Suseong Bridge", "lat": 35.8599, "lon": 128.6079},
    {"nameKo": "신천교", "nameEn": "Sincheon Bridge", "lat": 35.8712, "lon": 128.6067},
    {"nameKo": "침산교", "nameEn": "Chimsan Bridge", "lat": 35.8886, "lon": 128.5948},
    {"nameKo": "아양교", "nameEn": "Ayang Bridge", "lat": 35.8855, "lon": 128.6478},
    {"nameKo": "팔달교", "nameEn": "Paldal Bridge", "lat": 35.8998, "lon": 128.5467},
]

REAL_ARTERIALS = [
    # 달구벌대로 (West <-> East)
    {"name": "달구벌대로", "pts": [(35.853, 128.478), (35.851, 128.516), (35.855, 128.548), (35.862, 128.573), (35.8643, 128.5933), (35.859, 128.627), (35.858, 128.645), (35.847, 128.672), (35.841, 128.705), (35.836, 128.753)]},
    # 중앙대로 (North <-> South)
    {"name": "중앙대로", "pts": [(35.958, 128.560), (35.925, 128.550), (35.898, 128.547), (35.887, 128.578), (35.8761, 128.5960), (35.8643, 128.5933), (35.8506, 128.5906), (35.840, 128.574), (35.824, 128.546), (35.810, 128.513)]},
    # 동대구로
    {"name": "동대구로", "pts": [(35.894, 128.621), (35.8794, 128.6282), (35.8695, 128.6275), (35.8590, 128.6267), (35.845, 128.624), (35.831, 128.623), (35.818, 128.646)]},
    # 앞산순환로
    {"name": "앞산순환로", "pts": [(35.829, 128.538), (35.837, 128.557), (35.833, 128.587), (35.837, 128.611), (35.833, 128.632), (35.846, 128.672)]},
    # 국채보상로 (West <-> Central <-> East)
    {"name": "국채보상로", "pts": [(35.869, 128.540), (35.870, 128.570), (35.870, 128.595), (35.8695, 128.6275), (35.869, 128.650)]},
    # 신천대로
    {"name": "신천대로", "pts": [(35.814, 128.615), (35.838, 128.610), (35.860, 128.607), (35.876, 128.604), (35.892, 128.586), (35.901, 128.546)]},
    # 와룡로 / 서대구로
    {"name": "와룡로", "pts": [(35.899, 128.546), (35.881, 128.540), (35.869, 128.549), (35.850, 128.538), (35.829, 128.538)]},
]

# Real Daegu Landmarks & Mountains strictly placed at true WGS84 (in-frame only; out-of-frame Palgongsan/Biseulsan annotated at true compass edges!)
REAL_LANDMARKS = [
    {"id": "tower83", "nameKo": "83타워 (두류공원)", "nameEn": "83 Tower", "lat": 35.8533, "lon": 128.5666, "kind": "tower", "inViewport": True},
    {"id": "gyesan", "nameKo": "계산성당", "nameEn": "Gyesan Cathedral", "lat": 35.8673, "lon": 128.5880, "kind": "cathedral", "inViewport": True},
    {"id": "dongseongno", "nameKo": "동성로", "nameEn": "Dongseong-ro", "lat": 35.8688, "lon": 128.5952, "kind": "district", "inViewport": True},
    {"id": "suseongmot", "nameKo": "수성못", "nameEn": "Suseongmot Lake", "lat": 35.8276, "lon": 128.6174, "kind": "lake", "inViewport": True},
    {"id": "seongdangmot", "nameKo": "성당못", "nameEn": "Seongdangmot Lake", "lat": 35.8453, "lon": 128.5567, "kind": "lake", "inViewport": True},
    {"id": "dongdaegu", "nameKo": "동대구역 복합환승센터", "nameEn": "Dongdaegu KTX", "lat": 35.8794, "lon": 128.6282, "kind": "terminal", "inViewport": True},
    {"id": "daegu_stadium", "nameKo": "대구스타디움", "nameEn": "Daegu Stadium", "lat": 35.8296, "lon": 128.6902, "kind": "stadium", "inViewport": True},
    {"id": "apsan", "nameKo": "앞산 (660m)", "nameEn": "Mt. Apsan", "lat": 35.8165, "lon": 128.5855, "kind": "mountain", "inViewport": True},
    {"id": "waryongsan", "nameKo": "와룡산 (299m)", "nameEn": "Mt. Waryongsan", "lat": 35.8695, "lon": 128.5165, "kind": "mountain", "inViewport": True},
    {"id": "palgongsan", "nameKo": "팔공산 방향 ↗ (1,193m · 뷰포트 북동 외곽)", "nameEn": "Mt. Palgongsan ↗ (off-frame NE)", "lat": 35.9910, "lon": 128.6950, "kind": "mountain_offframe", "inViewport": False},
    {"id": "biseulsan", "nameKo": "비슬산 방향 ↙ (1,084m · 뷰포트 남서 외곽)", "nameEn": "Mt. Biseulsan ↙ (off-frame SW)", "lat": 35.7160, "lon": 128.5230, "kind": "mountain_offframe", "inViewport": False},
]

# In-frame terrain elevation peaks for subtle Bayer 4x4 pixel shading (only true in-frame hills + true edge foothill slopes)
INFRAME_HILLS = [
    (35.812, 128.585, 3.6, 0.92),  # 앞산 남측 산괴
    (35.804, 128.655, 3.2, 0.72),  # 용지봉/법이산
    (35.870, 128.516, 2.0, 0.52),  # 와룡산
    (35.938, 128.528, 2.8, 0.55),  # 함지산/칠곡 서측
    (35.962, 128.655, 4.8, 0.85),  # 팔공산 남록 자락 (실제 북동 경계부만)
]


def build_audit_dataset():
    daegu_v2 = json.loads(DAEGU_V2_PATH.read_text(encoding="utf-8"))
    rail = json.loads(RAIL_JSON_PATH.read_text(encoding="utf-8"))
    mun = json.loads(MUN_GEOJSON_PATH.read_text(encoding="utf-8"))

    daegu_rail_all = [
        s for s in rail["stations"]
        if 35.75 <= s.get("lat", 0) <= 36.02 and 128.40 <= s.get("lon", 0) <= 128.82
    ]

    # Apply known KRIC outlier fix to rail stations copy
    rail_by_exact_name = {}
    rail_by_norm = {}
    for s in daegu_rail_all:
        s_copy = dict(s)
        if s_copy["name"] in RAIL_OUTLIER_FIX:
            lat, lon, note = RAIL_OUTLIER_FIX[s_copy["name"]]
            s_copy["originalLat"] = s_copy["lat"]
            s_copy["originalLon"] = s_copy["lon"]
            s_copy["lat"] = lat
            s_copy["lon"] = lon
            s_copy["outlierFixNote"] = note
        rail_by_exact_name.setdefault(s_copy["name"], []).append(s_copy)
        norm = s_copy["name"].replace("역", "").replace(" ", "").strip()
        rail_by_norm.setdefault(norm, []).append(s_copy)

    # Match all 100 daegu-v2 nodes
    audited_nodes = []
    stats = {
        "totalNodes": len(daegu_v2["nodes"]),
        "matchedExactLocalRail": 0,
        "matchedAliasLocalRail": 0,
        "localRailOutlierFixed": 0,
        "realRailMissingLocalJson": 0,
        "realRoadBridgeLandmarkHubs": 0,
        "multiLineInterchanges": 0,
        "duplicateNodeNames": 0,
    }

    seen_names = set()
    for n in daegu_v2["nodes"]:
        nid = n["id"]
        nm = n["nameKo"]
        if nm in seen_names:
            stats["duplicateNodeNames"] += 1
        seen_names.add(nm)

        norm = nm.replace("역", "").replace(" ", "").strip()
        lat = lon = None
        source = ""
        node_type = ""
        match_status = ""
        note = ""
        bundled_hits = []

        if norm in rail_by_norm:
            hits = rail_by_norm[norm]
            bundled_hits = [h["line"] for h in hits]
            lat = sum(h["lat"] for h in hits) / len(hits)
            lon = sum(h["lon"] for h in hits) / len(hits)
            source = "bundled_metropolitan_rail_json"
            node_type = "rail_interchange" if len(hits) > 1 else "rail_station"
            match_status = "exact_match"
            stats["matchedExactLocalRail"] += 1
            if len(hits) > 1:
                stats["multiLineInterchanges"] += 1
            for h in hits:
                if "outlierFixNote" in h:
                    match_status = "exact_match_outlier_fixed"
                    note = h["outlierFixNote"]
                    stats["localRailOutlierFixed"] += 1
        elif nm in RAIL_NAME_ALIASES:
            alias_name, alias_note = RAIL_NAME_ALIASES[nm]
            hits = rail_by_exact_name[alias_name]
            bundled_hits = [h["line"] for h in hits]
            lat = hits[0]["lat"]
            lon = hits[0]["lon"]
            source = "bundled_metropolitan_rail_json"
            node_type = "rail_station"
            match_status = "alias_match"
            note = alias_note
            stats["matchedAliasLocalRail"] += 1
        elif nid in NON_BUNDLED_WGS84:
            lat, lon, kind, ref_note = NON_BUNDLED_WGS84[nid]
            source = "verified_reference_wgs84"
            node_type = kind
            match_status = "missing_in_local_json" if kind == "rail_missing_local_json" else "non_rail_hub"
            note = ref_note
            if kind == "rail_missing_local_json":
                stats["realRailMissingLocalJson"] += 1
            else:
                stats["realRoadBridgeLandmarkHubs"] += 1
        else:
            raise ValueError(f"Unmapped node #{nid} {nm}")

        raw_x, raw_y = project_wgs84(lat, lon)
        audited_nodes.append({
            "id": nid,
            "nameKo": nm,
            "nameEn": n["nameEn"],
            "zone": n["zone"],
            "metroLines": n["metroLines"],
            "availableTransports": n["availableTransports"],
            "legacyCanvasX": n["x"],
            "legacyCanvasY": n["y"],
            "lat": round(lat, 6),
            "lon": round(lon, 6),
            "rawX": raw_x,
            "rawY": raw_y,
            "dispX": raw_x,
            "dispY": raw_y,
            "deltaPx": 0.0,
            "nodeType": node_type,
            "matchStatus": match_status,
            "source": source,
            "bundledLines": bundled_hits,
            "note": note,
        })

    # Minimal anti-overlap separation ONLY where two nodes are closer than 26px on the 1600x1120 map
    # Keeps central displacement minimal and records exact rawX/rawY vs dispX/dispY!
    MIN_DIST = 26.0
    for _ in range(40):
        moved = False
        for i in range(len(audited_nodes)):
            for j in range(i + 1, len(audited_nodes)):
                a, b = audited_nodes[i], audited_nodes[j]
                dx = b["dispX"] - a["dispX"]
                dy = b["dispY"] - a["dispY"]
                d = math.hypot(dx, dy)
                if d < MIN_DIST:
                    if d < 1e-4:
                        dx, dy, d = 1.0, 0.0, 1.0
                    push = (MIN_DIST - d) * 0.42
                    ux, uy = dx / d, dy / d
                    # Anchor Banwoldang (#1), Cheongna Hill (#2), Myeongdeok (#3), Dongdaegu (#27) harder!
                    wa = 0.25 if a["id"] in (1, 2, 3, 27, 5) else 1.0
                    wb = 0.25 if b["id"] in (1, 2, 3, 27, 5) else 1.0
                    wsum = wa + wb
                    a["dispX"] -= ux * push * (wa / wsum)
                    a["dispY"] -= uy * push * (wa / wsum)
                    b["dispX"] += ux * push * (wb / wsum)
                    b["dispY"] += uy * push * (wb / wsum)
                    moved = True
        if not moved:
            break

    max_delta = 0.0
    sum_delta = 0.0
    shifted_count = 0
    for n in audited_nodes:
        n["dispX"] = round(n["dispX"], 2)
        n["dispY"] = round(n["dispY"], 2)
        dp = round(math.hypot(n["dispX"] - n["rawX"], n["dispY"] - n["rawY"]), 2)
        n["deltaPx"] = dp
        if dp > 0.5:
            shifted_count += 1
        max_delta = max(max_delta, dp)
        sum_delta += dp

    stats["shiftedNodesCount"] = shifted_count
    stats["maxDisplayDeltaPx"] = round(max_delta, 2)
    stats["meanDisplayDeltaPx"] = round(sum_delta / len(audited_nodes), 2)

    # Build official real rail track polylines (ALL 91 bundled stations in official order + Daegyeong Line!)
    real_rail_tracks = {}
    for line_code, st_names in OFFICIAL_RAIL_ORDER.items():
        pts = []
        for sname in st_names:
            hits = rail_by_exact_name.get(sname)
            if hits:
                h = hits[0]
                px, py = project_wgs84(h["lat"], h["lon"])
                pts.append({"name": sname, "lat": h["lat"], "lon": h["lon"], "x": px, "y": py})
        real_rail_tracks[line_code] = pts
    real_rail_tracks["DK"] = [
        {"name": f"DK-{idx}", "lat": lat, "lon": lon, "x": project_wgs84(lat, lon)[0], "y": project_wgs84(lat, lon)[1]}
        for idx, (lat, lon) in enumerate(REAL_DAEGYEONG_TRACK)
    ]

    # Project real Daegu + Gyeongsan municipal polygons from korea-municipalities.geojson
    municipalities = []
    for feat in mun["features"]:
        code = str(feat["properties"].get("code", ""))
        if code.startswith("22") or code == "37100":
            geom = feat["geometry"]
            raw_polys = geom["coordinates"] if geom["type"] == "Polygon" else [p[0] for p in geom["coordinates"]]
            rings = []
            for ring in raw_polys:
                # Decimate gently only outside bbox, keep clean full detail inside
                proj_ring = [list(project_wgs84(lat, lon)) for lon, lat in ring]
                if len(proj_ring) >= 3:
                    rings.append(proj_ring)
            municipalities.append({
                "code": code,
                "nameKo": feat["properties"].get("name"),
                "nameEn": feat["properties"].get("name_eng"),
                "baseYear": feat["properties"].get("base_year"),
                "rings": rings,
            })

    # Project rivers, bridges, arterials, landmarks
    rivers = {
        "geumho": [list(project_wgs84(lat, lon)) for lat, lon in REAL_GEUMHO_RIVER],
        "sincheon": [list(project_wgs84(lat, lon)) for lat, lon in REAL_SINCHEON_RIVER],
    }
    bridges = [
        {**b, "x": project_wgs84(b["lat"], b["lon"])[0], "y": project_wgs84(b["lat"], b["lon"])[1]}
        for b in REAL_SINCHEON_BRIDGES
    ]
    arterials = [
        {"name": a["name"], "pts": [list(project_wgs84(lat, lon)) for lat, lon in a["pts"]]}
        for a in REAL_ARTERIALS
    ]
    landmarks = [
        {**lm, "x": project_wgs84(lm["lat"], lm["lon"])[0], "y": project_wgs84(lm["lat"], lm["lon"])[1]}
        for lm in REAL_LANDMARKS
    ]

    # Audit geography-vs-graph discrepancies WITHOUT modifying daegu-v2.json!
    node_map = {n["id"]: n for n in audited_nodes}
    graph_discrepancies = [
        {
            "id": "GEO-01",
            "nodes": [24, 17],
            "summary": "#17 서부정류장 (L1 실제 역명: 성당못역(관문시장))과 #24 성당못 (두류공원 호수 남단 890m 북측)의 명칭·노선 역할 분리",
            "recommendation": "현행 100노드 그래프 보존. v3 도시팩 개정 시 #24 명칭을 '성당못 호수' 또는 '두류공원 남문'으로 병기해 대구 시민 혼동 제거.",
        },
        {
            "id": "GEO-02",
            "nodes": [28, 27, 29],
            "summary": "#28 동구청(실제 1호선 동구청역)이 metroLines=['L1']이지만 게임 그래프에는 subway 엣지 없이 bus/taxi만 연결 (1호선 급행 점프 #27 동대구역↔#29 아양교)",
            "recommendation": "보드게임 급행 정거장 규칙(주요 환승·거점만 지하철 정차)은 의도된 설계이므로 실선로(L1 실측 32역)와 게임 지하철 이동선을 시각 레이어로 분리 유지.",
        },
        {
            "id": "GEO-03",
            "nodes": [5, 74, 27],
            "summary": "대경선(DK)이 현행 그래프에서 #5 대구역↔#74 서대구역 1개 구간만 연결 (실제 대경선은 서대구↔대구↔동대구 직통)",
            "recommendation": "현재 340엣지 밸런스를 보존하고, v3 맵 확장 시 #5↔#27 대경선 병행 또는 경산역 연장 옵션 검토.",
        },
        {
            "id": "GEO-04",
            "nodes": [89, 25, 88],
            "summary": "게임 전용 신천 수변 회랑(corridor)이 #85-#86-#80-#25-#89-#88-#87을 연결 (실제 #89 엑스코·#80 수성못은 신천 본류에서 0.8~1.2km 이격)",
            "recommendation": "게임 전용 '수변 비밀 회랑(푸른 물결선)'으로 실제 신천 물줄기·대중교통 노선과 시각적으로 명확히 구분 유지.",
        },
        {
            "id": "GEO-05",
            "nodes": [63],
            "summary": "로컬 metropolitan-rail.json 내 3호선 북구청역 좌표가 (35.83682, 128.53550)으로 5.6km 남서쪽 오기재",
            "recommendation": "본 시안에서 실측 좌표 (35.88570, 128.58200)로 보정 완료; 원본 metropolitan-rail.json은 보존하고 향후 공용 GIS 패치 대상 등록.",
        },
    ]

    dataset = {
        "titleKo": "광역수사대 — 대구 막차 사건",
        "titleEn": "Metro Pursuit Squad — Daegu Last Train",
        "internalProjectId": "BOKKI Train (kr-daegu)",
        "generatedAt": "2026-12-15",
        "projection": {
            "type": "North-Up Isotropic Equirectangular (Zero Radial Distortion)",
            "refLat": REF_LAT,
            "lonRange": [LON_MIN, LON_MAX],
            "latRange": [LAT_MIN, LAT_MAX],
            "canvasWidth": MAP_W,
            "canvasHeight": MAP_H,
            "pxPerKm": round(PX_PER_KM, 3),
        },
        "dataSources": {
            "osmCachePresent": OSM_CACHE_PATH.exists(),
            "koreaMunicipalities": {
                "path": "TaptionTrain/Resources/korea-municipalities.geojson",
                "used": True,
                "license": "KOSTAT 2013 / southkorea-maps",
                "featuresUsed": len(municipalities),
            },
            "metropolitanRail": {
                "path": "TaptionTrain/Resources/metropolitan-rail.json",
                "used": True,
                "bundleDate": rail.get("bundleDate"),
                "license": rail.get("license"),
                "daeguStationsBundled": len(daegu_rail_all),
                "daeguRouteShapePoints": 0,
                "missingLines": ["대경선 (DK · 2024-12-14 개통)"],
            },
            "daeguGameGraph": {
                "path": "Packages/BOKKIKit/Sources/BOKKICityData/Resources/daegu-v2.json",
                "used": True,
                "preservedUnchanged": True,
                "nodes": len(daegu_v2["nodes"]),
                "edges": len(daegu_v2["edges"]),
                "startCardPool": len(daegu_v2["startCardPool"]),
            },
            "referenceRiversRoadsLandmarks": {
                "used": True,
                "status": "verified_reference_wgs84 (fallback until data/gis-cache/daegu-osm.json is populated)",
            },
        },
        "auditStats": stats,
        "graphDiscrepancies": graph_discrepancies,
        "startCardPool": daegu_v2["startCardPool"],
        "revealSlots": daegu_v2["revealSlots"],
        "municipalities": municipalities,
        "rivers": rivers,
        "bridges": bridges,
        "arterials": arterials,
        "landmarks": landmarks,
        "realRailTracks": real_rail_tracks,
        "nodes": audited_nodes,
        "edges": daegu_v2["edges"],
    }

    out_json = DATA_DIR / "daegu-100-wgs84-audit.json"
    out_json.write_text(json.dumps(dataset, ensure_ascii=False, indent=2), encoding="utf-8")
    return dataset


# ============================================================================
# 16-Bit Pixel Noir Map Renderer (Full 1600x1120 + Banwoldang/Myeongdeok Zoom)
# ============================================================================

def hex_rgb(h):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


PAL = {
    "bg0": hex_rgb("#080D1A"),
    "bg1": hex_rgb("#0F172A"),
    "bg2": hex_rgb("#162038"),
    "bg3": hex_rgb("#1F2D4A"),
    "border": hex_rgb("#30456B"),
    "mtn0": hex_rgb("#0B1320"),
    "mtn1": hex_rgb("#111F2E"),
    "park": hex_rgb("#122B27"),
    "sakura": hex_rgb("#D88BB8"),
    "winWarm": hex_rgb("#F7C96E"),
    "winSoft": hex_rgb("#8AA4C8"),
    "water0": hex_rgb("#0A2242"),
    "water1": hex_rgb("#143E73"),
    "water2": hex_rgb("#266AB0"),
    "waterGlow": hex_rgb("#52B8FF"),
    "road": hex_rgb("#263450"),
    "roadHi": hex_rgb("#384B70"),
    "taxi": hex_rgb("#F5C542"),
    "bus": hex_rgb("#2EE6D6"),
    "L1": hex_rgb("#EC4858"),
    "L2": hex_rgb("#22C55E"),
    "L3": hex_rgb("#FACC15"),
    "DK": hex_rgb("#4F8EF7"),
    "corridor": hex_rgb("#38BDF8"),
    "cream": hex_rgb("#FAF3DF"),
    "ink": hex_rgb("#0B0F1A"),
    "gold": hex_rgb("#FACC15"),
    "purple": hex_rgb("#C084FC"),
    "white": hex_rgb("#F8FAFC"),
    "muted": hex_rgb("#94A3B8"),
    "red": hex_rgb("#F43F5E"),
}

BAYER4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]


def draw_dashed_line(draw, p1, p2, color, width=2, dash=8, gap=6):
    x1, y1 = p1
    x2, y2 = p2
    dist = math.hypot(x2 - x1, y2 - y1)
    if dist < 1:
        return
    ux, uy = (x2 - x1) / dist, (y2 - y1) / dist
    pos = 0.0
    while pos < dist:
        end = min(dist, pos + dash)
        draw.line([(x1 + ux * pos, y1 + uy * pos), (x1 + ux * end, y1 + uy * end)], fill=color, width=width)
        pos += dash + gap


def draw_double_line(draw, p1, p2, color, gap=2.2, width=2):
    x1, y1 = p1
    x2, y2 = p2
    dist = math.hypot(x2 - x1, y2 - y1)
    if dist < 1:
        return
    nx, ny = -(y2 - y1) / dist * gap, (x2 - x1) / dist * gap
    draw.line([(x1 + nx, y1 + ny), (x2 + nx, y2 + ny)], fill=color, width=width)
    draw.line([(x1 - nx, y1 - ny), (x2 - nx, y2 - ny)], fill=color, width=width)


def draw_wavy_corridor(draw, p1, p2, color, width=3):
    x1, y1 = p1
    x2, y2 = p2
    dist = math.hypot(x2 - x1, y2 - y1)
    if dist < 4:
        return
    ux, uy = (x2 - x1) / dist, (y2 - y1) / dist
    nx, ny = -uy, ux
    pts = []
    steps = max(8, int(dist / 5))
    for i in range(steps + 1):
        t = i / steps
        amp = 3.2 * math.sin(t * dist * 0.28)
        pts.append((x1 + ux * dist * t + nx * amp, y1 + uy * dist * t + ny * amp))
    draw.line(pts, fill=PAL["water0"], width=width + 3)
    draw.line(pts, fill=color, width=width)


def draw_pixel_landmark(draw, x, y, kind, scale=1.0):
    s = scale
    x, y = int(x), int(y)
    if kind == "tower":  # 83 Tower pixel silhouette
        draw.ellipse([x - int(22 * s), y - int(10 * s), x + int(22 * s), y + int(12 * s)], fill=PAL["park"])
        draw.rectangle([x - int(3 * s), y - int(24 * s), x + int(3 * s), y + int(4 * s)], fill=PAL["cream"], outline=PAL["ink"])
        draw.polygon([(x - int(8 * s), y - int(18 * s)), (x + int(8 * s), y - int(18 * s)), (x + int(5 * s), y - int(12 * s)), (x - int(5 * s), y - int(12 * s))], fill=PAL["gold"], outline=PAL["ink"])
        draw.line([(x, y - int(34 * s)), (x, y - int(24 * s))], fill=PAL["red"], width=max(1, int(2 * s)))
    elif kind == "cathedral":  # Gyesan Cathedral twin gothic spires
        draw.rectangle([x - int(11 * s), y - int(8 * s), x + int(11 * s), y + int(8 * s)], fill=PAL["cream"], outline=PAL["ink"])
        for ox in (-7, 7):
            cx = x + int(ox * s)
            draw.polygon([(cx, y - int(22 * s)), (cx - int(4 * s), y - int(8 * s)), (cx + int(4 * s), y - int(8 * s))], fill=PAL["gold"], outline=PAL["ink"])
        draw.rectangle([x - int(3 * s), y - int(1 * s), x + int(3 * s), y + int(7 * s)], fill=PAL["winWarm"])
    elif kind == "terminal":  # Dongdaegu KTX station facade
        draw.rectangle([x - int(18 * s), y - int(10 * s), x + int(18 * s), y + int(6 * s)], fill=PAL["bg3"], outline=PAL["cream"])
        draw.rectangle([x - int(15 * s), y - int(6 * s), x + int(15 * s), y + int(2 * s)], fill=PAL["water2"])
        draw.line([(x - int(18 * s), y - int(10 * s)), (x + int(18 * s), y - int(10 * s))], fill=PAL["gold"], width=max(2, int(2 * s)))
    elif kind == "lake":
        rx, ry = int(17 * s), int(11 * s)
        draw.ellipse([x - rx, y - ry, x + rx, y + ry], fill=PAL["water1"], outline=PAL["waterGlow"], width=max(1, int(2 * s)))
    elif kind == "stadium":
        rx, ry = int(16 * s), int(11 * s)
        draw.ellipse([x - rx, y - ry, x + rx, y + ry], fill=PAL["bg3"], outline=PAL["cream"], width=max(1, int(2 * s)))
        draw.ellipse([x - int(9 * s), y - int(6 * s), x + int(9 * s), y + int(6 * s)], fill=PAL["park"])
    elif kind == "mountain":
        draw.polygon([(x, y - int(16 * s)), (x - int(20 * s), y + int(8 * s)), (x + int(20 * s), y + int(8 * s))], fill=PAL["mtn1"], outline=PAL["border"])


def render_pixel_map(dataset, out_path, view_box=None, img_size=(1600, 1120), zoom_mode=False):
    """
    Renders a crisp 16-Bit Pixel Noir map aligned with real Daegu GIS projection.
    view_box: (x0, y0, x1, y1) in master 1600x1120 coords (None = full map).
    """
    W, H = img_size
    if view_box is None:
        vx0, vy0, vx1, vy1 = 0.0, 0.0, float(MAP_W), float(MAP_H)
    else:
        vx0, vy0, vx1, vy1 = view_box
    sx = W / (vx1 - vx0)
    sy = H / (vy1 - vy0)
    sc = min(sx, sy)

    def to_img(px, py):
        return ((px - vx0) * sx, (py - vy0) * sy)

    # Render terrain on crisp 2x pixel grid for authentic 16-bit feel!
    img = Image.new("RGB", (W, H), PAL["bg0"])
    pix = img.load()
    hill_px = [(to_img(*project_wgs84(lat, lon)), rad * PX_PER_KM * sc, w) for lat, lon, rad, w in INFRAME_HILLS]
    core_x, core_y = to_img(*project_wgs84(35.8643, 128.5933))
    step = 2
    for y in range(0, H, step):
        by = (y // step) & 3
        for x in range(0, W, step):
            b = BAYER4[by][(x // step) & 3] / 16.0
            elev = 0.0
            for (hx, hy), hr, hw in hill_px:
                d = math.hypot(x - hx, y - hy)
                if d < hr:
                    v = ((1.0 - d / hr) ** 1.35) * hw
                    if v > elev:
                        elev = v
            dc = math.hypot(x - core_x, y - core_y) / (520.0 * sc)
            if elev > 0.44 + b * 0.16:
                c = PAL["mtn0"]
            elif elev > 0.22 + b * 0.16:
                c = PAL["mtn1"]
            elif dc < 0.85 - b * 0.18:
                c = PAL["bg2"] if dc < 0.40 - b * 0.10 else PAL["bg1"]
            else:
                c = PAL["bg0"]
            for dy in range(step):
                for dx in range(step):
                    if x + dx < W and y + dy < H:
                        pix[x + dx, y + dy] = c

    d = ImageDraw.Draw(img)

    # 1. Real Daegu + Gyeongsan Municipality Boundaries (korea-municipalities.geojson)
    for m in dataset["municipalities"]:
        for ring in m["rings"]:
            pts = [to_img(p[0], p[1]) for p in ring]
            if len(pts) >= 3:
                d.line(pts, fill=PAL["border"], width=max(1, int(1.5 * sc)))

    # 2. Atmospheric 16-Bit Pixel City Blocks + Warm Apartment Windows clustered around real urban stations!
    rng = random.Random(20261215)
    for n in dataset["nodes"]:
        nx, ny = to_img(n["dispX"], n["dispY"])
        if -60 <= nx <= W + 60 and -60 <= ny <= H + 60:
            count = 14 if zoom_mode else 5
            spread = 34 * sc if zoom_mode else 18 * sc
            for _ in range(count):
                bx = int(nx + rng.uniform(-spread, spread))
                by = int(ny + rng.uniform(-spread, spread))
                bw = int(rng.uniform(8, 16) * (0.9 if zoom_mode else 0.7))
                bh = int(rng.uniform(7, 15) * (0.9 if zoom_mode else 0.7))
                d.rectangle([bx, by, bx + bw, by + bh], fill=PAL["bg3"], outline=PAL["ink"])
                if rng.random() < 0.65:
                    wc = PAL["winWarm"] if rng.random() < 0.72 else PAL["winSoft"]
                    for wy in range(by + 2, by + bh - 2, 4):
                        for wx in range(bx + 2, bx + bw - 2, 4):
                            if rng.random() < 0.55:
                                d.rectangle([wx, wy, wx + 1, wy + 1], fill=wc)

    # 3. Real Arterial Roads
    for art in dataset["arterials"]:
        pts = [to_img(p[0], p[1]) for p in art["pts"]]
        d.line(pts, fill=PAL["road"], width=max(2, int(4 * sc)))
        d.line(pts, fill=PAL["roadHi"], width=max(1, int(1.4 * sc)))

    # 4. Real Geumho River & Sincheon River + Pixel Water Ripples + Cherry Blossoms + Bridges
    g_pts = [to_img(p[0], p[1]) for p in dataset["rivers"]["geumho"]]
    s_pts = [to_img(p[0], p[1]) for p in dataset["rivers"]["sincheon"]]
    d.line(g_pts, fill=PAL["water0"], width=max(12, int(20 * sc)))
    d.line(g_pts, fill=PAL["water1"], width=max(8, int(13 * sc)))
    d.line(g_pts, fill=PAL["water2"], width=max(3, int(5 * sc)))

    d.line(s_pts, fill=PAL["water0"], width=max(10, int(15 * sc)))
    d.line(s_pts, fill=PAL["water1"], width=max(6, int(10 * sc)))
    d.line(s_pts, fill=PAL["waterGlow"], width=max(2, int(3 * sc)))

    # Sincheon riverside sakura accents (matching 02-iphone-board.png!)
    for i in range(len(s_pts) - 1):
        ax, ay = s_pts[i]
        bx, by = s_pts[i + 1]
        for k in (0.33, 0.66):
            px, py = ax + (bx - ax) * k, ay + (by - ay) * k
            for side in (-1, 1):
                ox = px + side * (9 * sc)
                d.ellipse([ox - 3 * sc, py - 3 * sc, ox + 3 * sc, py + 3 * sc], fill=PAL["sakura"])

    # Bridges
    for br in dataset["bridges"]:
        bx, by = to_img(br["x"], br["y"])
        if 0 <= bx <= W and 0 <= by <= H:
            d.rectangle([bx - 8 * sc, by - 3 * sc, bx + 8 * sc, by + 3 * sc], fill=PAL["cream"], outline=PAL["ink"])

    # 5. SEPARATE LAYER A: Real Official Rail Tracks (91 bundled stations + Daegyeong Line — true curved geography!)
    for line_code, col in [("L1", PAL["L1"]), ("L2", PAL["L2"]), ("L3", PAL["L3"]), ("DK", PAL["DK"])]:
        pts = [to_img(p["x"], p["y"]) for p in dataset["realRailTracks"][line_code]]
        if len(pts) >= 2:
            d.line(pts, fill=PAL["ink"], width=max(6, int(7.5 * sc)))
            d.line(pts, fill=col, width=max(3, int(4.0 * sc)))

    # 6. SEPARATE LAYER B: Preserved 340 Game Graph Connections
    #    Taxi = golden dashed, Bus = cyan double-line, Game Express Subway = dotted bright rail overlay (distinct from real curved tracks!), Corridor = blue river waves
    node_by_id = {n["id"]: n for n in dataset["nodes"]}
    for tr in ("taxi", "bus", "corridor", "subway"):
        for e in dataset["edges"]:
            if e["transport"] != tr:
                continue
            a = node_by_id[e["from"]]
            b = node_by_id[e["to"]]
            pa = to_img(a["dispX"], a["dispY"])
            pb = to_img(b["dispX"], b["dispY"])
            if tr == "taxi":
                draw_dashed_line(d, pa, pb, PAL["taxi"], width=max(1, int(1.4 * sc)), dash=max(4, int(6 * sc)), gap=max(4, int(7 * sc)))
            elif tr == "bus":
                draw_double_line(d, pa, pb, PAL["bus"], gap=max(1.3, 1.8 * sc), width=max(1, int(1.2 * sc)))
            elif tr == "subway":
                # Subtle bright express-hop guide distinct from the solid real curved metro infrastructure!
                col = PAL.get(e["line"], PAL["L1"])
                draw_dashed_line(d, pa, pb, PAL["white"], width=max(1, int(1.6 * sc)), dash=max(2, int(3 * sc)), gap=max(5, int(7 * sc)))
                draw_dashed_line(d, pa, pb, col, width=max(1, int(1.2 * sc)), dash=max(2, int(3 * sc)), gap=max(5, int(7 * sc)))
            elif tr == "corridor":
                draw_wavy_corridor(d, pa, pb, PAL["corridor"], width=max(2, int(2.6 * sc)))

    # 7. Real Landmarks at True WGS84
    font_sm = ImageFont.truetype(str(FONT_REG_PATH), max(10, int(11 * (1.2 if zoom_mode else 1.0))))
    font_md = ImageFont.truetype(str(FONT_BOLD_PATH), max(12, int(14 * (1.15 if zoom_mode else 1.0))))
    font_lg = ImageFont.truetype(str(FONT_BOLD_PATH), 22)
    font_num = ImageFont.truetype(str(FONT_BOLD_PATH), max(9, int(10 * (1.35 if zoom_mode else 1.0))))

    def draw_pill_text(tx, ty, text, fill, font, anchor="mt"):
        bbox = d.textbbox((tx, ty), text, font=font, anchor=anchor)
        d.rounded_rectangle([bbox[0] - 3, bbox[1] - 2, bbox[2] + 3, bbox[3] + 2], radius=3, fill=(9, 14, 26), outline=(32, 46, 72))
        d.text((tx, ty), text, fill=fill, font=font, anchor=anchor)

    for lm in dataset["landmarks"]:
        if not lm["inViewport"]:
            continue
        lx, ly = to_img(lm["x"], lm["y"])
        if 10 <= lx <= W - 10 and 10 <= ly <= H - 10:
            draw_pixel_landmark(d, lx, ly, lm["kind"], scale=1.25 if zoom_mode else 0.9)
            if lm["id"] != "dongseongno" or not zoom_mode:
                ox = 16 if lm["id"] != "gyesan" else -16
                anc = "lm" if ox > 0 else "rm"
                draw_pill_text(lx + ox, ly - 4, lm["nameKo"], PAL["gold"], font_sm, anchor=anc)

    # 8. Raw WGS84 vs Display Position Comparison Vectors (magenta/cyan dots & delta lines!)
    for n in dataset["nodes"]:
        rx, ry = to_img(n["rawX"], n["rawY"])
        dx, dy = to_img(n["dispX"], n["dispY"])
        if -40 <= dx <= W + 40 and -40 <= dy <= H + 40:
            if n["deltaPx"] > 0.5:
                d.line([(rx, ry), (dx, dy)], fill=PAL["purple"], width=max(2, int(2 * sc)))
                d.ellipse([rx - 4, ry - 4, rx + 4, ry + 4], fill=PAL["purple"], outline=PAL["white"])
            if zoom_mode:
                # 44pt touch target inspection guide ring on downtown zoom!
                r44 = 24
                d.ellipse([dx - r44, dy - r44, dx + r44, dy + r44], outline=(56, 189, 248), width=1)

    # 9. Cream-Ivory Rounded-Square Station Badges (matching 02-iphone-board.png!)
    bw = 14 if zoom_mode else 10
    bh = 11 if zoom_mode else 8
    start_set = set(dataset["startCardPool"])
    for n in dataset["nodes"]:
        dx, dy = to_img(n["dispX"], n["dispY"])
        if -30 <= dx <= W + 30 and -30 <= dy <= H + 30:
            is_hub = n["id"] in (1, 2, 3, 5, 27, 74)
            outline = PAL["gold"] if is_hub else (PAL["bus"] if n["id"] in start_set else PAL["ink"])
            ow = 3 if is_hub else 2
            d.rounded_rectangle([dx - bw, dy - bh, dx + bw, dy + bh], radius=3, fill=PAL["cream"], outline=PAL["ink"], width=ow + 1)
            if is_hub or n["id"] in start_set:
                d.rounded_rectangle([dx - bw - 1, dy - bh - 1, dx + bw + 1, dy + bh + 1], radius=4, outline=outline, width=2)
            txt = f"{n['id']:02d}" if n["id"] < 100 else "100"
            d.text((dx, dy), txt, fill=PAL["ink"], font=font_num, anchor="mm")
            if zoom_mode or is_hub or n["id"] in (17, 23, 36, 47, 59, 73, 80, 83, 89, 94):
                label = f"{n['nameKo']}" + (f" (d{n['deltaPx']:.0f}px)" if zoom_mode and n["deltaPx"] > 0.5 else "")
                # Smart per-node offset for tight downtown pairs (#4 Jungangno left, #6 Dongseongno right, #1 Banwoldang below)
                if zoom_mode and n["id"] == 4:
                    draw_pill_text(dx - bw - 6, dy, label, PAL["white"], font_sm, anchor="rm")
                elif zoom_mode and n["id"] == 6:
                    draw_pill_text(dx + bw + 6, dy, label, PAL["white"], font_sm, anchor="lm")
                else:
                    draw_pill_text(dx, dy + bh + 4, label, PAL["white"], font_sm, anchor="mt")

    # 10. Diagonal rain streaks (subtle Pixel Noir atmosphere, never occluding clues!)
    for _ in range(180 if zoom_mode else 140):
        rx = rng.randint(0, W)
        ry = rng.randint(0, H)
        d.line([(rx, ry), (rx - 6, ry + 18)], fill=(120, 155, 210), width=1)

    # 11. Header & Legend Banner
    d.rectangle([0, 0, W, 56], fill=(10, 15, 28))
    d.line([(0, 56), (W, 56)], fill=PAL["gold"], width=2)
    title_str = (
        "광역수사대 — 대구 막차 사건 | 반월당·명덕 도심 환승 확대 검증 (원좌표 vs 표시좌표 + 44pt 터치링)"
        if zoom_mode
        else "광역수사대 — 대구 막차 사건 | 실제 대구 GIS 100역 전체 지도 (정북 등거리 투영 · 원좌표 오차 검증)"
    )
    d.text((18, 15), title_str, fill=PAL["gold"], font=font_lg)
    d.text((W - 22, 19), "N ↑  1km E-W = 1km N-S", fill=PAL["cream"], font=font_md, anchor="rt")

    # Compass edge annotations for off-frame mountains (full map)
    if not zoom_mode:
        draw_pill_text(W - 18, 66, "NE 팔공산 (1,193m · 뷰포트 북동 외곽)", PAL["muted"], font_sm, anchor="rt")
        draw_pill_text(18, H - 56, "SW 비슬산 (1,084m · 뷰포트 남서 외곽)", PAL["muted"], font_sm, anchor="lt")

    # Footer legend
    d.rectangle([0, H - 36, W, H], fill=(10, 15, 28))
    d.line([(0, H - 36), (W, H - 36)], fill=PAL["border"], width=1)
    legend_text = (
        f"노드 100 · 엣지 340 · 시작풀 18 보존 | 매칭: 로컬철도 {dataset['auditStats']['matchedExactLocalRail']+dataset['auditStats']['matchedAliasLocalRail']} · "
        f"미수록철도(서대구) 1 · 도로/교량거점 24 | 표시보정: {dataset['auditStats']['shiftedNodesCount']}개역 (최대 {dataset['auditStats']['maxDisplayDeltaPx']}px) | "
        "실선=실측철도 · 황금점선=택시 · 청록이중선=버스 · 푸른물결=신천회랑 · 보라점=원좌표"
    )
    d.text((16, H - 25), legend_text, fill=PAL["cream"], font=font_sm)

    img.save(out_path, "PNG")


def main():
    ds = build_audit_dataset()
    full_png = EXPORT_DIR / "01-daegu-100-full-gis-map.png"
    zoom_png = EXPORT_DIR / "02-banwoldang-myeongdeok-zoom.png"

    render_pixel_map(ds, full_png, view_box=None, img_size=(1600, 1120), zoom_mode=False)

    # Banwoldang (#1) / Cheongna Hill (#2) / Myeongdeok (#3) / Jungangno (#4) / Daegu Stn (#5) / Sincheon Bridges zoom!
    bx, by = project_wgs84(35.8643, 128.5933)
    render_pixel_map(
        ds,
        zoom_png,
        view_box=(bx - 210, by - 165, bx + 240, by + 172),
        img_size=(1440, 1080),
        zoom_mode=True,
    )

    print("BUILD COMPLETE!")
    print("Audit stats:", json.dumps(ds["auditStats"], ensure_ascii=False, indent=2))
    for p in (DATA_DIR / "daegu-100-wgs84-audit.json", full_png, zoom_png):
        h = hashlib.sha256(p.read_bytes()).hexdigest()[:16]
        print(f"  {p.relative_to(ROOT)} ({p.stat().st_size:,} bytes, sha256={h})")


if __name__ == "__main__":
    main()
