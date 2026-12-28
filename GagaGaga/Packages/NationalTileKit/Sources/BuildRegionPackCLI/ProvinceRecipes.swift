import Foundation
import NationalTileKit

// MARK: - 33 Curated Province & Regional City Recipes (Total 67 Packs with Legacy 8 + Metro 26)

func provinceRecipes() -> [DistrictRecipe] {
    var list: [DistrictRecipe] = []

    // MARK: - 경상북도 (3 new + existing gyeongju_hwangridan = 4)

    // 35. Andong (Nakdong River + Wolyeonggyo Bridge + Hahoe Hanok Village)
    list.append(DistrictRecipe(
        id: "gb_andong",
        province: "경상북도",
        district: "안동시",
        displayName: "안동 하회마을·월영교·낙동강",
        biome: .historicMarket,
        timeOfDay: "lantern_mist",
        boundsMeters: 1750,
        seed: 10001,
        polygons: [
            // Sweeping Nakdong River loop encircling Hahoe peninsula
            GeoPolygon(points: [
                pt(0.0, 0.56), pt(0.22, 0.48), pt(0.46, 0.52), pt(0.68, 0.42), pt(0.88, 0.30), pt(1.0, 0.34),
                pt(1.0, 0.47), pt(0.86, 0.44), pt(0.68, 0.56), pt(0.46, 0.66), pt(0.22, 0.62), pt(0.0, 0.69)
            ], kind: .water),
            // Buyongdae cliff pine forest across the river
            GeoPolygon(points: ellipsePoly(cx: 0.78, cy: 0.20, rx: 0.14, ry: 0.09, segments: 16, wobble: 0.10, seed: 1001), kind: .park),
            // Andong traditional market plaza
            GeoPolygon(points: [pt(0.20, 0.18), pt(0.38, 0.18), pt(0.38, 0.32), pt(0.20, 0.32)], kind: .plaza),
            // Hahoe village riverside green park
            GeoPolygon(points: ellipsePoly(cx: 0.32, cy: 0.80, rx: 0.13, ry: 0.09, segments: 16, wobble: 0.09, seed: 1002), kind: .park)
        ],
        roads: [
            // Wolyeonggyo pedestrian/bridge crossing over Nakdong River
            RoadVector(points: [pt(0.54, 0.0), pt(0.54, 0.52), pt(0.55, 1.0)], kind: .arterial),
            // Andong downtown E-W road north of river
            RoadVector(points: [pt(0.0, 0.25), pt(0.54, 0.25), pt(1.0, 0.23)], kind: .arterial),
            // Jungang rail corridor
            RoadVector(points: [pt(0.0, 0.12), pt(0.48, 0.11), pt(1.0, 0.13)], kind: .rail),
            // Hahoe riverside loop
            RoadVector(points: [pt(0.0, 0.75), pt(0.55, 0.77), pt(1.0, 0.74)], kind: .road),
            RoadVector(points: [pt(0.26, 0.0), pt(0.26, 0.48), pt(0.24, 1.0)], kind: .road),
            RoadVector(points: [pt(0.20, 0.25), pt(0.38, 0.25)], kind: .alley)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.25), pt(0.54, 0.25), pt(0.98, 0.23)],
            [pt(0.54, 0.03), pt(0.54, 0.52), pt(0.55, 0.97)],
            [pt(0.02, 0.75), pt(0.55, 0.77), pt(0.98, 0.74)]
        ],
        targetBuildings: 185,
        buildingWeights: [
            ("hanok_small", 30), ("hanok_gate", 10), ("gukbap", 15), ("market_stall", 12),
            ("stone_pagoda", 4), ("villa", 10), ("conv24", 7), ("old_station", 4),
            ("rural_watertower", 5), ("apt_mid", 6)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "hanok_gate", x: 0.29, y: 0.34, scale: 0.96, sortY: 0.34, minLOD: .lod0Macro),
            TileInstance(tileKey: "hanok_gate", x: 0.46, y: 0.72, scale: 0.92, sortY: 0.72, minLOD: .lod0Macro),
            TileInstance(tileKey: "stone_pagoda", x: 0.68, y: 0.70, scale: 0.92, sortY: 0.70, minLOD: .lod0Macro),
            TileInstance(tileKey: "old_station", x: 0.14, y: 0.15, scale: 0.94, sortY: 0.15, minLOD: .lod0Macro),
            TileInstance(tileKey: "market_stall", x: 0.25, y: 0.22, scale: 0.80, sortY: 0.22, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.33, y: 0.22, scale: 0.80, sortY: 0.22, minLOD: .lod1Tactical)
        ]
    ))

    // 36. Pohang (Yeongilman Bay sea east + POSCO industrial + Homigot lighthouse)
    list.append(DistrictRecipe(
        id: "gb_pohang",
        province: "경상북도",
        district: "포항시",
        displayName: "포항 영일만·포스코·호미곶",
        biome: .harborCoast,
        timeOfDay: "ember_harbor",
        boundsMeters: 2100,
        seed: 10002,
        polygons: [
            // Yeongilman Bay & East Sea along the eastern edge
            GeoPolygon(points: [
                pt(0.70, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.68, 1.0),
                pt(0.76, 0.76), pt(0.66, 0.50), pt(0.74, 0.24)
            ], kind: .sea),
            // Hyeongsan River entering Yeongilman Bay
            GeoPolygon(points: [
                pt(0.0, 0.48), pt(0.32, 0.45), pt(0.68, 0.50),
                pt(0.67, 0.58), pt(0.30, 0.54), pt(0.0, 0.57)
            ], kind: .water),
            // Hwanho coastal pine park (NE)
            GeoPolygon(points: ellipsePoly(cx: 0.58, cy: 0.16, rx: 0.11, ry: 0.08, segments: 14, wobble: 0.10, seed: 1003), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.30), pt(0.46, 0.29), pt(0.72, 0.30)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.70), pt(0.44, 0.69), pt(0.74, 0.72)], kind: .highway),
            RoadVector(points: [pt(0.42, 0.0), pt(0.44, 0.52), pt(0.42, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.18, 0.0), pt(0.18, 1.0)], kind: .road),
            RoadVector(points: [pt(0.0, 0.84), pt(0.42, 0.85), pt(0.71, 0.86)], kind: .rail)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.30), pt(0.70, 0.30)],
            [pt(0.02, 0.70), pt(0.72, 0.72)],
            [pt(0.42, 0.03), pt(0.43, 0.97)]
        ],
        targetBuildings: 190,
        buildingWeights: [
            ("factory_smokestack", 18), ("warehouse_port", 16), ("container_stack", 14),
            ("harbor_crane", 7), ("apt_mid", 12), ("villa", 10), ("gukbap", 9),
            ("conv24", 8), ("gas", 7), ("motel", 7), ("market_stall", 6)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.73, y: 0.62, scale: 1.08, sortY: 0.62, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.67, y: 0.38, scale: 0.98, sortY: 0.38, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.71, y: 0.78, scale: 0.96, sortY: 0.78, minLOD: .lod0Macro),
            TileInstance(tileKey: "factory_smokestack", x: 0.56, y: 0.63, scale: 1.04, sortY: 0.63, minLOD: .lod0Macro),
            TileInstance(tileKey: "factory_smokestack", x: 0.61, y: 0.76, scale: 1.02, sortY: 0.76, minLOD: .lod0Macro),
            TileInstance(tileKey: "basalt_wall", x: 0.69, y: 0.20, scale: 0.84, sortY: 0.20, minLOD: .lod1Tactical)
        ]
    ))

    // 37. Gumi (Nakdong River + Mt. Geumo Park + Gumi Industrial Complex)
    list.append(DistrictRecipe(
        id: "gb_gumi",
        province: "경상북도",
        district: "구미시",
        displayName: "구미 낙동강·금오산·국가산단",
        biome: .industrialHighway,
        timeOfDay: "amber_dusk",
        boundsMeters: 1950,
        seed: 10003,
        polygons: [
            // Nakdong River bisecting north-south slightly east of center
            GeoPolygon(points: [
                pt(0.56, 0.0), pt(0.65, 0.0), pt(0.62, 0.34), pt(0.68, 0.68), pt(0.63, 1.0),
                pt(0.54, 1.0), pt(0.59, 0.68), pt(0.53, 0.34)
            ], kind: .water),
            // Geumosan Provincial Park (west)
            GeoPolygon(points: ellipsePoly(cx: 0.18, cy: 0.68, rx: 0.14, ry: 0.18, segments: 18, wobble: 0.10, seed: 1004), kind: .park),
            // Dongnak Park along eastern riverside
            GeoPolygon(points: ellipsePoly(cx: 0.76, cy: 0.56, rx: 0.07, ry: 0.16, segments: 14, wobble: 0.08, seed: 1005), kind: .park)
        ],
        roads: [
            // Gyeongbu Expressway
            RoadVector(points: [pt(0.0, 0.30), pt(0.58, 0.31), pt(1.0, 0.29)], kind: .highway),
            // Gyeongbu Rail
            RoadVector(points: [pt(0.0, 0.18), pt(0.58, 0.18), pt(1.0, 0.19)], kind: .rail),
            RoadVector(points: [pt(0.0, 0.62), pt(0.58, 0.60), pt(1.0, 0.63)], kind: .arterial),
            RoadVector(points: [pt(0.36, 0.0), pt(0.37, 0.55), pt(0.38, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.84, 0.0), pt(0.83, 1.0)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.30), pt(0.58, 0.31), pt(0.98, 0.29)],
            [pt(0.02, 0.62), pt(0.58, 0.60), pt(0.98, 0.63)],
            [pt(0.36, 0.03), pt(0.38, 0.97)]
        ],
        targetBuildings: 200,
        buildingWeights: [
            ("factory_smokestack", 18), ("warehouse_port", 16), ("container_stack", 12),
            ("ic_pillar", 6), ("apt_high", 12), ("apt_mid", 14), ("conv24", 8),
            ("gukbap", 8), ("gas", 7), ("office_tower", 7), ("rural_watertower", 5)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.31, y: 0.13, scale: 0.98, sortY: 0.13, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.36, y: 0.30, scale: 0.96, sortY: 0.30, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.83, y: 0.30, scale: 0.96, sortY: 0.30, minLOD: .lod0Macro),
            TileInstance(tileKey: "factory_smokestack", x: 0.88, y: 0.72, scale: 1.04, sortY: 0.72, minLOD: .lod0Macro)
        ]
    ))

    // MARK: - 경상남도 (4)

    // 38. Changwon (Jinhae Bay sea south + Changwon industrial + cherry blossom park)
    list.append(DistrictRecipe(
        id: "gn_changwon",
        province: "경상남도",
        district: "창원시",
        displayName: "창원 진해만·국가산단·벚꽃공원",
        biome: .industrialHighway,
        timeOfDay: "midnight_cherry",
        boundsMeters: 2050,
        seed: 10004,
        polygons: [
            // Jinhae Bay sea along the southern shoreline
            GeoPolygon(points: [
                pt(0.0, 0.76), pt(0.28, 0.79), pt(0.56, 0.73), pt(0.84, 0.78), pt(1.0, 0.74),
                pt(1.0, 1.0), pt(0.0, 1.0)
            ], kind: .sea),
            // Yeojwacheon / Yongji Cherry Blossom Park
            GeoPolygon(points: ellipsePoly(cx: 0.48, cy: 0.24, rx: 0.16, ry: 0.10, segments: 18, wobble: 0.08, seed: 1006), kind: .park),
            // Yongji Lake inside the civic park
            GeoPolygon(points: ellipsePoly(cx: 0.48, cy: 0.24, rx: 0.07, ry: 0.045, segments: 14, wobble: 0.06, seed: 1007), kind: .water),
            // Changwon Square / civic plaza
            GeoPolygon(points: [pt(0.41, 0.36), pt(0.55, 0.36), pt(0.55, 0.44), pt(0.41, 0.44)], kind: .plaza)
        ],
        roads: [
            // Changwon-daero wide planned industrial boulevard
            RoadVector(points: [pt(0.0, 0.56), pt(0.48, 0.56), pt(1.0, 0.55)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.38), pt(0.48, 0.39), pt(1.0, 0.38)], kind: .arterial),
            RoadVector(points: [pt(0.48, 0.0), pt(0.48, 0.56), pt(0.48, 0.76)], kind: .arterial),
            RoadVector(points: [pt(0.20, 0.0), pt(0.20, 0.76)], kind: .road),
            RoadVector(points: [pt(0.76, 0.0), pt(0.76, 0.76)], kind: .road),
            RoadVector(points: [pt(0.0, 0.68), pt(1.0, 0.68)], kind: .rail)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.56), pt(0.98, 0.55)],
            [pt(0.02, 0.38), pt(0.98, 0.38)],
            [pt(0.48, 0.03), pt(0.48, 0.74)]
        ],
        targetBuildings: 195,
        buildingWeights: [
            ("factory_smokestack", 15), ("warehouse_port", 14), ("container_stack", 12),
            ("apt_high", 16), ("apt_mid", 14), ("office_tower", 12), ("bank", 6),
            ("conv24", 8), ("gukbap", 7), ("ic_pillar", 5), ("police_hq", 4)
        ],
        parkTrees: ["tree_cherry", "tree_cherry", "tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "tree_cherry", x: 0.33, y: 0.32, scale: 0.84, sortY: 0.32, minLOD: .lod0Macro),
            TileInstance(tileKey: "tree_cherry", x: 0.63, y: 0.32, scale: 0.84, sortY: 0.32, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.24, y: 0.75, scale: 0.94, sortY: 0.75, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.72, y: 0.74, scale: 0.94, sortY: 0.74, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.48, y: 0.56, scale: 0.95, sortY: 0.56, minLOD: .lod0Macro)
        ]
    ))

    // 39. Jinju (Nam River + Jinju Fortress hero_suwon_hwaseong)
    list.append(DistrictRecipe(
        id: "gn_jinju",
        province: "경상남도",
        district: "진주시",
        displayName: "진주 남강·진주성·중앙시장",
        biome: .historicMarket,
        timeOfDay: "lantern_night",
        boundsMeters: 1650,
        seed: 10005,
        polygons: [
            // Nam River curving south of Jinju Fortress
            GeoPolygon(points: [
                pt(0.0, 0.58), pt(0.26, 0.50), pt(0.54, 0.54), pt(0.80, 0.44), pt(1.0, 0.48),
                pt(1.0, 0.61), pt(0.78, 0.57), pt(0.54, 0.67), pt(0.26, 0.63), pt(0.0, 0.71)
            ], kind: .water),
            // Jinjuseong Fortress riverside park
            GeoPolygon(points: ellipsePoly(cx: 0.46, cy: 0.36, rx: 0.14, ry: 0.11, segments: 18, wobble: 0.08, seed: 1008), kind: .park),
            // Jungang Market plaza
            GeoPolygon(points: [pt(0.64, 0.22), pt(0.82, 0.22), pt(0.82, 0.36), pt(0.64, 0.36)], kind: .plaza)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.26), pt(0.46, 0.24), pt(1.0, 0.26)], kind: .arterial),
            RoadVector(points: [pt(0.52, 0.0), pt(0.52, 0.55), pt(0.51, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.80), pt(0.52, 0.79), pt(1.0, 0.81)], kind: .road),
            RoadVector(points: [pt(0.22, 0.0), pt(0.23, 0.52), pt(0.22, 1.0)], kind: .road),
            RoadVector(points: [pt(0.64, 0.29), pt(0.82, 0.29)], kind: .alley)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "jinju_fortress",
                tileKey: "hero_suwon_hwaseong",
                name: "진주성 촉석루 성곽",
                x: 0.46, y: 0.36, scale: 1.18,
                animationKind: .lanternGlow
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.26), pt(0.98, 0.26)],
            [pt(0.52, 0.03), pt(0.51, 0.97)],
            [pt(0.02, 0.80), pt(0.98, 0.81)]
        ],
        targetBuildings: 185,
        buildingWeights: [
            ("hanok_small", 24), ("hanok_gate", 10), ("gukbap", 16), ("market_stall", 14),
            ("villa", 12), ("apt_mid", 10), ("conv24", 8), ("sauna", 6),
            ("stone_pagoda", 4), ("motel", 6)
        ],
        parkTrees: ["tree_ginkgo", "tree_cherry", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "hanok_gate", x: 0.62, y: 0.36, scale: 0.94, sortY: 0.36, minLOD: .lod0Macro),
            TileInstance(tileKey: "stone_pagoda", x: 0.33, y: 0.38, scale: 0.90, sortY: 0.38, minLOD: .lod0Macro),
            TileInstance(tileKey: "market_stall", x: 0.69, y: 0.26, scale: 0.82, sortY: 0.26, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.77, y: 0.32, scale: 0.82, sortY: 0.32, minLOD: .lod1Tactical)
        ]
    ))

    // 40. Tongyeong (South Sea + Dongpirang mural hill + hero_dolsan_bridge)
    list.append(DistrictRecipe(
        id: "gn_tongyeong",
        province: "경상남도",
        district: "통영시",
        displayName: "통영 동피랑·강구안·남해대교",
        biome: .harborCoast,
        timeOfDay: "harbor_fog",
        boundsMeters: 1650,
        seed: 10006,
        polygons: [
            // Tongyeong Canal / South Sea wrapping south and east
            GeoPolygon(points: [
                pt(0.0, 0.70), pt(0.28, 0.64), pt(0.56, 0.68), pt(0.82, 0.56), pt(0.88, 0.22), pt(1.0, 0.16),
                pt(1.0, 1.0), pt(0.0, 1.0)
            ], kind: .sea),
            // Dongpirang & Nammangsan headland park
            GeoPolygon(points: ellipsePoly(cx: 0.70, cy: 0.38, rx: 0.10, ry: 0.10, segments: 14, wobble: 0.10, seed: 1009), kind: .park),
            // Ganggu-an fish market plaza
            GeoPolygon(points: [pt(0.28, 0.46), pt(0.46, 0.46), pt(0.46, 0.58), pt(0.28, 0.58)], kind: .plaza)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.34), pt(0.48, 0.35), pt(0.82, 0.32)], kind: .arterial),
            RoadVector(points: [pt(0.48, 0.0), pt(0.48, 0.68), pt(0.49, 0.94)], kind: .arterial),
            RoadVector(points: [pt(0.16, 0.0), pt(0.17, 0.64)], kind: .road),
            RoadVector(points: [pt(0.28, 0.52), pt(0.46, 0.52)], kind: .alley)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "tongyeong_bridge",
                tileKey: "hero_dolsan_bridge",
                name: "통영대교",
                x: 0.48, y: 0.70, scale: 1.22,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.34), pt(0.78, 0.32)],
            [pt(0.48, 0.03), pt(0.49, 0.88)]
        ],
        targetBuildings: 175,
        buildingWeights: [
            ("warehouse_port", 16), ("market_stall", 15), ("gukbap", 14), ("villa", 14),
            ("motel", 10), ("conv24", 10), ("container_stack", 10), ("harbor_crane", 6),
            ("basalt_wall", 6), ("apt_mid", 7)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.81, y: 0.52, scale: 1.00, sortY: 0.52, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.24, y: 0.61, scale: 0.94, sortY: 0.61, minLOD: .lod0Macro),
            TileInstance(tileKey: "market_stall", x: 0.33, y: 0.49, scale: 0.82, sortY: 0.49, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.42, y: 0.55, scale: 0.82, sortY: 0.55, minLOD: .lod1Tactical)
        ]
    ))

    // 41. Geoje (Geoje coast sea + shipyard cranes + hero_dolsan_bridge)
    list.append(DistrictRecipe(
        id: "gn_geoje",
        province: "경상남도",
        district: "거제시",
        displayName: "거제 옥포조선소·거가대교 해안",
        biome: .harborCoast,
        timeOfDay: "storm_harbor",
        boundsMeters: 2050,
        seed: 10007,
        polygons: [
            // Okpo / Gohyeon coastal sea wrapping east and north-east
            GeoPolygon(points: [
                pt(0.68, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.72, 1.0),
                pt(0.78, 0.72), pt(0.66, 0.48), pt(0.74, 0.22)
            ], kind: .sea),
            // Southern sea inlet
            GeoPolygon(points: [
                pt(0.0, 0.82), pt(0.32, 0.86), pt(0.60, 0.82), pt(0.76, 0.88),
                pt(0.76, 1.0), pt(0.0, 1.0)
            ], kind: .sea),
            // Central mountain park
            GeoPolygon(points: ellipsePoly(cx: 0.26, cy: 0.32, rx: 0.13, ry: 0.12, segments: 16, wobble: 0.11, seed: 1010), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.52), pt(0.46, 0.50), pt(0.72, 0.52)], kind: .arterial),
            RoadVector(points: [pt(0.46, 0.0), pt(0.46, 0.50), pt(0.46, 0.84)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.20), pt(0.46, 0.18), pt(0.74, 0.16), pt(0.96, 0.14)], kind: .highway),
            RoadVector(points: [pt(0.20, 0.48), pt(0.20, 0.84)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "geoje_geoga_bridge",
                tileKey: "hero_dolsan_bridge",
                name: "거가·거제대교",
                x: 0.78, y: 0.17, scale: 1.22,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.52), pt(0.70, 0.52)],
            [pt(0.02, 0.20), pt(0.92, 0.14)],
            [pt(0.46, 0.03), pt(0.46, 0.82)]
        ],
        targetBuildings: 185,
        buildingWeights: [
            ("harbor_crane", 10), ("warehouse_port", 18), ("container_stack", 18),
            ("factory_smokestack", 12), ("apt_mid", 12), ("villa", 10), ("gukbap", 8),
            ("conv24", 8), ("motel", 7), ("gas", 6)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "harbor_crane", x: 0.65, y: 0.36, scale: 1.04, sortY: 0.36, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.67, y: 0.62, scale: 1.04, sortY: 0.62, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.72, y: 0.74, scale: 1.00, sortY: 0.74, minLOD: .lod0Macro),
            TileInstance(tileKey: "lighthouse", x: 0.74, y: 0.84, scale: 0.96, sortY: 0.84, minLOD: .lod0Macro)
        ]
    ))

    // MARK: - 전라남도 (4)

    // 42. Yeosu (Night Sea + hero_dolsan_bridge)
    list.append(DistrictRecipe(
        id: "jn_yeosu",
        province: "전라남도",
        district: "여수시",
        displayName: "여수 밤바다·돌산대교",
        biome: .harborCoast,
        timeOfDay: "neon_harbor",
        boundsMeters: 1750,
        seed: 10008,
        polygons: [
            // Yeosu night sea channel between mainland and Dolsan Island
            GeoPolygon(points: [
                pt(0.0, 0.54), pt(0.32, 0.48), pt(0.62, 0.52), pt(0.88, 0.44), pt(1.0, 0.46),
                pt(1.0, 0.68), pt(0.82, 0.66), pt(0.56, 0.70), pt(0.28, 0.65), pt(0.0, 0.70)
            ], kind: .sea),
            // Dolsan coastal park (south)
            GeoPolygon(points: ellipsePoly(cx: 0.74, cy: 0.82, rx: 0.14, ry: 0.09, segments: 14, wobble: 0.10, seed: 1011), kind: .park),
            // Odongdo camellia headland (east)
            GeoPolygon(points: ellipsePoly(cx: 0.86, cy: 0.24, rx: 0.09, ry: 0.08, segments: 14, wobble: 0.08, seed: 1012), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.30), pt(0.50, 0.31), pt(0.86, 0.28)], kind: .arterial),
            RoadVector(points: [pt(0.50, 0.0), pt(0.50, 0.58), pt(0.50, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.80), pt(0.50, 0.80), pt(0.92, 0.82)], kind: .road),
            RoadVector(points: [pt(0.20, 0.0), pt(0.20, 0.50)], kind: .road),
            RoadVector(points: [pt(0.22, 0.68), pt(0.22, 1.0)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "yeosu_dolsan_bridge",
                tileKey: "hero_dolsan_bridge",
                name: "여수 돌산대교",
                x: 0.50, y: 0.59, scale: 1.26,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.30), pt(0.84, 0.28)],
            [pt(0.50, 0.03), pt(0.50, 0.97)],
            [pt(0.02, 0.80), pt(0.90, 0.82)]
        ],
        targetBuildings: 185,
        buildingWeights: [
            ("motel", 13), ("gukbap", 14), ("market_stall", 12), ("warehouse_port", 12),
            ("container_stack", 10), ("conv24", 10), ("villa", 12), ("apt_mid", 10),
            ("pcbang", 6), ("basalt_wall", 6), ("neon_sign_tower", 5)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "neon_sign_tower", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.89, y: 0.34, scale: 1.02, sortY: 0.34, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.28, y: 0.45, scale: 0.94, sortY: 0.45, minLOD: .lod0Macro),
            TileInstance(tileKey: "neon_sign_tower", x: 0.38, y: 0.42, scale: 0.90, sortY: 0.42, minLOD: .lod1Tactical),
            TileInstance(tileKey: "neon_sign_tower", x: 0.62, y: 0.42, scale: 0.90, sortY: 0.42, minLOD: .lod1Tactical)
        ]
    ))

    // 43. Suncheon (Suncheon Bay wetland water + park + hanok)
    list.append(DistrictRecipe(
        id: "jn_suncheon",
        province: "전라남도",
        district: "순천시",
        displayName: "순천 순천만습지·국가정원",
        biome: .ruralStation,
        timeOfDay: "amber_reed",
        boundsMeters: 1850,
        seed: 10009,
        polygons: [
            // Suncheon Bay meandering reed wetland channels (south)
            GeoPolygon(points: [
                pt(0.10, 0.72), pt(0.32, 0.64), pt(0.56, 0.70), pt(0.82, 0.62), pt(1.0, 0.68),
                pt(1.0, 0.84), pt(0.78, 0.80), pt(0.54, 0.86), pt(0.30, 0.78), pt(0.08, 0.86)
            ], kind: .water),
            // Suncheonman National Garden park
            GeoPolygon(points: ellipsePoly(cx: 0.62, cy: 0.42, rx: 0.17, ry: 0.13, segments: 18, wobble: 0.10, seed: 1013), kind: .park),
            // Dongcheon stream feeding the bay
            GeoPolygon(points: [
                pt(0.32, 0.0), pt(0.38, 0.0), pt(0.37, 0.36), pt(0.41, 0.68),
                pt(0.34, 0.68), pt(0.30, 0.36)
            ], kind: .water)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.22), pt(0.48, 0.21), pt(1.0, 0.23)], kind: .rail),
            RoadVector(points: [pt(0.0, 0.44), pt(0.42, 0.44), pt(1.0, 0.45)], kind: .arterial),
            RoadVector(points: [pt(0.18, 0.0), pt(0.18, 0.66), pt(0.20, 1.0)], kind: .road),
            RoadVector(points: [pt(0.86, 0.0), pt(0.86, 1.0)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.44), pt(0.98, 0.45)],
            [pt(0.18, 0.03), pt(0.20, 0.97)],
            [pt(0.02, 0.22), pt(0.98, 0.23)]
        ],
        targetBuildings: 175,
        buildingWeights: [
            ("hanok_small", 24), ("hanok_gate", 8), ("villa", 14), ("gukbap", 12),
            ("rural_watertower", 10), ("conv24", 8), ("market_stall", 9), ("apt_mid", 10),
            ("old_station", 5), ("gas", 5)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.25, y: 0.16, scale: 0.98, sortY: 0.16, minLOD: .lod0Macro),
            TileInstance(tileKey: "hanok_gate", x: 0.46, y: 0.48, scale: 0.94, sortY: 0.48, minLOD: .lod0Macro),
            TileInstance(tileKey: "rural_watertower", x: 0.78, y: 0.16, scale: 0.88, sortY: 0.16, minLOD: .lod0Macro)
        ]
    ))

    // 44. Mokpo (Mokpo Port sea west + Mt. Yudal park + lighthouse)
    list.append(DistrictRecipe(
        id: "jn_mokpo",
        province: "전라남도",
        district: "목포시",
        displayName: "목포 목포항·유달산·근대역사거리",
        biome: .harborCoast,
        timeOfDay: "harbor_fog",
        boundsMeters: 1650,
        seed: 10010,
        polygons: [
            // Yellow Sea & Mokpo Port along the west and south-west edge
            GeoPolygon(points: [
                pt(0.0, 0.0), pt(0.28, 0.0), pt(0.22, 0.34), pt(0.28, 0.64), pt(0.36, 0.86), pt(0.56, 0.92),
                pt(0.56, 1.0), pt(0.0, 1.0)
            ], kind: .sea),
            // Yudal Mountain Park rising above the old port
            GeoPolygon(points: ellipsePoly(cx: 0.46, cy: 0.56, rx: 0.13, ry: 0.12, segments: 16, wobble: 0.10, seed: 1014), kind: .park),
            // Modern history plaza
            GeoPolygon(points: [pt(0.38, 0.24), pt(0.54, 0.24), pt(0.54, 0.36), pt(0.38, 0.36)], kind: .plaza)
        ],
        roads: [
            RoadVector(points: [pt(0.26, 0.30), pt(0.64, 0.30), pt(1.0, 0.31)], kind: .arterial),
            RoadVector(points: [pt(0.64, 0.0), pt(0.64, 0.60), pt(0.65, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.30, 0.72), pt(0.65, 0.74), pt(1.0, 0.72)], kind: .road),
            RoadVector(points: [pt(0.66, 0.0), pt(0.84, 0.42), pt(1.0, 0.50)], kind: .rail)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.28, 0.30), pt(0.98, 0.31)],
            [pt(0.64, 0.03), pt(0.65, 0.97)],
            [pt(0.32, 0.72), pt(0.98, 0.72)]
        ],
        targetBuildings: 180,
        buildingWeights: [
            ("warehouse_port", 16), ("container_stack", 14), ("harbor_crane", 7),
            ("gukbap", 14), ("hanok_small", 10), ("villa", 12), ("motel", 10),
            ("conv24", 9), ("market_stall", 10), ("apt_mid", 9)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.25, y: 0.56, scale: 1.08, sortY: 0.56, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.24, y: 0.22, scale: 0.96, sortY: 0.22, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.31, y: 0.78, scale: 0.96, sortY: 0.78, minLOD: .lod0Macro),
            TileInstance(tileKey: "old_station", x: 0.72, y: 0.22, scale: 0.94, sortY: 0.22, minLOD: .lod0Macro),
            TileInstance(tileKey: "basalt_wall", x: 0.38, y: 0.66, scale: 0.84, sortY: 0.66, minLOD: .lod1Tactical)
        ]
    ))

    // 45. Damyang (Juknokwon bamboo forest park + Yeongsan River + hero_dolsan_bridge)
    list.append(DistrictRecipe(
        id: "jn_damyang",
        province: "전라남도",
        district: "담양군",
        displayName: "담양 죽녹원·영산강·관방제림",
        biome: .ruralStation,
        timeOfDay: "moonlit_bamboo",
        boundsMeters: 1650,
        seed: 10011,
        polygons: [
            // Yeongsan River running diagonally across the county
            GeoPolygon(points: [
                pt(0.0, 0.42), pt(0.28, 0.48), pt(0.56, 0.44), pt(0.84, 0.54), pt(1.0, 0.50),
                pt(1.0, 0.62), pt(0.82, 0.66), pt(0.54, 0.56), pt(0.26, 0.60), pt(0.0, 0.54)
            ], kind: .water),
            // Juknokwon Bamboo Forest Park (north)
            GeoPolygon(points: ellipsePoly(cx: 0.42, cy: 0.24, rx: 0.20, ry: 0.13, segments: 18, wobble: 0.10, seed: 1015), kind: .park),
            // Metasequoia-lined park grove (south-east)
            GeoPolygon(points: ellipsePoly(cx: 0.74, cy: 0.78, rx: 0.13, ry: 0.09, segments: 14, wobble: 0.09, seed: 1016), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.50, 0.0), pt(0.50, 0.50), pt(0.50, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.74), pt(0.50, 0.74), pt(1.0, 0.76)], kind: .road),
            RoadVector(points: [pt(0.0, 0.18), pt(0.28, 0.22), pt(0.76, 0.22), pt(1.0, 0.20)], kind: .road),
            RoadVector(points: [pt(0.22, 0.48), pt(0.22, 1.0)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "damyang_yeongsan_bridge",
                tileKey: "hero_dolsan_bridge",
                name: "담양 영산강 대교",
                x: 0.50, y: 0.50, scale: 1.12,
                animationKind: .lanternGlow
            )
        ],
        trafficPaths: [
            [pt(0.50, 0.03), pt(0.50, 0.97)],
            [pt(0.02, 0.74), pt(0.98, 0.76)]
        ],
        targetBuildings: 165,
        buildingWeights: [
            ("hanok_small", 26), ("hanok_gate", 9), ("gukbap", 14), ("rural_watertower", 10),
            ("villa", 14), ("market_stall", 10), ("conv24", 8), ("old_station", 5),
            ("stone_pagoda", 4), ("gas", 5)
        ],
        parkTrees: ["tree_pine", "tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp"],
        specialPlacements: [
            TileInstance(tileKey: "hanok_gate", x: 0.42, y: 0.38, scale: 0.95, sortY: 0.38, minLOD: .lod0Macro),
            TileInstance(tileKey: "rural_watertower", x: 0.14, y: 0.68, scale: 0.88, sortY: 0.68, minLOD: .lod0Macro),
            TileInstance(tileKey: "old_station", x: 0.76, y: 0.28, scale: 0.92, sortY: 0.28, minLOD: .lod0Macro)
        ]
    ))

    // MARK: - 전북특별자치도 (3)

    // 46. Jeonju (Hanok Village + Jeonju Stream + hanok_gate + stone_pagoda)
    list.append(DistrictRecipe(
        id: "jb_jeonju",
        province: "전북특별자치도",
        district: "전주시",
        displayName: "전주 한옥마을·전주천·풍남문",
        biome: .historicMarket,
        timeOfDay: "lantern_night",
        boundsMeters: 1500,
        seed: 10012,
        polygons: [
            // Jeonjucheon stream sweeping past the southern edge of Hanok Village
            GeoPolygon(points: [
                pt(0.0, 0.72), pt(0.32, 0.66), pt(0.64, 0.72), pt(1.0, 0.64),
                pt(1.0, 0.75), pt(0.64, 0.83), pt(0.32, 0.77), pt(0.0, 0.83)
            ], kind: .water),
            // Pungnammun / Jeonju Hanok square
            GeoPolygon(points: [pt(0.36, 0.40), pt(0.56, 0.40), pt(0.56, 0.56), pt(0.36, 0.56)], kind: .plaza),
            // Omokdae hillside park (east)
            GeoPolygon(points: ellipsePoly(cx: 0.78, cy: 0.42, rx: 0.12, ry: 0.14, segments: 16, wobble: 0.09, seed: 1017), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.26), pt(0.46, 0.26), pt(1.0, 0.26)], kind: .arterial),
            RoadVector(points: [pt(0.46, 0.0), pt(0.46, 0.40), pt(0.46, 0.56), pt(0.46, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.22, 0.0), pt(0.22, 0.70)], kind: .road),
            RoadVector(points: [pt(0.68, 0.26), pt(0.68, 0.70)], kind: .road),
            RoadVector(points: [pt(0.36, 0.48), pt(0.56, 0.48)], kind: .alley),
            RoadVector(points: [pt(0.46, 0.40), pt(0.46, 0.56)], kind: .alley)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.26), pt(0.98, 0.26)],
            [pt(0.46, 0.03), pt(0.46, 0.97)]
        ],
        targetBuildings: 195,
        buildingWeights: [
            ("hanok_small", 38), ("hanok_gate", 12), ("gukbap", 15), ("market_stall", 12),
            ("stone_pagoda", 5), ("conv24", 7), ("villa", 8), ("old_station", 4)
        ],
        parkTrees: ["tree_ginkgo", "tree_cherry", "tree_pine"],
        roadsideProps: ["streetlamp"],
        specialPlacements: [
            TileInstance(tileKey: "hanok_gate", x: 0.46, y: 0.39, scale: 1.06, sortY: 0.39, minLOD: .lod0Macro),
            TileInstance(tileKey: "hanok_gate", x: 0.62, y: 0.48, scale: 0.98, sortY: 0.48, minLOD: .lod0Macro),
            TileInstance(tileKey: "stone_pagoda", x: 0.31, y: 0.48, scale: 0.98, sortY: 0.48, minLOD: .lod0Macro),
            TileInstance(tileKey: "stone_pagoda", x: 0.76, y: 0.36, scale: 0.94, sortY: 0.36, minLOD: .lod0Macro),
            TileInstance(tileKey: "market_stall", x: 0.40, y: 0.51, scale: 0.82, sortY: 0.51, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.52, y: 0.51, scale: 0.82, sortY: 0.51, minLOD: .lod1Tactical)
        ]
    ))

    // 47. Gunsan (Yellow Sea west + Gunsan Port cranes + old_station)
    list.append(DistrictRecipe(
        id: "jb_gunsan",
        province: "전북특별자치도",
        district: "군산시",
        displayName: "군산 군산항·근대문화거리",
        biome: .harborCoast,
        timeOfDay: "amber_fog",
        boundsMeters: 1850,
        seed: 10013,
        polygons: [
            // Yellow Sea & Geum River estuary along the western edge
            GeoPolygon(points: [
                pt(0.0, 0.0), pt(0.30, 0.0), pt(0.24, 0.34), pt(0.28, 0.68), pt(0.22, 1.0), pt(0.0, 1.0)
            ], kind: .sea),
            // Wolmyeong Park overlooking the port
            GeoPolygon(points: ellipsePoly(cx: 0.50, cy: 0.62, rx: 0.12, ry: 0.11, segments: 16, wobble: 0.10, seed: 1018), kind: .park),
            // Eunpa Lake (SE)
            GeoPolygon(points: ellipsePoly(cx: 0.78, cy: 0.76, rx: 0.12, ry: 0.09, segments: 16, wobble: 0.09, seed: 1019), kind: .water)
        ],
        roads: [
            RoadVector(points: [pt(0.26, 0.24), pt(0.64, 0.24), pt(1.0, 0.25)], kind: .arterial),
            RoadVector(points: [pt(0.26, 0.44), pt(0.64, 0.44), pt(1.0, 0.42)], kind: .rail),
            RoadVector(points: [pt(0.64, 0.0), pt(0.64, 0.58), pt(0.62, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.34, 0.0), pt(0.34, 1.0)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.28, 0.24), pt(0.98, 0.25)],
            [pt(0.64, 0.03), pt(0.62, 0.97)]
        ],
        targetBuildings: 185,
        buildingWeights: [
            ("warehouse_port", 18), ("container_stack", 16), ("harbor_crane", 8),
            ("factory_smokestack", 10), ("gukbap", 11), ("hanok_small", 8), ("villa", 10),
            ("conv24", 8), ("motel", 7), ("old_station", 5)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.46, y: 0.39, scale: 1.06, sortY: 0.39, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.26, y: 0.16, scale: 1.00, sortY: 0.16, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.24, y: 0.54, scale: 1.00, sortY: 0.54, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.26, y: 0.78, scale: 0.98, sortY: 0.78, minLOD: .lod0Macro),
            TileInstance(tileKey: "lighthouse", x: 0.23, y: 0.88, scale: 0.98, sortY: 0.88, minLOD: .lod0Macro)
        ]
    ))

    // 48. Iksan (Iksan rail hub + Geum River + hero_suwon_hwaseong)
    list.append(DistrictRecipe(
        id: "jb_iksan",
        province: "전북특별자치도",
        district: "익산시",
        displayName: "익산역 철도허브·금강·미륵사지",
        biome: .industrialHighway,
        timeOfDay: "amber_dusk",
        boundsMeters: 1900,
        seed: 10014,
        polygons: [
            // Geum River skirting the northern boundary
            GeoPolygon(points: [
                pt(0.0, 0.08), pt(0.32, 0.13), pt(0.68, 0.09), pt(1.0, 0.15),
                pt(1.0, 0.24), pt(0.66, 0.18), pt(0.32, 0.22), pt(0.0, 0.17)
            ], kind: .water),
            // Mireuksa Temple heritage park (east)
            GeoPolygon(points: ellipsePoly(cx: 0.76, cy: 0.42, rx: 0.14, ry: 0.12, segments: 16, wobble: 0.08, seed: 1020), kind: .park)
        ],
        roads: [
            // Honam + Jeolla Rail Junction intersecting at Iksan Station
            RoadVector(points: [pt(0.0, 0.56), pt(0.46, 0.56), pt(1.0, 0.56)], kind: .rail),
            RoadVector(points: [pt(0.46, 0.18), pt(0.46, 0.56), pt(0.46, 1.0)], kind: .rail),
            RoadVector(points: [pt(0.0, 0.36), pt(1.0, 0.36)], kind: .highway),
            RoadVector(points: [pt(0.24, 0.20), pt(0.24, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.78), pt(1.0, 0.78)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "iksan_mireuksa_wall",
                tileKey: "hero_suwon_hwaseong",
                name: "익산 미륵사지 석축",
                x: 0.76, y: 0.42, scale: 1.12,
                animationKind: .lanternGlow
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.36), pt(0.98, 0.36)],
            [pt(0.24, 0.22), pt(0.24, 0.97)],
            [pt(0.02, 0.78), pt(0.98, 0.78)]
        ],
        targetBuildings: 195,
        buildingWeights: [
            ("factory_smokestack", 14), ("warehouse_port", 16), ("container_stack", 14),
            ("apt_mid", 14), ("villa", 12), ("gukbap", 10), ("conv24", 9),
            ("ic_pillar", 6), ("gas", 7), ("stone_pagoda", 4), ("motel", 6)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.40, y: 0.51, scale: 1.08, sortY: 0.51, minLOD: .lod0Macro),
            TileInstance(tileKey: "stone_pagoda", x: 0.68, y: 0.48, scale: 0.96, sortY: 0.48, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.24, y: 0.36, scale: 0.95, sortY: 0.36, minLOD: .lod0Macro)
        ]
    ))

    // MARK: - 충청북도 (3)

    // 49. Cheongju (Musimcheon stream + Seongangil downtown + Mt. Uam park)
    list.append(DistrictRecipe(
        id: "cb_cheongju",
        province: "충청북도",
        district: "청주시",
        displayName: "청주 성안길·무심천·우암산",
        biome: .metroDowntown,
        timeOfDay: "midnight_clear",
        boundsMeters: 1650,
        seed: 10015,
        polygons: [
            // Musimcheon Stream cutting north-south through Cheongju
            GeoPolygon(points: [
                pt(0.38, 0.0), pt(0.46, 0.0), pt(0.48, 0.36), pt(0.44, 0.70), pt(0.49, 1.0),
                pt(0.40, 1.0), pt(0.36, 0.70), pt(0.39, 0.36)
            ], kind: .water),
            // Mt. Uam Park (north-east)
            GeoPolygon(points: ellipsePoly(cx: 0.80, cy: 0.26, rx: 0.14, ry: 0.13, segments: 16, wobble: 0.10, seed: 1021), kind: .park),
            // Seongangil commercial plaza
            GeoPolygon(points: [pt(0.52, 0.44), pt(0.68, 0.44), pt(0.68, 0.60), pt(0.52, 0.60)], kind: .plaza)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.32), pt(0.42, 0.32), pt(0.66, 0.32)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.66), pt(0.42, 0.66), pt(1.0, 0.66)], kind: .arterial),
            RoadVector(points: [pt(0.60, 0.0), pt(0.60, 0.44), pt(0.60, 0.60), pt(0.60, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.20, 0.0), pt(0.20, 1.0)], kind: .road),
            RoadVector(points: [pt(0.84, 0.42), pt(0.84, 1.0)], kind: .road),
            RoadVector(points: [pt(0.52, 0.52), pt(0.68, 0.52)], kind: .alley)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.66), pt(0.98, 0.66)],
            [pt(0.60, 0.03), pt(0.60, 0.97)],
            [pt(0.20, 0.03), pt(0.20, 0.97)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("office_tower", 16), ("apt_high", 15), ("apt_mid", 14), ("conv24", 11),
            ("pcbang", 10), ("gukbap", 11), ("motel", 9), ("bank", 7),
            ("villa", 11), ("police_hq", 4), ("sauna", 6)
        ],
        parkTrees: ["tree_cherry", "tree_ginkgo", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "police_hq", x: 0.50, y: 0.24, scale: 0.94, sortY: 0.24, minLOD: .lod0Macro),
            TileInstance(tileKey: "bank", x: 0.72, y: 0.52, scale: 0.94, sortY: 0.52, minLOD: .lod0Macro),
            TileInstance(tileKey: "neon_sign_tower", x: 0.56, y: 0.56, scale: 0.88, sortY: 0.56, minLOD: .lod1Tactical)
        ]
    ))

    // 50. Chungju (Chungju Lake + Tangeumdae Park + hero_seorak_cable)
    list.append(DistrictRecipe(
        id: "cb_chungju",
        province: "충청북도",
        district: "충주시",
        displayName: "충주 충주호·탄금대",
        biome: .ruralStation,
        timeOfDay: "misty_lake",
        boundsMeters: 2000,
        seed: 10016,
        polygons: [
            // Chungju Lake reservoir (east)
            GeoPolygon(points: ellipsePoly(cx: 0.72, cy: 0.44, rx: 0.18, ry: 0.22, segments: 20, wobble: 0.14, seed: 1022), kind: .water),
            // Tangeumdae lakeside pine park (west-center)
            GeoPolygon(points: ellipsePoly(cx: 0.30, cy: 0.34, rx: 0.13, ry: 0.12, segments: 16, wobble: 0.10, seed: 1023), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.72), pt(0.50, 0.74), pt(1.0, 0.72)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.20), pt(0.42, 0.22), pt(0.56, 0.16)], kind: .road),
            RoadVector(points: [pt(0.46, 0.0), pt(0.46, 0.74), pt(0.46, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.18, 0.0), pt(0.18, 1.0)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "chungju_cable_car",
                tileKey: "hero_seorak_cable",
                name: "충주호 전망 케이블카",
                x: 0.70, y: 0.24, scale: 1.18,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.72), pt(0.98, 0.72)],
            [pt(0.46, 0.03), pt(0.46, 0.97)]
        ],
        targetBuildings: 175,
        buildingWeights: [
            ("villa", 16), ("apt_mid", 14), ("gukbap", 14), ("rural_watertower", 10),
            ("hanok_small", 12), ("conv24", 9), ("motel", 8), ("market_stall", 9),
            ("gas", 6), ("old_station", 5)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.24, y: 0.64, scale: 0.94, sortY: 0.64, minLOD: .lod0Macro),
            TileInstance(tileKey: "rural_watertower", x: 0.86, y: 0.84, scale: 0.88, sortY: 0.84, minLOD: .lod0Macro),
            TileInstance(tileKey: "stone_pagoda", x: 0.32, y: 0.44, scale: 0.92, sortY: 0.44, minLOD: .lod0Macro)
        ]
    ))

    // 51. Jecheon (Uirimji Lake + Cheongpung Lake + hero_seorak_cable)
    list.append(DistrictRecipe(
        id: "cb_jecheon",
        province: "충청북도",
        district: "제천시",
        displayName: "제천 의림지·청풍호 케이블카",
        biome: .ruralStation,
        timeOfDay: "moonlit_lake",
        boundsMeters: 1950,
        seed: 10017,
        polygons: [
            // Uirimji historic reservoir (north)
            GeoPolygon(points: ellipsePoly(cx: 0.30, cy: 0.24, rx: 0.13, ry: 0.10, segments: 18, wobble: 0.08, seed: 1024), kind: .water),
            // Cheongpung Lake (south)
            GeoPolygon(points: ellipsePoly(cx: 0.68, cy: 0.72, rx: 0.20, ry: 0.14, segments: 20, wobble: 0.12, seed: 1025), kind: .water),
            // Bibongsan Park overlook
            GeoPolygon(points: ellipsePoly(cx: 0.76, cy: 0.28, rx: 0.13, ry: 0.11, segments: 16, wobble: 0.10, seed: 1026), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.48), pt(0.50, 0.48), pt(1.0, 0.46)], kind: .rail),
            RoadVector(points: [pt(0.0, 0.56), pt(0.50, 0.55), pt(1.0, 0.56)], kind: .arterial),
            RoadVector(points: [pt(0.50, 0.0), pt(0.50, 0.55), pt(0.46, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.16, 0.36), pt(0.16, 1.0)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "jecheon_cheongpung_cable",
                tileKey: "hero_seorak_cable",
                name: "청풍호반 케이블카",
                x: 0.74, y: 0.44, scale: 1.22,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.56), pt(0.98, 0.56)],
            [pt(0.50, 0.03), pt(0.46, 0.97)]
        ],
        targetBuildings: 170,
        buildingWeights: [
            ("hanok_small", 18), ("rural_watertower", 12), ("villa", 16), ("gukbap", 14),
            ("conv24", 9), ("motel", 9), ("market_stall", 10), ("apt_mid", 9),
            ("old_station", 6), ("gas", 6)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.24, y: 0.44, scale: 0.98, sortY: 0.44, minLOD: .lod0Macro),
            TileInstance(tileKey: "hanok_gate", x: 0.40, y: 0.34, scale: 0.92, sortY: 0.34, minLOD: .lod0Macro)
        ]
    ))

    // MARK: - 충청남도 (4)

    // 52. Cheonan (Cheonan Station rail + Mt. Taejo Park + downtown)
    list.append(DistrictRecipe(
        id: "cn_cheonan",
        province: "충청남도",
        district: "천안시",
        displayName: "천안 천안역·태조산·도심",
        biome: .metroDowntown,
        timeOfDay: "midnight_rain",
        boundsMeters: 1750,
        seed: 10018,
        polygons: [
            // Taejosan Park (east)
            GeoPolygon(points: ellipsePoly(cx: 0.80, cy: 0.34, rx: 0.14, ry: 0.16, segments: 18, wobble: 0.10, seed: 1027), kind: .park),
            // Cheonan Station plaza
            GeoPolygon(points: [pt(0.40, 0.44), pt(0.56, 0.44), pt(0.56, 0.56), pt(0.40, 0.56)], kind: .plaza),
            // Cheonancheon stream
            GeoPolygon(points: [
                pt(0.22, 0.0), pt(0.27, 0.0), pt(0.26, 0.50), pt(0.29, 1.0),
                pt(0.23, 1.0), pt(0.20, 0.50)
            ], kind: .water)
        ],
        roads: [
            RoadVector(points: [pt(0.46, 0.0), pt(0.46, 0.44), pt(0.46, 0.56), pt(0.46, 1.0)], kind: .rail),
            RoadVector(points: [pt(0.0, 0.50), pt(0.40, 0.50), pt(0.56, 0.50), pt(1.0, 0.50)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.24), pt(0.66, 0.24)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.78), pt(1.0, 0.78)], kind: .highway),
            RoadVector(points: [pt(0.68, 0.0), pt(0.68, 1.0)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.50), pt(0.98, 0.50)],
            [pt(0.02, 0.78), pt(0.98, 0.78)],
            [pt(0.68, 0.03), pt(0.68, 0.97)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("office_tower", 16), ("apt_high", 16), ("apt_mid", 14), ("conv24", 10),
            ("pcbang", 9), ("gukbap", 10), ("motel", 9), ("bank", 7),
            ("subway", 6), ("ic_pillar", 4), ("villa", 10)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.48, y: 0.50, scale: 1.06, sortY: 0.50, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.68, y: 0.78, scale: 0.95, sortY: 0.78, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.34, y: 0.54, scale: 0.86, sortY: 0.54, minLOD: .lod0Macro)
        ]
    ))

    // 53. Gongju (Geum River + Gongsanseong hero_suwon_hwaseong + tumuli)
    list.append(DistrictRecipe(
        id: "cn_gongju",
        province: "충청남도",
        district: "공주시",
        displayName: "공주 공산성·금강·무령왕릉",
        biome: .historicMarket,
        timeOfDay: "lantern_night",
        boundsMeters: 1650,
        seed: 10019,
        polygons: [
            // Geum River sweeping east-west north of the fortress
            GeoPolygon(points: [
                pt(0.0, 0.24), pt(0.32, 0.30), pt(0.64, 0.22), pt(1.0, 0.28),
                pt(1.0, 0.40), pt(0.64, 0.34), pt(0.32, 0.42), pt(0.0, 0.36)
            ], kind: .water),
            // Gongsanseong Park & Baekje royal tumuli park
            GeoPolygon(points: ellipsePoly(cx: 0.56, cy: 0.56, rx: 0.14, ry: 0.11, segments: 18, wobble: 0.08, seed: 1028), kind: .park),
            GeoPolygon(points: ellipsePoly(cx: 0.22, cy: 0.62, rx: 0.09, ry: 0.07, segments: 16), kind: .tumuli),
            GeoPolygon(points: ellipsePoly(cx: 0.30, cy: 0.74, rx: 0.07, ry: 0.06, segments: 16), kind: .tumuli)
        ],
        roads: [
            RoadVector(points: [pt(0.46, 0.0), pt(0.46, 0.36), pt(0.46, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.78), pt(0.46, 0.78), pt(1.0, 0.76)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.14), pt(1.0, 0.14)], kind: .road),
            RoadVector(points: [pt(0.76, 0.36), pt(0.76, 1.0)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "gongju_gongsanseong",
                tileKey: "hero_suwon_hwaseong",
                name: "공주 공산성",
                x: 0.56, y: 0.56, scale: 1.24,
                animationKind: .lanternGlow
            )
        ],
        trafficPaths: [
            [pt(0.46, 0.03), pt(0.46, 0.97)],
            [pt(0.02, 0.78), pt(0.98, 0.76)]
        ],
        targetBuildings: 180,
        buildingWeights: [
            ("hanok_small", 30), ("hanok_gate", 10), ("gukbap", 15), ("market_stall", 12),
            ("stone_pagoda", 5), ("villa", 10), ("conv24", 7), ("old_station", 4)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo", "tree_cherry"],
        roadsideProps: ["streetlamp"],
        specialPlacements: [
            TileInstance(tileKey: "hanok_gate", x: 0.42, y: 0.62, scale: 0.96, sortY: 0.62, minLOD: .lod0Macro),
            TileInstance(tileKey: "stone_pagoda", x: 0.24, y: 0.50, scale: 0.94, sortY: 0.50, minLOD: .lod0Macro),
            TileInstance(tileKey: "stone_pagoda", x: 0.72, y: 0.66, scale: 0.92, sortY: 0.66, minLOD: .lod0Macro)
        ]
    ))

    // 54. Boryeong (Yellow Sea Daecheon Port west + lighthouse + coastal pine)
    list.append(DistrictRecipe(
        id: "cn_boryeong",
        province: "충청남도",
        district: "보령시",
        displayName: "보령 대천항·머드해변·서해",
        biome: .harborCoast,
        timeOfDay: "amber_sunset",
        boundsMeters: 1850,
        seed: 10020,
        polygons: [
            // Yellow Sea sweeping along the western coast
            GeoPolygon(points: [
                pt(0.0, 0.0), pt(0.32, 0.0), pt(0.28, 0.34), pt(0.34, 0.68), pt(0.26, 1.0), pt(0.0, 1.0)
            ], kind: .sea),
            // Coastal pine belt park
            GeoPolygon(points: ellipsePoly(cx: 0.42, cy: 0.44, rx: 0.08, ry: 0.22, segments: 18, wobble: 0.10, seed: 1029), kind: .park),
            // Daecheon Mud Beach plaza
            GeoPolygon(points: [pt(0.32, 0.68), pt(0.46, 0.68), pt(0.46, 0.84), pt(0.32, 0.84)], kind: .plaza)
        ],
        roads: [
            RoadVector(points: [pt(0.30, 0.26), pt(0.68, 0.26), pt(1.0, 0.28)], kind: .arterial),
            RoadVector(points: [pt(0.68, 0.0), pt(0.68, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.34, 0.76), pt(1.0, 0.76)], kind: .road),
            RoadVector(points: [pt(0.84, 0.0), pt(0.84, 1.0)], kind: .rail)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.32, 0.26), pt(0.98, 0.28)],
            [pt(0.68, 0.03), pt(0.68, 0.97)],
            [pt(0.36, 0.76), pt(0.98, 0.76)]
        ],
        targetBuildings: 180,
        buildingWeights: [
            ("motel", 14), ("gukbap", 13), ("warehouse_port", 14), ("market_stall", 12),
            ("conv24", 11), ("villa", 12), ("container_stack", 10), ("harbor_crane", 6),
            ("apt_mid", 9), ("gas", 6)
        ],
        parkTrees: ["tree_pine", "tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.29, y: 0.24, scale: 1.08, sortY: 0.24, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.28, y: 0.42, scale: 0.96, sortY: 0.42, minLOD: .lod0Macro),
            TileInstance(tileKey: "market_stall", x: 0.38, y: 0.73, scale: 0.82, sortY: 0.73, minLOD: .lod1Tactical),
            TileInstance(tileKey: "old_station", x: 0.80, y: 0.50, scale: 0.94, sortY: 0.50, minLOD: .lod0Macro)
        ]
    ))

    // 55. Taean (Anmyeondo sea surround + Haemieupseong hero_suwon_hwaseong)
    list.append(DistrictRecipe(
        id: "cn_taean",
        province: "충청남도",
        district: "태안군",
        displayName: "태안 안면도·해미읍성 해안",
        biome: .harborCoast,
        timeOfDay: "sunset_tide",
        boundsMeters: 1950,
        seed: 10021,
        polygons: [
            // Western Yellow Sea coast
            GeoPolygon(points: [
                pt(0.0, 0.0), pt(0.20, 0.0), pt(0.16, 0.50), pt(0.22, 1.0), pt(0.0, 1.0)
            ], kind: .sea),
            // Eastern Cheonsuman bay
            GeoPolygon(points: [
                pt(0.84, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.80, 1.0), pt(0.88, 0.52)
            ], kind: .sea),
            // Southern strait
            GeoPolygon(points: [
                pt(0.18, 0.86), pt(0.84, 0.84), pt(0.84, 1.0), pt(0.18, 1.0)
            ], kind: .sea),
            // Anmyeondo natural pine forest park
            GeoPolygon(points: ellipsePoly(cx: 0.34, cy: 0.30, rx: 0.11, ry: 0.12, segments: 14, wobble: 0.10, seed: 1030), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.50, 0.0), pt(0.50, 0.84)], kind: .arterial),
            RoadVector(points: [pt(0.18, 0.48), pt(0.86, 0.48)], kind: .road),
            RoadVector(points: [pt(0.22, 0.72), pt(0.82, 0.72)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "taean_haemi_fortress",
                tileKey: "hero_suwon_hwaseong",
                name: "해미읍성 성곽",
                x: 0.66, y: 0.32, scale: 1.18,
                animationKind: .lanternGlow
            )
        ],
        trafficPaths: [
            [pt(0.50, 0.03), pt(0.50, 0.82)],
            [pt(0.20, 0.48), pt(0.84, 0.48)]
        ],
        targetBuildings: 175,
        buildingWeights: [
            ("hanok_small", 18), ("villa", 14), ("gukbap", 12), ("warehouse_port", 12),
            ("basalt_wall", 9), ("conv24", 10), ("motel", 10), ("rural_watertower", 8),
            ("market_stall", 9), ("gas", 6)
        ],
        parkTrees: ["tree_pine", "tree_pine"],
        roadsideProps: ["streetlamp"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.21, y: 0.80, scale: 1.04, sortY: 0.80, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.82, y: 0.62, scale: 0.94, sortY: 0.62, minLOD: .lod0Macro)
        ]
    ))

    // MARK: - 강원특별자치도 (4)

    // 56. Chuncheon (Soyang River lake water + hero_seorak_cable)
    list.append(DistrictRecipe(
        id: "gw_chuncheon",
        province: "강원특별자치도",
        district: "춘천시",
        displayName: "춘천 소양강·의암호·케이블카",
        biome: .ruralStation,
        timeOfDay: "lake_fog",
        boundsMeters: 1900,
        seed: 10022,
        polygons: [
            // Uiam Lake & Soyang River wrapping west & north
            GeoPolygon(points: [
                pt(0.0, 0.14), pt(0.42, 0.18), pt(0.76, 0.10), pt(1.0, 0.16),
                pt(1.0, 0.30), pt(0.74, 0.24), pt(0.40, 0.32), pt(0.28, 0.64), pt(0.16, 1.0),
                pt(0.0, 1.0)
            ], kind: .water),
            // Samaksan lakeside park
            GeoPolygon(points: ellipsePoly(cx: 0.78, cy: 0.44, rx: 0.12, ry: 0.11, segments: 16, wobble: 0.10, seed: 1031), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.26, 0.56), pt(0.64, 0.56), pt(1.0, 0.56)], kind: .arterial),
            RoadVector(points: [pt(0.56, 0.24), pt(0.56, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.20, 0.78), pt(1.0, 0.78)], kind: .rail),
            RoadVector(points: [pt(0.80, 0.56), pt(0.80, 1.0)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "chuncheon_samaksan_cable",
                tileKey: "hero_seorak_cable",
                name: "삼악산 호수 케이블카",
                x: 0.36, y: 0.36, scale: 1.24,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.28, 0.56), pt(0.98, 0.56)],
            [pt(0.56, 0.26), pt(0.56, 0.97)]
        ],
        targetBuildings: 175,
        buildingWeights: [
            ("gukbap", 16), ("villa", 14), ("apt_mid", 14), ("conv24", 10),
            ("market_stall", 11), ("motel", 10), ("hanok_small", 10), ("rural_watertower", 7),
            ("old_station", 5), ("gas", 5)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.42, y: 0.73, scale: 0.98, sortY: 0.73, minLOD: .lod0Macro),
            TileInstance(tileKey: "rural_watertower", x: 0.88, y: 0.68, scale: 0.88, sortY: 0.68, minLOD: .lod0Macro)
        ]
    ))

    // 57. Gangneung (East Sea east + Gyeongpo Lake water + lighthouse)
    list.append(DistrictRecipe(
        id: "gw_gangneung",
        province: "강원특별자치도",
        district: "강릉시",
        displayName: "강릉 동해·경포호·주문진항",
        biome: .harborCoast,
        timeOfDay: "dawn_sea",
        boundsMeters: 1900,
        seed: 10023,
        polygons: [
            // East Sea along the eastern edge
            GeoPolygon(points: [
                pt(0.74, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.70, 1.0), pt(0.76, 0.50)
            ], kind: .sea),
            // Gyeongpo Lake inland from the sandy bar
            GeoPolygon(points: ellipsePoly(cx: 0.54, cy: 0.34, rx: 0.12, ry: 0.14, segments: 18, wobble: 0.09, seed: 1032), kind: .water),
            // Coastal pine belt park
            GeoPolygon(points: ellipsePoly(cx: 0.68, cy: 0.66, rx: 0.06, ry: 0.18, segments: 16, wobble: 0.08, seed: 1033), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.58), pt(0.72, 0.58)], kind: .arterial),
            RoadVector(points: [pt(0.32, 0.0), pt(0.32, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.80), pt(0.70, 0.80)], kind: .rail),
            RoadVector(points: [pt(0.14, 0.0), pt(0.14, 1.0)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.58), pt(0.70, 0.58)],
            [pt(0.32, 0.03), pt(0.32, 0.97)]
        ],
        targetBuildings: 185,
        buildingWeights: [
            ("motel", 13), ("gukbap", 13), ("hanok_small", 12), ("villa", 12),
            ("conv24", 10), ("market_stall", 11), ("warehouse_port", 11), ("apt_mid", 10),
            ("harbor_crane", 5), ("gas", 6)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.72, y: 0.24, scale: 1.08, sortY: 0.24, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.70, y: 0.88, scale: 0.96, sortY: 0.88, minLOD: .lod0Macro),
            TileInstance(tileKey: "old_station", x: 0.22, y: 0.75, scale: 0.98, sortY: 0.75, minLOD: .lod0Macro),
            TileInstance(tileKey: "hanok_gate", x: 0.39, y: 0.28, scale: 0.94, sortY: 0.28, minLOD: .lod0Macro)
        ]
    ))

    // 58. Sokcho (East Sea east + Seoraksan hero_seorak_cable)
    list.append(DistrictRecipe(
        id: "gw_sokcho",
        province: "강원특별자치도",
        district: "속초시",
        displayName: "속초 설악산 케이블카·속초항",
        biome: .harborCoast,
        timeOfDay: "harbor_fog",
        boundsMeters: 1800,
        seed: 10024,
        polygons: [
            // East Sea along the eastern edge
            GeoPolygon(points: [
                pt(0.72, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.74, 1.0), pt(0.80, 0.50)
            ], kind: .sea),
            // Cheongcho Lake inlet
            GeoPolygon(points: ellipsePoly(cx: 0.56, cy: 0.58, rx: 0.12, ry: 0.10, segments: 16, wobble: 0.08, seed: 1034), kind: .water),
            // Seoraksan National Park rising on the western half
            GeoPolygon(points: ellipsePoly(cx: 0.22, cy: 0.44, rx: 0.16, ry: 0.26, segments: 18, wobble: 0.12, seed: 1035), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.42), pt(0.78, 0.42)], kind: .arterial),
            RoadVector(points: [pt(0.46, 0.0), pt(0.46, 0.42), pt(0.42, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.80), pt(0.74, 0.80)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "sokcho_seorak_cable",
                tileKey: "hero_seorak_cable",
                name: "설악산 권금성 케이블카",
                x: 0.24, y: 0.42, scale: 1.28,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.42), pt(0.76, 0.42)],
            [pt(0.46, 0.03), pt(0.42, 0.97)]
        ],
        targetBuildings: 175,
        buildingWeights: [
            ("market_stall", 16), ("gukbap", 15), ("motel", 13), ("warehouse_port", 12),
            ("conv24", 10), ("villa", 12), ("container_stack", 9), ("apt_mid", 9),
            ("harbor_crane", 5), ("basalt_wall", 5)
        ],
        parkTrees: ["tree_pine", "tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.76, y: 0.28, scale: 1.06, sortY: 0.28, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.73, y: 0.66, scale: 0.94, sortY: 0.66, minLOD: .lod0Macro)
        ]
    ))

    // 59. Wonju (Chiaksan Park + Daegwallyeong hero_seorak_cable)
    list.append(DistrictRecipe(
        id: "gw_wonju",
        province: "강원특별자치도",
        district: "원주시",
        displayName: "원주 치악산·대관령·혁신도시",
        biome: .ruralStation,
        timeOfDay: "mountain_dusk",
        boundsMeters: 1950,
        seed: 10025,
        polygons: [
            // Chiaksan National Park (east)
            GeoPolygon(points: ellipsePoly(cx: 0.80, cy: 0.46, rx: 0.16, ry: 0.28, segments: 18, wobble: 0.12, seed: 1036), kind: .park),
            // Wonjucheon stream
            GeoPolygon(points: [
                pt(0.44, 0.0), pt(0.50, 0.0), pt(0.48, 0.48), pt(0.53, 1.0),
                pt(0.46, 1.0), pt(0.42, 0.48)
            ], kind: .water)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.26), pt(0.70, 0.26)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.64), pt(0.68, 0.64)], kind: .arterial),
            RoadVector(points: [pt(0.28, 0.0), pt(0.28, 1.0)], kind: .rail),
            RoadVector(points: [pt(0.60, 0.0), pt(0.60, 1.0)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "wonju_daegwallyeong_cable",
                tileKey: "hero_seorak_cable",
                name: "치악산·대관령 케이블카",
                x: 0.80, y: 0.44, scale: 1.24,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.26), pt(0.68, 0.26)],
            [pt(0.02, 0.64), pt(0.66, 0.64)],
            [pt(0.60, 0.03), pt(0.60, 0.97)]
        ],
        targetBuildings: 185,
        buildingWeights: [
            ("apt_high", 14), ("apt_mid", 16), ("villa", 14), ("office_tower", 10),
            ("gukbap", 11), ("conv24", 10), ("rural_watertower", 8), ("market_stall", 8),
            ("gas", 6), ("ic_pillar", 4), ("hanok_small", 6)
        ],
        parkTrees: ["tree_pine", "tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.22, y: 0.56, scale: 0.98, sortY: 0.56, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.60, y: 0.26, scale: 0.94, sortY: 0.26, minLOD: .lod0Macro)
        ]
    ))

    // MARK: - 경기도 (5)

    // 60. Suwon (Hwaseong Fortress hero_suwon_hwaseong + Haenggung-dong + Gwanggyo Lake)
    list.append(DistrictRecipe(
        id: "gg_suwon",
        province: "경기도",
        district: "수원시",
        displayName: "수원 화성·행궁동·광교호수",
        biome: .historicMarket,
        timeOfDay: "lantern_night",
        boundsMeters: 1850,
        seed: 10026,
        polygons: [
            // Hwaseong Fortress / Paldalsan Park (west-center)
            GeoPolygon(points: ellipsePoly(cx: 0.36, cy: 0.42, rx: 0.16, ry: 0.14, segments: 18, wobble: 0.08, seed: 1037), kind: .park),
            // Gwanggyo Lake Park (east)
            GeoPolygon(points: ellipsePoly(cx: 0.80, cy: 0.66, rx: 0.12, ry: 0.14, segments: 18, wobble: 0.09, seed: 1038), kind: .water),
            // Haenggung Square
            GeoPolygon(points: [pt(0.28, 0.58), pt(0.44, 0.58), pt(0.44, 0.68), pt(0.28, 0.68)], kind: .plaza)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.22), pt(1.0, 0.22)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.72), pt(0.68, 0.72)], kind: .arterial),
            RoadVector(points: [pt(0.16, 0.0), pt(0.16, 1.0)], kind: .rail),
            RoadVector(points: [pt(0.60, 0.0), pt(0.60, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.36, 0.58), pt(0.36, 0.68)], kind: .alley)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "suwon_hwaseong_fortress",
                tileKey: "hero_suwon_hwaseong",
                name: "수원화성 팔달문·화서문",
                x: 0.36, y: 0.42, scale: 1.28,
                animationKind: .lanternGlow
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.22), pt(0.98, 0.22)],
            [pt(0.02, 0.72), pt(0.66, 0.72)],
            [pt(0.60, 0.03), pt(0.60, 0.97)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("hanok_small", 20), ("hanok_gate", 8), ("apt_high", 14), ("office_tower", 12),
            ("gukbap", 12), ("market_stall", 10), ("conv24", 9), ("villa", 10),
            ("subway", 6), ("bank", 5)
        ],
        parkTrees: ["tree_cherry", "tree_ginkgo", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "hanok_gate", x: 0.36, y: 0.62, scale: 1.00, sortY: 0.62, minLOD: .lod0Macro),
            TileInstance(tileKey: "old_station", x: 0.12, y: 0.78, scale: 1.00, sortY: 0.78, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.64, y: 0.54, scale: 0.86, sortY: 0.54, minLOD: .lod0Macro)
        ]
    ))

    // 61. Seongnam (Tancheon water + Pangyo high-rises + Moran Market)
    list.append(DistrictRecipe(
        id: "gg_seongnam",
        province: "경기도",
        district: "성남시",
        displayName: "성남 판교테크노밸리·탄천·모란시장",
        biome: .metroDowntown,
        timeOfDay: "midnight_cyan",
        boundsMeters: 1950,
        seed: 10027,
        polygons: [
            // Tancheon stream running N-S separating Pangyo & Bundang
            GeoPolygon(points: [
                pt(0.46, 0.0), pt(0.53, 0.0), pt(0.51, 0.50), pt(0.55, 1.0),
                pt(0.47, 1.0), pt(0.44, 0.50)
            ], kind: .water),
            // Moran Market plaza (north-east)
            GeoPolygon(points: [pt(0.60, 0.16), pt(0.80, 0.16), pt(0.80, 0.32), pt(0.60, 0.32)], kind: .plaza),
            // Bundang Central Park
            GeoPolygon(points: ellipsePoly(cx: 0.74, cy: 0.72, rx: 0.14, ry: 0.12, segments: 16, wobble: 0.08, seed: 1039), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.28, 0.0), pt(0.28, 1.0)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.46), pt(1.0, 0.46)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.76), pt(1.0, 0.76)], kind: .arterial),
            RoadVector(points: [pt(0.70, 0.0), pt(0.70, 0.62)], kind: .road),
            RoadVector(points: [pt(0.60, 0.24), pt(0.80, 0.24)], kind: .alley)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.28, 0.03), pt(0.28, 0.97)],
            [pt(0.02, 0.46), pt(0.98, 0.46)],
            [pt(0.02, 0.76), pt(0.98, 0.76)]
        ],
        targetBuildings: 210,
        buildingWeights: [
            ("office_tower", 26), ("apt_high", 22), ("apt_mid", 12), ("bank", 9),
            ("conv24", 9), ("subway", 7), ("market_stall", 8), ("gukbap", 8),
            ("pcbang", 6), ("ic_pillar", 4)
        ],
        parkTrees: ["tree_ginkgo", "tree_cherry", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "office_tower", x: 0.16, y: 0.36, scale: 1.08, sortY: 0.36, minLOD: .lod0Macro),
            TileInstance(tileKey: "office_tower", x: 0.38, y: 0.36, scale: 1.06, sortY: 0.36, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.28, y: 0.46, scale: 0.96, sortY: 0.46, minLOD: .lod0Macro),
            TileInstance(tileKey: "market_stall", x: 0.65, y: 0.20, scale: 0.82, sortY: 0.20, minLOD: .lod1Tactical),
            TileInstance(tileKey: "market_stall", x: 0.75, y: 0.28, scale: 0.82, sortY: 0.28, minLOD: .lod1Tactical)
        ]
    ))

    // 62. Goyang (Ilsan Lake water + KINTEX plaza + Han River south edge)
    list.append(DistrictRecipe(
        id: "gg_goyang",
        province: "경기도",
        district: "고양시",
        displayName: "고양 일산호수공원·킨텍스·한강",
        biome: .metroDowntown,
        timeOfDay: "midnight_clear",
        boundsMeters: 2100,
        seed: 10028,
        polygons: [
            // Han River along the southern edge
            GeoPolygon(points: [
                pt(0.0, 0.84), pt(0.35, 0.80), pt(0.70, 0.86), pt(1.0, 0.82),
                pt(1.0, 1.0), pt(0.0, 1.0)
            ], kind: .water),
            // Ilsan Lake Park surrounding the central lake
            GeoPolygon(points: ellipsePoly(cx: 0.56, cy: 0.44, rx: 0.18, ry: 0.16, segments: 20, wobble: 0.09, seed: 1040), kind: .park),
            GeoPolygon(points: ellipsePoly(cx: 0.56, cy: 0.44, rx: 0.11, ry: 0.09, segments: 18, wobble: 0.08, seed: 1041), kind: .water),
            // KINTEX exhibition plaza (west)
            GeoPolygon(points: [pt(0.14, 0.28), pt(0.32, 0.28), pt(0.32, 0.48), pt(0.14, 0.48)], kind: .plaza)
        ],
        roads: [
            // Jayuro Riverside Expressway along Han River
            RoadVector(points: [pt(0.0, 0.78), pt(0.50, 0.76), pt(1.0, 0.78)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.22), pt(1.0, 0.22)], kind: .arterial),
            RoadVector(points: [pt(0.36, 0.0), pt(0.36, 0.82)], kind: .arterial),
            RoadVector(points: [pt(0.78, 0.0), pt(0.78, 0.82)], kind: .road),
            RoadVector(points: [pt(0.0, 0.12), pt(1.0, 0.12)], kind: .rail)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.78), pt(0.98, 0.78)],
            [pt(0.02, 0.22), pt(0.98, 0.22)],
            [pt(0.36, 0.03), pt(0.36, 0.80)]
        ],
        targetBuildings: 200,
        buildingWeights: [
            ("apt_high", 24), ("office_tower", 18), ("apt_mid", 14), ("bank", 7),
            ("conv24", 9), ("subway", 6), ("gukbap", 8), ("pcbang", 6),
            ("motel", 5), ("ic_pillar", 4)
        ],
        parkTrees: ["tree_cherry", "tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop", "neon_sign_tower"],
        specialPlacements: [
            TileInstance(tileKey: "office_tower", x: 0.22, y: 0.38, scale: 1.10, sortY: 0.38, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.68, y: 0.26, scale: 0.88, sortY: 0.26, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.36, y: 0.78, scale: 0.96, sortY: 0.78, minLOD: .lod0Macro)
        ]
    ))

    // 63. Yongin (Korean Folk Village hanok + Giheung Lake + park)
    list.append(DistrictRecipe(
        id: "gg_yongin",
        province: "경기도",
        district: "용인시",
        displayName: "용인 한국민속촌·기흥호수",
        biome: .historicMarket,
        timeOfDay: "lantern_night",
        boundsMeters: 1900,
        seed: 10029,
        polygons: [
            // Giheung Reservoir (west)
            GeoPolygon(points: ellipsePoly(cx: 0.22, cy: 0.60, rx: 0.14, ry: 0.20, segments: 18, wobble: 0.12, seed: 1042), kind: .water),
            // Korean Folk Village wooded park (east)
            GeoPolygon(points: ellipsePoly(cx: 0.72, cy: 0.42, rx: 0.16, ry: 0.16, segments: 18, wobble: 0.10, seed: 1043), kind: .park),
            // Folk village courtyard plaza
            GeoPolygon(points: [pt(0.46, 0.36), pt(0.58, 0.36), pt(0.58, 0.50), pt(0.46, 0.50)], kind: .plaza)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.22), pt(1.0, 0.22)], kind: .highway),
            RoadVector(points: [pt(0.0, 0.76), pt(1.0, 0.76)], kind: .arterial),
            RoadVector(points: [pt(0.44, 0.0), pt(0.44, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.84, 0.0), pt(0.84, 1.0)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.22), pt(0.98, 0.22)],
            [pt(0.44, 0.03), pt(0.44, 0.97)],
            [pt(0.02, 0.76), pt(0.98, 0.76)]
        ],
        targetBuildings: 190,
        buildingWeights: [
            ("hanok_small", 28), ("hanok_gate", 10), ("apt_high", 12), ("apt_mid", 12),
            ("gukbap", 12), ("market_stall", 10), ("villa", 10), ("conv24", 8),
            ("stone_pagoda", 4)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "hanok_gate", x: 0.52, y: 0.44, scale: 1.02, sortY: 0.44, minLOD: .lod0Macro),
            TileInstance(tileKey: "stone_pagoda", x: 0.64, y: 0.50, scale: 0.94, sortY: 0.50, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.44, y: 0.22, scale: 0.95, sortY: 0.22, minLOD: .lod0Macro)
        ]
    ))

    // 64. Paju (Imjin River water + Jayuro highway + hero_suwon_hwaseong)
    list.append(DistrictRecipe(
        id: "gg_paju",
        province: "경기도",
        district: "파주시",
        displayName: "파주 임진강·자유로·임진각",
        biome: .ruralStation,
        timeOfDay: "foggy_border",
        boundsMeters: 2100,
        seed: 10030,
        polygons: [
            // Sweeping Imjin River along the northern frontier
            GeoPolygon(points: [
                pt(0.0, 0.14), pt(0.30, 0.20), pt(0.62, 0.12), pt(1.0, 0.18),
                pt(1.0, 0.30), pt(0.62, 0.24), pt(0.30, 0.32), pt(0.0, 0.26)
            ], kind: .water),
            // Imjingak Pyeonghwa-Nuri Park
            GeoPolygon(points: ellipsePoly(cx: 0.42, cy: 0.46, rx: 0.15, ry: 0.11, segments: 18, wobble: 0.10, seed: 1044), kind: .park)
        ],
        roads: [
            // Jayuro border highway
            RoadVector(points: [pt(0.0, 0.66), pt(0.50, 0.64), pt(1.0, 0.66)], kind: .highway),
            // Gyeongui Rail running north to Dorasan
            RoadVector(points: [pt(0.64, 0.0), pt(0.64, 1.0)], kind: .rail),
            RoadVector(points: [pt(0.28, 0.30), pt(0.28, 1.0)], kind: .road),
            RoadVector(points: [pt(0.0, 0.84), pt(1.0, 0.84)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "paju_imjingak_wall",
                tileKey: "hero_suwon_hwaseong",
                name: "파주 임진각 망배단·성곽",
                x: 0.42, y: 0.44, scale: 1.18,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.66), pt(0.98, 0.66)],
            [pt(0.02, 0.84), pt(0.98, 0.84)]
        ],
        targetBuildings: 175,
        buildingWeights: [
            ("villa", 14), ("warehouse_port", 14), ("rural_watertower", 12), ("apt_mid", 14),
            ("conv24", 10), ("gukbap", 10), ("hanok_small", 10), ("gas", 8),
            ("ic_pillar", 6), ("old_station", 6)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.60, y: 0.56, scale: 1.02, sortY: 0.56, minLOD: .lod0Macro),
            TileInstance(tileKey: "ic_pillar", x: 0.28, y: 0.65, scale: 0.95, sortY: 0.65, minLOD: .lod0Macro),
            TileInstance(tileKey: "rural_watertower", x: 0.82, y: 0.42, scale: 0.90, sortY: 0.42, minLOD: .lod0Macro)
        ]
    ))

    // MARK: - 제주특별자치도 (3)

    // 65. Jeju-si (Jeju Port sea north + Yongduam basalt + hero_hallasan_seongsan)
    list.append(DistrictRecipe(
        id: "jj_jejusi",
        province: "제주특별자치도",
        district: "제주시",
        displayName: "제주 제주항·용두암·동문시장",
        biome: .harborCoast,
        timeOfDay: "island_night",
        boundsMeters: 1900,
        seed: 10031,
        polygons: [
            // Jeju Strait sea along the northern shore
            GeoPolygon(points: [
                pt(0.0, 0.0), pt(1.0, 0.0), pt(1.0, 0.26), pt(0.72, 0.20), pt(0.42, 0.28), pt(0.16, 0.22), pt(0.0, 0.26)
            ], kind: .sea),
            // Dongmun Market plaza
            GeoPolygon(points: [pt(0.36, 0.42), pt(0.54, 0.42), pt(0.54, 0.56), pt(0.36, 0.56)], kind: .plaza),
            // Hallasan northern foothill park
            GeoPolygon(points: ellipsePoly(cx: 0.72, cy: 0.74, rx: 0.16, ry: 0.13, segments: 18, wobble: 0.10, seed: 1045), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.34), pt(0.50, 0.32), pt(1.0, 0.34)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.64), pt(0.56, 0.64), pt(1.0, 0.62)], kind: .arterial),
            RoadVector(points: [pt(0.30, 0.24), pt(0.30, 1.0)], kind: .road),
            RoadVector(points: [pt(0.60, 0.22), pt(0.60, 0.64)], kind: .road),
            RoadVector(points: [pt(0.36, 0.49), pt(0.54, 0.49)], kind: .alley)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "jejusi_hallasan_seongsan",
                tileKey: "hero_hallasan_seongsan",
                name: "한라산·성산일출봉",
                x: 0.72, y: 0.72, scale: 1.24,
                animationKind: .lanternGlow
            )
        ],
        trafficPaths: [
            [pt(0.02, 0.34), pt(0.98, 0.34)],
            [pt(0.02, 0.64), pt(0.98, 0.62)],
            [pt(0.30, 0.26), pt(0.30, 0.97)]
        ],
        targetBuildings: 185,
        buildingWeights: [
            ("basalt_wall", 16), ("market_stall", 14), ("gukbap", 13), ("motel", 12),
            ("conv24", 11), ("villa", 12), ("warehouse_port", 10), ("apt_mid", 9),
            ("harbor_crane", 5), ("container_stack", 7)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "basalt_wall", x: 0.18, y: 0.26, scale: 0.98, sortY: 0.26, minLOD: .lod0Macro),
            TileInstance(tileKey: "basalt_wall", x: 0.48, y: 0.29, scale: 0.96, sortY: 0.29, minLOD: .lod0Macro),
            TileInstance(tileKey: "lighthouse", x: 0.80, y: 0.23, scale: 1.06, sortY: 0.23, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.64, y: 0.23, scale: 0.96, sortY: 0.23, minLOD: .lod0Macro),
            TileInstance(tileKey: "market_stall", x: 0.42, y: 0.46, scale: 0.82, sortY: 0.46, minLOD: .lod1Tactical)
        ]
    ))

    // 66. Seogwipo (South Sea south + Cheonjiyeon water + lighthouse)
    list.append(DistrictRecipe(
        id: "jj_seogwipo",
        province: "제주특별자치도",
        district: "서귀포시",
        displayName: "서귀포 천지연폭포·서귀포항",
        biome: .harborCoast,
        timeOfDay: "island_amber",
        boundsMeters: 1850,
        seed: 10032,
        polygons: [
            // South Sea along the southern coastline
            GeoPolygon(points: [
                pt(0.0, 0.74), pt(0.32, 0.78), pt(0.64, 0.72), pt(1.0, 0.76),
                pt(1.0, 1.0), pt(0.0, 1.0)
            ], kind: .sea),
            // Cheonjiyeon waterfall pool & stream
            GeoPolygon(points: [
                pt(0.46, 0.20), pt(0.54, 0.20), pt(0.52, 0.50), pt(0.56, 0.76),
                pt(0.46, 0.76), pt(0.44, 0.50)
            ], kind: .water),
            // Subtropical coastal forest park
            GeoPolygon(points: ellipsePoly(cx: 0.24, cy: 0.42, rx: 0.13, ry: 0.14, segments: 16, wobble: 0.11, seed: 1046), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.34), pt(0.46, 0.34), pt(1.0, 0.34)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.62), pt(1.0, 0.62)], kind: .arterial),
            RoadVector(points: [pt(0.72, 0.0), pt(0.72, 0.74)], kind: .road),
            RoadVector(points: [pt(0.14, 0.0), pt(0.14, 0.74)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.02, 0.34), pt(0.98, 0.34)],
            [pt(0.02, 0.62), pt(0.98, 0.62)]
        ],
        targetBuildings: 180,
        buildingWeights: [
            ("basalt_wall", 18), ("motel", 13), ("market_stall", 13), ("gukbap", 12),
            ("villa", 13), ("conv24", 10), ("warehouse_port", 10), ("apt_mid", 8),
            ("harbor_crane", 5), ("gas", 5)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.62, y: 0.70, scale: 1.08, sortY: 0.70, minLOD: .lod0Macro),
            TileInstance(tileKey: "basalt_wall", x: 0.38, y: 0.72, scale: 0.96, sortY: 0.72, minLOD: .lod0Macro),
            TileInstance(tileKey: "basalt_wall", x: 0.80, y: 0.71, scale: 0.96, sortY: 0.71, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.42, y: 0.69, scale: 0.92, sortY: 0.69, minLOD: .lod0Macro)
        ]
    ))

    // 67. Jeju Finale (Jeju Island Grand Finale — sea surround + Hallasan park + hero_hallasan_seongsan)
    list.append(DistrictRecipe(
        id: "jj_finale",
        province: "제주특별자치도",
        district: "제주 전역",
        displayName: "제주 일주 피날레·한라산·성산일출봉",
        biome: .harborCoast,
        timeOfDay: "storm_island_finale",
        boundsMeters: 3000,
        seed: 10033,
        polygons: [
            // Ocean surrounding Jeju Island on all 4 sides while keeping a large oval island land mass
            GeoPolygon(points: [pt(0.0, 0.0), pt(1.0, 0.0), pt(1.0, 0.16), pt(0.76, 0.12), pt(0.50, 0.10), pt(0.24, 0.12), pt(0.0, 0.16)], kind: .sea),
            GeoPolygon(points: [pt(0.0, 0.84), pt(0.24, 0.88), pt(0.50, 0.90), pt(0.76, 0.88), pt(1.0, 0.84), pt(1.0, 1.0), pt(0.0, 1.0)], kind: .sea),
            GeoPolygon(points: [pt(0.0, 0.14), pt(0.10, 0.14), pt(0.06, 0.50), pt(0.10, 0.86), pt(0.0, 0.86)], kind: .sea),
            GeoPolygon(points: [pt(0.90, 0.14), pt(1.0, 0.14), pt(1.0, 0.86), pt(0.90, 0.86), pt(0.94, 0.50)], kind: .sea),
            // Hallasan central volcanic park
            GeoPolygon(points: ellipsePoly(cx: 0.50, cy: 0.50, rx: 0.15, ry: 0.14, segments: 20, wobble: 0.09, seed: 1047), kind: .park)
        ],
        roads: [
            // Iconic Jeju Iljuro coastal ring road looping the whole island
            RoadVector(points: ellipsePoly(cx: 0.50, cy: 0.50, rx: 0.36, ry: 0.30, segments: 24) + [pt(0.86, 0.50)], kind: .highway),
            // 5.16 mountain cross-island road
            RoadVector(points: [pt(0.50, 0.14), pt(0.50, 0.36)], kind: .arterial),
            RoadVector(points: [pt(0.50, 0.64), pt(0.50, 0.86)], kind: .arterial),
            RoadVector(points: [pt(0.12, 0.50), pt(0.35, 0.50)], kind: .road),
            RoadVector(points: [pt(0.65, 0.50), pt(0.88, 0.50)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(
                id: "jeju_finale_hallasan_seongsan",
                tileKey: "hero_hallasan_seongsan",
                name: "한라산·성산일출봉",
                x: 0.50, y: 0.50, scale: 1.32,
                animationKind: .beaconPulse
            )
        ],
        trafficPaths: [
            [pt(0.16, 0.50), pt(0.30, 0.28), pt(0.50, 0.20), pt(0.70, 0.28), pt(0.84, 0.50), pt(0.70, 0.72), pt(0.50, 0.80), pt(0.30, 0.72), pt(0.16, 0.50)]
        ],
        targetBuildings: 205,
        buildingWeights: [
            ("basalt_wall", 18), ("villa", 14), ("motel", 12), ("market_stall", 12),
            ("gukbap", 11), ("conv24", 10), ("hanok_small", 9), ("warehouse_port", 9),
            ("apt_mid", 7), ("harbor_crane", 4)
        ],
        parkTrees: ["tree_pine", "tree_cherry", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.86, y: 0.28, scale: 1.08, sortY: 0.28, minLOD: .lod0Macro),
            TileInstance(tileKey: "lighthouse", x: 0.14, y: 0.74, scale: 1.04, sortY: 0.74, minLOD: .lod0Macro),
            TileInstance(tileKey: "basalt_wall", x: 0.30, y: 0.22, scale: 0.96, sortY: 0.22, minLOD: .lod0Macro),
            TileInstance(tileKey: "basalt_wall", x: 0.70, y: 0.78, scale: 0.96, sortY: 0.78, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.44, y: 0.18, scale: 0.94, sortY: 0.18, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.56, y: 0.82, scale: 0.94, sortY: 0.82, minLOD: .lod0Macro)
        ]
    ))

    return list
}
