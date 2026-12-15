#!/usr/bin/env python3
"""
Builds the authentic 100-node Daegu Metro Graph (`daegu-v2.json`) for BOKKI Train.
- 100 real Daegu stations & hubs mapped to a 1024x1024 virtual 16-bit pixel canvas.
- Transit layers faithfully following 1983 Scotland Yard density ratios:
  - Taxi: 100% strongly connected street network, every node degree in [2, 6] (zero dead ends).
  - Bus: Arterial district transit network (~55 stops).
  - Subway: Strategic Daegu Metro Lines 1, 2, 3 (Monorail) & Daegyeong Express hubs (~26 hubs).
  - Secret Corridor (Black Ticket Only): Sincheon Expressway 7-hub water/expressway corridor.
- 18 unbiased Start Card Pool nodes guaranteed shortest-hop separation >= 2.
"""

import json
import math
from collections import deque
from pathlib import Path

# 100 authentic Daegu stations / districts: (id, korean_name, english_name, x, y, zone, metro_lines, landmark_id)
# Coordinates in [64, 960] on a 1024x1024 virtual pixel canvas (North up, West left).
RAW_NODES = [
    # --- Core Triangle & Central Jung-gu (1..12) ---
    (1, "반월당", "Banwoldang", 512, 520, "중구", ["L1", "L2"], "lm_banwoldang"),
    (2, "청라언덕", "Cheongna Hill", 432, 520, "중구", ["L2", "L3"], None),
    (3, "명덕", "Myeongdeok", 488, 592, "중구", ["L1", "L3"], None),
    (4, "중앙로", "Jungangno", 520, 456, "중구", ["L1"], None),
    (5, "대구역", "Daegu Station", 528, 396, "북구", ["L1", "DK"], None),
    (6, "동성로", "Dongseongno", 568, 488, "중구", [], None),
    (7, "경대병원", "KNU Hospital", 584, 536, "중구", ["L2"], None),
    (8, "서문시장", "Seomun Market", 384, 472, "중구", ["L3"], None),
    (9, "남산", "Namsan", 448, 568, "중구", ["L3"], None),
    (10, "건들바위", "Geondeulbawi", 544, 608, "중구", ["L3"], None),
    (11, "달성공원", "Dalseong Park", 388, 412, "중구", ["L3"], None),
    (12, "교대", "Natl Univ Edu", 456, 652, "남구", ["L1"], None),

    # --- Line 1 Southwest Corridor (13..24) ---
    (13, "영대병원", "Yeungnam Hosp", 412, 688, "남구", ["L1"], None),
    (14, "현충로", "Hyeonchungno", 368, 720, "남구", ["L1"], None),
    (15, "안지랑", "Anjirang", 320, 744, "남구", ["L1"], None),
    (16, "대명", "Daemyeong", 272, 764, "남구", ["L1"], None),
    (17, "서부정류장", "Seobu Terminal", 224, 728, "남구", ["L1"], None),
    (18, "송현", "Songhyeon", 192, 780, "달서구", ["L1"], None),
    (19, "월촌", "Wolchon", 168, 828, "달서구", ["L1"], None),
    (20, "상인", "Sangin", 156, 880, "달서구", ["L1"], None),
    (21, "월배", "Wolbae", 116, 908, "달서구", ["L1"], None),
    (22, "진천", "Jincheon", 84, 868, "달서구", ["L1"], None),
    (23, "대곡", "Daegok", 80, 924, "달서구", ["L1"], None),
    (24, "성당못", "Seongdangmot", 280, 684, "달서구", [], None),

    # --- Line 1 Northeast Corridor (25..36) ---
    (25, "칠성시장", "Chilseong Mkt", 576, 368, "북구", ["L1"], None),
    (26, "신천", "Sincheon", 632, 424, "동구", ["L1"], None),
    (27, "동대구역", "Dongdaegu KTX", 696, 408, "동구", ["L1", "DK"], "lm_dongdaegu_ktx"),
    (28, "동구청", "Dong-gu Office", 752, 384, "동구", ["L1"], None),
    (29, "아양교", "Ayanggyo", 784, 332, "동구", ["L1"], None),
    (30, "동촌", "Dongchon", 832, 356, "동구", ["L1"], None),
    (31, "해안", "Haean", 872, 388, "동구", ["L1"], None),
    (32, "방촌", "Bangchon", 904, 424, "동구", ["L1"], None),
    (33, "용계", "Yonggye", 936, 464, "동구", ["L1"], None),
    (34, "율하", "Yulha", 944, 520, "동구", ["L1"], None),
    (35, "반야월", "Banyawol", 948, 392, "동구", ["L1"], None),
    (36, "안심", "Ansim", 956, 336, "동구", ["L1"], None),

    # --- Line 2 West Corridor (37..48) ---
    (37, "반고개", "Bangogae", 364, 540, "서구", ["L2"], None),
    (38, "내당", "Naedang", 316, 548, "서구", ["L2"], None),
    (39, "두류", "Duryu", 272, 564, "달서구", ["L2"], None),
    (40, "이월드", "83 Tower", 316, 616, "달서구", [], "lm_83tower"),
    (41, "감삼", "Gamsam", 224, 568, "달서구", ["L2"], None),
    (42, "죽전", "Jukjeon", 180, 560, "달서구", ["L2"], None),
    (43, "용산", "Yongsan", 136, 548, "달서구", ["L2"], None),
    (44, "이곡", "Igok", 104, 592, "달서구", ["L2"], None),
    (45, "성서산단", "Seongseo Ind", 88, 648, "달서구", ["L2"], None),
    (46, "계명대", "Keimyung Univ", 76, 548, "달서구", ["L2"], None),
    (47, "강창", "Gangchang", 68, 488, "달서구", ["L2"], None),
    (48, "본리네거리", "Bonni", 220, 648, "달서구", [], None),

    # --- Line 2 East Suseong Corridor (49..62) ---
    (49, "대구은행", "DGB Station", 648, 544, "수성구", ["L2"], None),
    (50, "범어", "Beomeo", 712, 548, "수성구", ["L2"], None),
    (51, "수성구청", "Suseong Office", 768, 556, "수성구", ["L2"], None),
    (52, "만촌", "Manchon", 820, 568, "수성구", ["L2"], None),
    (53, "담티", "Damti", 860, 608, "수성구", ["L2"], None),
    (54, "연호", "Yeonho", 896, 656, "수성구", ["L2"], None),
    (55, "대공원", "Grand Park", 916, 708, "수성구", ["L2"], None),
    (56, "고산", "Gosan", 936, 760, "수성구", ["L2"], None),
    (57, "신매", "Sinmae", 944, 816, "수성구", ["L2"], None),
    (58, "사월", "Sawol", 948, 872, "수성구", ["L2"], None),
    (59, "영남대", "Yeungnam Univ", 948, 928, "경산", ["L2"], None),
    (60, "수성알파시티", "Alpha City", 868, 744, "수성구", [], None),
    (61, "범어네거리북", "Beomeo North", 704, 484, "수성구", [], None),
    (62, "만촌네거리북", "Manchon North", 824, 488, "수성구", [], None),

    # --- Line 3 Monorail North-West Corridor (63..74) ---
    (63, "북구청", "Buk-gu Office", 384, 344, "북구", ["L3"], None),
    (64, "원대", "Wondae", 340, 384, "서구", ["L3"], None),
    (65, "팔달시장", "Paldal Market", 308, 336, "서구", ["L3"], "lm_monorail"),
    (66, "만평", "Manpyeong", 268, 292, "서구", ["L3"], None),
    (67, "공단", "Gongdan", 232, 248, "북구", ["L3"], None),
    (68, "팔달", "Paldal", 216, 196, "북구", ["L3"], None),
    (69, "매천시장", "Maecheon Mkt", 248, 148, "북구", ["L3"], None),
    (70, "태전", "Taejeon", 288, 112, "북구", ["L3"], None),
    (71, "칠곡운암", "Chilgok Unam", 344, 96, "북구", ["L3"], None),
    (72, "팔거", "Palgeo", 404, 92, "북구", ["L3"], None),
    (73, "칠곡경대병원", "Chilgok Hosp", 464, 80, "북구", ["L3"], None),
    (74, "서대구역", "Seodaegu KTX", 176, 388, "서구", ["DK"], None),

    # --- Line 3 Monorail South-East Corridor (75..84) ---
    (75, "대봉교", "Daebonggyo", 596, 624, "중구", ["L3"], None),
    (76, "수성시장", "Suseong Market", 648, 636, "수성구", ["L3"], None),
    (77, "수성구민운동장", "Suseong Stadium", 700, 656, "수성구", ["L3"], None),
    (78, "어린이세상", "Childrens World", 748, 684, "수성구", ["L3"], None),
    (79, "황금", "Hwanggeum", 752, 744, "수성구", ["L3"], None),
    (80, "수성못", "Suseong Lake", 660, 780, "수성구", ["L3"], "lm_suseong_lake"),
    (81, "지산", "Jisan", 748, 824, "수성구", ["L3"], None),
    (82, "범물", "Beommul", 812, 856, "수성구", ["L3"], None),
    (83, "용지", "Yongji", 864, 888, "수성구", ["L3"], None),
    (84, "두산오거리", "Dusan", 708, 764, "수성구", [], None),

    # --- Sincheon Corridor, Buk-gu & Connectors (85..100) ---
    (85, "상동교", "Sangdong Bridge", 564, 812, "수성구", [], None),
    (86, "수성교", "Suseong Bridge", 604, 572, "수성구", [], None),
    (87, "신천교", "Sincheon Bridge", 604, 480, "동구", [], "lm_sincheon_bridge"),
    (88, "침산", "Chimsan", 476, 292, "북구", [], None),
    (89, "엑스코", "EXCO", 616, 204, "북구", [], None),
    (90, "경북대북문", "KNU North Gate", 580, 296, "북구", [], None),
    (91, "복현오거리", "Bokhyeon", 664, 292, "북구", [], None),
    (92, "산격", "Sangyeok", 528, 224, "북구", [], None),
    (93, "검단공단", "Geomdan", 712, 212, "북구", [], None),
    (94, "이시아폴리스", "Esiapolis", 784, 240, "동구", [], None),
    (95, "비산", "Bisan", 268, 432, "서구", [], None),
    (96, "평리", "Pyeongni", 224, 488, "서구", [], None),
    (97, "봉덕시장", "Bongdeok Mkt", 524, 696, "남구", [], None),
    (98, "앞산순환", "Apsan Loop", 464, 780, "남구", [], None),
    (99, "상인북부", "Sangin North", 160, 704, "달서구", [], None),
    (100, "파동", "Padong", 588, 900, "수성구", [], None),
]

assert len(RAW_NODES) == 100, f"Expected 100 nodes, got {len(RAW_NODES)}"
NODES_BY_ID = {n[0]: n for n in RAW_NODES}

def dist(a, b):
    na, nb = NODES_BY_ID[a], NODES_BY_ID[b]
    return math.hypot(na[3] - nb[3], na[4] - nb[4])

edges = []
edge_set = set()

def add_edge(u, v, transport, line=None):
    if u == v:
        return
    a, b = (u, v) if u < v else (v, u)
    key = (a, b, transport)
    if key in edge_set:
        return
    edge_set.add(key)
    edges.append({"from": a, "to": b, "transport": transport, "line": line})

# 1. SUBWAY EXPRESS NETWORK (26 strategic metro hubs — faithful to Scotland Yard Underground)
# Line 1 Express (Red)
L1_HUBS = [23, 20, 17, 15, 12, 3, 1, 5, 27, 29, 32, 36]
for u, v in zip(L1_HUBS, L1_HUBS[1:]):
    add_edge(u, v, "subway", "L1")

# Line 2 Express (Green)
L2_HUBS = [47, 45, 42, 39, 2, 1, 50, 52, 55, 57, 59]
for u, v in zip(L2_HUBS, L2_HUBS[1:]):
    add_edge(u, v, "subway", "L2")

# Line 3 Monorail Express (Yellow)
L3_HUBS = [73, 71, 68, 65, 63, 8, 2, 3, 75, 78, 80, 83]
for u, v in zip(L3_HUBS, L3_HUBS[1:]):
    add_edge(u, v, "subway", "L3")

# Daegyeong Regional Rail Express (Blue)
DK_HUBS = [74, 5, 27]
for u, v in zip(DK_HUBS, DK_HUBS[1:]):
    add_edge(u, v, "subway", "DK")

# 2. SECRET CORRIDOR (Black Ticket Only): Sincheon Expressway 7-Hub Exclusive Express Jumps
# Every corridor link is a true Thames-style 2-3 police-hop express skip along Sincheon!
SINCHEON_CORRIDOR_EDGES = [
    (85, 86),  # 상동교 ↔ 수성교 (skips south Sincheon bridges)
    (80, 86),  # 수성못 ↔ 수성교 (3-hop police bypass)
    (86, 25),  # 수성교 ↔ 칠성시장 (skips 신천교)
    (87, 88),  # 신천교 ↔ 침산 (skips 칠성시장)
    (25, 89),  # 칠성시장 ↔ 엑스코 (skips 침산/경북대)
    (88, 89),  # 침산 ↔ 엑스코 (2-hop northern express skip)
]
for u, v in SINCHEON_CORRIDOR_EDGES:
    add_edge(u, v, "corridor", "SINCHEON")

# 3. BUS ARTERIAL NETWORK (~56 major bus stops bridging districts & cross-town arterials)
BUS_ROUTES = [
    # Dalgubeol-daero East-West Mega Bus
    [47, 46, 43, 42, 39, 37, 2, 1, 7, 49, 50, 51, 52, 54, 56, 58],
    # Jungang-daero North-South Bus
    [73, 72, 71, 88, 5, 4, 1, 3, 12, 14, 17, 20, 22],
    # Ring Arterial 1 (Inner Ring)
    [25, 90, 91, 27, 61, 50, 77, 80, 85, 98, 15, 24, 40, 39, 95, 64, 63, 88, 25],
    # Ring Arterial 2 (Outer Ring)
    [68, 66, 74, 96, 42, 44, 99, 18, 20, 100, 85, 81, 82, 60, 55, 34, 32, 30, 29, 94, 93, 89, 92, 71, 69, 68],
    # Cross-District Connectors
    [27, 28, 29, 31, 35, 36],
    [1, 6, 87, 26, 27],
    [8, 37, 40, 13, 97, 76, 50],
    [74, 65, 63, 5, 25, 87, 86, 75, 76, 78, 79, 81, 83, 59],
    [45, 48, 24, 17, 15, 97, 85, 80, 84, 79, 53, 62, 28],
]
for route in BUS_ROUTES:
    for u, v in zip(route, route[1:]):
        add_edge(u, v, "bus", "BUS")

# 4. TAXI STREET NETWORK (Explicit Rail-Adjacent Streets + Nearest-Neighbor Planar Mesh)
# First add local consecutive station links along all 3 metro lines + Sincheon bridges so adjacent stops always have taxi links
LOCAL_CHAINS = [
    [23, 21, 20, 19, 18, 17, 16, 15, 14, 13, 12, 3, 1, 4, 5, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34],
    [22, 21], [22, 23], [22, 19],
    [32, 35, 36], [30, 35],
    [47, 46, 43, 42, 41, 39, 38, 37, 2, 1, 7, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59],
    [46, 44, 45], [43, 44], [44, 41], [45, 99, 48, 41],
    [73, 72, 71, 70, 69, 68, 67, 66, 65, 64, 63, 11, 8, 2, 9, 3, 10, 75, 76, 77, 78, 79, 84, 80, 81, 82, 83],
    [1, 6, 4], [6, 7], [6, 87], [7, 86, 49], [10, 86], [75, 86], [86, 87], [87, 26], [87, 25],
    [5, 88, 92, 72], [88, 90, 91, 27], [90, 89, 92], [89, 93, 94, 29], [91, 93], [91, 26], [91, 28],
    [61, 27], [61, 50], [61, 26], [61, 62], [62, 51], [62, 52], [62, 28], [62, 31],
    [74, 66], [74, 95], [74, 96], [95, 64], [95, 65], [95, 38], [96, 39], [96, 42], [96, 43],
    [40, 39], [40, 38], [40, 37], [40, 24], [40, 14], [40, 13],
    [24, 48], [24, 17], [24, 15], [48, 39], [48, 99], [99, 17], [99, 18], [99, 45],
    [97, 12], [97, 13], [97, 10], [97, 75], [97, 85], [97, 98],
    [98, 14], [98, 15], [98, 85], [98, 100], [100, 85], [100, 80], [100, 20],
    [85, 80], [80, 76], [84, 77], [84, 78], [84, 81], [78, 51], [78, 53], [77, 50],
    [60, 54], [60, 55], [60, 56], [60, 79], [60, 81], [60, 82],
    [83, 58], [83, 59], [82, 57], [52, 34], [53, 34], [33, 35], [34, 54],
    [63, 5], [63, 88], [11, 5], [11, 4], [11, 64], [8, 37], [9, 12], [9, 13],
    [70, 88], [71, 92], [73, 92], [73, 89], [67, 74], [68, 70], [47, 74], [46, 96],
    [36, 94], [36, 30], [29, 30], [20, 16], [19, 98], [16, 98], [56, 57], [57, 58],
]
for chain in LOCAL_CHAINS:
    for u, v in zip(chain, chain[1:]):
        add_edge(u, v, "taxi", None)

# Ensure every node has taxiDegree in [2, 6]
def taxi_adj():
    adj = {i: set() for i in range(1, 101)}
    for e in edges:
        if e["transport"] == "taxi":
            adj[e["from"]].add(e["to"])
            adj[e["to"]].add(e["from"])
    return adj

adj = taxi_adj()
# Add nearest neighbor if degree < 2
for nid in range(1, 101):
    while len(adj[nid]) < 2:
        cands = sorted(
            [o for o in range(1, 101) if o != nid and o not in adj[nid] and len(adj[o]) < 6],
            key=lambda o: dist(nid, o)
        )
        add_edge(nid, cands[0], "taxi", None)
        adj = taxi_adj()

# Prune if any node has taxiDegree > 6 (remove longest taxi edge where both endpoints keep degree >= 3)
changed = True
while changed:
    changed = False
    adj = taxi_adj()
    over = [n for n, nbrs in adj.items() if len(nbrs) > 6]
    for n in over:
        if len(adj[n]) <= 6:
            continue
        nbrs_sorted = sorted(adj[n], key=lambda o: dist(n, o), reverse=True)
        for o in nbrs_sorted:
            if len(adj[o]) >= 3:
                a, b = (n, o) if n < o else (o, n)
                edges = [e for e in edges if not (e["transport"] == "taxi" and e["from"] == a and e["to"] == b)]
                edge_set.discard((a, b, "taxi"))
                changed = True
                break

# Verify strong connectivity on taxi layer
adj = taxi_adj()
visited = {1}
q = deque([1])
while q:
    cur = q.popleft()
    for nb in adj[cur]:
        if nb not in visited:
            visited.add(nb)
            q.append(nb)
assert len(visited) == 100, f"Taxi graph not connected! Reached {len(visited)}/100"

# Verify degree bounds [2, 6]
degs = {n: len(nbrs) for n, nbrs in adj.items()}
min_d, max_d = min(degs.values()), max(degs.values())
assert 2 <= min_d and max_d <= 6, f"Taxi degree out of [2,6]: min={min_d}, max={max_d}"

# Build combined adjacency for shortest-hop Start Pool verification
all_adj = {i: set() for i in range(1, 101)}
for e in edges:
    if e["transport"] != "corridor":
        all_adj[e["from"]].add(e["to"])
        all_adj[e["to"]].add(e["from"])

def hop_dist(src, dst):
    vis = {src: 0}
    dq = deque([src])
    while dq:
        u = dq.popleft()
        if u == dst:
            return vis[u]
        for w in all_adj[u]:
            if w not in vis:
                vis[w] = vis[u] + 1
                dq.append(w)
    return 999

# Select 18 geographically balanced Start Cards across all of Daegu with strict minimum hop >= 2
CANDIDATE_STARTS = [4, 9, 14, 18, 22, 26, 30, 34, 38, 44, 49, 51, 56, 60, 64, 67, 70, 76, 81, 84, 90, 94, 98]
START_POOL = []
for cand in CANDIDATE_STARTS:
    if len(START_POOL) == 18:
        break
    if all(hop_dist(cand, existing) >= 2 for existing in START_POOL):
        START_POOL.append(cand)
# If greedy pass needs more, scan remaining nodes maximizing min hop distance
while len(START_POOL) < 18:
    best = max(
        [n for n in range(1, 101) if n not in START_POOL],
        key=lambda n: min(hop_dist(n, s) for s in START_POOL)
    )
    START_POOL.append(best)
START_POOL.sort()
assert len(START_POOL) == 18
for i, u in enumerate(START_POOL):
    for v in START_POOL[i + 1:]:
        d = hop_dist(u, v)
        assert d >= 2, f"Start cards {u} and {v} too close: hop={d}"

# Derive node transport badges automatically from edges (zero manual flag drift!)
node_transports = {i: set() for i in range(1, 101)}
for e in edges:
    node_transports[e["from"]].add(e["transport"])
    node_transports[e["to"]].add(e["transport"])

nodes_json = []
for nid, name_ko, name_en, x, y, zone, lines, landmark in RAW_NODES:
    trans = sorted(node_transports[nid])
    nodes_json.append({
        "id": nid,
        "nameKo": name_ko,
        "nameEn": name_en,
        "x": x,
        "y": y,
        "zone": zone,
        "metroLines": lines,
        "availableTransports": trans,
        "landmarkId": landmark,
    })

city_pack = {
    "cityId": "kr-daegu",
    "version": "2.0.0",
    "nameKo": "대구 메트로 1983",
    "nameEn": "Daegu Metro 1983",
    "canvasWidth": 1024,
    "canvasHeight": 1024,
    "revealSlots": [3, 8, 13, 18, 24],
    "maxSlots": 24,
    "corridorNameKo": "신천대로 급행 회랑",
    "corridorNameEn": "Sincheon Expressway Corridor",
    "startCardPool": START_POOL,
    "nodes": nodes_json,
    "edges": edges,
}

out_path = Path("/Users/u_mo_c/Documents/BOKKI Train/Packages/BOKKIKit/Sources/BOKKICityData/Resources/daegu-v2.json")
out_path.parent.mkdir(parents=True, exist_ok=True)
out_path.write_text(json.dumps(city_pack, ensure_ascii=False, indent=2), encoding="utf-8")

counts = {}
for e in edges:
    counts[e["transport"]] = counts.get(e["transport"], 0) + 1
print(f"Generated {out_path}")
print(f"Nodes: {len(nodes_json)}, Edges: {len(edges)} {counts}, TaxiDeg: [{min_d}, {max_d}], StartPool: {len(START_POOL)}")
