import Foundation
import NationalTileKit

// MARK: - 8 Curated Recipes for 울산광역시 (3), 세종특별자치시 (2), 울릉도·독도 (3) -> Total 75 Packs

func expandedRecipes() -> [DistrictRecipe] {
    var list: [DistrictRecipe] = []

    // MARK: - 울산광역시 (3)

    // 68. Ulsan Nam-gu (Taehwa River North + Ten-Li Bamboo Forest + Samsan + Ulsan Grand Park)
    list.append(DistrictRecipe(
        id: "ulsan_namgu",
        province: "울산광역시",
        district: "남구",
        displayName: "남구 태화강·십리대숲·삼산",
        biome: .metroDowntown,
        timeOfDay: "day_clear",
        boundsMeters: 1850,
        seed: 11001,
        polygons: [
            // Taehwa River flowing West-to-East across the northern sector
            GeoPolygon(points: [
                pt(0.0, 0.14), pt(0.28, 0.18), pt(0.56, 0.16), pt(0.84, 0.24), pt(1.0, 0.28),
                pt(1.0, 0.36), pt(0.82, 0.32), pt(0.56, 0.24), pt(0.28, 0.26), pt(0.0, 0.22)
            ], kind: .water),
            // Ulsan Grand Park (SW)
            GeoPolygon(points: ellipsePoly(cx: 0.20, cy: 0.68, rx: 0.14, ry: 0.13, segments: 16, wobble: 0.10, seed: 1101), kind: .park),
            // Taehwa National Garden / Bamboo Forest (NW)
            GeoPolygon(points: ellipsePoly(cx: 0.28, cy: 0.13, rx: 0.18, ry: 0.06, segments: 14, wobble: 0.08, seed: 1102), kind: .park),
            // Ulsan Bay edge at SE corner (Jangsaengpo)
            GeoPolygon(points: [
                pt(0.76, 0.86), pt(1.0, 0.72), pt(1.0, 1.0), pt(0.70, 1.0)
            ], kind: .sea),
            // Samsan commercial plaza
            GeoPolygon(points: [pt(0.58, 0.36), pt(0.74, 0.36), pt(0.74, 0.50), pt(0.58, 0.50)], kind: .plaza)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.42), pt(0.56, 0.42), pt(1.0, 0.40)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.62), pt(0.62, 0.62), pt(0.92, 0.76)], kind: .arterial),
            RoadVector(points: [pt(0.46, 0.0), pt(0.46, 0.56), pt(0.48, 1.0)], kind: .highway),
            RoadVector(points: [pt(0.80, 0.0), pt(0.82, 0.36), pt(0.80, 0.84)], kind: .rail),
            RoadVector(points: [pt(0.24, 0.24), pt(0.26, 0.58)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.04, 0.42), pt(0.56, 0.42), pt(0.96, 0.40)],
            [pt(0.46, 0.04), pt(0.46, 0.96)],
            [pt(0.04, 0.62), pt(0.62, 0.62), pt(0.90, 0.75)]
        ],
        targetBuildings: 195,
        buildingWeights: [
            ("office_tower", 18), ("apt_high", 16), ("apt_mid", 14), ("factory_smokestack", 8),
            ("conv24", 10), ("gukbap", 10), ("bank", 7), ("subway", 6), ("villa", 8), ("police_hq", 4)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.82, y: 0.32, scale: 0.96, sortY: 0.32, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.86, y: 0.86, scale: 0.92, sortY: 0.86, minLOD: .lod0Macro),
            TileInstance(tileKey: "police_hq", x: 0.36, y: 0.44, scale: 0.90, sortY: 0.44, minLOD: .lod0Macro),
            TileInstance(tileKey: "subway", x: 0.79, y: 0.38, scale: 0.82, sortY: 0.38, minLOD: .lod0Macro)
        ]
    ))

    // 69. Ulsan Dong-gu (East Sea East + Ulsan Bay West/South + Hyundai Shipyard + Daewangam + Seuldo)
    list.append(DistrictRecipe(
        id: "ulsan_donggu",
        province: "울산광역시",
        district: "동구",
        displayName: "동구 방어진·대왕암·울산대교",
        biome: .harborCoast,
        timeOfDay: "night_rain_harbor",
        boundsMeters: 1850,
        seed: 11002,
        polygons: [
            // East Sea along eastern coast
            GeoPolygon(points: [
                pt(0.82, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.56, 1.0),
                pt(0.76, 0.82), pt(0.86, 0.56), pt(0.80, 0.28)
            ], kind: .sea),
            // Ulsan Bay channel on SW
            GeoPolygon(points: [
                pt(0.0, 0.66), pt(0.28, 0.74), pt(0.56, 0.90), pt(0.56, 1.0), pt(0.0, 1.0)
            ], kind: .sea),
            // Daewangam rocky coastal pine park
            GeoPolygon(points: ellipsePoly(cx: 0.78, cy: 0.52, rx: 0.11, ry: 0.09, segments: 14, wobble: 0.12, seed: 1103), kind: .park),
            // Ilsan Beach plaza
            GeoPolygon(points: [pt(0.62, 0.36), pt(0.76, 0.36), pt(0.76, 0.46), pt(0.62, 0.46)], kind: .plaza)
        ],
        roads: [
            RoadVector(points: [pt(0.0, 0.28), pt(0.46, 0.30), pt(0.78, 0.34)], kind: .arterial),
            RoadVector(points: [pt(0.18, 0.72), pt(0.44, 0.60), pt(0.70, 0.76)], kind: .highway),
            RoadVector(points: [pt(0.44, 0.0), pt(0.46, 0.58), pt(0.52, 0.84)], kind: .arterial),
            RoadVector(points: [pt(0.72, 0.08), pt(0.74, 0.68)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(id: "ulsan_donggu_bridge", tileKey: "hero_yeongdo_bridge", name: "울산대교", x: 0.20, y: 0.68, scale: 1.04, animationKind: .beaconPulse)
        ],
        trafficPaths: [
            [pt(0.04, 0.28), pt(0.76, 0.34)],
            [pt(0.20, 0.70), pt(0.68, 0.76)],
            [pt(0.44, 0.04), pt(0.52, 0.82)]
        ],
        targetBuildings: 185,
        buildingWeights: [
            ("warehouse_port", 18), ("container_stack", 14), ("factory_smokestack", 14),
            ("apt_mid", 12), ("villa", 10), ("gukbap", 9), ("conv24", 8), ("motel", 7), ("market_stall", 6)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "harbor_crane", x: 0.18, y: 0.26, scale: 1.04, sortY: 0.26, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.26, y: 0.34, scale: 1.00, sortY: 0.34, minLOD: .lod0Macro),
            TileInstance(tileKey: "lighthouse", x: 0.84, y: 0.80, scale: 1.02, sortY: 0.80, minLOD: .lod0Macro)
        ]
    ))

    // 70. Ulsan Ulju (Yeongnam Alps West + KTX Ulsan Stn NW + Onsan Ind + Ganjeolgot East Coast)
    list.append(DistrictRecipe(
        id: "ulsan_ulju",
        province: "울산광역시",
        district: "울주군",
        displayName: "울주 KTX울산역·영남알프스·간절곶",
        biome: .industrialHighway,
        timeOfDay: "dawn_ember",
        boundsMeters: 2500,
        seed: 11003,
        polygons: [
            // East Sea sunrise coastline (east edge)
            GeoPolygon(points: [
                pt(0.84, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.80, 1.0),
                pt(0.88, 0.72), pt(0.82, 0.40)
            ], kind: .sea),
            // Yeongnam Alps mountain park (west edge)
            GeoPolygon(points: ellipsePoly(cx: 0.14, cy: 0.62, rx: 0.13, ry: 0.24, segments: 18, wobble: 0.12, seed: 1104), kind: .park),
            // Ganjeolgot cape green meadow
            GeoPolygon(points: ellipsePoly(cx: 0.80, cy: 0.82, rx: 0.08, ry: 0.08, segments: 12, wobble: 0.10, seed: 1105), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.26, 0.0), pt(0.26, 0.34), pt(0.58, 0.86)], kind: .rail),
            RoadVector(points: [pt(0.0, 0.32), pt(0.46, 0.34), pt(0.84, 0.34)], kind: .highway),
            RoadVector(points: [pt(0.20, 0.62), pt(0.56, 0.64), pt(0.86, 0.68)], kind: .arterial),
            RoadVector(points: [pt(0.64, 0.0), pt(0.64, 0.84)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.04, 0.32), pt(0.80, 0.34)],
            [pt(0.22, 0.62), pt(0.84, 0.68)],
            [pt(0.26, 0.04), pt(0.56, 0.82)]
        ],
        targetBuildings: 190,
        buildingWeights: [
            ("factory_smokestack", 16), ("warehouse_port", 14), ("container_stack", 10),
            ("rural_watertower", 10), ("hanok_small", 8), ("apt_mid", 12), ("villa", 10),
            ("gukbap", 9), ("gas", 8), ("conv24", 7), ("ic_pillar", 6)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.26, y: 0.24, scale: 1.02, sortY: 0.24, minLOD: .lod0Macro),
            TileInstance(tileKey: "lighthouse", x: 0.86, y: 0.84, scale: 1.12, sortY: 0.84, minLOD: .lod0Macro),
            TileInstance(tileKey: "factory_smokestack", x: 0.74, y: 0.56, scale: 1.04, sortY: 0.56, minLOD: .lod0Macro)
        ]
    ))

    // MARK: - 세종특별자치시 (2)

    // 71. Sejong Administrative City (Geum River South + Ieung Circular Bridge + Lake Park + Gov Complex)
    list.append(DistrictRecipe(
        id: "sejong_hall",
        province: "세종특별자치시",
        district: "행정중심복합도시",
        displayName: "세종 정부청사·호수공원·이응다리",
        biome: .metroDowntown,
        timeOfDay: "day_clear",
        boundsMeters: 1950,
        seed: 11004,
        polygons: [
            // Geum River curving across southern Sejong beneath Ieung Bridge
            GeoPolygon(points: [
                pt(0.0, 0.64), pt(0.26, 0.68), pt(0.56, 0.62), pt(0.82, 0.68), pt(1.0, 0.64),
                pt(1.0, 0.74), pt(0.82, 0.78), pt(0.56, 0.72), pt(0.26, 0.78), pt(0.0, 0.74)
            ], kind: .water),
            // Sejong Lake Park + National Arboretum (east-center)
            GeoPolygon(points: ellipsePoly(cx: 0.74, cy: 0.30, rx: 0.16, ry: 0.14, segments: 18, wobble: 0.08, seed: 1106), kind: .park),
            GeoPolygon(points: ellipsePoly(cx: 0.72, cy: 0.38, rx: 0.08, ry: 0.06, segments: 14, wobble: 0.06, seed: 1107), kind: .water),
            // Government Complex civic plaza
            GeoPolygon(points: [pt(0.38, 0.28), pt(0.58, 0.28), pt(0.58, 0.42), pt(0.38, 0.42)], kind: .plaza)
        ],
        roads: [
            // Hannuri-daero BRT ring loop
            RoadVector(points: [pt(0.24, 0.20), pt(0.60, 0.18), pt(0.76, 0.42), pt(0.58, 0.76), pt(0.22, 0.66), pt(0.24, 0.20)], kind: .arterial),
            RoadVector(points: [pt(0.0, 0.44), pt(0.50, 0.44), pt(1.0, 0.42)], kind: .highway),
            RoadVector(points: [pt(0.50, 0.0), pt(0.50, 0.64), pt(0.52, 1.0)], kind: .arterial),
            RoadVector(points: [pt(0.18, 0.0), pt(0.18, 1.0)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(id: "sejong_hall_fountain", tileKey: "hero_suseong_fountain", name: "세종호수공원", x: 0.72, y: 0.38, scale: 0.96, animationKind: .fountainShimmer)
        ],
        trafficPaths: [
            [pt(0.24, 0.20), pt(0.60, 0.18), pt(0.76, 0.42), pt(0.58, 0.76), pt(0.22, 0.66)],
            [pt(0.04, 0.44), pt(0.96, 0.42)],
            [pt(0.50, 0.04), pt(0.52, 0.96)]
        ],
        targetBuildings: 195,
        buildingWeights: [
            ("office_tower", 24), ("apt_high", 22), ("apt_mid", 16), ("bank", 8),
            ("conv24", 10), ("police_hq", 5), ("gukbap", 6), ("villa", 6)
        ],
        parkTrees: ["tree_cherry", "tree_ginkgo", "tree_pine"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "police_hq", x: 0.24, y: 0.24, scale: 0.94, sortY: 0.24, minLOD: .lod0Macro),
            TileInstance(tileKey: "bank", x: 0.62, y: 0.78, scale: 0.92, sortY: 0.78, minLOD: .lod0Macro),
            TileInstance(tileKey: "office_tower", x: 0.48, y: 0.34, scale: 1.06, sortY: 0.34, minLOD: .lod0Macro)
        ]
    ))

    // 72. Sejong Jochiwon (Gyeongbu + Chungbuk Rail Junction + Geum/Miho Confluence)
    list.append(DistrictRecipe(
        id: "sejong_jochiwon",
        province: "세종특별자치시",
        district: "조치원읍",
        displayName: "조치원역·전통시장·합강정",
        biome: .ruralStation,
        timeOfDay: "dawn_mist",
        boundsMeters: 1850,
        seed: 11005,
        polygons: [
            // Miho & Geum river confluence south-east
            GeoPolygon(points: [
                pt(0.54, 0.76), pt(0.84, 0.66), pt(1.0, 0.72), pt(1.0, 0.86), pt(0.80, 0.82), pt(0.46, 0.92), pt(0.40, 0.84)
            ], kind: .water),
            GeoPolygon(points: [pt(0.34, 0.40), pt(0.48, 0.40), pt(0.48, 0.56), pt(0.34, 0.56)], kind: .plaza),
            GeoPolygon(points: ellipsePoly(cx: 0.48, cy: 0.86, rx: 0.12, ry: 0.07, segments: 14, wobble: 0.10, seed: 1108), kind: .park)
        ],
        roads: [
            RoadVector(points: [pt(0.48, 0.0), pt(0.50, 0.42), pt(0.52, 1.0)], kind: .rail),
            RoadVector(points: [pt(0.50, 0.42), pt(0.84, 0.34), pt(1.0, 0.32)], kind: .rail),
            RoadVector(points: [pt(0.0, 0.46), pt(0.50, 0.46), pt(1.0, 0.48)], kind: .arterial),
            RoadVector(points: [pt(0.24, 0.0), pt(0.26, 1.0)], kind: .road)
        ],
        heroLandmarks: [],
        trafficPaths: [
            [pt(0.48, 0.04), pt(0.50, 0.42), pt(0.96, 0.32)],
            [pt(0.04, 0.46), pt(0.96, 0.48)]
        ],
        targetBuildings: 175,
        buildingWeights: [
            ("villa", 18), ("gukbap", 16), ("market_stall", 12), ("apt_mid", 14),
            ("rural_watertower", 10), ("hanok_small", 10), ("conv24", 8), ("old_station", 4), ("warehouse_port", 6)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "old_station", x: 0.50, y: 0.42, scale: 1.04, sortY: 0.42, minLOD: .lod0Macro),
            TileInstance(tileKey: "market_stall", x: 0.39, y: 0.48, scale: 0.84, sortY: 0.48, minLOD: .lod1Tactical)
        ]
    ))

    // MARK: - 울릉도·독도 (3)

    // 73. Ulleungdo Dodong & Jeodong Harbor (Volcanic Coast Surrounded by East Sea!)
    list.append(DistrictRecipe(
        id: "ulleung_dodong",
        province: "울릉도·독도",
        district: "울릉군 도동·저동",
        displayName: "울릉 도동항·저동항·촛대바위",
        biome: .harborCoast,
        timeOfDay: "day_clear",
        boundsMeters: 1750,
        seed: 11006,
        polygons: [
            // Crystal East Sea wrapping the east and south volcanic coast
            GeoPolygon(points: [
                pt(0.84, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.0, 1.0), pt(0.0, 0.78),
                pt(0.24, 0.84), pt(0.56, 0.80), pt(0.76, 0.72), pt(0.88, 0.48)
            ], kind: .sea),
            // Seonginbong / Bongnae forest interior
            GeoPolygon(points: ellipsePoly(cx: 0.42, cy: 0.34, rx: 0.24, ry: 0.20, segments: 18, wobble: 0.14, seed: 1109), kind: .park),
            // Dodong Harbor plaza
            GeoPolygon(points: [pt(0.56, 0.54), pt(0.68, 0.54), pt(0.68, 0.66), pt(0.56, 0.66)], kind: .plaza)
        ],
        roads: [
            RoadVector(points: [pt(0.20, 0.78), pt(0.58, 0.70), pt(0.78, 0.60), pt(0.84, 0.22)], kind: .arterial),
            RoadVector(points: [pt(0.48, 0.50), pt(0.56, 0.24), pt(0.82, 0.22)], kind: .road),
            RoadVector(points: [pt(0.28, 0.54), pt(0.48, 0.50), pt(0.64, 0.70)], kind: .alley)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(id: "ulleung_dodong_cable", tileKey: "hero_seorak_cable", name: "독도전망 케이블카", x: 0.30, y: 0.54, scale: 0.96, animationKind: .beaconPulse)
        ],
        trafficPaths: [
            [pt(0.22, 0.78), pt(0.60, 0.70), pt(0.78, 0.58), pt(0.82, 0.24)]
        ],
        targetBuildings: 135,
        buildingWeights: [
            ("villa", 20), ("gukbap", 16), ("market_stall", 14), ("motel", 12),
            ("warehouse_port", 10), ("conv24", 10), ("basalt_wall", 14), ("hanok_small", 8)
        ],
        parkTrees: ["tree_pine", "tree_cherry"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.86, y: 0.50, scale: 1.00, sortY: 0.50, minLOD: .lod0Macro),
            TileInstance(tileKey: "police_hq", x: 0.48, y: 0.50, scale: 0.88, sortY: 0.50, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.64, y: 0.74, scale: 0.88, sortY: 0.74, minLOD: .lod0Macro)
        ]
    ))

    // 74. Ulleungdo Nari Basin & Ring Island (Full Volcanic Island Silhouette!)
    list.append(DistrictRecipe(
        id: "ulleung_nari",
        province: "울릉도·독도",
        district: "울릉군 북면·서면",
        displayName: "울릉 나리분지·성인봉·일주도로",
        biome: .ruralStation,
        timeOfDay: "dawn_mist",
        boundsMeters: 2200,
        seed: 11007,
        polygons: [
            // Full surrounding East Sea (North & West & East border)
            GeoPolygon(points: [pt(0.0, 0.0), pt(1.0, 0.0), pt(1.0, 0.14), pt(0.76, 0.10), pt(0.46, 0.09), pt(0.18, 0.14), pt(0.0, 0.28)], kind: .sea),
            GeoPolygon(points: [pt(0.0, 0.0), pt(0.11, 0.20), pt(0.09, 0.56), pt(0.16, 0.86), pt(0.0, 1.0)], kind: .sea),
            GeoPolygon(points: [pt(0.90, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.82, 1.0), pt(0.88, 0.58)], kind: .sea),
            GeoPolygon(points: [pt(0.0, 0.88), pt(1.0, 0.88), pt(1.0, 1.0), pt(0.0, 1.0)], kind: .sea),
            // Seonginbong & Nari Basin caldera park
            GeoPolygon(points: ellipsePoly(cx: 0.50, cy: 0.44, rx: 0.20, ry: 0.18, segments: 18, wobble: 0.14, seed: 1110), kind: .park)
        ],
        roads: [
            // Ulleung coastal ring road
            RoadVector(points: [pt(0.24, 0.22), pt(0.52, 0.14), pt(0.78, 0.18), pt(0.82, 0.52), pt(0.50, 0.84), pt(0.22, 0.70), pt(0.16, 0.44), pt(0.24, 0.22)], kind: .arterial),
            RoadVector(points: [pt(0.50, 0.16), pt(0.50, 0.56)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(id: "ulleung_nari_peak", tileKey: "hero_hallasan_seongsan", name: "성인봉·나리분지", x: 0.50, y: 0.48, scale: 0.94, animationKind: .none)
        ],
        trafficPaths: [
            [pt(0.24, 0.22), pt(0.52, 0.14), pt(0.78, 0.18), pt(0.82, 0.52), pt(0.50, 0.84), pt(0.22, 0.70), pt(0.16, 0.44)]
        ],
        targetBuildings: 120,
        buildingWeights: [
            ("hanok_small", 20), ("basalt_wall", 22), ("rural_watertower", 12), ("villa", 14),
            ("gukbap", 10), ("conv24", 8), ("market_stall", 8)
        ],
        parkTrees: ["tree_pine", "tree_ginkgo"],
        roadsideProps: ["streetlamp", "bus_stop"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.84, y: 0.46, scale: 0.90, sortY: 0.46, minLOD: .lod0Macro)
        ]
    ))

    // 75. Ulleungdo-Dokdo Strait & Dokdo Twin Islets (Seodo West + Dongdo East + Lighthouse!)
    list.append(DistrictRecipe(
        id: "ulleung_dokdo",
        province: "울릉도·독도",
        district: "독도 동도·서도",
        displayName: "울릉–독도 해협·동도 등대",
        biome: .harborCoast,
        timeOfDay: "storm_harbor",
        boundsMeters: 2100,
        seed: 11008,
        polygons: [
            // Vast East Sea covering the entire frame!
            GeoPolygon(points: [pt(0.0, 0.0), pt(1.0, 0.0), pt(1.0, 1.0), pt(0.0, 1.0)], kind: .sea),
            // Ulleung eastern dock tip (west edge)
            GeoPolygon(points: ellipsePoly(cx: 0.12, cy: 0.52, rx: 0.12, ry: 0.30, segments: 14, wobble: 0.14, seed: 1111), kind: .park),
            // Seodo (West Islet — rocky volcanic peak)
            GeoPolygon(points: ellipsePoly(cx: 0.65, cy: 0.34, rx: 0.11, ry: 0.14, segments: 14, wobble: 0.18, seed: 1112), kind: .tumuli),
            // Dongdo (East Islet — lighthouse & pier)
            GeoPolygon(points: ellipsePoly(cx: 0.84, cy: 0.56, rx: 0.10, ry: 0.16, segments: 14, wobble: 0.16, seed: 1113), kind: .tumuli)
        ],
        roads: [
            RoadVector(points: [pt(0.14, 0.72), pt(0.42, 0.64), pt(0.80, 0.60)], kind: .arterial),
            RoadVector(points: [pt(0.18, 0.28), pt(0.62, 0.34), pt(0.84, 0.42)], kind: .road)
        ],
        heroLandmarks: [
            HeroLandmarkInstance(id: "ulleung_dokdo_hero", tileKey: "hero_hallasan_seongsan", name: "독도 동도·서도", x: 0.76, y: 0.46, scale: 0.92, animationKind: .beaconPulse)
        ],
        trafficPaths: [
            [pt(0.14, 0.72), pt(0.46, 0.60), pt(0.80, 0.60)]
        ],
        targetBuildings: 42,
        buildingWeights: [
            ("basalt_wall", 40), ("warehouse_port", 16), ("rural_watertower", 12), ("villa", 8)
        ],
        parkTrees: ["tree_pine"],
        roadsideProps: ["streetlamp"],
        specialPlacements: [
            TileInstance(tileKey: "lighthouse", x: 0.89, y: 0.72, scale: 1.18, sortY: 0.72, minLOD: .lod0Macro),
            TileInstance(tileKey: "lighthouse", x: 0.18, y: 0.26, scale: 0.92, sortY: 0.26, minLOD: .lod0Macro),
            TileInstance(tileKey: "harbor_crane", x: 0.15, y: 0.72, scale: 0.92, sortY: 0.72, minLOD: .lod0Macro),
            TileInstance(tileKey: "warehouse_port", x: 0.11, y: 0.62, scale: 0.88, sortY: 0.62, minLOD: .lod0Macro),
            TileInstance(tileKey: "tree_pine", x: 0.10, y: 0.42, scale: 0.78, sortY: 0.42, minLOD: .lod1Tactical),
            TileInstance(tileKey: "tree_pine", x: 0.14, y: 0.48, scale: 0.74, sortY: 0.48, minLOD: .lod1Tactical),
            TileInstance(tileKey: "tree_pine", x: 0.08, y: 0.56, scale: 0.72, sortY: 0.56, minLOD: .lod1Tactical),
            TileInstance(tileKey: "basalt_wall", x: 0.62, y: 0.30, scale: 0.88, sortY: 0.30, minLOD: .lod1Tactical),
            TileInstance(tileKey: "basalt_wall", x: 0.68, y: 0.38, scale: 0.84, sortY: 0.38, minLOD: .lod1Tactical),
            TileInstance(tileKey: "basalt_wall", x: 0.64, y: 0.42, scale: 0.80, sortY: 0.42, minLOD: .lod1Tactical),
            TileInstance(tileKey: "basalt_wall", x: 0.82, y: 0.50, scale: 0.90, sortY: 0.50, minLOD: .lod1Tactical),
            TileInstance(tileKey: "basalt_wall", x: 0.86, y: 0.60, scale: 0.86, sortY: 0.60, minLOD: .lod1Tactical),
            TileInstance(tileKey: "basalt_wall", x: 0.80, y: 0.66, scale: 0.82, sortY: 0.66, minLOD: .lod1Tactical)
        ]
    ))

    return list
}
