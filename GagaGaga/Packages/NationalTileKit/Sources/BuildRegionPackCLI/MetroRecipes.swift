import Foundation
import NationalTileKit

// MARK: - 26 Curated Metropolitan District Recipes (Total 34 Packs with Legacy 8)

func metroRecipes() -> [DistrictRecipe] {
    var list: [DistrictRecipe] = []

    // MARK: 대구광역시 서구 (1) — 총 대구 7팩

    // 9. Daegu Seo-gu (Seodaegu Industrial Complex + Dyeing District + Duryu Intersection)
    list.append(DistrictRecipe(
        id: "daegu_seogu",
        province: "대구광역시",
        district: "서구",
        displayName: "서구 서대구공단·두류네거리",
        biome: .industrialHighway,
        timeOfDay: "amber_smog",
        boundsMeters: 1700,
        seed: 9001,
        polygons: [
            // Dalseo-cheon tributary curving along the north edge
            GeoPolygon(points: [pt(0.0, 0.09), pt(0.28, 0.14), pt(0.58, 0.11), pt(0.86, 0.17), pt(1.0, 0.14),
                                pt(1.0, 0.21), pt(0.84, 0.24), pt(0.56, 0.18), pt(0.26, 0.21), pt(0.0, 0.16)], kind: .water),
            // Dyeing Industrial Complex yard / freight plaza
            GeoPolygon(points: [pt(0.10, 0.34), pt(0.38, 0.34), pt(0.38, 0.54), pt(0.10, 0.54)], kind: .plaza),
            // Gamsam / Duryu edge park
            GeoPolygon(points: ellipsePoly(cx: 0.78, cy: 0.78, rx: 0.11, ry: 0.09, segments: 14, wobble: 0.10, seed: 901), kind: .park)
        ],
        roads: [
            // Jungbu Naeryuk / Seodaegu IC Highway
            RoadVector(points: [pt(0.0, 0.30), pt(0.32, 0.28), pt(0.66, 0.31), pt(1.0, 0.27)], kind: .highway),
            // Gyeongbu / Seodaegu KTX rail corridor
            RoadVector(points: [pt(0.0, 0.44), pt(0.42, 0.43), pt(0.74, 0.45), pt(1.0, 0.42)], kind: .rail),
            // Dalgubeol-daero toward Duryu Intersection (SE)
            RoadVector(points: [pt(0.0, 0.74), pt(0.46, 0.72), pt(0.78, 0.70), pt(1.0, 0.69)], kind: .arterial),
            // Seodaegu-ro N-S arterial
            RoadVector(points: [pt(0.52, 0.0), pt(0.51, 0.30), pt(0.50, 0.72), pt(0.49, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.24, 0.16), pt(0.24, 0.73), pt(0.25, 1.0)], kind: .road),
            RoadVector(points: [pt(0.79, 0.0), pt(0.78, 0.56)], kind: .road),
            RoadVector(points: [pt(0.10, 0.44), pt(0.38, 0.44)], kind: .alley)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.30), pt(0.50, 0.30), pt(0.98, 0.27)],
            [pt(0.02, 0.74), pt(0.50, 0.72), pt(0.98, 0.69)],
            [pt(0.52, 0.03), pt(0.50, 0.50), pt(0.49, 0.97)],
            [pt(0.02, 0.44), pt(0.52, 0.44), pt(0.98, 0.42)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("factory_smokestack", 18), ("warehouse_port", 16), ("container_stack", 12),
            ("ic_pillar", 7), ("gas", 9), ("apt_mid", 12), ("villa", 12),
            ("gukbap", 9), ("conv24", 8), ("motel", 6), ("sauna", 6),
            ("rural_watertower", 5), ("subway", 4)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.42, y: 0.48, scale: 1.00, sortY: 0.48, minLOD: .lod0Macro),
            TileInstance(tileKey: "factory_smokestack", x: 0.17, y: 0.39, scale: 1.02, sortY: 0.39, minLOD: .lod0Macro),
            TileInstance(tileKey: "factory_smokestack", x: 0.29, y: 0.39, scale: 0.96, sortY: 0.39, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.51, y: 0.29, scale: 0.95, sortY: 0.29, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.56, y: 0.74, scale: 0.84, sortY: 0.74, minLOD: .lod0Macro)
        ]
    ))

    // MARK: 부산광역시 (4 신규) — 총 부산 5팩 (기존 busan_yeongdo 포함)

    // 10. Busan Jung-gu (Jagalchi, Nampo-dong, Yongdusan, Gukje Market)
    list.append(DistrictRecipe(
        id: "busan_junggu",
        province: "부산광역시",
        district: "중구",
        displayName: "중구 자갈치·남포·용두산",
        biome: .harborCoast,
        timeOfDay: "neon_harbor",
        boundsMeters: 1450,
        seed: 9002,
        polygons: [
            // Busan South Harbor & North Port channel (south & east edge)
            GeoPolygon(points: [pt(0.0, 0.82), pt(0.32, 0.80), pt(0.68, 0.84), pt(0.84, 0.74), pt(0.87, 0.42), pt(0.82, 0.0),
                                pt(1.0, 0.0), pt(1.0, 1.0), pt(0.0, 1.0)], kind: .sea),
            // Yongdusan Park hill
            GeoPolygon(points: ellipsePoly(cx: 0.54, cy: 0.42, rx: 0.12, ry: 0.11, segments: 16, wobble: 0.09, seed: 902), kind: .park),
            // Gukje Market / BIFF Square plaza
            GeoPolygon(points: [pt(0.22, 0.50), pt(0.41, 0.50), pt(0.41, 0.68), pt(0.22, 0.68)], kind: .plaza)
        ],
        roads: [
            // Chungjang-daero / harbor waterfront road
            RoadVector(points: [pt(0.0, 0.76), pt(0.44, 0.77), pt(0.76, 0.74), pt(0.80, 0.38), pt(0.78, 0.0)], kind: .arterial),
            // Jungang-daero
            RoadVector(points: [pt(0.66, 0.0), pt(0.68, 0.46), pt(0.66, 0.78)], kind: .arterial),
            // Gudeok-ro
            RoadVector(points: [pt(0.0, 0.44), pt(0.36, 0.46), pt(0.44, 0.76)], kind: .arterial),
            // Nampo-dong / Gukje market alleys
            RoadVector(points: [pt(0.22, 0.59), pt(0.41, 0.59)], kind: .alley),
            RoadVector(points: [pt(0.31, 0.50), pt(0.31, 0.68)], kind: .alley),
            RoadVector(points: [pt(0.18, 0.0), pt(0.20, 0.45), pt(0.16, 0.76)], kind: .road),
            RoadVector(points: [pt(0.0, 0.22), pt(0.42, 0.20), pt(0.79, 0.23)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.76), pt(0.44, 0.77), pt(0.76, 0.74), pt(0.78, 0.04)],
            [pt(0.66, 0.03), pt(0.68, 0.46), pt(0.66, 0.77)],
            [pt(0.02, 0.44), pt(0.36, 0.46), pt(0.44, 0.75)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("market_stall", 16), ("gukbap", 15), ("motel", 10), ("sauna", 8),
            ("office_tower", 12), ("warehouse_port", 10), ("conv24", 10), ("pcbang", 8),
            ("villa", 12), ("bank", 7), ("subway", 6), ("apt_mid", 8), ("police_hq", 4)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.85, y: 0.75, scale: 0.90, sortY: 0.75, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.82, y: 0.30, scale: 0.96, sortY: 0.30, minLOD: .lod0Macro),
            TileInstance(tileKey: "market_stall", x: 0.26, y: 0.55, scale: 0.82, sortY: 0.55, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.36, y: 0.55, scale: 0.82, sortY: 0.55, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.26, y: 0.64, scale: 0.82, sortY: 0.64, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.36, y: 0.64, scale: 0.82, sortY: 0.64, minLOD: .lod1Tactical),
            TileInstance(tileKey: "subway", x: 0.62, y: 0.71, scale: 0.84, sortY: 0.71, minLOD: .lod0Macro),
            TileInstance(tileKey: "neon_sign_tower", x: 0.44, y: 0.62, scale: 0.90, sortY: 0.62, minLOD: .lod1Tactical)
        ]
    ))

    // 11. Busan Busanjin-gu (Seomyeon Crossroad + Busan Citizens Park + Jeonpo Cafe Street)
    list.append(DistrictRecipe(
        id: "busan_busanjin",
        province: "부산광역시",
        district: "부산진구",
        displayName: "부산진구 서면·시민공원·전포",
        biome: .metroDowntown,
        timeOfDay: "midnight_rain",
        boundsMeters: 1650,
        seed: 9003,
        polygons: [
            // Busan Citizens Park (north-west)
            GeoPolygon(points: ellipsePoly(cx: 0.28, cy: 0.25, rx: 0.16, ry: 0.12, segments: 18, wobble: 0.09, seed: 903), kind: .park),
            // Seomyeon commercial plaza
            GeoPolygon(points: [pt(0.46, 0.48), pt(0.62, 0.48), pt(0.62, 0.62), pt(0.46, 0.62)], kind: .plaza),
            // Dongcheon stream east side
            GeoPolygon(points: [pt(0.84, 0.0), pt(0.90, 0.0), pt(0.88, 0.50), pt(0.91, 1.0),
                                pt(0.85, 1.0), pt(0.82, 0.50)], kind: .water)
        ],
        roads: [
            // Jungang-daero N-S
            RoadVector(points: [pt(0.54, 0.0), pt(0.54, 0.55), pt(0.53, 1.0)], kind: .arterial),
            // Gaya-daero E-W
            RoadVector(points: [pt(0.0, 0.55), pt(0.54, 0.55), pt(1.0, 0.54)], kind: .arterial),
            // Rail corridor (Bujeon)
            RoadVector(points: [pt(0.46, 0.0), pt(0.44, 0.36), pt(0.62, 0.44), pt(1.0, 0.40)], kind: .rail),
            RoadVector(points: [pt(0.0, 0.80), pt(0.54, 0.79), pt(1.0, 0.81)], kind: .road),
            RoadVector(points: [pt(0.72, 0.36), pt(0.73, 0.78), pt(0.72, 1.0)], kind: .road),
            RoadVector(points: [pt(0.18, 0.40), pt(0.19, 0.80), pt(0.18, 1.0)], kind: .road),
            // Jeonpo cafe alleys
            RoadVector(points: [pt(0.64, 0.62), pt(0.80, 0.62)], kind: .alley),
            RoadVector(points: [pt(0.64, 0.70), pt(0.80, 0.70)], kind: .alley)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.54, 0.02), pt(0.54, 0.55), pt(0.53, 0.98)],
            [pt(0.02, 0.55), pt(0.54, 0.55), pt(0.98, 0.54)],
            [pt(0.02, 0.80), pt(0.54, 0.79), pt(0.98, 0.81)]
        ],
        targetBuildings: 215,
        buildingWeights: [
            ("office_tower", 18), ("apt_high", 15), ("apt_mid", 14), ("pcbang", 12),
            ("conv24", 12), ("gukbap", 11), ("motel", 10), ("sauna", 7),
            ("bank", 7), ("subway", 6), ("villa", 10), ("police_hq", 4)
        ],
        parkTrees: ["tree_cherry", "tree_ginkgo", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "subway", x: 0.48, y: 0.58, scale: 0.86, sortY: 0.58, minLOD: .lod0Macro),
            TileInstance(tileKey: "neon_sign_tower", x: 0.60, y: 0.59, scale: 0.92, sortY: 0.59, minLOD: .lod1Tactical),
            TileInstance(tileKey: "old_station", x: 0.58, y: 0.34, scale: 0.94, sortY: 0.34, minLOD: .lod0Macro),
            TileInstance(tileKey: "police_hq", x: 0.39, y: 0.62, scale: 0.90, sortY: 0.62, minLOD: .lod0Macro),
            TileInstance(tileKey: "bank", x: 0.65, y: 0.49, scale: 0.90, sortY: 0.49, minLOD: .lod0Macro)
        ]
    ))

    // 12. Busan Haeundae (Haeundae Beach South + Suyeong River West + Marine City High-Rises + Lighthouse)
    list.append(DistrictRecipe(
        id: "busan_haeundae",
        province: "부산광역시",
        district: "해운대구",
        displayName: "해운대 해수욕장·마린시티",
        biome: .harborCoast,
        timeOfDay: "midnight_clear",
        boundsMeters: 1900,
        seed: 9004,
        polygons: [
            // Haeundae Beach & South Sea
            GeoPolygon(points: [pt(0.0, 0.74), pt(0.28, 0.77), pt(0.56, 0.71), pt(0.84, 0.76), pt(1.0, 0.72),
                                pt(1.0, 1.0), pt(0.0, 1.0)], kind: .sea),
            // Suyeong River along west border
            GeoPolygon(points: [pt(0.0, 0.0), pt(0.11, 0.0), pt(0.16, 0.42), pt(0.14, 0.76),
                                pt(0.0, 0.76)], kind: .water),
            // Dongbaek Island park
            GeoPolygon(points: ellipsePoly(cx: 0.40, cy: 0.73, rx: 0.08, ry: 0.07, segments: 14, wobble: 0.12, seed: 904), kind: .park),
            // APEC / Haeundae Square plaza
            GeoPolygon(points: [pt(0.58, 0.56), pt(0.78, 0.56), pt(0.78, 0.65), pt(0.58, 0.65)], kind: .plaza)
        ],
        roads: [
            // Haeundaehaebyeon-ro beachfront road
            RoadVector(points: [pt(0.15, 0.66), pt(0.45, 0.65), pt(0.78, 0.68), pt(1.0, 0.64)], kind: .arterial),
            // Haeundae-ro main arterial
            RoadVector(points: [pt(0.10, 0.36), pt(0.48, 0.38), pt(0.85, 0.35), pt(1.0, 0.36)], kind: .arterial),
            // Gwangandaegyo / Marine City approach highway
            RoadVector(points: [pt(0.0, 0.50), pt(0.24, 0.51), pt(0.32, 0.66)], kind: .highway),
            // Gunam-ro / Centum cross streets
            RoadVector(points: [pt(0.30, 0.0), pt(0.28, 0.37), pt(0.29, 0.66)], kind: .road),
            RoadVector(points: [pt(0.68, 0.0), pt(0.67, 0.36), pt(0.68, 0.67)], kind: .road),
            RoadVector(points: [pt(0.0, 0.18), pt(0.48, 0.17), pt(1.0, 0.19)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.16, 0.66), pt(0.45, 0.65), pt(0.78, 0.68), pt(0.98, 0.64)],
            [pt(0.12, 0.36), pt(0.52, 0.38), pt(0.98, 0.36)],
            [pt(0.68, 0.03), pt(0.68, 0.64)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("apt_high", 26), ("office_tower", 20), ("apt_mid", 14), ("conv24", 10),
            ("gukbap", 8), ("motel", 8), ("pcbang", 6), ("bank", 7),
            ("subway", 5), ("sauna", 5), ("villa", 6)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.43, y: 0.77, scale: 0.94, sortY: 0.77, minLOD: .lod0Macro),
            TileInstance(tileKey: "apt_high", x: 0.24, y: 0.62, scale: 1.02, sortY: 0.62, minLOD: .lod0Macro),
            TileInstance(tileKey: "apt_high", x: 0.33, y: 0.59, scale: 1.00, sortY: 0.59, minLOD: .lod0Macro),
            TileInstance(tileKey: "office_tower", x: 0.21, y: 0.44, scale: 1.00, sortY: 0.44, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.64, y: 0.39, scale: 0.84, sortY: 0.39, minLOD: .lod0Macro),
            TileInstance(tileKey: "neon_sign_tower", x: 0.74, y: 0.62, scale: 0.92, sortY: 0.62, minLOD: .lod1Tactical)
        ]
    ))

    // 13. Busan Finale (Busan Metropolitan Grand Finale — Harbor + Suyeong River + Yeongdo Bridge)
    list.append(DistrictRecipe(
        id: "busan_finale",
        province: "부산광역시",
        district: "광역 전역",
        displayName: "부산 광역 총력전·영도대교",
        biome: .harborCoast,
        timeOfDay: "storm_harbor",
        boundsMeters: 2800,
        seed: 9005,
        polygons: [
            // Grand Busan Harbor channel spanning south-west to south-east
            GeoPolygon(points: [pt(0.0, 0.72), pt(0.24, 0.66), pt(0.42, 0.73), pt(0.62, 0.67), pt(0.84, 0.74), pt(1.0, 0.68),
                                pt(1.0, 1.0), pt(0.0, 1.0)], kind: .sea),
            // Suyeong River flowing south-east into the harbor
            GeoPolygon(points: [pt(0.76, 0.0), pt(0.83, 0.0), pt(0.81, 0.38), pt(0.78, 0.72),
                                pt(0.71, 0.72), pt(0.74, 0.36)], kind: .water),
            // Yongdusan / Citizens Park green belt
            GeoPolygon(points: ellipsePoly(cx: 0.34, cy: 0.40, rx: 0.11, ry: 0.08, segments: 14, wobble: 0.11, seed: 905), kind: .park),
            // Dongbaek / Haeundae cape park
            GeoPolygon(points: ellipsePoly(cx: 0.91, cy: 0.60, rx: 0.06, ry: 0.07, segments: 12, wobble: 0.10, seed: 906), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.24), pt(0.40, 0.22), pt(0.76, 0.25), pt(1.0, 0.23)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.54), pt(0.38, 0.56), pt(0.75, 0.53), pt(1.0, 0.51)], kind: .arterial),
            RoadVector(points: [pt(0.44, 0.0), pt(0.45, 0.54), pt(0.44, 0.96)], kind: .arterial),
            RoadVector(points: [pt(0.20, 0.0), pt(0.22, 0.65)], kind: .rail),
            RoadVector(points: [pt(0.62, 0.0), pt(0.60, 0.66)], kind: .road),
            RoadVector(points: [pt(0.90, 0.0), pt(0.88, 0.54)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "busan_finale_yeongdo_bridge",
                tileKey: "hero_yeongdo_bridge",
                name: "영도대교",
                x: 0.45, y: 0.72, scale: 1.18,
                animationKind: .bridgeBascule
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.24), pt(0.45, 0.22), pt(0.98, 0.23)],
            [pt(0.02, 0.54), pt(0.45, 0.56), pt(0.98, 0.51)],
            [pt(0.44, 0.03), pt(0.45, 0.72), pt(0.44, 0.95)]
        ],
        targetBuildings: 215,
        buildingWeights: [
            ("office_tower", 16), ("apt_high", 16), ("harbor_crane", 8), ("warehouse_port", 12),
            ("container_stack", 10), ("gukbap", 10), ("market_stall", 9), ("conv24", 9),
            ("motel", 7), ("bank", 6), ("subway", 5), ("police_hq", 4), ("apt_mid", 10)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.91, y: 0.68, scale: 0.92, sortY: 0.68, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.26, y: 0.64, scale: 0.96, sortY: 0.64, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.60, y: 0.65, scale: 0.96, sortY: 0.65, minLOD: .lod0Macro),
            TileInstance(tileKey: "old_station", x: 0.24, y: 0.50, scale: 0.96, sortY: 0.50, minLOD: .lod0Macro),
            TileInstance(tileKey: "police_hq", x: 0.34, y: 0.28, scale: 0.92, sortY: 0.28, minLOD: .lod0Macro)
        ]
    ))

    // MARK: 대전광역시 (5)

    // 14. Daejeon Jung-gu (Eunhaeng-dong, Sungsimdang, Bomunsan Park + Daejeoncheon)
    list.append(DistrictRecipe(
        id: "daejeon_junggu",
        province: "대전광역시",
        district: "중구",
        displayName: "중구 은행동·성심당·보문산",
        biome: .historicMarket,
        timeOfDay: "warm_midnight",
        boundsMeters: 1500,
        seed: 9006,
        polygons: [
            // Daejeoncheon stream flowing along east edge
            GeoPolygon(points: [pt(0.76, 0.0), pt(0.84, 0.0), pt(0.82, 0.45), pt(0.86, 1.0),
                                pt(0.78, 1.0), pt(0.74, 0.46)], kind: .water),
            // Bomunsan Park (south)
            GeoPolygon(points: ellipsePoly(cx: 0.44, cy: 0.84, rx: 0.24, ry: 0.12, segments: 18, wobble: 0.10, seed: 907), kind: .park),
            // Eunhaeng-dong Euneungjeongi Skyroad plaza
            GeoPolygon(points: [pt(0.46, 0.28), pt(0.68, 0.28), pt(0.68, 0.46), pt(0.46, 0.46)], kind: .plaza)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.36), pt(0.46, 0.37), pt(0.78, 0.35), pt(1.0, 0.36)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.62), pt(0.50, 0.63), pt(0.82, 0.61), pt(1.0, 0.62)], kind: .arterial),
            RoadVector(points: [pt(0.32, 0.0), pt(0.33, 0.62), pt(0.30, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.60, 0.0), pt(0.60, 0.28), pt(0.60, 0.68)], kind: .road),
            RoadVector(points: [pt(0.46, 0.37), pt(0.68, 0.37)], kind: .alley),
            RoadVector(points: [pt(0.56, 0.28), pt(0.56, 0.46)], kind: .alley),
            RoadVector(points: [pt(0.0, 0.16), pt(0.42, 0.17), pt(0.76, 0.15)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.36), pt(0.50, 0.37), pt(0.98, 0.36)],
            [pt(0.02, 0.62), pt(0.50, 0.63), pt(0.98, 0.62)],
            [pt(0.32, 0.03), pt(0.33, 0.62), pt(0.30, 0.97)]
        ],
        targetBuildings: 210,
        buildingWeights: [
            ("gukbap", 16), ("market_stall", 14), ("conv24", 12), ("pcbang", 10),
            ("motel", 10), ("sauna", 8), ("villa", 14), ("apt_mid", 14),
            ("bank", 8), ("hanok_small", 8), ("office_tower", 9), ("subway", 6), ("police_hq", 4)
        ],
        parkTrees: ["tree_ginkgo", "tree_cherry", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "subway", x: 0.66, y: 0.48, scale: 0.84, sortY: 0.48, minLOD: .lod0Macro),
            TileInstance(tileKey: "neon_sign_tower", x: 0.56, y: 0.39, scale: 0.92, sortY: 0.39, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.50, y: 0.33, scale: 0.82, sortY: 0.33, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.62, y: 0.42, scale: 0.82, sortY: 0.42, minLOD: .lod1Tactical),
            TileInstance(tileKey: "bank", x: 0.42, y: 0.32, scale: 0.90, sortY: 0.32, minLOD: .lod0Macro)
        ]
    ))

    // 15. Daejeon Dong-gu (Daejeon Station Rail Hub + Jungang Market + Sikjangsan)
    list.append(DistrictRecipe(
        id: "daejeon_donggu",
        province: "대전광역시",
        district: "동구",
        displayName: "동구 대전역·중앙시장·식장산",
        biome: .industrialHighway,
        timeOfDay: "amber_dusk",
        boundsMeters: 1750,
        seed: 9007,
        polygons: [
            // Daejeoncheon on west side
            GeoPolygon(points: [pt(0.08, 0.0), pt(0.15, 0.0), pt(0.13, 0.48), pt(0.17, 1.0),
                                pt(0.10, 1.0), pt(0.06, 0.48)], kind: .water),
            // Sikjangsan foothills (east)
            GeoPolygon(points: ellipsePoly(cx: 0.86, cy: 0.66, rx: 0.13, ry: 0.24, segments: 16, wobble: 0.12, seed: 908), kind: .park),
            // Daejeon Station plaza
            GeoPolygon(points: [pt(0.30, 0.38), pt(0.50, 0.38), pt(0.50, 0.52), pt(0.30, 0.52)], kind: .plaza)
        ],
        roads: [
            // Gyeongbu KTX north-south rail hub through Daejeon Station
            RoadVector(points: [pt(0.41, 0.0), pt(0.40, 0.45), pt(0.42, 0.80), pt(0.40, 1.0)], kind: .rail),
            RoadVector(points: [pt(0.38, 0.0), pt(0.38, 0.45), pt(0.39, 1.0)], kind: .rail),
            // Jungang-ro
            RoadVector(points: [pt(0.0, 0.46), pt(0.30, 0.46), pt(0.50, 0.46), pt(1.0, 0.43)], kind: .arterial),
            // Daejeon IC highway (north)
            RoadVector(points: [pt(0.0, 0.17), pt(0.42, 0.18), pt(1.0, 0.15)], kind: .highway),
            RoadVector(points: [pt(0.24, 0.0), pt(0.24, 1.0)], kind: .road),
            RoadVector(points: [pt(0.62, 0.0), pt(0.63, 0.68), pt(0.61, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.76), pt(0.42, 0.75), pt(0.75, 0.78)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.17), pt(0.42, 0.18), pt(0.98, 0.15)],
            [pt(0.02, 0.46), pt(0.50, 0.46), pt(0.98, 0.43)],
            [pt(0.62, 0.03), pt(0.63, 0.68), pt(0.61, 0.97)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("warehouse_port", 14), ("factory_smokestack", 10), ("market_stall", 14),
            ("gukbap", 12), ("motel", 10), ("conv24", 10), ("apt_mid", 14),
            ("villa", 14), ("gas", 8), ("ic_pillar", 6), ("sauna", 7), ("subway", 5)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.40, y: 0.44, scale: 1.04, sortY: 0.44, minLOD: .lod0Macro),
            TileInstance(tileKey: "market_stall", x: 0.27, y: 0.50, scale: 0.84, sortY: 0.50, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.20, y: 0.50, scale: 0.84, sortY: 0.50, minLOD: .lod1Tactical),
            TileInstance(tileKey: "ic_pillar", x: 0.63, y: 0.17, scale: 0.95, sortY: 0.17, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.34, y: 0.53, scale: 0.84, sortY: 0.53, minLOD: .lod0Macro)
        ]
    ))

    // 16. Daejeon Seo-gu (Dunsan-dong Gov Complex + Boramae Park + Gapcheon Edge)
    list.append(DistrictRecipe(
        id: "daejeon_seogu",
        province: "대전광역시",
        district: "서구",
        displayName: "서구 둔산동·정부청사·보라매공원",
        biome: .metroDowntown,
        timeOfDay: "midnight_clear",
        boundsMeters: 1650,
        seed: 9008,
        polygons: [
            // Gapcheon edge on the north
            GeoPolygon(points: [pt(0.0, 0.0), pt(1.0, 0.0), pt(1.0, 0.11), pt(0.68, 0.15), pt(0.35, 0.12), pt(0.0, 0.16)], kind: .water),
            // Boramae Park linear green strip in Dunsan
            GeoPolygon(points: [pt(0.42, 0.32), pt(0.54, 0.32), pt(0.54, 0.72), pt(0.42, 0.72)], kind: .park),
            // Government Complex plaza
            GeoPolygon(points: [pt(0.24, 0.24), pt(0.38, 0.24), pt(0.38, 0.38), pt(0.24, 0.38)], kind: .plaza)
        ],
        roads: [
            // Dunsan grid arterials
            RoadVector(points: [pt(0.0, 0.28), pt(0.50, 0.28), pt(1.0, 0.28)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.52), pt(0.50, 0.52), pt(1.0, 0.52)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.76), pt(0.50, 0.76), pt(1.0, 0.76)], kind: .arterial),
            RoadVector(points: [pt(0.21, 0.14), pt(0.21, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.60, 0.14), pt(0.60, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.82, 0.12), pt(0.82, 1.0)], kind: .road),
            RoadVector(points: [pt(0.0, 0.54), pt(1.0, 0.54)], kind: .rail)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.28), pt(0.50, 0.28), pt(0.98, 0.28)],
            [pt(0.02, 0.52), pt(0.50, 0.52), pt(0.98, 0.52)],
            [pt(0.60, 0.15), pt(0.60, 0.96)],
            [pt(0.21, 0.15), pt(0.21, 0.96)]
        ],
        targetBuildings: 210,
        buildingWeights: [
            ("office_tower", 22), ("apt_high", 20), ("apt_mid", 16), ("bank", 9),
            ("police_hq", 5), ("conv24", 10), ("gukbap", 8), ("pcbang", 6),
            ("subway", 6), ("motel", 4), ("villa", 6)
        ],
        parkTrees: ["tree_ginkgo", "tree_cherry", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "office_tower", x: 0.30, y: 0.22, scale: 1.00, sortY: 0.22, minLOD: .lod0Macro),
            TileInstance(tileKey: "police_hq", x: 0.68, y: 0.44, scale: 0.94, sortY: 0.44, minLOD: .lod0Macro),
            TileInstance(tileKey: "bank", x: 0.68, y: 0.22, scale: 0.92, sortY: 0.22, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.58, y: 0.56, scale: 0.84, sortY: 0.56, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.24, y: 0.56, scale: 0.84, sortY: 0.56, minLOD: .lod0Macro)
        ]
    ))

    // 17. Daejeon Yuseong-gu (Gapcheon River + Daedeok Innopolis + Expo Plaza + hero_hanbit_tower)
    list.append(DistrictRecipe(
        id: "daejeon_yuseong",
        province: "대전광역시",
        district: "유성구",
        displayName: "유성구 엑스포·한빛탑·대덕특구",
        biome: .metroDowntown,
        timeOfDay: "midnight_neon",
        boundsMeters: 1900,
        seed: 9009,
        polygons: [
            // Gapcheon river bisecting south-west to east
            GeoPolygon(points: [pt(0.0, 0.62), pt(0.26, 0.58), pt(0.54, 0.66), pt(0.80, 0.60), pt(1.0, 0.56),
                                pt(1.0, 0.68), pt(0.80, 0.72), pt(0.54, 0.78), pt(0.26, 0.70), pt(0.0, 0.74)], kind: .water),
            // Expo Science Park plaza around Hanbit Tower
            GeoPolygon(points: [pt(0.42, 0.34), pt(0.64, 0.34), pt(0.64, 0.54), pt(0.42, 0.54)], kind: .plaza),
            // Hanbat Arboretum / Daedeok green park
            GeoPolygon(points: ellipsePoly(cx: 0.20, cy: 0.30, rx: 0.13, ry: 0.11, segments: 16, wobble: 0.10, seed: 909), kind: .park),
            GeoPolygon(points: ellipsePoly(cx: 0.84, cy: 0.30, rx: 0.10, ry: 0.12, segments: 14, wobble: 0.10, seed: 910), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.24), pt(0.46, 0.25), pt(1.0, 0.23)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.55), pt(0.52, 0.56), pt(1.0, 0.52)], kind: .arterial),
            RoadVector(points: [pt(0.53, 0.0), pt(0.53, 0.34), pt(0.53, 0.54), pt(0.52, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.28, 0.0), pt(0.27, 1.0)], kind: .road),
            RoadVector(points: [pt(0.76, 0.0), pt(0.77, 1.0)], kind: .road),
            RoadVector(points: [pt(0.0, 0.86), pt(0.50, 0.84), pt(1.0, 0.87)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "daejeon_hanbit_tower",
                tileKey: "hero_hanbit_tower",
                name: "한빛탑",
                x: 0.53, y: 0.44, scale: 1.16,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.55), pt(0.52, 0.56), pt(0.98, 0.52)],
            [pt(0.53, 0.03), pt(0.53, 0.34)],
            [pt(0.52, 0.72), pt(0.52, 0.96)],
            [pt(0.02, 0.24), pt(0.50, 0.25), pt(0.98, 0.23)]
        ],
        targetBuildings: 200,
        buildingWeights: [
            ("office_tower", 22), ("apt_high", 18), ("apt_mid", 16), ("conv24", 10),
            ("gukbap", 8), ("motel", 7), ("sauna", 7), ("bank", 6),
            ("pcbang", 6), ("gas", 5), ("subway", 5), ("villa", 6)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "ic_pillar", x: 0.53, y: 0.25, scale: 0.95, sortY: 0.25, minLOD: .lod0Macro),
            TileInstance(tileKey: "office_tower", x: 0.37, y: 0.44, scale: 0.98, sortY: 0.44, minLOD: .lod0Macro),
            TileInstance(tileKey: "office_tower", x: 0.69, y: 0.44, scale: 0.98, sortY: 0.44, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.32, y: 0.85, scale: 0.84, sortY: 0.85, minLOD: .lod0Macro)
        ]
    ))

    // 18. Daejeon Finale (All-Daejeon Grand Finale — Gapcheon + Yuseong/Dunsan/Daejeon Station + hero_hanbit_tower)
    list.append(DistrictRecipe(
        id: "daejeon_finale",
        province: "대전광역시",
        district: "광역 전역",
        displayName: "대전 전역 총력전·갑천·한빛탑",
        biome: .metroDowntown,
        timeOfDay: "storm_midnight",
        boundsMeters: 2600,
        seed: 9010,
        polygons: [
            // Sweeping Gapcheon river crossing diagonally SW -> N -> SE
            GeoPolygon(points: [pt(0.0, 0.56), pt(0.28, 0.46), pt(0.56, 0.32), pt(0.76, 0.46), pt(0.74, 1.0),
                                pt(0.66, 1.0), pt(0.68, 0.48), pt(0.52, 0.40), pt(0.28, 0.54), pt(0.0, 0.64)], kind: .water),
            // Hanbat / Expo plaza center
            GeoPolygon(points: [pt(0.40, 0.20), pt(0.56, 0.20), pt(0.56, 0.32), pt(0.40, 0.32)], kind: .plaza),
            // Bomunsan green park (south)
            GeoPolygon(points: ellipsePoly(cx: 0.50, cy: 0.86, rx: 0.14, ry: 0.10, segments: 14, wobble: 0.10, seed: 911), kind: .park),
            // Gyeryong / Daedeok edge park (NW)
            GeoPolygon(points: ellipsePoly(cx: 0.14, cy: 0.24, rx: 0.10, ry: 0.11, segments: 14, wobble: 0.10, seed: 912), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.15), pt(0.50, 0.14), pt(1.0, 0.16)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.52), pt(0.48, 0.54), pt(1.0, 0.50)], kind: .arterial),
            RoadVector(points: [pt(0.48, 0.0), pt(0.48, 0.54), pt(0.49, 0.78)], kind: .arterial),
            RoadVector(points: [pt(0.84, 0.0), pt(0.86, 0.54), pt(0.85, 1.0)], kind: .rail),
            RoadVector(points: [pt(0.22, 0.34), pt(0.22, 0.94)], kind: .road),
            RoadVector(points: [pt(0.0, 0.74), pt(0.42, 0.72), pt(0.72, 0.74)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "daejeon_finale_hanbit_tower",
                tileKey: "hero_hanbit_tower",
                name: "한빛탑",
                x: 0.48, y: 0.26, scale: 1.18,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.15), pt(0.48, 0.14), pt(0.98, 0.16)],
            [pt(0.02, 0.52), pt(0.48, 0.54), pt(0.98, 0.50)],
            [pt(0.84, 0.03), pt(0.86, 0.54), pt(0.85, 0.97)]
        ],
        targetBuildings: 215,
        buildingWeights: [
            ("office_tower", 18), ("apt_high", 16), ("apt_mid", 14), ("gukbap", 10),
            ("market_stall", 9), ("conv24", 10), ("bank", 7), ("police_hq", 5),
            ("subway", 6), ("motel", 6), ("factory_smokestack", 6), ("villa", 8)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.85, y: 0.54, scale: 1.02, sortY: 0.54, minLOD: .lod0Macro),
            TileInstance(tileKey: "police_hq", x: 0.34, y: 0.62, scale: 0.94, sortY: 0.62, minLOD: .lod0Macro),
            TileInstance(tileKey: "sauna", x: 0.18, y: 0.68, scale: 0.90, sortY: 0.68, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.48, y: 0.14, scale: 0.95, sortY: 0.14, minLOD: .lod0Macro)
        ]
    ))

    // MARK: 광주광역시 (5)

    // 19. Gwangju Dong-gu (Chungjang-ro, Geumnam-ro, Mudeungsan Park + hero_acc_plaza)
    list.append(DistrictRecipe(
        id: "gwangju_donggu",
        province: "광주광역시",
        district: "동구",
        displayName: "동구 충장로·금남로·ACC",
        biome: .historicMarket,
        timeOfDay: "warm_midnight",
        boundsMeters: 1550,
        seed: 9011,
        polygons: [
            // Asia Culture Center (ACC) open square
            GeoPolygon(points: [pt(0.36, 0.38), pt(0.62, 0.38), pt(0.62, 0.60), pt(0.36, 0.60)], kind: .plaza),
            // Mudeungsan park foothills (east)
            GeoPolygon(points: ellipsePoly(cx: 0.86, cy: 0.58, rx: 0.14, ry: 0.28, segments: 18, wobble: 0.11, seed: 913), kind: .park),
            // Gwangjucheon edge (west)
            GeoPolygon(points: [pt(0.0, 0.66), pt(0.16, 0.72), pt(0.32, 0.82), pt(0.46, 1.0),
                                pt(0.34, 1.0), pt(0.22, 0.86), pt(0.08, 0.77), pt(0.0, 0.74)], kind: .water)
        ],
        roads: [
            // Geumnam-ro monumental boulevard
            RoadVector(points: [pt(0.0, 0.44), pt(0.36, 0.45), pt(0.62, 0.45), pt(0.80, 0.42)], kind: .arterial),
            // Chungjang-ro pedestrian alley axis
            RoadVector(points: [pt(0.06, 0.30), pt(0.40, 0.30), pt(0.66, 0.30)], kind: .alley),
            // Jungang-ro / Dongmyeong cross streets
            RoadVector(points: [pt(0.30, 0.0), pt(0.31, 0.45), pt(0.32, 0.80)], kind: .arterial),
            RoadVector(points: [pt(0.66, 0.0), pt(0.66, 0.45), pt(0.65, 1.0)], kind: .road),
            RoadVector(points: [pt(0.0, 0.18), pt(0.66, 0.19), pt(1.0, 0.18)], kind: .road),
            RoadVector(points: [pt(0.34, 0.72), pt(0.74, 0.72)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "gwangju_acc_plaza",
                tileKey: "hero_acc_plaza",
                name: "국립아시아문화전당",
                x: 0.49, y: 0.49, scale: 1.18,
                animationKind: .lanternGlow
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.44), pt(0.36, 0.45)],
            [pt(0.64, 0.45), pt(0.78, 0.42)],
            [pt(0.30, 0.03), pt(0.31, 0.78)],
            [pt(0.66, 0.03), pt(0.65, 0.96)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("gukbap", 15), ("market_stall", 12), ("hanok_small", 10), ("conv24", 11),
            ("pcbang", 9), ("motel", 8), ("sauna", 7), ("office_tower", 11),
            ("bank", 8), ("villa", 13), ("apt_mid", 11), ("subway", 6)
        ],
        parkTrees: ["tree_ginkgo", "tree_cherry", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "subway", x: 0.34, y: 0.40, scale: 0.84, sortY: 0.40, minLOD: .lod0Macro),
            TileInstance(tileKey: "bank", x: 0.25, y: 0.39, scale: 0.92, sortY: 0.39, minLOD: .lod0Macro),
            TileInstance(tileKey: "hanok_gate", x: 0.70, y: 0.38, scale: 0.92, sortY: 0.38, minLOD: .lod0Macro),
            TileInstance(tileKey: "neon_sign_tower", x: 0.22, y: 0.30, scale: 0.88, sortY: 0.30, minLOD: .lod1Tactical)
        ]
    ))

    // 20. Gwangju Nam-gu (Yangnim-dong Historic Village + Gwangjucheon + Sajik Park)
    list.append(DistrictRecipe(
        id: "gwangju_namgu",
        province: "광주광역시",
        district: "남구",
        displayName: "남구 양림동·광주천·사직공원",
        biome: .historicMarket,
        timeOfDay: "midnight_lantern",
        boundsMeters: 1500,
        seed: 9012,
        polygons: [
            // Gwangjucheon cutting across north border
            GeoPolygon(points: [pt(0.0, 0.14), pt(0.32, 0.18), pt(0.66, 0.12), pt(1.0, 0.17),
                                pt(1.0, 0.25), pt(0.66, 0.20), pt(0.32, 0.26), pt(0.0, 0.22)], kind: .water),
            // Sajik Park (north-west hill)
            GeoPolygon(points: ellipsePoly(cx: 0.26, cy: 0.38, rx: 0.13, ry: 0.11, segments: 16, wobble: 0.10, seed: 914), kind: .park),
            // Yangnim Penguin Village historic alley courtyard
            GeoPolygon(points: [pt(0.46, 0.38), pt(0.66, 0.38), pt(0.66, 0.56), pt(0.46, 0.56)], kind: .plaza)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.62), pt(0.50, 0.60), pt(1.0, 0.63)], kind: .arterial),
            RoadVector(points: [pt(0.44, 0.0), pt(0.43, 0.60), pt(0.44, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.74, 0.0), pt(0.74, 0.62), pt(0.75, 1.0)], kind: .road),
            RoadVector(points: [pt(0.18, 0.50), pt(0.18, 1.0)], kind: .road),
            RoadVector(points: [pt(0.0, 0.84), pt(0.50, 0.84), pt(1.0, 0.82)], kind: .road),
            RoadVector(points: [pt(0.46, 0.47), pt(0.66, 0.47)], kind: .alley),
            RoadVector(points: [pt(0.56, 0.38), pt(0.56, 0.56)], kind: .alley)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.62), pt(0.50, 0.60), pt(0.98, 0.63)],
            [pt(0.44, 0.03), pt(0.43, 0.60), pt(0.44, 0.97)],
            [pt(0.02, 0.84), pt(0.50, 0.84), pt(0.98, 0.82)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("hanok_small", 18), ("gukbap", 15), ("villa", 16), ("apt_mid", 14),
            ("market_stall", 11), ("conv24", 10), ("sauna", 7), ("motel", 6),
            ("bank", 5), ("pcbang", 6), ("stone_pagoda", 4), ("apt_high", 8)
        ],
        parkTrees: ["tree_ginkgo", "tree_cherry", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "hanok_gate", x: 0.48, y: 0.43, scale: 0.94, sortY: 0.43, minLOD: .lod0Macro),
            TileInstance(tileKey: "hanok_small", x: 0.60, y: 0.43, scale: 0.88, sortY: 0.43, minLOD: .lod1Tactical),
            TileInstance(tileKey: "hanok_small", x: 0.52, y: 0.52, scale: 0.88, sortY: 0.52, minLOD: .lod1Tactical),
            TileInstance(tileKey: "stone_pagoda", x: 0.27, y: 0.37, scale: 0.90, sortY: 0.37, minLOD: .lod0Macro),
            TileInstance(tileKey: "police_hq", x: 0.78, y: 0.58, scale: 0.88, sortY: 0.58, minLOD: .lod0Macro)
        ]
    ))

    // 21. Gwangju Seo-gu (Sangmu District + 5·18 Memorial Park + Gwangcheon Terminal)
    list.append(DistrictRecipe(
        id: "gwangju_seogu",
        province: "광주광역시",
        district: "서구",
        displayName: "서구 상무지구·5·18기념공원",
        biome: .metroDowntown,
        timeOfDay: "midnight_clear",
        boundsMeters: 1700,
        seed: 9013,
        polygons: [
            // 5·18 Memorial Park (center-west)
            GeoPolygon(points: ellipsePoly(cx: 0.30, cy: 0.40, rx: 0.14, ry: 0.13, segments: 18, wobble: 0.08, seed: 915), kind: .park),
            // Gwangcheon U-Square terminal plaza (east)
            GeoPolygon(points: [pt(0.72, 0.32), pt(0.92, 0.32), pt(0.92, 0.50), pt(0.72, 0.50)], kind: .plaza),
            // Gwangjucheon along north-east edge
            GeoPolygon(points: [pt(0.78, 0.0), pt(1.0, 0.0), pt(1.0, 0.22), pt(0.86, 0.16)], kind: .water)
        ],
        roads: [
            // Mujin-daero highway
            RoadVector(points: [pt(0.0, 0.56), pt(0.45, 0.55), pt(0.78, 0.52), pt(1.0, 0.53)], kind: .highway),
            // Sangmu grid arterials
            RoadVector(points: [pt(0.0, 0.26), pt(0.48, 0.26), pt(0.88, 0.26)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.78), pt(0.50, 0.79), pt(1.0, 0.77)], kind: .arterial),
            RoadVector(points: [pt(0.52, 0.0), pt(0.52, 0.55), pt(0.52, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.14, 0.0), pt(0.14, 1.0)], kind: .road),
            RoadVector(points: [pt(0.74, 0.52), pt(0.74, 1.0)], kind: .road),
            RoadVector(points: [pt(0.0, 0.58), pt(1.0, 0.58)], kind: .rail)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.56), pt(0.50, 0.55), pt(0.98, 0.53)],
            [pt(0.02, 0.26), pt(0.48, 0.26), pt(0.86, 0.26)],
            [pt(0.52, 0.03), pt(0.52, 0.97)]
        ],
        targetBuildings: 210,
        buildingWeights: [
            ("office_tower", 22), ("apt_high", 20), ("apt_mid", 14), ("bank", 8),
            ("conv24", 10), ("gukbap", 9), ("pcbang", 8), ("motel", 7),
            ("subway", 6), ("police_hq", 5), ("gas", 4), ("villa", 6)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.82, y: 0.41, scale: 0.98, sortY: 0.41, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.52, y: 0.55, scale: 0.95, sortY: 0.55, minLOD: .lod0Macro),
            TileInstance(tileKey: "police_hq", x: 0.46, y: 0.34, scale: 0.92, sortY: 0.34, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.56, y: 0.62, scale: 0.84, sortY: 0.62, minLOD: .lod0Macro)
        ]
    ))

    // 22. Gwangju Buk-gu (Chonnam National Univ + Gwangju Station + Jungoe Park + Champions Field)
    list.append(DistrictRecipe(
        id: "gwangju_bukgu",
        province: "광주광역시",
        district: "북구",
        displayName: "북구 전남대·광주역·중외공원",
        biome: .metroDowntown,
        timeOfDay: "midnight_rain",
        boundsMeters: 1800,
        seed: 9014,
        polygons: [
            // Jungoe Park (north-west)
            GeoPolygon(points: ellipsePoly(cx: 0.24, cy: 0.24, rx: 0.14, ry: 0.12, segments: 16, wobble: 0.10, seed: 916), kind: .park),
            // Kia Champions Field stadium plaza (south-west)
            GeoPolygon(points: ellipsePoly(cx: 0.26, cy: 0.72, rx: 0.11, ry: 0.09, segments: 16, wobble: 0.03, seed: 917), kind: .plaza),
            // Chonnam National Univ campus green belt (east)
            GeoPolygon(points: ellipsePoly(cx: 0.72, cy: 0.36, rx: 0.14, ry: 0.13, segments: 16, wobble: 0.08, seed: 918), kind: .park)
        ],
        roads: [
            // Honam Expressway north edge
            RoadVector(points: [pt(0.0, 0.10), pt(0.50, 0.09), pt(1.0, 0.12)], kind: .highway),
            // Gyeongjeon/Gwangju rail stub into Gwangju Station (south-east)
            RoadVector(points: [pt(0.68, 1.0), pt(0.68, 0.76), pt(1.0, 0.72)], kind: .rail),
            RoadVector(points: [pt(0.0, 0.54), pt(0.50, 0.53), pt(1.0, 0.55)], kind: .arterial),
            RoadVector(points: [pt(0.46, 0.09), pt(0.46, 0.53), pt(0.47, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.20, 0.40), pt(0.20, 0.56)], kind: .road),
            RoadVector(points: [pt(0.84, 0.12), pt(0.84, 0.72)], kind: .road),
            RoadVector(points: [pt(0.0, 0.86), pt(0.50, 0.86), pt(0.68, 0.86)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.10), pt(0.50, 0.09), pt(0.98, 0.12)],
            [pt(0.02, 0.54), pt(0.50, 0.53), pt(0.98, 0.55)],
            [pt(0.46, 0.11), pt(0.47, 0.96)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("apt_mid", 18), ("apt_high", 14), ("villa", 14), ("conv24", 12),
            ("pcbang", 11), ("gukbap", 12), ("motel", 8), ("office_tower", 10),
            ("bank", 6), ("sauna", 6), ("gas", 5), ("market_stall", 7)
        ],
        parkTrees: ["tree_ginkgo", "tree_cherry", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.68, y: 0.72, scale: 0.98, sortY: 0.72, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.46, y: 0.10, scale: 0.94, sortY: 0.10, minLOD: .lod0Macro),
            TileInstance(tileKey: "neon_sign_tower", x: 0.58, y: 0.50, scale: 0.88, sortY: 0.50, minLOD: .lod1Tactical),
            TileInstance(tileKey: "police_hq", x: 0.40, y: 0.64, scale: 0.88, sortY: 0.64, minLOD: .lod0Macro)
        ]
    ))

    // 23. Gwangju Finale (All-Gwangju Grand Finale — Gwangjucheon + Mudeungsan + hero_acc_plaza)
    list.append(DistrictRecipe(
        id: "gwangju_finale",
        province: "광주광역시",
        district: "광역 전역",
        displayName: "광주 전역 총력전·무등산·ACC",
        biome: .historicMarket,
        timeOfDay: "storm_lantern",
        boundsMeters: 2600,
        seed: 9015,
        polygons: [
            // Gwangjucheon curving diagonally across the city
            GeoPolygon(points: [pt(0.0, 0.34), pt(0.28, 0.46), pt(0.48, 0.66), pt(0.68, 0.82), pt(0.76, 1.0),
                                pt(0.66, 1.0), pt(0.58, 0.86), pt(0.40, 0.70), pt(0.22, 0.52), pt(0.0, 0.42)], kind: .water),
            // Mudeungsan grand mountain park (east)
            GeoPolygon(points: ellipsePoly(cx: 0.88, cy: 0.62, rx: 0.13, ry: 0.27, segments: 18, wobble: 0.12, seed: 919), kind: .park),
            // ACC / May 18 Democracy Square plaza
            GeoPolygon(points: [pt(0.44, 0.42), pt(0.62, 0.42), pt(0.62, 0.58), pt(0.44, 0.58)], kind: .plaza),
            // Sangmu / Jungoe park balance (NW)
            GeoPolygon(points: ellipsePoly(cx: 0.20, cy: 0.18, rx: 0.11, ry: 0.09, segments: 14, wobble: 0.10, seed: 920), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.12), pt(0.50, 0.12), pt(1.0, 0.14)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.50), pt(0.44, 0.50), pt(0.62, 0.50), pt(0.76, 0.48)], kind: .arterial),
            RoadVector(points: [pt(0.32, 0.0), pt(0.32, 0.52), pt(0.32, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.66, 0.0), pt(0.66, 0.42), pt(0.66, 0.78)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.76), pt(0.46, 0.76), pt(0.72, 0.76)], kind: .road),
            RoadVector(points: [pt(0.54, 0.0), pt(0.54, 0.36)], kind: .rail)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "gwangju_finale_acc_plaza",
                tileKey: "hero_acc_plaza",
                name: "국립아시아문화전당",
                x: 0.53, y: 0.50, scale: 1.20,
                animationKind: .lanternGlow
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.12), pt(0.50, 0.12), pt(0.98, 0.14)],
            [pt(0.02, 0.50), pt(0.44, 0.50)],
            [pt(0.32, 0.03), pt(0.32, 0.96)],
            [pt(0.66, 0.03), pt(0.66, 0.76)]
        ],
        targetBuildings: 215,
        buildingWeights: [
            ("gukbap", 13), ("hanok_small", 11), ("market_stall", 11), ("apt_high", 13),
            ("apt_mid", 14), ("office_tower", 12), ("villa", 12), ("conv24", 10),
            ("bank", 6), ("motel", 7), ("subway", 5), ("police_hq", 4)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.54, y: 0.28, scale: 0.98, sortY: 0.28, minLOD: .lod0Macro),
            TileInstance(tileKey: "hanok_gate", x: 0.44, y: 0.74, scale: 0.94, sortY: 0.74, minLOD: .lod0Macro),
            TileInstance(tileKey: "stone_pagoda", x: 0.72, y: 0.34, scale: 0.90, sortY: 0.34, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.32, y: 0.12, scale: 0.94, sortY: 0.12, minLOD: .lod0Macro)
        ]
    ))

    // MARK: 인천광역시 (5)

    // 24. Incheon Jung-gu (Open Port Gaehangjang, Chinatown, Wolmido Sea West + Lighthouse + Harbor Crane)
    list.append(DistrictRecipe(
        id: "incheon_junggu",
        province: "인천광역시",
        district: "중구",
        displayName: "중구 개항장·차이나타운·월미도",
        biome: .harborCoast,
        timeOfDay: "foggy_harbor",
        boundsMeters: 1650,
        seed: 9016,
        polygons: [
            // Yellow Sea & Incheon Port west edge
            GeoPolygon(points: [pt(0.0, 0.0), pt(0.28, 0.0), pt(0.24, 0.26), pt(0.32, 0.52), pt(0.26, 0.80), pt(0.34, 1.0),
                                pt(0.0, 1.0)], kind: .sea),
            // Wolmido Island Park (protruding in west sea)
            GeoPolygon(points: ellipsePoly(cx: 0.14, cy: 0.42, rx: 0.08, ry: 0.10, segments: 14, wobble: 0.12, seed: 921), kind: .park),
            // Jayu Park (Freedom Park)
            GeoPolygon(points: ellipsePoly(cx: 0.56, cy: 0.36, rx: 0.10, ry: 0.09, segments: 14, wobble: 0.09, seed: 922), kind: .park),
            // Chinatown & Gaehangjang plaza
            GeoPolygon(points: [pt(0.38, 0.22), pt(0.54, 0.22), pt(0.54, 0.34), pt(0.38, 0.34)], kind: .plaza)
        ],
        roads: [
            // Wolmi bridge road connecting island to mainland
            RoadVector(points: [pt(0.14, 0.42), pt(0.32, 0.42), pt(0.68, 0.44), pt(1.0, 0.42)], kind: .arterial),
            // Gyeongin Rail terminating at Incheon Station
            RoadVector(points: [pt(0.36, 0.28), pt(0.62, 0.24), pt(1.0, 0.22)], kind: .rail),
            // Incheon waterfront harbor road
            RoadVector(points: [pt(0.31, 0.0), pt(0.32, 0.52), pt(0.35, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.72, 0.0), pt(0.72, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.33, 0.72), pt(0.72, 0.72), pt(1.0, 0.74)], kind: .road),
            RoadVector(points: [pt(0.42, 0.28), pt(0.52, 0.28)], kind: .alley)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.14, 0.42), pt(0.68, 0.44), pt(0.98, 0.42)],
            [pt(0.31, 0.03), pt(0.32, 0.52), pt(0.35, 0.97)],
            [pt(0.72, 0.03), pt(0.72, 0.97)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("warehouse_port", 16), ("container_stack", 14), ("harbor_crane", 7),
            ("market_stall", 12), ("gukbap", 12), ("hanok_small", 8), ("conv24", 10),
            ("motel", 8), ("villa", 11), ("bank", 7), ("office_tower", 9), ("sauna", 6)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.16, y: 0.48, scale: 0.94, sortY: 0.48, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.30, y: 0.64, scale: 0.98, sortY: 0.64, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.31, y: 0.84, scale: 0.96, sortY: 0.84, minLOD: .lod0Macro),
            TileInstance(tileKey: "old_station", x: 0.39, y: 0.26, scale: 0.96, sortY: 0.26, minLOD: .lod0Macro),
            TileInstance(tileKey: "hanok_gate", x: 0.46, y: 0.28, scale: 0.92, sortY: 0.28, minLOD: .lod0Macro)
        ]
    ))

    // 25. Incheon Michuhol-gu (Juan Station + Munhak Stadium + Yonghyeon Market)
    list.append(DistrictRecipe(
        id: "incheon_michuhol",
        province: "인천광역시",
        district: "미추홀구",
        displayName: "미추홀구 주안역·문학경기장",
        biome: .metroDowntown,
        timeOfDay: "midnight_rain",
        boundsMeters: 1650,
        seed: 9017,
        polygons: [
            // Munhak Stadium plaza (south-east)
            GeoPolygon(points: ellipsePoly(cx: 0.72, cy: 0.74, rx: 0.13, ry: 0.10, segments: 16, wobble: 0.03, seed: 923), kind: .plaza),
            // Munhak / Subong Park
            GeoPolygon(points: ellipsePoly(cx: 0.26, cy: 0.46, rx: 0.11, ry: 0.10, segments: 14, wobble: 0.10, seed: 924), kind: .park),
            // Yonghyeon Market square
            GeoPolygon(points: [pt(0.14, 0.66), pt(0.30, 0.66), pt(0.30, 0.80), pt(0.14, 0.80)], kind: .plaza)
        ],
        roads: [
            // Gyeongin Rail (Juan Station north)
            RoadVector(points: [pt(0.0, 0.24), pt(0.50, 0.22), pt(1.0, 0.24)], kind: .rail),
            // Gyeongin Expressway
            RoadVector(points: [pt(0.0, 0.36), pt(0.52, 0.36), pt(1.0, 0.35)], kind: .highway),
            RoadVector(points: [pt(0.48, 0.0), pt(0.48, 0.56), pt(0.48, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.60), pt(0.50, 0.60), pt(1.0, 0.58)], kind: .arterial),
            RoadVector(points: [pt(0.76, 0.0), pt(0.76, 0.60)], kind: .road),
            RoadVector(points: [pt(0.14, 0.73), pt(0.30, 0.73)], kind: .alley)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.36), pt(0.52, 0.36), pt(0.98, 0.35)],
            [pt(0.02, 0.60), pt(0.50, 0.60), pt(0.98, 0.58)],
            [pt(0.48, 0.03), pt(0.48, 0.97)]
        ],
        targetBuildings: 210,
        buildingWeights: [
            ("apt_mid", 16), ("apt_high", 13), ("villa", 15), ("gukbap", 12),
            ("market_stall", 12), ("conv24", 12), ("pcbang", 10), ("motel", 10),
            ("sauna", 7), ("office_tower", 9), ("subway", 6), ("gas", 5)
        ],
        parkTrees: ["tree_ginkgo", "tree_cherry", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.50, y: 0.22, scale: 0.96, sortY: 0.22, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.44, y: 0.28, scale: 0.84, sortY: 0.28, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.48, y: 0.36, scale: 0.94, sortY: 0.36, minLOD: .lod0Macro),
            TileInstance(tileKey: "market_stall", x: 0.20, y: 0.71, scale: 0.82, sortY: 0.71, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.25, y: 0.76, scale: 0.82, sortY: 0.76, minLOD: .lod1Tactical)
        ]
    ))

    // 26. Incheon Bupyeong-gu (Bupyeong Station + Underground Arcade + Bupyeong Industrial Complex)
    list.append(DistrictRecipe(
        id: "incheon_bupyeong",
        province: "인천광역시",
        district: "부평구",
        displayName: "부평구 부평역·부평산단",
        biome: .industrialHighway,
        timeOfDay: "amber_dusk",
        boundsMeters: 1750,
        seed: 9018,
        polygons: [
            // Bupyeong Industrial Complex freight yard (west)
            GeoPolygon(points: [pt(0.08, 0.24), pt(0.36, 0.24), pt(0.36, 0.54), pt(0.08, 0.54)], kind: .plaza),
            // Bupyeong Station Theme Street plaza (east-center)
            GeoPolygon(points: [pt(0.56, 0.42), pt(0.76, 0.42), pt(0.76, 0.58), pt(0.56, 0.58)], kind: .plaza),
            // Gulpocheon canal (north-east)
            GeoPolygon(points: [pt(0.72, 0.0), pt(0.80, 0.0), pt(0.84, 0.34), pt(1.0, 0.38),
                                pt(1.0, 0.45), pt(0.78, 0.40), pt(0.72, 0.0)], kind: .water),
            // Bupyeong Park (south-west)
            GeoPolygon(points: ellipsePoly(cx: 0.26, cy: 0.80, rx: 0.12, ry: 0.09, segments: 14, wobble: 0.10, seed: 925), kind: .park)
        ],
        roads: [
            // Gyeongin Expressway
            RoadVector(points: [pt(0.0, 0.14), pt(0.50, 0.13), pt(1.0, 0.15)], kind: .highway),
            // Gyeongin Rail
            RoadVector(points: [pt(0.0, 0.58), pt(0.66, 0.56), pt(1.0, 0.58)], kind: .rail),
            RoadVector(points: [pt(0.46, 0.0), pt(0.46, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.40), pt(0.46, 0.40), pt(0.76, 0.40)], kind: .arterial),
            RoadVector(points: [pt(0.80, 0.45), pt(0.80, 1.0)], kind: .road),
            RoadVector(points: [pt(0.0, 0.78), pt(0.16, 0.78)], kind: .road),
            RoadVector(points: [pt(0.38, 0.78), pt(1.0, 0.78)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.14), pt(0.50, 0.13), pt(0.98, 0.15)],
            [pt(0.46, 0.03), pt(0.46, 0.97)],
            [pt(0.02, 0.40), pt(0.74, 0.40)]
        ],
        targetBuildings: 210,
        buildingWeights: [
            ("factory_smokestack", 17), ("warehouse_port", 15), ("container_stack", 10),
            ("ic_pillar", 6), ("gas", 8), ("apt_mid", 14), ("villa", 12),
            ("gukbap", 9), ("conv24", 10), ("pcbang", 8), ("motel", 7), ("subway", 6)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.66, y: 0.56, scale: 1.00, sortY: 0.56, minLOD: .lod0Macro),
            TileInstance(tileKey: "factory_smokestack", x: 0.18, y: 0.34, scale: 1.00, sortY: 0.34, minLOD: .lod0Macro),
            TileInstance(tileKey: "factory_smokestack", x: 0.28, y: 0.46, scale: 0.96, sortY: 0.46, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.62, y: 0.48, scale: 0.84, sortY: 0.48, minLOD: .lod0Macro),
            TileInstance(tileKey: "neon_sign_tower", x: 0.72, y: 0.48, scale: 0.90, sortY: 0.48, minLOD: .lod1Tactical)
        ]
    ))

    // 27. Incheon Yeonsu-gu (Songdo Central Park Canal + West Sea + hero_incheon_bridge)
    list.append(DistrictRecipe(
        id: "incheon_yeonsu",
        province: "인천광역시",
        district: "연수구",
        displayName: "연수구 송도센트럴파크·인천대교",
        biome: .harborCoast,
        timeOfDay: "midnight_clear",
        boundsMeters: 2100,
        seed: 9019,
        polygons: [
            // West Sea along the south-west & south coast
            GeoPolygon(points: [pt(0.0, 0.46), pt(0.22, 0.64), pt(0.46, 0.74), pt(0.76, 0.78), pt(1.0, 0.74),
                                pt(1.0, 1.0), pt(0.0, 1.0)], kind: .sea),
            // Songdo Central Park saltwater canal (sweeping horizontal strip)
            GeoPolygon(points: [pt(0.32, 0.34), pt(0.76, 0.32), pt(0.78, 0.42), pt(0.30, 0.44)], kind: .water),
            // Songdo Central Park greenery wrapping north of canal
            GeoPolygon(points: [pt(0.30, 0.24), pt(0.78, 0.24), pt(0.78, 0.33), pt(0.30, 0.34)], kind: .park),
            // Convensia / IBD plaza
            GeoPolygon(points: [pt(0.48, 0.48), pt(0.68, 0.48), pt(0.68, 0.60), pt(0.48, 0.60)], kind: .plaza)
        ],
        roads: [
            // Incheon Bridge Highway crossing over West Sea!
            RoadVector(points: [pt(0.0, 0.84), pt(0.34, 0.82), pt(0.68, 0.68), pt(1.0, 0.62)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.16), pt(0.50, 0.16), pt(1.0, 0.16)], kind: .arterial),
            RoadVector(points: [pt(0.24, 0.0), pt(0.24, 0.60)], kind: .arterial),
            RoadVector(points: [pt(0.58, 0.0), pt(0.58, 0.33)], kind: .road),
            RoadVector(points: [pt(0.58, 0.44), pt(0.58, 0.74)], kind: .road),
            RoadVector(points: [pt(0.84, 0.0), pt(0.84, 0.74)], kind: .arterial)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "incheon_bridge_yeonsu",
                tileKey: "hero_incheon_bridge",
                name: "인천대교",
                x: 0.36, y: 0.80, scale: 1.20,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.84), pt(0.34, 0.82), pt(0.68, 0.68), pt(0.98, 0.62)],
            [pt(0.02, 0.16), pt(0.50, 0.16), pt(0.98, 0.16)],
            [pt(0.84, 0.03), pt(0.84, 0.72)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("office_tower", 26), ("apt_high", 24), ("apt_mid", 14), ("bank", 8),
            ("conv24", 9), ("gukbap", 6), ("subway", 6), ("pcbang", 5),
            ("police_hq", 4), ("warehouse_port", 6)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "office_tower", x: 0.40, y: 0.50, scale: 1.04, sortY: 0.50, minLOD: .lod0Macro),
            TileInstance(tileKey: "office_tower", x: 0.74, y: 0.50, scale: 1.02, sortY: 0.50, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.44, y: 0.19, scale: 0.84, sortY: 0.19, minLOD: .lod0Macro),
            TileInstance(tileKey: "lighthouse", x: 0.22, y: 0.62, scale: 0.90, sortY: 0.62, minLOD: .lod0Macro)
        ]
    ))

    // 28. Incheon Finale (All-Incheon Grand Finale — West Sea, Incheon Port + hero_incheon_bridge)
    list.append(DistrictRecipe(
        id: "incheon_finale",
        province: "인천광역시",
        district: "광역 전역",
        displayName: "인천 전역 총력전·서해·인천대교",
        biome: .harborCoast,
        timeOfDay: "storm_harbor",
        boundsMeters: 2800,
        seed: 9020,
        polygons: [
            // Expansive Yellow Sea west & south-west (leaving dense Songdo & Incheon mainland)
            GeoPolygon(points: [pt(0.0, 0.0), pt(0.18, 0.0), pt(0.21, 0.34), pt(0.29, 0.62), pt(0.54, 0.78), pt(0.84, 0.84), pt(1.0, 0.80),
                                pt(1.0, 1.0), pt(0.0, 1.0)], kind: .sea),
            // Yeongjongdo Island silhouette in the far NW sea
            GeoPolygon(points: ellipsePoly(cx: 0.10, cy: 0.22, rx: 0.07, ry: 0.11, segments: 14, wobble: 0.12, seed: 926), kind: .park),
            // Songdo Central Park inner canal
            GeoPolygon(points: [pt(0.54, 0.56), pt(0.84, 0.56), pt(0.84, 0.63), pt(0.54, 0.63)], kind: .water),
            // Incheon Grand Park (east)
            GeoPolygon(points: ellipsePoly(cx: 0.88, cy: 0.26, rx: 0.09, ry: 0.11, segments: 14, wobble: 0.10, seed: 927), kind: .park)
        ],
        roads: [
            // Incheon Bridge crossing Yellow Sea to Yeongjongdo / Songdo
            RoadVector(points: [pt(0.0, 0.76), pt(0.34, 0.78), pt(0.68, 0.66), pt(1.0, 0.66)], kind: .highway),
            // Gyeongin Expressway
            RoadVector(points: [pt(0.30, 0.22), pt(0.66, 0.22), pt(1.0, 0.20)], kind: .highway),
            // Gyeongin Rail
            RoadVector(points: [pt(0.30, 0.36), pt(0.64, 0.36), pt(1.0, 0.34)], kind: .rail),
            RoadVector(points: [pt(0.52, 0.0), pt(0.52, 0.66)], kind: .arterial),
            RoadVector(points: [pt(0.76, 0.0), pt(0.76, 0.76)], kind: .arterial)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "incheon_finale_bridge",
                tileKey: "hero_incheon_bridge",
                name: "인천대교",
                x: 0.36, y: 0.78, scale: 1.22,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.76), pt(0.36, 0.78), pt(0.68, 0.66), pt(0.98, 0.66)],
            [pt(0.32, 0.22), pt(0.66, 0.22), pt(0.98, 0.20)],
            [pt(0.52, 0.03), pt(0.52, 0.64)]
        ],
        targetBuildings: 215,
        buildingWeights: [
            ("office_tower", 18), ("apt_high", 18), ("warehouse_port", 12), ("container_stack", 10),
            ("harbor_crane", 7), ("factory_smokestack", 8), ("apt_mid", 12), ("conv24", 9),
            ("gukbap", 8), ("market_stall", 7), ("bank", 6), ("subway", 5)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.21, y: 0.38, scale: 0.94, sortY: 0.38, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.26, y: 0.50, scale: 0.96, sortY: 0.50, minLOD: .lod0Macro),
            TileInstance(tileKey: "old_station", x: 0.60, y: 0.36, scale: 0.96, sortY: 0.36, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.52, y: 0.22, scale: 0.95, sortY: 0.22, minLOD: .lod0Macro)
        ]
    ))

    // MARK: 서울특별시 (6)

    // 29. Seoul Jongno-gu (Gwanghwamun, Bukchon Hanok, Cheonggyecheon Water Strip + hanok_gate + stone_pagoda)
    list.append(DistrictRecipe(
        id: "seoul_jongno",
        province: "서울특별시",
        district: "종로구",
        displayName: "종로구 광화문·북촌·청계천",
        biome: .historicMarket,
        timeOfDay: "midnight_lantern",
        boundsMeters: 1650,
        seed: 9021,
        polygons: [
            // Cheonggyecheon stream running east-west in the south
            GeoPolygon(points: [pt(0.0, 0.72), pt(0.32, 0.74), pt(0.68, 0.71), pt(1.0, 0.73),
                                pt(1.0, 0.79), pt(0.68, 0.77), pt(0.32, 0.80), pt(0.0, 0.78)], kind: .water),
            // Gyeongbokgung / Gwanghwamun Square plaza
            GeoPolygon(points: [pt(0.28, 0.28), pt(0.46, 0.28), pt(0.46, 0.68), pt(0.28, 0.68)], kind: .plaza),
            // Changdeokgung / Bugaksan green belt (north & east)
            GeoPolygon(points: ellipsePoly(cx: 0.68, cy: 0.22, rx: 0.16, ry: 0.11, segments: 16, wobble: 0.10, seed: 928), kind: .park),
            GeoPolygon(points: ellipsePoly(cx: 0.16, cy: 0.18, rx: 0.12, ry: 0.10, segments: 14, wobble: 0.10, seed: 929), kind: .park)
        ],
        roads: [
            // Sejong-daero monumental axis
            RoadVector(points: [pt(0.37, 0.0), pt(0.37, 0.28), pt(0.37, 0.68), pt(0.37, 1.0)], kind: .arterial),
            // Jong-ro E-W arterial
            RoadVector(points: [pt(0.0, 0.60), pt(0.46, 0.60), pt(1.0, 0.59)], kind: .arterial),
            // Yulgok-ro
            RoadVector(points: [pt(0.0, 0.36), pt(0.46, 0.37), pt(1.0, 0.35)], kind: .arterial),
            // Bukchon & Insadong alleys
            RoadVector(points: [pt(0.56, 0.28), pt(0.56, 0.68)], kind: .alley),
            RoadVector(points: [pt(0.64, 0.35), pt(0.64, 0.71)], kind: .alley),
            RoadVector(points: [pt(0.84, 0.0), pt(0.84, 1.0)], kind: .road),
            RoadVector(points: [pt(0.14, 0.36), pt(0.14, 1.0)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.37, 0.02), pt(0.37, 0.98)],
            [pt(0.02, 0.60), pt(0.98, 0.59)],
            [pt(0.02, 0.36), pt(0.98, 0.35)]
        ],
        targetBuildings: 210,
        buildingWeights: [
            ("hanok_small", 18), ("office_tower", 15), ("gukbap", 12), ("market_stall", 12),
            ("bank", 9), ("conv24", 10), ("villa", 10), ("sauna", 6),
            ("motel", 6), ("pcbang", 6), ("subway", 6), ("police_hq", 5)
        ],
        parkTrees: ["tree_ginkgo", "tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "hanok_gate", x: 0.37, y: 0.33, scale: 1.04, sortY: 0.33, minLOD: .lod0Macro),
            TileInstance(tileKey: "stone_pagoda", x: 0.72, y: 0.53, scale: 0.96, sortY: 0.53, minLOD: .lod0Macro),
            TileInstance(tileKey: "hanok_gate", x: 0.58, y: 0.31, scale: 0.90, sortY: 0.31, minLOD: .lod0Macro),
            TileInstance(tileKey: "police_hq", x: 0.22, y: 0.50, scale: 0.92, sortY: 0.50, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.42, y: 0.66, scale: 0.84, sortY: 0.66, minLOD: .lod0Macro)
        ]
    ))

    // 30. Seoul Yongsan-gu (Namsan Park + Itaewon + Yongsan Station + Han River South + hero_namsan_tower)
    list.append(DistrictRecipe(
        id: "seoul_yongsan",
        province: "서울특별시",
        district: "용산구",
        displayName: "용산구 남산·이태원·용산역",
        biome: .metroDowntown,
        timeOfDay: "midnight_neon",
        boundsMeters: 1850,
        seed: 9022,
        polygons: [
            // Namsan Mountain Park (north-center)
            GeoPolygon(points: ellipsePoly(cx: 0.54, cy: 0.22, rx: 0.22, ry: 0.15, segments: 20, wobble: 0.08, seed: 930), kind: .park),
            // Han River along south border
            GeoPolygon(points: [pt(0.0, 0.80), pt(0.32, 0.82), pt(0.68, 0.77), pt(1.0, 0.81),
                                pt(1.0, 1.0), pt(0.0, 1.0)], kind: .water),
            // Yongsan Station / I'Park plaza
            GeoPolygon(points: [pt(0.14, 0.50), pt(0.32, 0.50), pt(0.32, 0.64), pt(0.14, 0.64)], kind: .plaza)
        ],
        roads: [
            // Hangang-daero N-S axis
            RoadVector(points: [pt(0.28, 0.0), pt(0.28, 0.56), pt(0.30, 0.96)], kind: .arterial),
            // Itaewon-ro
            RoadVector(points: [pt(0.28, 0.44), pt(0.64, 0.42), pt(1.0, 0.40)], kind: .arterial),
            // Gangbyeonbuk-ro riverfront highway
            RoadVector(points: [pt(0.0, 0.76), pt(0.50, 0.75), pt(1.0, 0.73)], kind: .highway),
            // Gyeongbu KTX rail corridor into Yongsan Station
            RoadVector(points: [pt(0.18, 0.0), pt(0.20, 0.56), pt(0.08, 0.80)], kind: .rail),
            RoadVector(points: [pt(0.68, 0.34), pt(0.68, 0.75)], kind: .road),
            RoadVector(points: [pt(0.56, 0.43), pt(0.76, 0.43)], kind: .alley)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "yongsan_namsan_tower",
                tileKey: "hero_namsan_tower",
                name: "N서울타워 (남산타워)",
                x: 0.54, y: 0.22, scale: 1.20,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.76), pt(0.50, 0.75), pt(0.98, 0.73)],
            [pt(0.28, 0.03), pt(0.30, 0.94)],
            [pt(0.29, 0.44), pt(0.64, 0.42), pt(0.98, 0.40)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("office_tower", 18), ("apt_high", 18), ("apt_mid", 14), ("villa", 12),
            ("conv24", 10), ("gukbap", 9), ("motel", 8), ("pcbang", 7),
            ("bank", 7), ("subway", 6), ("police_hq", 4)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.22, y: 0.56, scale: 1.02, sortY: 0.56, minLOD: .lod0Macro),
            TileInstance(tileKey: "neon_sign_tower", x: 0.64, y: 0.45, scale: 0.92, sortY: 0.45, minLOD: .lod1Tactical),
            TileInstance(tileKey: "subway", x: 0.58, y: 0.46, scale: 0.84, sortY: 0.46, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.30, y: 0.75, scale: 0.95, sortY: 0.75, minLOD: .lod0Macro)
        ]
    ))

    // 31. Seoul Mapo-gu (Hongdae, Yeonnam, Hapjeong + Han River South Shore + World Cup Park)
    list.append(DistrictRecipe(
        id: "seoul_mapo",
        province: "서울특별시",
        district: "마포구",
        displayName: "마포구 홍대·연남·월드컵공원",
        biome: .metroDowntown,
        timeOfDay: "midnight_rain",
        boundsMeters: 1850,
        seed: 9023,
        polygons: [
            // Han River south shore
            GeoPolygon(points: [pt(0.0, 0.74), pt(0.28, 0.78), pt(0.60, 0.75), pt(1.0, 0.80),
                                pt(1.0, 1.0), pt(0.0, 1.0)], kind: .water),
            // World Cup Park (west)
            GeoPolygon(points: ellipsePoly(cx: 0.16, cy: 0.42, rx: 0.12, ry: 0.16, segments: 16, wobble: 0.11, seed: 931), kind: .park),
            // Yeontral Park (Gyeongui Line forest strip)
            GeoPolygon(points: [pt(0.46, 0.24), pt(0.76, 0.24), pt(0.76, 0.30), pt(0.46, 0.30)], kind: .park),
            // Hongdae Club / Festival plaza
            GeoPolygon(points: [pt(0.56, 0.42), pt(0.74, 0.42), pt(0.74, 0.56), pt(0.56, 0.56)], kind: .plaza)
        ],
        roads: [
            // Yanghwa-ro (Hapjeong -> Hongdae -> Sinchon)
            RoadVector(points: [pt(0.38, 0.96), pt(0.46, 0.54), pt(0.76, 0.36), pt(1.0, 0.34)], kind: .arterial),
            // Gangbyeonbuk-ro riverfront highway
            RoadVector(points: [pt(0.0, 0.70), pt(0.48, 0.72), pt(1.0, 0.75)], kind: .highway),
            // Airport Railroad / Gyeongui line
            RoadVector(points: [pt(0.0, 0.22), pt(0.48, 0.28), pt(1.0, 0.26)], kind: .rail),
            RoadVector(points: [pt(0.34, 0.0), pt(0.34, 0.72)], kind: .arterial),
            RoadVector(points: [pt(0.84, 0.0), pt(0.84, 0.76)], kind: .road),
            // Hongdae alleys
            RoadVector(points: [pt(0.56, 0.49), pt(0.74, 0.49)], kind: .alley),
            RoadVector(points: [pt(0.65, 0.42), pt(0.65, 0.56)], kind: .alley)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.70), pt(0.48, 0.72), pt(0.98, 0.75)],
            [pt(0.38, 0.94), pt(0.46, 0.54), pt(0.76, 0.36), pt(0.98, 0.34)],
            [pt(0.34, 0.03), pt(0.34, 0.70)]
        ],
        targetBuildings: 210,
        buildingWeights: [
            ("pcbang", 14), ("conv24", 13), ("gukbap", 13), ("motel", 11),
            ("villa", 14), ("apt_mid", 14), ("apt_high", 13), ("office_tower", 13),
            ("subway", 6), ("sauna", 6), ("bank", 6), ("market_stall", 8)
        ],
        parkTrees: ["tree_cherry", "tree_ginkgo", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "subway", x: 0.62, y: 0.36, scale: 0.86, sortY: 0.36, minLOD: .lod0Macro),
            TileInstance(tileKey: "neon_sign_tower", x: 0.66, y: 0.51, scale: 0.94, sortY: 0.51, minLOD: .lod1Tactical),
            TileInstance(tileKey: "neon_sign_tower", x: 0.56, y: 0.52, scale: 0.90, sortY: 0.52, minLOD: .lod1Tactical),
            TileInstance(tileKey: "subway", x: 0.42, y: 0.58, scale: 0.84, sortY: 0.58, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.40, y: 0.71, scale: 0.94, sortY: 0.71, minLOD: .lod0Macro)
        ]
    ))

    // 32. Seoul Gangnam-gu (Teheran-ro, Gangnam Station, COEX + Han River North Edge + High-Rise Skyline)
    list.append(DistrictRecipe(
        id: "seoul_gangnam",
        province: "서울특별시",
        district: "강남구",
        displayName: "강남구 테헤란로·강남역·코엑스",
        biome: .metroDowntown,
        timeOfDay: "midnight_neon",
        boundsMeters: 1850,
        seed: 9024,
        polygons: [
            // Han River north edge
            GeoPolygon(points: [pt(0.0, 0.0), pt(1.0, 0.0), pt(1.0, 0.14), pt(0.68, 0.18), pt(0.32, 0.15), pt(0.0, 0.18)], kind: .water),
            // COEX / Samseong-dong plaza (east)
            GeoPolygon(points: [pt(0.72, 0.44), pt(0.90, 0.44), pt(0.90, 0.62), pt(0.72, 0.62)], kind: .plaza),
            // Seonjeongneung Royal Tombs park (center)
            GeoPolygon(points: ellipsePoly(cx: 0.56, cy: 0.36, rx: 0.09, ry: 0.08, segments: 14, wobble: 0.08, seed: 932), kind: .tumuli)
        ],
        roads: [
            // Olympic-daero riverfront highway
            RoadVector(points: [pt(0.0, 0.21), pt(0.50, 0.20), pt(1.0, 0.18)], kind: .highway),
            // Teheran-ro skyscraper canyon axis
            RoadVector(points: [pt(0.0, 0.54), pt(0.50, 0.54), pt(1.0, 0.53)], kind: .arterial),
            // Gangnam-daero N-S axis
            RoadVector(points: [pt(0.22, 0.14), pt(0.22, 1.0)], kind: .arterial),
            // Yeongdong-daero N-S axis (COEX)
            RoadVector(points: [pt(0.76, 0.16), pt(0.76, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.46, 0.20), pt(0.46, 1.0)], kind: .road),
            RoadVector(points: [pt(0.0, 0.80), pt(0.50, 0.80), pt(1.0, 0.79)], kind: .arterial)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.21), pt(0.50, 0.20), pt(0.98, 0.18)],
            [pt(0.02, 0.54), pt(0.50, 0.54), pt(0.98, 0.53)],
            [pt(0.22, 0.15), pt(0.22, 0.98)],
            [pt(0.76, 0.17), pt(0.76, 0.98)]
        ],
        targetBuildings: 215,
        buildingWeights: [
            ("office_tower", 30), ("apt_high", 22), ("bank", 11), ("apt_mid", 10),
            ("conv24", 9), ("pcbang", 6), ("gukbap", 7), ("subway", 6),
            ("police_hq", 4), ("motel", 5)
        ],
        parkTrees: ["tree_ginkgo", "tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "office_tower", x: 0.32, y: 0.50, scale: 1.06, sortY: 0.50, minLOD: .lod0Macro),
            TileInstance(tileKey: "office_tower", x: 0.64, y: 0.50, scale: 1.06, sortY: 0.50, minLOD: .lod0Macro),
            TileInstance(tileKey: "office_tower", x: 0.82, y: 0.42, scale: 1.08, sortY: 0.42, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.26, y: 0.59, scale: 0.86, sortY: 0.59, minLOD: .lod0Macro),
            TileInstance(tileKey: "neon_sign_tower", x: 0.17, y: 0.58, scale: 0.94, sortY: 0.58, minLOD: .lod1Tactical),
            TileInstance(tileKey: "bank", x: 0.35, y: 0.60, scale: 0.94, sortY: 0.60, minLOD: .lod0Macro)
        ]
    ))

    // 33. Seoul Songpa-gu (Seokchon Lake + Olympic Park + Han River North Edge + High-Rise Tower Cluster)
    list.append(DistrictRecipe(
        id: "seoul_songpa",
        province: "서울특별시",
        district: "송파구",
        displayName: "송파구 석촌호수·올림픽공원",
        biome: .metroDowntown,
        timeOfDay: "midnight_clear",
        boundsMeters: 1900,
        seed: 9025,
        polygons: [
            // Han River north edge
            GeoPolygon(points: [pt(0.0, 0.0), pt(1.0, 0.0), pt(1.0, 0.14), pt(0.60, 0.16), pt(0.24, 0.13), pt(0.0, 0.17)], kind: .water),
            // Seokchon Lake (West & East lobes merged as scenic peanut lake)
            GeoPolygon(points: ellipsePoly(cx: 0.34, cy: 0.56, rx: 0.14, ry: 0.07, segments: 20, wobble: 0.07, seed: 933), kind: .water),
            // Olympic Park (expansive green east)
            GeoPolygon(points: ellipsePoly(cx: 0.78, cy: 0.50, rx: 0.16, ry: 0.20, segments: 20, wobble: 0.10, seed: 934), kind: .park),
            // Jamsil World Tower plaza north of Seokchon Lake
            GeoPolygon(points: [pt(0.28, 0.34), pt(0.46, 0.34), pt(0.46, 0.45), pt(0.28, 0.45)], kind: .plaza)
        ],
        roads: [
            // Olympic-daero riverfront highway
            RoadVector(points: [pt(0.0, 0.20), pt(0.50, 0.19), pt(1.0, 0.18)], kind: .highway),
            // Olympic-ro E-W arterial
            RoadVector(points: [pt(0.0, 0.46), pt(0.46, 0.46), pt(0.64, 0.46)], kind: .arterial),
            // Songpa-daero N-S axis
            RoadVector(points: [pt(0.46, 0.16), pt(0.46, 0.46), pt(0.52, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.16, 0.14), pt(0.16, 1.0)], kind: .road),
            RoadVector(points: [pt(0.0, 0.78), pt(0.50, 0.78), pt(1.0, 0.77)], kind: .arterial),
            RoadVector(points: [pt(0.60, 0.20), pt(0.60, 0.98)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.20), pt(0.50, 0.19), pt(0.98, 0.18)],
            [pt(0.02, 0.46), pt(0.62, 0.46)],
            [pt(0.46, 0.17), pt(0.52, 0.96)],
            [pt(0.02, 0.78), pt(0.98, 0.77)]
        ],
        targetBuildings: 210,
        buildingWeights: [
            ("apt_high", 28), ("office_tower", 22), ("apt_mid", 14), ("bank", 7),
            ("conv24", 9), ("gukbap", 7), ("subway", 6), ("pcbang", 5),
            ("police_hq", 4), ("villa", 5)
        ],
        parkTrees: ["tree_cherry", "tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "office_tower", x: 0.37, y: 0.36, scale: 1.12, sortY: 0.36, minLOD: .lod0Macro),
            TileInstance(tileKey: "office_tower", x: 0.43, y: 0.38, scale: 1.04, sortY: 0.38, minLOD: .lod0Macro),
            TileInstance(tileKey: "apt_high", x: 0.22, y: 0.32, scale: 1.04, sortY: 0.32, minLOD: .lod0Macro),
            TileInstance(tileKey: "apt_high", x: 0.24, y: 0.72, scale: 1.02, sortY: 0.72, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.50, y: 0.48, scale: 0.86, sortY: 0.48, minLOD: .lod0Macro),
            TileInstance(tileKey: "hanok_gate", x: 0.68, y: 0.46, scale: 0.92, sortY: 0.46, minLOD: .lod0Macro)
        ]
    ))

    // 34. Seoul Finale (Grand Finale — Sweeping Han River Bisecting E-W + Namsan + hero_namsan_tower + Dense Skylines)
    list.append(DistrictRecipe(
        id: "seoul_finale",
        province: "서울특별시",
        district: "광역 전역",
        displayName: "서울 전역 그랜드 피날레·한강·남산",
        biome: .metroDowntown,
        timeOfDay: "storm_midnight",
        boundsMeters: 3200,
        seed: 9026,
        polygons: [
            // Iconic sweeping Han River bisecting the entire Seoul map east-west
            GeoPolygon(points: [
                pt(0.0, 0.50), pt(0.18, 0.56), pt(0.36, 0.60), pt(0.56, 0.53), pt(0.76, 0.47), pt(1.0, 0.51),
                pt(1.0, 0.62), pt(0.76, 0.58), pt(0.56, 0.64), pt(0.36, 0.71), pt(0.18, 0.67), pt(0.0, 0.61)
            ], kind: .water),
            // Namsan Park north of the river (aligned to N서울타워 node at 0.48, 0.44)
            GeoPolygon(points: ellipsePoly(cx: 0.48, cy: 0.42, rx: 0.13, ry: 0.09, segments: 18, wobble: 0.08, seed: 935), kind: .park),
            // Gwanghwamun square (north-west Gangbuk)
            GeoPolygon(points: [pt(0.30, 0.12), pt(0.40, 0.12), pt(0.40, 0.24), pt(0.30, 0.24)], kind: .plaza),
            // Olympic Park (south-east Gangnam/Songpa)
            GeoPolygon(points: ellipsePoly(cx: 0.86, cy: 0.76, rx: 0.10, ry: 0.10, segments: 14, wobble: 0.09, seed: 936), kind: .park)
        ],
        roads: [
            // Gangbyeonbuk-ro (north shore highway)
            RoadVector(points: [pt(0.0, 0.47), pt(0.36, 0.56), pt(0.76, 0.44), pt(1.0, 0.48)], kind: .highway),
            // Olympic-daero (south shore highway)
            RoadVector(points: [pt(0.0, 0.64), pt(0.36, 0.74), pt(0.76, 0.61), pt(1.0, 0.65)], kind: .highway),
            // Sejong -> Hangang-daero -> Han River bridge axis
            RoadVector(points: [pt(0.35, 0.0), pt(0.35, 0.58), pt(0.35, 1.0)], kind: .arterial),
            // Hannam / Gangnam-daero bridge axis
            RoadVector(points: [pt(0.64, 0.0), pt(0.64, 0.55), pt(0.64, 1.0)], kind: .arterial),
            // Teheran-ro skyline spine (Gangnam south)
            RoadVector(points: [pt(0.0, 0.82), pt(0.50, 0.82), pt(0.76, 0.82)], kind: .arterial),
            // Jong-ro / KTX north spine
            RoadVector(points: [pt(0.0, 0.24), pt(0.30, 0.24), pt(0.78, 0.22), pt(1.0, 0.23)], kind: .rail),
            RoadVector(points: [pt(0.18, 0.0), pt(0.18, 1.0)], kind: .road),
            RoadVector(points: [pt(0.84, 0.0), pt(0.84, 0.58)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "seoul_finale_namsan_tower",
                tileKey: "hero_namsan_tower",
                name: "N서울타워 (남산타워)",
                x: 0.48, y: 0.44, scale: 1.24,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.47), pt(0.36, 0.56), pt(0.76, 0.44), pt(0.98, 0.48)],
            [pt(0.02, 0.64), pt(0.36, 0.74), pt(0.76, 0.61), pt(0.98, 0.65)],
            [pt(0.35, 0.03), pt(0.35, 0.97)],
            [pt(0.64, 0.03), pt(0.64, 0.97)],
            [pt(0.02, 0.82), pt(0.74, 0.82)]
        ],
        targetBuildings: 215,
        buildingWeights: [
            ("office_tower", 24), ("apt_high", 20), ("apt_mid", 12), ("bank", 8),
            ("hanok_small", 7), ("conv24", 8), ("gukbap", 7), ("subway", 6),
            ("police_hq", 4), ("pcbang", 5), ("motel", 4)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "hanok_gate", x: 0.35, y: 0.17, scale: 0.98, sortY: 0.17, minLOD: .lod0Macro),
            TileInstance(tileKey: "office_tower", x: 0.56, y: 0.86, scale: 1.10, sortY: 0.86, minLOD: .lod0Macro),
            TileInstance(tileKey: "office_tower", x: 0.70, y: 0.86, scale: 1.12, sortY: 0.86, minLOD: .lod0Macro),
            TileInstance(tileKey: "old_station", x: 0.24, y: 0.34, scale: 0.96, sortY: 0.34, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.35, y: 0.49, scale: 0.95, sortY: 0.49, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.64, y: 0.63, scale: 0.95, sortY: 0.63, minLOD: .lod0Macro)
        ]
    ))

    return list
}
