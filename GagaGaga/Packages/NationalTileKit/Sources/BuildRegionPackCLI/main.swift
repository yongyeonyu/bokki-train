import Foundation
import NationalTileKit

// MARK: - Deterministic PRNG (SplitMix64)

struct SeededRNG {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed
    }

    mutating func nextUInt64() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func nextDouble() -> Double {
        Double(nextUInt64() >> 11) / Double(1 << 53)
    }

    mutating func range(_ lo: Double, _ hi: Double) -> Double {
        lo + (hi - lo) * nextDouble()
    }

    mutating func pick<T>(_ items: [T]) -> T {
        items[Int(nextUInt64() % UInt64(items.count))]
    }
}

// MARK: - Geometry Helpers

func r4(_ v: Double) -> Double {
    let clamped = min(max(v, 0.0), 1.0)
    return (clamped * 10000.0).rounded() / 10000.0
}

func pt(_ x: Double, _ y: Double) -> TilePoint {
    TilePoint(x: r4(x), y: r4(y))
}

func ellipsePoly(cx: Double, cy: Double, rx: Double, ry: Double, segments: Int = 18, wobble: Double = 0.0, seed: UInt64 = 1) -> [TilePoint] {
    var rng = SeededRNG(seed: seed)
    return (0..<segments).map { i in
        let a = Double(i) * (.pi * 2.0 / Double(segments))
        let mod = 1.0 + (wobble > 0 ? rng.range(-wobble, wobble) : 0.0)
        return pt(cx + cos(a) * rx * mod, cy + sin(a) * ry * mod)
    }
}

func pointInPolygon(_ p: TilePoint, _ poly: [TilePoint]) -> Bool {
    guard poly.count >= 3 else { return false }
    var inside = false
    var j = poly.count - 1
    for i in 0..<poly.count {
        let xi = poly[i].x, yi = poly[i].y
        let xj = poly[j].x, yj = poly[j].y
        let intersect = ((yi > p.y) != (yj > p.y)) &&
            (p.x < (xj - xi) * (p.y - yi) / ((yj - yi) + 1e-12) + xi)
        if intersect { inside.toggle() }
        j = i
    }
    return inside
}

func distToSegment(_ p: TilePoint, _ a: TilePoint, _ b: TilePoint) -> Double {
    let dx = b.x - a.x
    let dy = b.y - a.y
    let lenSq = dx * dx + dy * dy
    if lenSq < 1e-12 { return hypot(p.x - a.x, p.y - a.y) }
    let t = min(max(((p.x - a.x) * dx + (p.y - a.y) * dy) / lenSq, 0.0), 1.0)
    return hypot(p.x - (a.x + t * dx), p.y - (a.y + t * dy))
}

func distToPolyline(_ p: TilePoint, _ line: [TilePoint]) -> Double {
    guard line.count >= 2 else { return .infinity }
    var best = Double.infinity
    for i in 0..<(line.count - 1) {
        best = min(best, distToSegment(p, line[i], line[i + 1]))
    }
    return best
}

func roadClearance(_ kind: RoadKind) -> Double {
    switch kind {
    case .highway: return 0.044
    case .arterial: return 0.032
    case .road: return 0.022
    case .alley: return 0.015
    case .rail: return 0.030
    }
}

func defaultLOD(for key: String) -> LODLevel {
    switch key {
    case "office_tower", "apt_high", "police_hq", "bank", "lighthouse", "harbor_crane",
         "factory_smokestack", "old_station", "ic_pillar", "sauna", "warehouse_port":
        return .lod0Macro
    case "streetlamp", "bus_stop", "market_stall", "neon_sign_tower", "basalt_wall",
         "container_stack":
        return .lod2Detail
    default:
        return .lod1Tactical
    }
}

// MARK: - Block-Aware Tile Scatter

struct DistrictRecipe {
    let id: String
    let province: String
    let district: String
    let displayName: String
    let biome: BiomeKind
    let timeOfDay: String
    let boundsMeters: Double
    let seed: UInt64
    let polygons: [GeoPolygon]
    let roads: [RoadVector]
    let heroLandmarks: [HeroLandmarkInstance]
    let trafficPaths: [[TilePoint]]
    let targetBuildings: Int
    let buildingWeights: [(String, Int)]
    let parkTrees: [String]
    let roadsideProps: [String]
    let specialPlacements: [TileInstance]
}

func weightedPick(_ rng: inout SeededRNG, _ table: [(String, Int)]) -> String {
    let total = table.reduce(0) { $0 + $1.1 }
    var roll = Int(rng.nextUInt64() % UInt64(max(total, 1)))
    for (key, weight) in table {
        roll -= weight
        if roll < 0 { return key }
    }
    return table[0].0
}

func buildRegionPack(_ recipe: DistrictRecipe) -> RegionPack {
    var rng = SeededRNG(seed: recipe.seed)
    var instances: [TileInstance] = recipe.specialPlacements

    let waterPolys = recipe.polygons.filter { $0.kind == .water || $0.kind == .sea }
    let parkPolys = recipe.polygons.filter { $0.kind == .park || $0.kind == .tumuli }
    let plazaPolys = recipe.polygons.filter { $0.kind == .plaza }

    func tooCloseToExisting(_ x: Double, _ y: Double, minDist: Double) -> Bool {
        for inst in instances {
            if hypot(inst.x - x, inst.y - y) < minDist { return true }
        }
        return false
    }

    func tooCloseToHero(_ x: Double, _ y: Double, minDist: Double = 0.085) -> Bool {
        for h in recipe.heroLandmarks {
            if hypot(h.x - x, h.y - y) < minDist { return true }
        }
        return false
    }

    func inWater(_ p: TilePoint) -> Bool {
        waterPolys.contains { pointInPolygon(p, $0.points) }
    }

    func inPlaza(_ p: TilePoint) -> Bool {
        plazaPolys.contains { pointInPolygon(p, $0.points) }
    }

    func inPark(_ p: TilePoint) -> Bool {
        parkPolys.contains { pointInPolygon(p, $0.points) }
    }

    func nearRoad(_ p: TilePoint, scale: Double = 1.0) -> Bool {
        for r in recipe.roads {
            if distToPolyline(p, r.points) < roadClearance(r.kind) * scale {
                return true
            }
        }
        return false
    }

    // 1. Place urban / district buildings respecting water, plazas, parks, roads, and spacing.
    var placed = 0
    var attempts = 0
    let maxAttempts = recipe.targetBuildings * 18
    while placed < recipe.targetBuildings && attempts < maxAttempts {
        attempts += 1
        let x = rng.range(0.045, 0.955)
        let y = rng.range(0.055, 0.945)
        let p = pt(x, y)
        if inWater(p) || inPlaza(p) || inPark(p) || nearRoad(p) || tooCloseToHero(x, y) {
            continue
        }
        let minSpacing = (placed % 4 == 0) ? 0.048 : 0.040
        if tooCloseToExisting(x, y, minDist: minSpacing) { continue }

        let key = weightedPick(&rng, recipe.buildingWeights)
        let scale = r4(rng.range(0.66, 0.98))
        let rx = r4(x), ry = r4(y)
        instances.append(TileInstance(
            tileKey: key,
            x: rx, y: ry,
            scale: scale,
            sortY: ry,
            minLOD: defaultLOD(for: key)
        ))
        placed += 1
    }

    // 2. Scatter trees inside park & tumuli polygons (skipping hero footprints & water).
    if !recipe.parkTrees.isEmpty && !parkPolys.isEmpty {
        let targetTrees = min(56, parkPolys.count * 16)
        var tPlaced = 0
        var tAttempts = 0
        while tPlaced < targetTrees && tAttempts < targetTrees * 24 {
            tAttempts += 1
            let poly = rng.pick(parkPolys)
            let xs = poly.points.map(\.x)
            let ys = poly.points.map(\.y)
            guard let minX = xs.min(), let maxX = xs.max(), let minY = ys.min(), let maxY = ys.max() else { continue }
            let x = rng.range(minX, maxX)
            let y = rng.range(minY, maxY)
            let p = pt(x, y)
            if !pointInPolygon(p, poly.points) || inWater(p) || nearRoad(p, scale: 0.7) || tooCloseToHero(x, y, minDist: 0.068) {
                continue
            }
            if tooCloseToExisting(x, y, minDist: 0.030) { continue }
            let key = rng.pick(recipe.parkTrees)
            let rx = r4(x), ry = r4(y)
            instances.append(TileInstance(
                tileKey: key,
                x: rx, y: ry,
                scale: r4(rng.range(0.55, 0.85)),
                sortY: ry,
                minLOD: .lod1Tactical
            ))
            tPlaced += 1
        }
    }

    // 3. Place roadside props (streetlamps, bus stops, neon pylons) along major arterials.
    if !recipe.roadsideProps.isEmpty {
        let arterials = recipe.roads.filter { $0.kind == .arterial || $0.kind == .road }
        var propCount = 0
        for road in arterials {
            guard road.points.count >= 2 else { continue }
            for i in 0..<(road.points.count - 1) {
                let a = road.points[i], b = road.points[i + 1]
                let steps = max(1, Int(hypot(b.x - a.x, b.y - a.y) / 0.14))
                let dx = b.x - a.x, dy = b.y - a.y
                let len = max(hypot(dx, dy), 1e-6)
                let nx = -dy / len, ny = dx / len
                for s in 0..<steps {
                    guard propCount < 48 else { break }
                    let t = (Double(s) + 0.5) / Double(steps)
                    let side = ((i + s) % 2 == 0) ? 1.0 : -1.0
                    let px = a.x + dx * t + nx * 0.022 * side
                    let py = a.y + dy * t + ny * 0.022 * side
                    guard (0.04...0.96).contains(px) && (0.04...0.96).contains(py) else { continue }
                    let p = pt(px, py)
                    if inWater(p) || tooCloseToHero(px, py, minDist: 0.065) || tooCloseToExisting(px, py, minDist: 0.032) {
                        continue
                    }
                    let key = (propCount % 3 == 0) ? rng.pick(recipe.roadsideProps) : "streetlamp"
                    let rx = r4(px), ry = r4(py)
                    instances.append(TileInstance(
                        tileKey: key,
                        x: rx, y: ry,
                        scale: key == "streetlamp" ? 0.58 : 0.68,
                        sortY: ry,
                        minLOD: .lod2Detail
                    ))
                    propCount += 1
                }
            }
        }
    }

    let chunks = RegionPackLoader.partitionIntoChunks(instances: instances, cols: 6, rows: 6)

    return RegionPack(
        version: RegionPackLoader.supportedVersion,
        id: recipe.id,
        province: recipe.province,
        district: recipe.district,
        displayName: recipe.displayName,
        biome: recipe.biome,
        timeOfDay: recipe.timeOfDay,
        boundsMeters: recipe.boundsMeters,
        chunkGridCols: 6,
        chunkGridRows: 6,
        odrTag: "region_\(recipe.id)",
        credit: "NationalTileKit Procedural K-Noir Cartography (Daegu/Busan/Gyeongju Reference)",
        polygons: recipe.polygons,
        roads: recipe.roads,
        chunks: chunks,
        heroLandmarks: recipe.heroLandmarks,
        ambientTrafficPaths: recipe.trafficPaths
    )
}

// MARK: - 8 Curated Korean Region Recipes

func allRecipes() -> [DistrictRecipe] {
    var list: [DistrictRecipe] = []

    // 1. Daegu Jung-gu (Banwoldang / Dongseong-ro)
    list.append(DistrictRecipe(
        id: "ch01_junggu",
        province: "대구광역시",
        district: "중구",
        displayName: "중구 동성로·반월당",
        biome: .metroDowntown,
        timeOfDay: "midnight_rain",
        boundsMeters: 1400,
        seed: 1001,
        polygons: [
            GeoPolygon(points: [pt(0.41, 0.42), pt(0.57, 0.42), pt(0.58, 0.56), pt(0.40, 0.55)], kind: .plaza),
            GeoPolygon(points: ellipsePoly(cx: 0.24, cy: 0.24, rx: 0.11, ry: 0.08, segments: 14, wobble: 0.1, seed: 101), kind: .park),
            GeoPolygon(points: [pt(0.87, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.90, 1.0), pt(0.86, 0.65), pt(0.89, 0.32)], kind: .water)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.49), pt(0.41, 0.49), pt(0.58, 0.49), pt(1.0, 0.47)], kind: .arterial),
            RoadVector(points: [pt(0.49, 0.0), pt(0.49, 0.42), pt(0.49, 0.56), pt(0.48, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.20), pt(0.35, 0.22), pt(0.70, 0.19), pt(1.0, 0.21)], kind: .road),
            RoadVector(points: [pt(0.0, 0.78), pt(0.48, 0.76), pt(0.88, 0.79)], kind: .road),
            RoadVector(points: [pt(0.22, 0.49), pt(0.23, 0.77), pt(0.21, 1.0)], kind: .road),
            RoadVector(points: [pt(0.72, 0.0), pt(0.73, 0.48), pt(0.71, 1.0)], kind: .road),
            RoadVector(points: [pt(0.34, 0.36), pt(0.42, 0.42), pt(0.57, 0.36)], kind: .alley),
            RoadVector(points: [pt(0.0, 0.51), pt(1.0, 0.49)], kind: .rail)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.49), pt(0.48, 0.49), pt(0.86, 0.48)],
            [pt(0.49, 0.04), pt(0.49, 0.49), pt(0.48, 0.96)],
            [pt(0.02, 0.78), pt(0.48, 0.76), pt(0.85, 0.79)]
        ],
        targetBuildings: 215,
        buildingWeights: [
            ("office_tower", 16), ("apt_high", 12), ("apt_mid", 14), ("conv24", 12),
            ("pcbang", 10), ("gukbap", 11), ("motel", 9), ("sauna", 6),
            ("villa", 12), ("bank", 7), ("police_hq", 4), ("subway", 6), ("gas", 4)
        ],
        parkTrees: ["tree_cherry", "tree_ginkgo", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "subway", x: 0.43, y: 0.54, scale: 0.84, sortY: 0.54, minLOD: .lod0Macro),
            TileInstance(tileKey: "police_hq", x: 0.39, y: 0.39, scale: 0.90, sortY: 0.39, minLOD: .lod0Macro),
            TileInstance(tileKey: "bank", x: 0.58, y: 0.39, scale: 0.92, sortY: 0.39, minLOD: .lod0Macro),
            TileInstance(tileKey: "neon_sign_tower", x: 0.54, y: 0.55, scale: 0.88, sortY: 0.55, minLOD: .lod1Tactical)
        ]
    ))

    // 2. Daegu Dong-gu (Geumho River + Dongdaegu Rail + Industrial Highway)
    list.append(DistrictRecipe(
        id: "ch02_donggu",
        province: "대구광역시",
        district: "동구",
        displayName: "동구 동대구역·금호강",
        biome: .industrialHighway,
        timeOfDay: "amber_dusk",
        boundsMeters: 1800,
        seed: 2002,
        polygons: [
            GeoPolygon(points: [pt(0.0, 0.14), pt(0.28, 0.21), pt(0.56, 0.16), pt(0.84, 0.24), pt(1.0, 0.18),
                                pt(1.0, 0.32), pt(0.80, 0.36), pt(0.54, 0.27), pt(0.25, 0.32), pt(0.0, 0.25)], kind: .water),
            GeoPolygon(points: ellipsePoly(cx: 0.72, cy: 0.52, rx: 0.11, ry: 0.08, segments: 14, wobble: 0.12, seed: 202), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.62), pt(0.32, 0.59), pt(0.68, 0.61), pt(1.0, 0.57)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.76), pt(0.45, 0.75), pt(1.0, 0.78)], kind: .rail),
            RoadVector(points: [pt(0.28, 0.0), pt(0.30, 0.28), pt(0.32, 0.60), pt(0.34, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.64, 0.0), pt(0.62, 0.32), pt(0.61, 0.61), pt(0.59, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.08, 0.44), pt(0.50, 0.46), pt(0.95, 0.43)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.62), pt(0.50, 0.60), pt(0.98, 0.57)],
            [pt(0.28, 0.03), pt(0.31, 0.55), pt(0.34, 0.96)],
            [pt(0.02, 0.76), pt(0.45, 0.75), pt(0.98, 0.78)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("factory_smokestack", 14), ("warehouse_port", 16), ("container_stack", 12),
            ("ic_pillar", 6), ("gas", 9), ("apt_mid", 14), ("villa", 10),
            ("conv24", 8), ("gukbap", 8), ("rural_watertower", 6), ("office_tower", 6)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.46, y: 0.70, scale: 1.02, sortY: 0.70, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.32, y: 0.59, scale: 0.95, sortY: 0.59, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.61, y: 0.60, scale: 0.95, sortY: 0.60, minLOD: .lod0Macro)
        ]
    ))

    // 3. Daegu Suseong (Suseong Lake + hero_suseong_fountain)
    list.append(DistrictRecipe(
        id: "ch03_suseong",
        province: "대구광역시",
        district: "수성구",
        displayName: "수성구 수성못",
        biome: .metroDowntown,
        timeOfDay: "midnight_clear",
        boundsMeters: 1600,
        seed: 3003,
        polygons: [
            GeoPolygon(points: ellipsePoly(cx: 0.52, cy: 0.56, rx: 0.24, ry: 0.19, segments: 24, wobble: 0.08, seed: 303), kind: .water),
            GeoPolygon(points: ellipsePoly(cx: 0.22, cy: 0.52, rx: 0.08, ry: 0.14, segments: 14, wobble: 0.12, seed: 304), kind: .park),
            GeoPolygon(points: ellipsePoly(cx: 0.80, cy: 0.60, rx: 0.09, ry: 0.12, segments: 14, wobble: 0.10, seed: 305), kind: .park),
            GeoPolygon(points: ellipsePoly(cx: 0.52, cy: 0.28, rx: 0.16, ry: 0.07, segments: 16, wobble: 0.06, seed: 306), kind: .park)
        ],
        roads: [
            RoadVector(points: ellipsePoly(cx: 0.52, cy: 0.56, rx: 0.28, ry: 0.22, segments: 24) + [pt(0.80, 0.56)], kind: .road),
            RoadVector(points: [pt(0.0, 0.18), pt(0.50, 0.16), pt(1.0, 0.20)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.88), pt(0.52, 0.86), pt(1.0, 0.89)], kind: .arterial),
            RoadVector(points: [pt(0.14, 0.0), pt(0.16, 0.52), pt(0.14, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.88, 0.0), pt(0.86, 0.58), pt(0.89, 1.0)], kind: .arterial)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "suseong_fountain",
                tileKey: "hero_suseong_fountain",
                name: "수성못 영상음악분수",
                x: 0.52, y: 0.56, scale: 1.15,
                animationKind: .fountainShimmer
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.18), pt(0.50, 0.16), pt(0.98, 0.20)],
            [pt(0.02, 0.88), pt(0.52, 0.86), pt(0.98, 0.89)],
            [pt(0.14, 0.03), pt(0.16, 0.52), pt(0.14, 0.96)]
        ],
        targetBuildings: 195,
        buildingWeights: [
            ("apt_high", 22), ("office_tower", 16), ("apt_mid", 14), ("bank", 8),
            ("conv24", 10), ("gukbap", 9), ("pcbang", 6), ("motel", 5),
            ("subway", 6), ("police_hq", 4), ("villa", 8)
        ],
        parkTrees: ["tree_cherry", "tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "tree_cherry", x: 0.28, y: 0.44, scale: 0.82, sortY: 0.44, minLOD: .lod0Macro),
            TileInstance(tileKey: "tree_cherry", x: 0.76, y: 0.44, scale: 0.82, sortY: 0.44, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.22, y: 0.21, scale: 0.84, sortY: 0.21, minLOD: .lod0Macro)
        ]
    ))

    // 4. Daegu Buk-gu (Chilseong Market + Sincheon River)
    list.append(DistrictRecipe(
        id: "ch04_bukgu",
        province: "대구광역시",
        district: "북구",
        displayName: "북구 칠성시장·신천",
        biome: .historicMarket,
        timeOfDay: "warm_midnight",
        boundsMeters: 1500,
        seed: 4004,
        polygons: [
            GeoPolygon(points: [pt(0.36, 0.0), pt(0.46, 0.0), pt(0.49, 0.30), pt(0.44, 0.62), pt(0.50, 1.0),
                                pt(0.38, 1.0), pt(0.33, 0.64), pt(0.38, 0.32)], kind: .water),
            GeoPolygon(points: [pt(0.54, 0.36), pt(0.84, 0.36), pt(0.84, 0.66), pt(0.54, 0.66)], kind: .plaza),
            GeoPolygon(points: ellipsePoly(cx: 0.18, cy: 0.74, rx: 0.11, ry: 0.10, segments: 14, wobble: 0.11, seed: 404), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.32), pt(0.42, 0.31), pt(0.86, 0.32), pt(1.0, 0.31)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.69), pt(0.43, 0.69), pt(0.86, 0.69), pt(1.0, 0.70)], kind: .arterial),
            RoadVector(points: [pt(0.18, 0.0), pt(0.18, 0.65)], kind: .road),
            RoadVector(points: [pt(0.69, 0.0), pt(0.69, 1.0)], kind: .road),
            RoadVector(points: [pt(0.54, 0.51), pt(0.84, 0.51)], kind: .alley),
            RoadVector(points: [pt(0.62, 0.36), pt(0.62, 0.66)], kind: .alley),
            RoadVector(points: [pt(0.76, 0.36), pt(0.76, 0.66)], kind: .alley)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.32), pt(0.48, 0.31), pt(0.98, 0.31)],
            [pt(0.02, 0.69), pt(0.48, 0.69), pt(0.98, 0.70)],
            [pt(0.69, 0.04), pt(0.69, 0.96)]
        ],
        targetBuildings: 210,
        buildingWeights: [
            ("gukbap", 18), ("market_stall", 16), ("sauna", 10), ("motel", 11),
            ("villa", 16), ("apt_mid", 14), ("conv24", 10), ("hanok_small", 8),
            ("police_hq", 4), ("gas", 4)
        ],
        parkTrees: ["tree_ginkgo", "tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "market_stall", x: 0.58, y: 0.44, scale: 0.82, sortY: 0.44, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.66, y: 0.44, scale: 0.82, sortY: 0.44, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.72, y: 0.44, scale: 0.82, sortY: 0.44, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.80, y: 0.44, scale: 0.82, sortY: 0.44, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.58, y: 0.58, scale: 0.82, sortY: 0.58, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.66, y: 0.58, scale: 0.82, sortY: 0.58, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.72, y: 0.58, scale: 0.82, sortY: 0.58, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.80, y: 0.58, scale: 0.82, sortY: 0.58, minLOD: .lod1Tactical),
            TileInstance(tileKey: "old_station", x: 0.14, y: 0.23, scale: 0.90, sortY: 0.23, minLOD: .lod0Macro)
        ]
    ))

    // 5. Daegu Dalseo / Dalseong (Duryu Park + hero_83tower + Seongseo Industrial)
    list.append(DistrictRecipe(
        id: "ch05_dalseo",
        province: "대구광역시",
        district: "달서구·달성",
        displayName: "달서구 두류공원·83타워",
        biome: .industrialHighway,
        timeOfDay: "foggy_midnight",
        boundsMeters: 1900,
        seed: 5005,
        polygons: [
            GeoPolygon(points: ellipsePoly(cx: 0.52, cy: 0.44, rx: 0.17, ry: 0.16, segments: 20, wobble: 0.08, seed: 505), kind: .park),
            GeoPolygon(points: [pt(0.0, 0.84), pt(0.24, 0.79), pt(0.45, 0.88), pt(0.75, 0.82), pt(1.0, 0.86),
                                pt(1.0, 1.0), pt(0.0, 1.0)], kind: .water)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.22), pt(0.48, 0.19), pt(1.0, 0.23)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.68), pt(0.50, 0.66), pt(1.0, 0.69)], kind: .highway),
            RoadVector(points: [pt(0.24, 0.0), pt(0.24, 0.80)], kind: .arterial),
            RoadVector(points: [pt(0.79, 0.0), pt(0.78, 0.82)], kind: .arterial)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "daegu_83tower_dalseo",
                tileKey: "hero_83tower",
                name: "대구 83타워",
                x: 0.52, y: 0.42, scale: 1.18,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.22), pt(0.48, 0.19), pt(0.98, 0.23)],
            [pt(0.02, 0.68), pt(0.50, 0.66), pt(0.98, 0.69)],
            [pt(0.24, 0.03), pt(0.24, 0.78)]
        ],
        targetBuildings: 210,
        buildingWeights: [
            ("factory_smokestack", 14), ("warehouse_port", 16), ("container_stack", 12),
            ("apt_high", 15), ("apt_mid", 14), ("ic_pillar", 5), ("gas", 8),
            ("rural_watertower", 6), ("conv24", 7), ("gukbap", 6), ("office_tower", 6)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "ic_pillar", x: 0.24, y: 0.20, scale: 0.94, sortY: 0.20, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.78, y: 0.68, scale: 0.94, sortY: 0.68, minLOD: .lod0Macro)
        ]
    ))

    // 6. Daegu Finale Basin (wide overview: BOTH hero_83tower & hero_suseong_fountain)
    list.append(DistrictRecipe(
        id: "ch06_finale",
        province: "대구광역시",
        district: "대구 전역",
        displayName: "대구 분지 총력전",
        biome: .metroDowntown,
        timeOfDay: "storm_neon",
        boundsMeters: 2600,
        seed: 6006,
        polygons: [
            GeoPolygon(points: [pt(0.50, 0.0), pt(0.57, 0.0), pt(0.55, 0.38), pt(0.58, 0.70), pt(0.54, 1.0),
                                pt(0.46, 1.0), pt(0.50, 0.70), pt(0.48, 0.38)], kind: .water),
            GeoPolygon(points: ellipsePoly(cx: 0.74, cy: 0.64, rx: 0.14, ry: 0.11, segments: 20, wobble: 0.07, seed: 606), kind: .water),
            GeoPolygon(points: ellipsePoly(cx: 0.24, cy: 0.44, rx: 0.12, ry: 0.11, segments: 18, wobble: 0.08, seed: 607), kind: .park),
            GeoPolygon(points: ellipsePoly(cx: 0.52, cy: 0.14, rx: 0.14, ry: 0.07, segments: 14, wobble: 0.1, seed: 608), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.44), pt(0.52, 0.43), pt(1.0, 0.45)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.78), pt(0.52, 0.80), pt(1.0, 0.79)], kind: .arterial),
            RoadVector(points: [pt(0.35, 0.0), pt(0.37, 0.45), pt(0.36, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.68, 0.0), pt(0.66, 0.44), pt(0.63, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.24), pt(0.52, 0.23), pt(1.0, 0.25)], kind: .rail)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "daegu_83tower_finale",
                tileKey: "hero_83tower",
                name: "대구 83타워",
                x: 0.24, y: 0.42, scale: 1.12,
                animationKind: .beaconPulse
            ),
            HeroLandmarkInstance(
                id: "suseong_fountain_finale",
                tileKey: "hero_suseong_fountain",
                name: "수성못 분수",
                x: 0.74, y: 0.64, scale: 1.05,
                animationKind: .fountainShimmer
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.44), pt(0.52, 0.43), pt(0.98, 0.45)],
            [pt(0.02, 0.78), pt(0.52, 0.80), pt(0.98, 0.79)],
            [pt(0.35, 0.03), pt(0.37, 0.45), pt(0.36, 0.97)],
            [pt(0.68, 0.03), pt(0.66, 0.44), pt(0.63, 0.97)]
        ],
        targetBuildings: 235,
        buildingWeights: [
            ("office_tower", 20), ("apt_high", 20), ("apt_mid", 14), ("bank", 8),
            ("police_hq", 5), ("subway", 6), ("pcbang", 8), ("motel", 7),
            ("gukbap", 8), ("conv24", 8), ("factory_smokestack", 5), ("sauna", 5)
        ],
        parkTrees: ["tree_cherry", "tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "neon_sign_tower", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "neon_sign_tower", x: 0.42, y: 0.36, scale: 0.86, sortY: 0.36, minLOD: .lod1Tactical),
            TileInstance(tileKey: "neon_sign_tower", x: 0.60, y: 0.36, scale: 0.86, sortY: 0.36, minLOD: .lod1Tactical)
        ]
    ))

    // 7. Busan Yeongdo Harbor (Harbor Coast + hero_yeongdo_bridge + lighthouse + harbor_crane)
    list.append(DistrictRecipe(
        id: "busan_yeongdo",
        province: "부산광역시",
        district: "영도구",
        displayName: "부산 영도대교·태종대항",
        biome: .harborCoast,
        timeOfDay: "harbor_fog",
        boundsMeters: 1850,
        seed: 7007,
        polygons: [
            // Northern harbor channel separating mainland dock & Yeongdo island
            GeoPolygon(points: [pt(0.0, 0.19), pt(1.0, 0.21), pt(1.0, 0.36), pt(0.76, 0.34), pt(0.50, 0.38), pt(0.24, 0.33), pt(0.0, 0.35)], kind: .sea),
            // Eastern & southern East Sea expanse
            GeoPolygon(points: [pt(0.84, 0.34), pt(1.0, 0.34), pt(1.0, 1.0), pt(0.0, 1.0), pt(0.0, 0.85), pt(0.32, 0.89), pt(0.68, 0.84), pt(0.85, 0.72)], kind: .sea),
            // Taejongdae coastal pine headland park
            GeoPolygon(points: ellipsePoly(cx: 0.74, cy: 0.68, rx: 0.11, ry: 0.10, segments: 14, wobble: 0.10, seed: 707), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.11), pt(0.48, 0.12), pt(1.0, 0.10)], kind: .arterial),
            RoadVector(points: [pt(0.46, 0.0), pt(0.46, 0.22), pt(0.46, 0.37), pt(0.45, 0.85)], kind: .arterial),
            RoadVector(points: [pt(0.05, 0.56), pt(0.46, 0.55), pt(0.78, 0.58)], kind: .road),
            RoadVector(points: [pt(0.18, 0.35), pt(0.19, 0.82)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "yeongdo_bascule_bridge",
                tileKey: "hero_yeongdo_bridge",
                name: "영도대교 도개교",
                x: 0.46, y: 0.28, scale: 1.24,
                animationKind: .bridgeBascule
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.11), pt(0.46, 0.12), pt(0.98, 0.10)],
            [pt(0.46, 0.03), pt(0.46, 0.55), pt(0.45, 0.82)],
            [pt(0.06, 0.56), pt(0.46, 0.55), pt(0.76, 0.58)]
        ],
        targetBuildings: 175,
        buildingWeights: [
            ("warehouse_port", 18), ("container_stack", 18), ("harbor_crane", 7),
            ("basalt_wall", 6), ("gukbap", 12), ("motel", 10), ("conv24", 10),
            ("villa", 12), ("apt_mid", 9), ("office_tower", 6), ("gas", 5)
        ],
        parkTrees: ["tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.82, y: 0.72, scale: 1.05, sortY: 0.72, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.14, y: 0.36, scale: 0.96, sortY: 0.36, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.28, y: 0.36, scale: 0.96, sortY: 0.36, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.68, y: 0.36, scale: 0.96, sortY: 0.36, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.76, y: 0.19, scale: 0.90, sortY: 0.19, minLOD: .lod0Macro),
            TileInstance(tileKey: "basalt_wall", x: 0.64, y: 0.82, scale: 0.82, sortY: 0.82, minLOD: .lod1Tactical),
            TileInstance(tileKey: "basalt_wall", x: 0.74, y: 0.81, scale: 0.82, sortY: 0.81, minLOD: .lod1Tactical)
        ]
    ))

    // 8. Gyeongju Hwangridan-gil (Historic Market + Hanok + Tumuli + hero_cheomseongdae)
    list.append(DistrictRecipe(
        id: "gyeongju_hwangridan",
        province: "경상북도",
        district: "경주시 황리단길",
        displayName: "경주 황리단길·첨성대",
        biome: .historicMarket,
        timeOfDay: "lantern_night",
        boundsMeters: 1450,
        seed: 8008,
        polygons: [
            // Daereungwon Royal Tumuli park + rounded burial mounds
            GeoPolygon(points: [pt(0.46, 0.18), pt(0.92, 0.18), pt(0.94, 0.82), pt(0.48, 0.84)], kind: .park),
            GeoPolygon(points: ellipsePoly(cx: 0.63, cy: 0.36, rx: 0.08, ry: 0.06, segments: 18), kind: .tumuli),
            GeoPolygon(points: ellipsePoly(cx: 0.79, cy: 0.34, rx: 0.07, ry: 0.055, segments: 18), kind: .tumuli),
            GeoPolygon(points: ellipsePoly(cx: 0.60, cy: 0.64, rx: 0.09, ry: 0.07, segments: 18), kind: .tumuli),
            GeoPolygon(points: ellipsePoly(cx: 0.82, cy: 0.68, rx: 0.075, ry: 0.06, segments: 18), kind: .tumuli),
            // Gentle heritage lotus pond
            GeoPolygon(points: ellipsePoly(cx: 0.73, cy: 0.50, rx: 0.06, ry: 0.045, segments: 14, wobble: 0.08, seed: 808), kind: .water),
            // Hwangridan-gil plaza strip
            GeoPolygon(points: [pt(0.18, 0.42), pt(0.32, 0.42), pt(0.32, 0.58), pt(0.18, 0.58)], kind: .plaza)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.28), pt(0.42, 0.28), pt(0.46, 0.28), pt(1.0, 0.28)], kind: .arterial),
            RoadVector(points: [pt(0.24, 0.0), pt(0.24, 0.42), pt(0.25, 0.58), pt(0.26, 1.0)], kind: .road),
            RoadVector(points: [pt(0.42, 0.0), pt(0.43, 0.50), pt(0.43, 1.0)], kind: .road),
            RoadVector(points: [pt(0.0, 0.74), pt(0.44, 0.74), pt(0.96, 0.84)], kind: .road),
            RoadVector(points: [pt(0.10, 0.49), pt(0.43, 0.49)], kind: .alley)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "gyeongju_cheomseongdae",
                tileKey: "hero_cheomseongdae",
                name: "경주 첨성대",
                x: 0.72, y: 0.52, scale: 1.15,
                animationKind: .lanternGlow
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.28), pt(0.45, 0.28), pt(0.98, 0.28)],
            [pt(0.24, 0.03), pt(0.25, 0.96)],
            [pt(0.42, 0.03), pt(0.43, 0.96)]
        ],
        targetBuildings: 165,
        buildingWeights: [
            ("hanok_small", 36), ("hanok_gate", 12), ("gukbap", 14), ("market_stall", 12),
            ("stone_pagoda", 4), ("conv24", 6), ("old_station", 4), ("villa", 6)
        ],
        parkTrees: ["tree_cherry", "tree_ginkgo", "tree_pine"],
        roadsideProps: ["streetlamp"],
        specialPlacements: [
            TileInstance(tileKey: "hanok_gate", x: 0.47, y: 0.49, scale: 0.96, sortY: 0.49, minLOD: .lod0Macro),
            TileInstance(tileKey: "stone_pagoda", x: 0.54, y: 0.52, scale: 0.92, sortY: 0.52, minLOD: .lod0Macro),
            TileInstance(tileKey: "stone_pagoda", x: 0.88, y: 0.49, scale: 0.90, sortY: 0.49, minLOD: .lod0Macro),
            TileInstance(tileKey: "old_station", x: 0.11, y: 0.20, scale: 0.94, sortY: 0.20, minLOD: .lod0Macro),
            TileInstance(tileKey: "hanok_gate", x: 0.25, y: 0.41, scale: 0.88, sortY: 0.41, minLOD: .lod1Tactical)
        ]
    ))

    list.append(contentsOf: metroRecipes())
    list.append(contentsOf: provinceRecipes())
    list.append(contentsOf: expandedRecipes())

    return list
}

// MARK: - CLI Entry Point

var outputPath = "Regions"
if let idx = CommandLine.arguments.firstIndex(of: "--output"), idx + 1 < CommandLine.arguments.count {
    outputPath = CommandLine.arguments[idx + 1]
}

let outputDir = URL(fileURLWithPath: outputPath, isDirectory: true)
try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

let encoder = JSONEncoder()
// Compact JSON encoding keeps all 67 region packs tiny and fast to parse on iOS.
encoder.outputFormatting = [.sortedKeys]

let recipes = allRecipes()
precondition(recipes.count == 75, "Expected 75 region recipes, got \(recipes.count)")
var totalBytes = 0

for recipe in recipes {
    let pack = buildRegionPack(recipe)
    let data = try encoder.encode(pack)
    let fileURL = outputDir.appendingPathComponent("\(recipe.id).regionpack.json")
    try data.write(to: fileURL)

    // Self-verify through RegionPackLoader immediately.
    _ = try RegionPackLoader.loadPack(from: fileURL)
    totalBytes += data.count
    print(String(
        format: "✅ %-32@ %6.1f KB | %3d tiles | %d heroes | %d polys | %d roads",
        fileURL.lastPathComponent as NSString,
        Double(data.count) / 1024.0,
        pack.totalInstanceCount,
        pack.heroLandmarks.count,
        pack.polygons.count,
        pack.roads.count
    ))
}

print(String(format: "📦 Total (%d packs): %.1f KB (budget: < 200 KB per pack)", recipes.count, Double(totalBytes) / 1024.0))
