import Foundation

public enum MetroScenarios {
    // MARK: - 4 New City Major Relics (Total across NationalScenarios: 12)

    public static let relicDaejeonHanbit = TreasureRelic(
        id: "relic_daejeon_hanbit",
        order: 9,
        title: "한빛탑 궤도 칩",
        subtitle: "대전 유성구 · 엑스포 한빛탑",
        chapterId: "daejeon_finale",
        imageAssetName: "relic_daejeon_hanbit",
        policeNote: "대덕 연구단지 폐기 장비를 거쳐 유성 엑스포 다리 밑으로 빠진 암호화 궤도 칩.",
        thiefNote: "전국 CCTV 2초 공백의 시간표를 동기화하던 장치. 이걸 쥔 쪽이 동선 전체를 본다.",
        qClue: "칩 끝자락에 남은 다음 좌표는 광주 금남로 — '빛의 광장 지하 설계실'."
    )

    public static let relicGwangjuAcc = TreasureRelic(
        id: "relic_gwangju_acc",
        order: 10,
        title: "빛의 광장 설계 필름",
        subtitle: "광주 동구 · ACC 빛의 광장",
        chapterId: "gwangju_finale",
        imageAssetName: "relic_gwangju_acc",
        policeNote: "옛 지하 배선도와 비상 출구가 겹쳐 찍힌 투명 아세테이트 필름. 모서리에 붉은 인장.",
        thiefNote: "강필구가 남긴 유일한 사과문 대신 들어 있던 물건. 누군가를 살리기 위한 퇴로였다.",
        qClue: "필름 뒷면의 스탬프가 서해로 향한다 — '인천 개항장 제3부두 밀항선'."
    )

    public static let relicIncheonPassport = TreasureRelic(
        id: "relic_incheon_passport",
        order: 11,
        title: "개항장 밀항 여권",
        subtitle: "인천 중구 · 개항장·인천대교",
        chapterId: "incheon_finale",
        imageAssetName: "relic_incheon_passport",
        policeNote: "한태수와 한태오, 똑같은 얼굴의 두 생년월일이 나란히 찍힌 입양 기록과 여권.",
        thiefNote: "어릴 때 다른 집에 입양된 일란성 쌍둥이. 케이스 속 사진 뒤에 '둘 다 내 동생'.",
        qClue: "여권 속 끼어 있는 마지막 승차권: '서울역 → 남산 신호탑, 자정 정각'."
    )

    public static let relicSeoulBlueprint = TreasureRelic(
        id: "relic_seoul_blueprint",
        order: 12,
        title: "남산 신호탑 최종 청사진",
        subtitle: "서울 용산구 · N서울타워",
        chapterId: "seoul_finale",
        imageAssetName: "relic_seoul_blueprint",
        policeNote: "대구에서 시작된 9장의 제보와 전국 6개 도시 중계망을 하나로 묶는 최종 청사진.",
        thiefNote: "모든 가짜 도주와 진짜 구조가 이 한 장 위에서 끝난다. Q의 마지막 프레임.",
        qClue: "12/12 전국 유물 회수 완료. 모든 도시의 불빛이 남산 신호탑으로 모인다."
    )

    public static let metroRelics: [TreasureRelic] = [
        relicDaejeonHanbit,
        relicGwangjuAcc,
        relicIncheonPassport,
        relicSeoulBlueprint
    ]

    // MARK: - 26 New Regional Food / Culture Stamps (Total: 34, 1 per Chapter)

    public static let metroStamps: [RegionalStamp] = [
        RegionalStamp(id: "stamp_daegu_seogu_makchang", chapterId: "daegu_seogu", title: "서대구 막창 도장", districtName: "대구 서구", iconSymbol: "flame.fill", flavorText: "염색공단 야간 교대조가 몰리던 골목의 연기 자욱한 막창집."),
        RegionalStamp(id: "stamp_busan_jagalchi", chapterId: "busan_junggu", title: "자갈치 꼼장어", districtName: "부산 중구", iconSymbol: "fish.fill", flavorText: "비 오는 남포동 포차 천막 아래, 파도 소리보다 뜨거운 연탄불."),
        RegionalStamp(id: "stamp_busan_seomyeon_gukbap", chapterId: "busan_busanjin", title: "서면 야간 전표", districtName: "부산 부산진구", iconSymbol: "takeoutbag.and.cup.and.straw.fill", flavorText: "부전시장 새벽 빗속에서 건네진 마지막 접선지의 증거."),
        RegionalStamp(id: "stamp_busan_haeundae_hotteok", chapterId: "busan_haeundae", title: "해운대 씨앗호떡", districtName: "부산 해운대구", iconSymbol: "sun.horizon.fill", flavorText: "해안 바람에 식기 전에 접어 건넨 종이컵 속 작은 단서."),
        RegionalStamp(id: "stamp_busan_finale_odeng", chapterId: "busan_finale", title: "부산항 물떡 도장", districtName: "부산 전역", iconSymbol: "ferry.fill", flavorText: "광안대교 불빛을 등지고 부산의 마지막 항로를 닫은 밤."),
        RegionalStamp(id: "stamp_daejeon_soboro", chapterId: "daejeon_junggu", title: "성심당 튀김소보로", districtName: "대전 중구", iconSymbol: "birthday.cake.fill", flavorText: "은행동 골목 줄 맨 끝, 바삭한 봉투 밑에 숨겨진 전표 조각."),
        RegionalStamp(id: "stamp_daejeon_garakguksu", chapterId: "daejeon_donggu", title: "대전역 가락국수", districtName: "대전 동구", iconSymbol: "tram.fill", flavorText: "정차 시간 10분, 김 나는 멸치 육수 위로 스쳐 간 열차의 그림자."),
        RegionalStamp(id: "stamp_daejeon_kalguksu", chapterId: "daejeon_seogu", title: "둔산 칼국수", districtName: "대전 서구", iconSymbol: "fork.knife.circle.fill", flavorText: "정부청사 불빛이 꺼질 무렵 야근조와 마주 앉은 들깨 향 골목."),
        RegionalStamp(id: "stamp_daejeon_onsen", chapterId: "daejeon_yuseong", title: "유성 온천 족욕", districtName: "대전 유성구", iconSymbol: "drop.fill", flavorText: "김이 피어오르는 족욕탕 옆, 물에 젖지 않게 비닐에 싼 칩."),
        RegionalStamp(id: "stamp_daejeon_finale_hanbit", chapterId: "daejeon_finale", title: "한빛탑 야경 도장", districtName: "대전 전역", iconSymbol: "sparkles", flavorText: "과학도시의 네온 위로 마지막 궤도 신호가 깜빡이던 순간."),
        RegionalStamp(id: "stamp_gwangju_jumeokbap", chapterId: "gwangju_donggu", title: "충장로 주먹밥", districtName: "광주 동구", iconSymbol: "hand.raised.fill", flavorText: "금남로 불빛 아래 묵직하게 건네받은 따뜻한 종이 꾸러미."),
        RegionalStamp(id: "stamp_gwangju_yangnim_burger", chapterId: "gwangju_namgu", title: "양림동 수제버거", districtName: "광주 남구", iconSymbol: "fork.knife", flavorText: "펭귄마을 골목 담벼락 옆, 시계 소리가 멎는 노을빛 저녁."),
        RegionalStamp(id: "stamp_gwangju_oritang", chapterId: "gwangju_seogu", title: "상무지구 오리탕", districtName: "광주 서구", iconSymbol: "leaf.fill", flavorText: "미나리 향 가득한 냄비 앞에서 나눈 두 형사의 짧은 휴전."),
        RegionalStamp(id: "stamp_gwangju_toast", chapterId: "gwangju_bukgu", title: "전남대 후문 토스트", districtName: "광주 북구", iconSymbol: "flame", flavorText: "야간 수배령을 피해 들른 철판 위, 버터 향에 섞인 종이 쪽지."),
        RegionalStamp(id: "stamp_gwangju_finale_acc", chapterId: "gwangju_finale", title: "빛의 광장 인장", districtName: "광주 전역", iconSymbol: "sun.max.fill", flavorText: "빛고을의 모든 골목을 지나 지하 설계 필름을 지켜 낸 밤."),
        RegionalStamp(id: "stamp_incheon_jjajang", chapterId: "incheon_junggu", title: "차이나타운 짜장면", districtName: "인천 중구", iconSymbol: "circle.grid.cross.fill", flavorText: "붉은 홍등 아래 개항장 돌계단을 따라 퍼지던 춘장의 냄새."),
        RegionalStamp(id: "stamp_incheon_dakgangjeong", chapterId: "incheon_michuhol", title: "주안 닭강정", districtName: "인천 미추홀구", iconSymbol: "bag.fill", flavorText: "신기시장 골목을 달리는 동안에도 놓지 않았던 달큰한 단서."),
        RegionalStamp(id: "stamp_incheon_naengmyeon", chapterId: "incheon_bupyeong", title: "부평 냉면", districtName: "인천 부평구", iconSymbol: "snowflake", flavorText: "끝없이 이어진 지하상가 출구 앞에서 식힌 뜨거운 추격전."),
        RegionalStamp(id: "stamp_incheon_songdo_coffee", chapterId: "incheon_yeonsu", title: "송도 수로 커피", districtName: "인천 연수구", iconSymbol: "cup.and.saucer.fill", flavorText: "유리 빌딩 숲 사이 인공 수로에 비친 밤안개와 한 잔의 에스프레소."),
        RegionalStamp(id: "stamp_incheon_finale_port", chapterId: "incheon_finale", title: "인천항 개항 도장", districtName: "인천 전역", iconSymbol: "anchor.circle.fill", flavorText: "서해 안개와 인천대교 불빛 너머 밀항 여권의 끝을 확인한 밤."),
        RegionalStamp(id: "stamp_seoul_seolleongtang", chapterId: "seoul_jongno", title: "광화문 설렁탕", districtName: "서울 종로구", iconSymbol: "building.columns.fill", flavorText: "돌담길 새벽 안개가 걷히기 전, 사골 국물처럼 진해진 수사 기록."),
        RegionalStamp(id: "stamp_seoul_donkatsu", chapterId: "seoul_yongsan", title: "남산 돈까스", districtName: "서울 용산구", iconSymbol: "scope", flavorText: "남산 케이블카 아래 언덕, 마지막 신호탑을 올려다보며 찍은 도장."),
        RegionalStamp(id: "stamp_seoul_tteokbokki", chapterId: "seoul_mapo", title: "홍대 길거리 떡볶이", districtName: "서울 마포구", iconSymbol: "music.note.list", flavorText: "버스킹 소리 속에 묻힌 발자국과 매콤한 종이컵의 미소."),
        RegionalStamp(id: "stamp_seoul_ramen", chapterId: "seoul_gangnam", title: "강남 야간 라멘", districtName: "서울 강남구", iconSymbol: "moon.stars.fill", flavorText: "테헤란로 마천루 사이, 24시간 불빛 아래 펼쳐진 최종 전선."),
        RegionalStamp(id: "stamp_seoul_bungeoppang", chapterId: "seoul_songpa", title: "잠실 붕어빵", districtName: "서울 송파구", iconSymbol: "star.circle.fill", flavorText: "석촌호수 바람 속에서 반씩 나눠 든 마지막 휴식의 기록."),
        RegionalStamp(id: "stamp_seoul_finale_namsan", chapterId: "seoul_finale", title: "남산 신호탑 최종인", districtName: "서울 전역", iconSymbol: "crown.fill", flavorText: "대구에서 서울까지, 예순일곱 밤의 추격을 닫는 마지막 인장.")
    ]

    // MARK: - 4 New City Mastery Medals (Total: 16)

    public static let metroMedals: [MedalDef] = [
        MedalDef(id: "medal_daejeon_clear", title: "대전 과학수사대", conditionText: "대전광역시 구역 클리어", iconSymbol: "atom", colorHex: "#06B6D4"),
        MedalDef(id: "medal_gwangju_clear", title: "빛고을 추적자", conditionText: "광주광역시 구역 클리어", iconSymbol: "sun.max.fill", colorHex: "#F97316"),
        MedalDef(id: "medal_incheon_clear", title: "서해 개항장 수호자", conditionText: "인천광역시 구역 클리어", iconSymbol: "anchor.circle.fill", colorHex: "#3B82F6"),
        MedalDef(id: "medal_seoul_clear", title: "서울 그랜드 클로저", conditionText: "서울특별시 구역 클리어", iconSymbol: "building.2.crop.circle.fill", colorHex: "#EAB308")
    ]

    // MARK: - Compact Handcrafted Chapter Builder

    enum LayoutTemplate {
        case grid
        case harbor
        case market
        case finale

        var coords: [(Double, Double)] {
            switch self {
            case .grid:
                return [
                    (0.18, 0.20), (0.38, 0.16), (0.16, 0.44), (0.40, 0.38),
                    (0.60, 0.30), (0.78, 0.18), (0.20, 0.68), (0.46, 0.62),
                    (0.66, 0.56), (0.84, 0.46), (0.76, 0.80), (0.50, 0.84)
                ]
            case .harbor:
                return [
                    (0.18, 0.28), (0.34, 0.14), (0.16, 0.54), (0.38, 0.38),
                    (0.56, 0.24), (0.76, 0.16), (0.24, 0.78), (0.46, 0.64),
                    (0.66, 0.54), (0.86, 0.38), (0.80, 0.76), (0.52, 0.84)
                ]
            case .market:
                return [
                    (0.20, 0.22), (0.44, 0.18), (0.18, 0.48), (0.42, 0.44),
                    (0.62, 0.32), (0.80, 0.22), (0.26, 0.74), (0.48, 0.66),
                    (0.68, 0.58), (0.84, 0.50), (0.74, 0.82), (0.46, 0.86)
                ]
            case .finale:
                return [
                    (0.16, 0.24), (0.38, 0.14), (0.16, 0.50), (0.44, 0.38),
                    (0.62, 0.26), (0.82, 0.16), (0.22, 0.76), (0.48, 0.64),
                    (0.68, 0.52), (0.86, 0.44), (0.78, 0.80), (0.48, 0.86)
                ]
            }
        }
    }

    struct NodeSpec {
        let name: String
        let kind: NodeKind
        let facility: String?
        let isDeadEnd: Bool
        let metro: Bool

        init(_ name: String, _ kind: NodeKind, facility: String? = nil, metro: Bool = false, deadEnd: Bool = false) {
            self.name = name
            self.kind = kind
            self.facility = facility
            self.metro = metro
            self.isDeadEnd = deadEnd
        }
    }

    static func makeChapter(
        id: String,
        index: Int,
        code: String,
        districtName: String,
        districtTag: String,
        title: String,
        subtitle: String,
        gimmick: GimmickKind,
        gimmickSummary: String,
        timeOfDay: TimeOfDay,
        biome: BiomeKind,
        layout: LayoutTemplate,
        stampId: String,
        majorRelic: TreasureRelic,
        cutsceneImage: String,
        nodes specs: [NodeSpec],
        customCoords: [(Double, Double)]? = nil,
        customEdges: [MapEdge]? = nil,
        customMetroLoop: [Int]? = nil,
        transitKind: TransitKind = .subway,
        transitLineHex: String = "#8B5CF6",
        metroLabel: String,
        mainRoadLabel: String,
        relicSpot: (Int, String, String),
        spotA: (Int, String, String),
        spotB: (Int, String, String),
        openingPolice: String,
        openingThief: String,
        twistLine: String,
        winLine: String,
        loseLine: String,
        cookieLine: String,
        recommendedMinutes: Int = 6,
        policeOpening: [CutsceneBeat]? = nil,
        thiefOpening: [CutsceneBeat]? = nil,
        policeTwist: [CutsceneBeat]? = nil,
        thiefTwist: [CutsceneBeat]? = nil,
        policeWin: [CutsceneBeat]? = nil,
        policeLose: [CutsceneBeat]? = nil,
        thiefWin: [CutsceneBeat]? = nil,
        thiefLose: [CutsceneBeat]? = nil,
        cookieBeats: [CutsceneBeat]? = nil
    ) -> ChapterDefinition {
        precondition(specs.count == 12, "Metro chapter \(id) must have 12 nodes")
        let coords = customCoords ?? layout.coords
        precondition(coords.count == 12, "Custom coords for \(id) must have 12 items")
        let nodes = specs.enumerated().map { idx, s in
            MapNode(
                id: idx,
                name: s.name,
                x: coords[idx].0,
                y: coords[idx].1,
                kind: s.kind,
                facilityKind: s.facility,
                isDeadEnd: s.isDeadEnd,
                connectsToMetro: s.metro,
                districtTag: districtTag
            )
        }

        // Strongly connected 20-edge graph; node 11 is a true dead end (degree 1 via 8-11).
        let defaultEdges: [MapEdge] = [
            MapEdge(id: 0,  from: 0, to: 1,  roadKind: .road,     baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 1,  from: 0, to: 2,  roadKind: .arterial, baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 2,  from: 0, to: 4,  roadKind: .road,     baseSeconds: 7.5, hasCCTV: false),
            MapEdge(id: 3,  from: 1, to: 3,  roadKind: .road,     baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 4,  from: 1, to: 5,  roadKind: .metro,    baseSeconds: 5.5, hasCCTV: true, label: metroLabel),
            MapEdge(id: 5,  from: 2, to: 3,  roadKind: .alley,    baseSeconds: 5.0, hasCCTV: false),
            MapEdge(id: 6,  from: 2, to: 6,  roadKind: .arterial, baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 7,  from: 3, to: 4,  roadKind: .road,     baseSeconds: 5.5, hasCCTV: false, label: mainRoadLabel),
            MapEdge(id: 8,  from: 3, to: 7,  roadKind: .road,     baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 9,  from: 4, to: 5,  roadKind: .alley,    baseSeconds: 6.0, hasCCTV: false),
            MapEdge(id: 10, from: 4, to: 8,  roadKind: .road,     baseSeconds: 6.0, hasCCTV: false),
            MapEdge(id: 11, from: 5, to: 9,  roadKind: .highway,  baseSeconds: 6.5, hasCCTV: true, label: "\(districtTag) 간선도로"),
            MapEdge(id: 12, from: 6, to: 7,  roadKind: .road,     baseSeconds: 5.5, hasCCTV: false),
            MapEdge(id: 13, from: 6, to: 10, roadKind: .metro,    baseSeconds: 7.5, hasCCTV: true, label: metroLabel),
            MapEdge(id: 14, from: 7, to: 8,  roadKind: .arterial, baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 15, from: 8, to: 9,  roadKind: .road,     baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 16, from: 8, to: 11, roadKind: .alley,    baseSeconds: 6.0, hasCCTV: false, label: "막다른 골목"),
            MapEdge(id: 17, from: 9, to: 10, roadKind: .arterial, baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 18, from: 5, to: 10, roadKind: .metro,    baseSeconds: 8.0, hasCCTV: true, label: "\(districtTag) 순환선"),
            MapEdge(id: 19, from: 7, to: 9,  roadKind: .road,     baseSeconds: 7.0, hasCCTV: false)
        ]
        let edges = customEdges ?? defaultEdges

        let spots: [TreasureSpot] = [
            TreasureSpot(
                id: "\(id)_spot_relic",
                title: relicSpot.1,
                riddle: relicSpot.2,
                nodeId: relicSpot.0,
                isMajorRelic: true,
                relicId: majorRelic.id
            ),
            TreasureSpot(
                id: "\(id)_spot_a",
                title: spotA.1,
                riddle: spotA.2,
                nodeId: spotA.0
            ),
            TreasureSpot(
                id: "\(id)_spot_b",
                title: spotB.1,
                riddle: spotB.2,
                nodeId: spotB.0
            )
        ]

        return ChapterDefinition(
            id: id,
            index: index,
            code: code,
            districtName: districtName,
            title: title,
            subtitle: subtitle,
            gimmick: gimmick,
            gimmickSummary: gimmickSummary,
            timeOfDay: timeOfDay,
            mapBaseAsset: defaultMapBaseAsset(for: id),
            mapGlowAsset: "",
            regionPackId: id,
            biome: biome,
            biomeTag: biome.rawValue,
            stampId: stampId,
            isFreeTrial: false,
            recommendedMinutes: recommendedMinutes,
            nodes: nodes,
            edges: edges,
            metroLoopNodeIds: customMetroLoop ?? [1, 5, 10, 6, 10, 5],
            transitKind: transitKind,
            transitLineHex: transitLineHex,
            policeStartNode: 0,
            policeStartNodeSecondary: 5,
            thiefStartNode: 3,
            extractionNodeIds: [9, 10],
            alternateExtractionNodeIds: [6],
            treasureSpots: spots,
            majorRelic: majorRelic,
            policeOpeningCutscene: policeOpening ?? [
                CutsceneBeat(id: "\(id)_po1", speaker: .narrator, text: openingPolice, mood: .tense, cutsceneImageName: cutsceneImage),
                CutsceneBeat(id: "\(id)_po2", speaker: .q, text: "한태수 형사님, \(districtName) 구역입니다. \(gimmickSummary)", mood: .normal, cutsceneImageName: cutsceneImage),
                CutsceneBeat(id: "\(id)_po3", speaker: .taesu, text: "이번엔 3분 늦은 제보보다 반 박자 먼저 간다.", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: cutsceneImage)
            ],
            thiefOpeningCutscene: thiefOpening ?? [
                CutsceneBeat(id: "\(id)_to1", speaker: .donggu, text: openingThief, mood: .tense, cutsceneImageName: cutsceneImage),
                CutsceneBeat(id: "\(id)_to2", speaker: .q, text: "\(districtName) 구역 신호를 확인했습니다. \(gimmickSummary)", mood: .normal, cutsceneImageName: cutsceneImage)
            ],
            policeTwistCutscene: policeTwist ?? [
                CutsceneBeat(id: "\(id)_pt1", speaker: .q, text: twistLine, mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: cutsceneImage),
                CutsceneBeat(id: "\(id)_pt2", speaker: .taesu, text: "놓치면 다음 도시까지 또 뛰어야 해. 지금 퇴로 끊는다!", mood: .tense, cutsceneImageName: cutsceneImage)
            ],
            thiefTwistCutscene: thiefTwist ?? [
                CutsceneBeat(id: "\(id)_tt1", speaker: .donggu, text: twistLine, mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: cutsceneImage)
            ],
            policeWinCutscene: policeWin ?? [
                CutsceneBeat(id: "\(id)_pw1", speaker: .taesu, text: winLine, mood: .warm)
            ],
            policeLoseCutscene: policeLose ?? [
                CutsceneBeat(id: "\(id)_pl1", speaker: .narrator, text: loseLine, mood: .tense)
            ],
            thiefWinCutscene: thiefWin ?? [
                CutsceneBeat(id: "\(id)_tw1", speaker: .donggu, text: winLine, mood: .warm)
            ],
            thiefLoseCutscene: thiefLose ?? [
                CutsceneBeat(id: "\(id)_tl1", speaker: .taesu, text: loseLine, mood: .warm)
            ],
            cookieCutscene: cookieBeats ?? [
                CutsceneBeat(id: "\(id)_ck1", speaker: .narrator, text: cookieLine, mood: .twist)
            ]
        )
    }

    // MARK: - 대구 서구 (1 Chapter, Index 8)

    public static let daeguSeogu: ChapterDefinition = makeChapter(
        id: "daegu_seogu",
        index: 6,
        code: "EP.01-5",
        districtName: "대구 서구",
        districtTag: "서구",
        title: "염색공단의 야간 화물",
        subtitle: "서대구역과 서부정류장 사이, 붉은 염료 트럭이 두 개의 번호판을 달고 달린다",
        gimmick: .festivalJam,
        gimmickSummary: "야간 교대 차량 정체와 빈 화물 트럭 미끼가 혼선을 일으킵니다!",
        timeOfDay: .nightRain,
        biome: .industrialHighway,
        layout: .grid,
        stampId: "stamp_daegu_seogu_makchang",
        majorRelic: DaeguScenarios.allRelics[4],
        cutsceneImage: "cutscene_daegu_finale",
        nodes: [
            NodeSpec("서구청", .facility, facility: "경찰서"),
            NodeSpec("서대구역", .station, metro: true),
            NodeSpec("염색공단", .facility, facility: "물류창고"),
            NodeSpec("비산시장", .facility, facility: "전통시장"),
            NodeSpec("중리네거리", .junction),
            NodeSpec("내당역", .station, metro: true),
            NodeSpec("서부정류장", .gate, metro: true),
            NodeSpec("평리동", .junction),
            NodeSpec("이현삼거리", .junction),
            NodeSpec("두류네거리", .landmark),
            NodeSpec("감삼역", .gate, metro: true),
            NodeSpec("상리공원", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.50, 0.34),
            (0.36, 0.24),
            (0.20, 0.22),
            (0.64, 0.28),
            (0.46, 0.50),
            (0.76, 0.62),
            (0.58, 0.80),
            (0.68, 0.44),
            (0.32, 0.46),
            (0.82, 0.72),
            (0.66, 0.74),
            (0.16, 0.64)
        ],
        transitKind: .subway,
        transitLineHex: "#00AA80",
        metroLabel: "2호선·서대구선",
        mainRoadLabel: "국채보상로",
        relicSpot: (2, "염색공단 화물 키", "빗물이 고인 하역장 컨테이너 4번, 붉은 페인트 자국 아래."),
        spotA: (6, "서부정류장 시외 승차권", "새벽 첫차 시간표 뒤쪽에 테이프로 붙여 둔 영수증."),
        spotB: (11, "상리공원 벤치 메모", "가로등이 깜빡이는 산책로 끝 벤치 밑 젖은 수첩."),
        openingPolice: "비산동 염색공단에서 무등록 화물 트럭 세 대가 동시에 출발했다. 그중 한 대에 두류공원으로 가는 진짜 열쇠가 실렸다.",
        openingThief: "서대구역 철길 너머 야간 교대 시간이다. 트럭 행렬 사이에 섞이면 두류네거리까지 빠져나갈 수 있다.",
        twistLine: "Q의 경고 — 비산시장 앞 비상등 켜진 트럭 두 대는 전부 미끼다!",
        winLine: "서구의 붉은 빗줄기 속에서 마지막 화물 송장을 회수했다.",
        loseLine: "염색공단 연기 뒤로 번호판 없는 트럭 한 대가 서부정류장을 통과했다.",
        cookieLine: "회수한 송장 하단엔 낯익은 지시문이 적혀 있다 — '다음 수하물은 부산항 영도·남포.'",
        policeOpening: [
            CutsceneBeat(id: "dgs_po1", speaker: .okbun, text: "차 온다, 얼른 먹어. 반고개 무침회 포장해 뒀으니까 서대구 가는 길에 묵어라.", mood: .warm, cutsceneImageName: "cutscene_daegu_finale"),
            CutsceneBeat(id: "dgs_po2", speaker: .q, text: "첫 20분만 상인 목격 제보가 촘촘합니다. 붉은 염료 트럭 세 대 중 진짜를 짚으세요.", mood: .tense, cutsceneImageName: "cutscene_daegu_finale"),
            CutsceneBeat(id: "dgs_po3", speaker: .taesu, text: "빈 차에 속을 만큼 신참은 아니다. 염색공단 출구부터 찌른다.", mood: .tense)
        ],
        thiefOpening: [
            CutsceneBeat(id: "dgs_to1", speaker: .donggu, text: "반고개 골목 눈들이 매섭다. 20분 안에 서부정류장까지 안 빠지면 포위당한다.", mood: .tense, cutsceneImageName: "cutscene_daegu_finale")
        ],
        policeTwist: [
            CutsceneBeat(id: "dgs_pt1", speaker: .taesu, text: "비산시장 앞 비상등 트럭, 전부 빈 껍데기다! 진짜 화물 송장에 파란 끈 매듭이 있다.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "dgs_tt1", speaker: .donggu, text: "형 태식 매듭이다… 이 화물, 처음부터 태수한테 닿으라고 보낸 건가?", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [
            CutsceneBeat(id: "dgs_pw1", speaker: .taesu, text: "송장 끝 파란 매듭, 잡았다. 동구야, 반고개 무침회 식기 전에 불어라.", mood: .warm),
            CutsceneBeat(id: "dgs_pw2", speaker: .okbun, text: "둘 다 손 씻고 앉아라. 젖은 옷 입고 내 식당 바닥 다 베리지 말고.", mood: .warm)
        ],
        policeLose: [
            CutsceneBeat(id: "dgs_pl1", speaker: .narrator, text: "염색공단 붉은 연기 사이로 파란 매듭 트럭이 서부정류장을 통과했다.", mood: .tense),
            CutsceneBeat(id: "dgs_pl2", speaker: .donggu, text: "태수야, 이번엔 빈 차가 아니었다. 부산항 부두에 먼저 닿으면 늦는다.", mood: .tense)
        ],
        thiefWin: [
            CutsceneBeat(id: "dgs_tw1", speaker: .donggu, text: "서부정류장 막차 탔다. 태수 놈, 내 대신 옥분 이모 막창값 좀 계산해라.", mood: .warm),
            CutsceneBeat(id: "dgs_tw2", speaker: .okbun, text: "장부에 '동구' 빚 한 줄 올려 둔다. 부산 가서 죽지 말고 살아 돌아와라.", mood: .tense)
        ],
        thiefLose: [
            CutsceneBeat(id: "dgs_tl1", speaker: .taesu, text: "빈 트럭 세 대 뒤로 숨을 줄 알았나. 파란 매듭 하나면 니 동선 다 보인다.", mood: .tense),
            CutsceneBeat(id: "dgs_tl2", speaker: .donggu, text: "쳇… 수갑 차기 전에 저 젖은 송장만은 형 태식이 쪽에 닿게 놔둬라.", mood: .warm)
        ],
        cookieBeats: [
            CutsceneBeat(id: "dgs_ck1", speaker: .narrator, text: "송장 끝 수신처에 파란 잉크가 번져 있었다 — '부산항 영도구, 한태식.'", mood: .twist)
        ]
    )

    // MARK: - 부산광역시 (4 New Chapters, Indices 9...12)

    public static let busanJunggu: ChapterDefinition = makeChapter(
        id: "busan_junggu",
        index: 8,
        code: "EP.02-2",
        districtName: "부산 중구",
        districtTag: "중구",
        title: "자갈치와 책방골목의 밤",
        subtitle: "비린내와 오래된 잉크 냄새가 겹치는 남포동 골목에서 두 번째 송금 장부가 나온다",
        gimmick: .hanokCrowd,
        gimmickSummary: "국제시장·남포동 야시장 인파가 골목 이동을 늦추고 목격 제보를 늘립니다!",
        timeOfDay: .dawn,
        biome: .harborCoast,
        layout: .harbor,
        stampId: "stamp_busan_jagalchi",
        majorRelic: NationalScenarios.busanEnvelopeRelic,
        cutsceneImage: "cutscene_busan_bridge",
        nodes: [
            NodeSpec("중부경찰서", .facility, facility: "경찰서"),
            NodeSpec("남포역", .station, metro: true),
            NodeSpec("자갈치시장", .facility, facility: "전통시장"),
            NodeSpec("국제시장", .facility, facility: "전통시장"),
            NodeSpec("광복로", .junction),
            NodeSpec("중앙역", .station, metro: true),
            NodeSpec("충무동교차로", .gate, metro: true),
            NodeSpec("부평깡통시장", .facility, facility: "식당"),
            NodeSpec("보수동 책방골목", .landmark),
            NodeSpec("용두산공원", .landmark),
            NodeSpec("부산역 진입로", .gate, metro: true),
            NodeSpec("40계단 기념비", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.56, 0.28),
            (0.54, 0.64),
            (0.42, 0.78),
            (0.34, 0.48),
            (0.46, 0.56),
            (0.72, 0.46),
            (0.18, 0.74),
            (0.24, 0.42),
            (0.24, 0.22),
            (0.58, 0.48),
            (0.82, 0.22),
            (0.78, 0.60)
        ],
        transitKind: .subway,
        transitLineHex: "#F06A00",
        metroLabel: "부산 1호선",
        mainRoadLabel: "구덕로",
        relicSpot: (8, "책방골목 송금 사본", "가장 좁은 고서점 맨 위 칸, '항해일지' 책갈피 사이."),
        spotA: (2, "자갈치 어판장 쪽지", "새벽 경매 종이 울리기 전 젖은 얼음 상자 옆."),
        spotB: (11, "40계단 흑백 사진", "계단 난간 안쪽 철판에 끼워 둔 오래된 필름."),
        openingPolice: "영도대교를 건넌 송금 봉투의 발신처가 남포동 고서점으로 찍혔다. 시장 인파가 몰리기 전에 덮쳐야 한다.",
        openingThief: "보수동 책방골목에 형 태식의 마지막 장부 사본이 있다. 깡통시장 쪽으로 돌면 추격선을 흔들 수 있다.",
        twistLine: "국제시장 전광판이 꺼졌다 — 사설 제보가 동시에 다섯 건이나 폭주한다!",
        winLine: "책방골목 먼지 사이에서 형제의 이름으로 묶인 송금 사본을 찾아냈다.",
        loseLine: "자갈치 새벽 경매 종소리 속에 검은 우산 하나가 인파로 사라졌다.",
        cookieLine: "사진 뒷면엔 서면 교차로 지도와 붉은 동그라미 하나가 그려져 있었다.",
        policeOpening: [
            CutsceneBeat(id: "bsj_po1", speaker: .taesu, text: "형, 매달 만 원 보내라더니… 책방골목 고서점에 왜 내 이름 영수증이 꽂혀 있노.", mood: .tense, cutsceneImageName: "cutscene_busan_bridge"),
            CutsceneBeat(id: "bsj_po2", speaker: .q, text: "국제시장 인파 제보가 쏟아집니다. 남포동 골목에서 형님의 발자국을 먼저 잡으세요.", mood: .normal)
        ],
        thiefOpening: [
            CutsceneBeat(id: "bsj_to1", speaker: .taesik, text: "집 소는 애초에 없었다. 대구 아파트 12층에서 니 등록금 대려다 이 바닥까지 왔다.", mood: .warm, cutsceneImageName: "cutscene_busan_bridge")
        ],
        policeTwist: [
            CutsceneBeat(id: "bsj_pt1", speaker: .taesik, text: "동생아, 국제시장서 나 못 본 척 좀 해라. 니 공무원 얼굴 먹칠할까 봐.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "bsj_tt1", speaker: .taesik, text: "전광판이 꺼졌다… 그래도 내 동생 몫 봉투는 안 놓친다.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "bsj_pw1", speaker: .taesu, text: "형, 그 피 묻은 빚 이제 끝이다. 오늘부로 내가 다 짊어질게.", mood: .tense)],
        policeLose: [
            CutsceneBeat(id: "bsj_pl1", speaker: .narrator, text: "자갈치 새벽 경매 종소리 뒤로, 검은 우산 쓴 형의 등이 인파에 묻혔다.", mood: .tense),
            CutsceneBeat(id: "bsj_pl2", speaker: .taesik, text: "공무원 동생아, 책방골목선 눈 감아 도라. 다음엔 니가 나 잡을 차례다.", mood: .warm)
        ],
        thiefWin: [CutsceneBeat(id: "bsj_tw1", speaker: .taesik, text: "꼼장어 한 접시 값 냅두고 간다. 입금자명은 '이제니돈써'.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "bsj_tl1", speaker: .taesu, text: "형, 40계단 끝이다. 책갈피 속 영수증, 이제 내한테 넘겨라.", mood: .tense),
            CutsceneBeat(id: "bsj_tl2", speaker: .taesik, text: "수갑이 차갑네… 니 등록금 봉투 쥐던 손보단 그래도 덜 떨린다.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "bsj_ck1", speaker: .narrator, text: "책갈피 속 영수증 — 수신인 끝 글자가 각각 '수'와 '오'인 봉투 두 장의 번호가 적혀 있었다.", mood: .twist)]
    )

    public static let busanBusanjin: ChapterDefinition = makeChapter(
        id: "busan_busanjin",
        index: 9,
        code: "EP.02-3",
        districtName: "부산 부산진구",
        districtTag: "부산진",
        title: "서면 네온과 사라진 공구함",
        subtitle: "부산의 심장부 서면교차로, 네온사인 아래 25초마다 CCTV가 회전한다",
        gimmick: .cctvSweep,
        gimmickSummary: "관제 CCTV가 주기적으로 도심 간선도로를 스캔해 위치를 노출합니다!",
        timeOfDay: .nightRain,
        biome: .metroDowntown,
        layout: .grid,
        stampId: "stamp_busan_seomyeon_gukbap",
        majorRelic: NationalScenarios.busanEnvelopeRelic,
        cutsceneImage: "cutscene_busan_bridge",
        nodes: [
            NodeSpec("부산진경찰서", .facility, facility: "경찰서"),
            NodeSpec("서면교차로", .station, metro: true),
            NodeSpec("부전시장", .facility, facility: "전통시장"),
            NodeSpec("전포카페거리", .landmark),
            NodeSpec("서면1번가", .junction),
            NodeSpec("범내골역", .station, metro: true),
            NodeSpec("부산시민공원", .gate, metro: true),
            NodeSpec("전포역", .station),
            NodeSpec("가야대로", .junction),
            NodeSpec("황령터널 입구", .gate),
            NodeSpec("문현금융단지", .gate, metro: true),
            NodeSpec("송상현광장", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.32, 0.56),
            (0.52, 0.50),
            (0.54, 0.30),
            (0.68, 0.58),
            (0.44, 0.48),
            (0.52, 0.72),
            (0.26, 0.22),
            (0.66, 0.68),
            (0.18, 0.52),
            (0.84, 0.64),
            (0.64, 0.82),
            (0.64, 0.20)
        ],
        transitKind: .subway,
        transitLineHex: "#81BF48",
        metroLabel: "1·2호선 환승",
        mainRoadLabel: "중앙대로",
        relicSpot: (3, "전포 공방 열쇠뭉치", "폐업한 공구상 셔터 틈새에 매달린 녹슨 쇠열쇠."),
        spotA: (2, "부전시장 약재 전표", "시장 북문 끝 약초 냄새 나는 포장마차 밑."),
        spotB: (11, "광장 분수대 봉투", "야간 조명이 꺼진 벤치 틈에 접힌 만 원짜리."),
        openingPolice: "서면 지하상가 환승구에서 동일한 얼굴이 3분 간격으로 세 방향에 찍혔다. CCTV 스캔 주기에 맞춰 포위망을 조여라.",
        openingThief: "서면 한복판은 사각지대가 없다. 전포 카페거리 뒷골목을 타고 해운대로 넘어갈 준비를 해라.",
        twistLine: "관제실 경보 — 1·2호선 환승 통로 카메라가 일제히 서면교차로를 비춘다!",
        winLine: "빗물 번진 네온 아래, 공구함과 함께 봉인된 영도 부두 명부를 확보했다.",
        loseLine: "범내골 막차 경고음이 울리며 도둑의 신호가 황령터널 너머로 끊겼다.",
        cookieLine: "열쇠에 새겨진 다음 목적지: '해운대 마린시티, 동백섬 파도 끝.'",
        policeOpening: [
            CutsceneBeat(id: "bsb_po1", speaker: .taesu, text: "형이랑 똑같은 얼굴이 서면 환승구 세 곳에 동시에 찍혔다고?", mood: .tense, cutsceneImageName: "cutscene_busan_bridge"),
            CutsceneBeat(id: "bsb_po2", speaker: .q, text: "25초 주기 관제 스캔이 돕니다. 카메라보다 먼저 전포 공구함을 확보하세요.", mood: .normal)
        ],
        thiefOpening: [
            CutsceneBeat(id: "bsb_to1", speaker: .taesik, text: "동생 퇴직금 받아 주려다 이 회사 운반책이 됐다. 이 명부만 챙기면 손 씻는다.", mood: .tense, cutsceneImageName: "cutscene_busan_bridge")
        ],
        policeTwist: [CutsceneBeat(id: "bsb_pt1", speaker: .narrator, text: "부두 명부 맨 아래 한 줄 — '배 회장님 쾌유 기원' 사진 옆 '전역 D-1' 시계.", mood: .twist, triggerBlackAndWhiteSlash: true)],
        thiefTwist: [CutsceneBeat(id: "bsb_tt1", speaker: .taesik, text: "배 회장 휠체어 밀던 놈… 거기 왜 태수 동기 이름이 적혀 있노?", mood: .twist, triggerBlackAndWhiteSlash: true)],
        policeWin: [CutsceneBeat(id: "bsb_pw1", speaker: .taesu, text: "형, 이 짐은 이제 내가 든다. 배 회장 장부 끝까지 쫓는다.", mood: .tense)],
        policeLose: [
            CutsceneBeat(id: "bsb_pl1", speaker: .narrator, text: "서면 교차로 네온이 빗물에 번지고, 황령터널 쪽으로 마지막 신호가 끊겼다.", mood: .tense),
            CutsceneBeat(id: "bsb_pl2", speaker: .taesu, text: "형, 배 회장 휠체어 밀던 놈 시계는 봤다… 서면 공구함 놓치면 끝이다.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "bsb_tw1", speaker: .taesik, text: "공구함 열쇠만 남긴다. 황령터널 너머 해운대서 보자.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "bsb_tl1", speaker: .taesu, text: "CCTV 스캔 멎는 틈에 길 막았다. 형, 부두 명부 이리 도라.", mood: .tense),
            CutsceneBeat(id: "bsb_tl2", speaker: .taesik, text: "이 못난 형 때문에 네가 빗속에 서 있네. 부두 명부만은 네 손으로 봉인해.", mood: .tense)
        ],
        cookieBeats: [CutsceneBeat(id: "bsb_ck1", speaker: .okbun, text: "전화 받았다 — 차 온다, 얼른 먹어. 형님한테 안부 전해 도라.", mood: .warm)]
    )

    public static let busanHaeundae: ChapterDefinition = makeChapter(
        id: "busan_haeundae",
        index: 10,
        code: "EP.02-4",
        districtName: "부산 해운대구",
        districtTag: "해운대",
        title: "동백섬의 바뀐 접선지",
        subtitle: "파도와 마천루 사이, 햇살이 기울면 북쪽 출구가 닫히고 남쪽 부두가 열린다",
        gimmick: .fountainShift,
        gimmickSummary: "시간이 지나면 주요 탈출 경로가 바다 쪽 예비 선착장으로 전환됩니다!",
        timeOfDay: .day,
        biome: .harborCoast,
        layout: .harbor,
        stampId: "stamp_busan_haeundae_hotteok",
        majorRelic: NationalScenarios.busanEnvelopeRelic,
        cutsceneImage: "cutscene_busan_bridge",
        nodes: [
            NodeSpec("해운대경찰서", .facility, facility: "경찰서"),
            NodeSpec("해운대역", .station, metro: true),
            NodeSpec("구남로 광장", .landmark),
            NodeSpec("해운대해수욕장", .landmark),
            NodeSpec("마린시티", .junction),
            NodeSpec("센텀시티역", .station, metro: true),
            NodeSpec("동백섬 입구", .gate, metro: true),
            NodeSpec("영화의전당", .facility, facility: "은행"),
            NodeSpec("달맞이길", .junction),
            NodeSpec("광안대교 요금소", .gate),
            NodeSpec("미포철길", .gate, metro: true),
            NodeSpec("청사포 등대", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.44, 0.32),
            (0.54, 0.38),
            (0.56, 0.54),
            (0.58, 0.66),
            (0.36, 0.64),
            (0.18, 0.34),
            (0.40, 0.78),
            (0.14, 0.48),
            (0.80, 0.52),
            (0.22, 0.74),
            (0.78, 0.68),
            (0.88, 0.58)
        ],
        transitKind: .subway,
        transitLineHex: "#81BF48",
        metroLabel: "부산 2호선",
        mainRoadLabel: "해운대해변로",
        relicSpot: (7, "영화의전당 영수증", "매표소 뒤편 유리 벽면 하단, 날짜가 지워진 보관증."),
        spotA: (2, "구남로 엽서", "씨앗호떡 가게 옆 관광 안내판 뒤에 붙은 메모."),
        spotB: (11, "청사포 등대 암호", "붉은 등대 철문 안쪽에 분필로 적은 숫자 네 자리."),
        openingPolice: "마린시티 앞 해상 CCTV에 의심 보트가 포착됐다. 접선지가 바뀌기 전에 해변선과 센텀시티를 동시에 차단해라.",
        openingThief: "해수욕장 인파를 건너면 미포철길로 빠질 수 있다. 신호가 바뀌는 순간 동백섬 너머로 돌진한다.",
        twistLine: "해운대 해상 경보 — 기존 출구가 봉쇄되고 대체 선착장이 열렸다!",
        winLine: "푸른 수평선 위로 떠오른 마지막 송금 기록을 경찰 증거함에 봉인했다.",
        loseLine: "광안대교 요금소 너머 흰 요트 한 척이 파도 사이로 멀어졌다.",
        cookieLine: "분필 숫자 4자리는 부산항 전역 수송차 1·2호의 합류 시각이었다.",
        policeOpening: [
            CutsceneBeat(id: "bsh_po1", speaker: .taesu, text: "형, 배 위에서도 동생 월급봉투만 걱정했제? 이제 솔직히 말해라.", mood: .tense, cutsceneImageName: "cutscene_busan_bridge"),
            CutsceneBeat(id: "bsh_po2", speaker: .taesik, text: "니가 경찰 돼서 날 잡으러 올 줄은 몰랐다. 동백섬 출구 바뀌기 전에 따라와 봐라.", mood: .warm)
        ],
        thiefOpening: [
            CutsceneBeat(id: "bsh_to1", speaker: .taesik, text: "봉투 두 장 중 '오' 쪽은 아직 못 줬다. 파도 소리 크니까 숨 돌리기 딱 좋네.", mood: .warm, cutsceneImageName: "cutscene_busan_bridge")
        ],
        policeTwist: [CutsceneBeat(id: "bsh_pt1", speaker: .taesu, text: "잠깐… '수'는 나고, '오'는 대체 누군데?", mood: .twist, triggerBlackAndWhiteSlash: true)],
        thiefTwist: [CutsceneBeat(id: "bsh_tt1", speaker: .taesik, text: "둘 다 내 동생이다. 그 말, 사진 뒤에 눌러 써 뒀다.", mood: .twist, triggerBlackAndWhiteSlash: true)],
        policeWin: [CutsceneBeat(id: "bsh_pw1", speaker: .taesu, text: "수갑 채우기 전에 씨앗호떡 하나 묵고 가자. 식으면 맛없다.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "bsh_pl1", speaker: .narrator, text: "광안대교 요금소 너머 흰 요트 불빛이 파도 뒤로 작게 지워졌다.", mood: .tense),
            CutsceneBeat(id: "bsh_pl2", speaker: .taesu, text: "'오' 봉투 주인이 누군지도 못 묻고… 형, 바다까지 가면 진짜 못 돌아온다.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "bsh_tw1", speaker: .taesik, text: "광안대교 건너면 진짜 마지막 출항이다. 건강해라, 내 동생.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "bsh_tl1", speaker: .taesu, text: "미포철길 앞, 막다른 길이다. 씨앗호떡 다 식기 전에 손 내놔라, 형.", mood: .warm),
            CutsceneBeat(id: "bsh_tl2", speaker: .taesik, text: "동생 손에 잡히니 맘이 편하네. 사진 뒤 글씨, 꼭 두 번 읽어라.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "bsh_ck1", speaker: .narrator, text: "청사포 등대 철문에 분필로 적힌 네 자리 — 부산항 이중 수송차 합류 시각.", mood: .twist)]
    )

    public static let busanFinale: ChapterDefinition = makeChapter(
        id: "busan_finale",
        index: 11,
        code: "EP.02-FINAL",
        districtName: "부산 전역",
        districtTag: "부산",
        title: "부산항 마지막 출항",
        subtitle: "영도·남포·서면·해운대를 잇는 이중 수송차가 광안대교에서 마주 선다",
        gimmick: .finaleConvoy,
        gimmickSummary: "1·2호 수송차가 분산 합류합니다! 205초 안에 브로커의 진짜 항로를 읽어 내세요.",
        timeOfDay: .nightRain,
        biome: .harborCoast,
        layout: .finale,
        stampId: "stamp_busan_finale_odeng",
        majorRelic: NationalScenarios.busanEnvelopeRelic,
        cutsceneImage: "cutscene_busan_bridge",
        nodes: [
            NodeSpec("부산경찰청", .facility, facility: "경찰서"),
            NodeSpec("부산역", .station, metro: true),
            NodeSpec("영도대교", .landmark),
            NodeSpec("서면교차로", .junction),
            NodeSpec("광안대교 서단", .junction),
            NodeSpec("센텀시티", .station, metro: true),
            NodeSpec("자갈치부두", .gate, metro: true),
            NodeSpec("부산대교", .junction),
            NodeSpec("해운대해변", .landmark),
            NodeSpec("부산항 신항", .gate),
            NodeSpec("김해공항 연결선", .gate, metro: true),
            NodeSpec("태종대 등대", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.48, 0.40),
            (0.40, 0.62),
            (0.38, 0.76),
            (0.48, 0.48),
            (0.68, 0.58),
            (0.76, 0.40),
            (0.28, 0.72),
            (0.44, 0.74),
            (0.86, 0.48),
            (0.14, 0.78),
            (0.18, 0.30),
            (0.44, 0.88)
        ],
        transitKind: .subway,
        transitLineHex: "#F06A00",
        metroLabel: "부산 광역철도",
        mainRoadLabel: "광안대로",
        relicSpot: (2, "만 원짜리 송금 봉투 원본", "영도대교 교각 아래 방수통 속 두 형제의 진짜 서류."),
        spotA: (6, "신항 출항 명단", "컨테이너 검수소 서랍 속 마지막 줄이 찢긴 화물표."),
        spotB: (11, "태종대 최후 무전기", "폭우 속에서도 빨간 LED가 꺼지지 않는 구형 단말기."),
        openingPolice: "부산 전역의 항만과 대교가 비로 잠겼다. 배후의 이중 수송차가 합류하기 전에 영도부터 해운대까지 총력 차단망을 펼쳐라.",
        openingThief: "형 태식이 지켜 낸 마지막 밤이다. 수송차 신호 두 개 중 진짜 배를 잡아 대전을 향해 빠져나간다.",
        twistLine: "광안대교 위 모든 가로등이 동시에 깜빡였다 — 수송차 두 대가 서로 교차했다!",
        winLine: "빗속의 부산항, 두 형제의 사연이 담긴 만 원 봉투가 마침내 빛을 보았다.",
        loseLine: "멀어지는 화물선 뱃고동 너머, 다음 암호 좌표 '대전 한빛탑'이 찍혔다.",
        cookieLine: "무전기 잡음 사이로 Q의 목소리가 스쳤다 — '다음은 국토의 중심, 대전에서 만납시다.'",
        policeOpening: [
            CutsceneBeat(id: "bsf_po1", speaker: .taesik, text: "니 졸업시키고 손 씻을랬다. 형은 이 한마디면 됐다.", mood: .warm, cutsceneImageName: "cutscene_busan_bridge"),
            CutsceneBeat(id: "bsf_po2", speaker: .taesu, text: "형, 피 묻은 부두 장부 오늘 끝낸다. 광안대교 수송차 두 대, 내가 다 세운다.", mood: .tense, cutsceneImageName: "cutscene_busan_bridge")
        ],
        thiefOpening: [
            CutsceneBeat(id: "bsf_to1", speaker: .taesik, text: "영도에서 태종대까지, 내 동생한테 부끄럽지 않은 마지막 항해다.", mood: .warm, cutsceneImageName: "cutscene_busan_bridge")
        ],
        policeTwist: [CutsceneBeat(id: "bsf_pt1", speaker: .taesik, text: "퇴직금 장부 발주자… 배 회장이다. 니 회사 사장 휠체어 밀던 놈 시계도 '전역 D-1'이었어.", mood: .twist, triggerBlackAndWhiteSlash: true)],
        thiefTwist: [CutsceneBeat(id: "bsf_tt1", speaker: .q, text: "부산항 1·2호 수송차 교차! 이제 대전 한빛탑이 다음 무대예요.", mood: .twist, triggerBlackAndWhiteSlash: true)],
        policeWin: [
            CutsceneBeat(id: "bsf_pw1", speaker: .narrator, text: "태식은 수갑 찬 손으로 동생의 삐뚤어진 넥타이를 고쳐 주었다.", mood: .warm),
            CutsceneBeat(id: "bsf_pw2", speaker: .taesik, text: "인자 형 밥값 니가 내라. 공무원 월급 받제?", mood: .warm)
        ],
        policeLose: [
            CutsceneBeat(id: "bsf_pl1", speaker: .narrator, text: "광안대교 뱃고동이 빗줄기를 갈랐다. 수송차 한 대가 끝내 영도를 벗어났다.", mood: .tense),
            CutsceneBeat(id: "bsf_pl2", speaker: .taesik, text: "미안타, 동생아. 만 원 봉투는 대전 한빛탑에 두고 간다. 밥 굶지 마라.", mood: .warm)
        ],
        thiefWin: [CutsceneBeat(id: "bsf_tw1", speaker: .taesik, text: "마지막 만 원 돌려보낸다. 입금자명은 '이제니돈써'.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "bsf_tl1", speaker: .taesu, text: "부산항 마지막 출항, 내가 막았다. 형… 이제 도망 안 가도 된다.", mood: .tense),
            CutsceneBeat(id: "bsf_tl2", speaker: .taesik, text: "배 회장 장부, 이제 니 책상 위에 올려 놔라. 내 몫까지 갚아 도라.", mood: .warm)
        ],
        cookieBeats: [
            CutsceneBeat(id: "bsf_ck1", speaker: .baeChairman, text: "휠체어? 내 다리 멀쩡하네… VIP 자선 경매 초대장 하나만 도로 주게.", mood: .twist),
            CutsceneBeat(id: "bsf_ck2", speaker: .narrator, text: "'수'와 '오' 봉투 두 장이 대전행 열차 시간표 위에 놓였다.", mood: .twist)
        ]
    )

    // MARK: - 대전광역시 (5 Chapters, Indices 13...17)

    public static let daejeonJunggu: ChapterDefinition = makeChapter(
        id: "daejeon_junggu",
        index: 15,
        code: "EP.04-1",
        districtName: "대전 중구",
        districtTag: "대전중구",
        title: "은행동 골목과 3분 전 영상",
        subtitle: "성심당 앞 인파를 스쳐 간 남자, 그런데 화면 속 시계는 3분 전을 가리킨다",
        gimmick: .delayedFootage,
        gimmickSummary: "최초 목격 영상이 3분 지연되어 도착합니다! 실제 이동 경로를 추론하세요.",
        timeOfDay: .day,
        biome: .historicMarket,
        layout: .market,
        stampId: "stamp_daejeon_soboro",
        majorRelic: relicDaejeonHanbit,
        cutsceneImage: "cutscene_daejeon_hanbit",
        nodes: [
            NodeSpec("대전중부경찰서", .facility, facility: "경찰서"),
            NodeSpec("중앙로역", .station, metro: true),
            NodeSpec("은행동 으능정이", .landmark),
            NodeSpec("성심당 본점", .facility, facility: "식당"),
            NodeSpec("대흥동 문화거리", .junction),
            NodeSpec("서대전네거리역", .station, metro: true),
            NodeSpec("목척교", .gate, metro: true),
            NodeSpec("옛 충남도청", .landmark),
            NodeSpec("중구청역", .junction),
            NodeSpec("보문산 입구", .gate),
            NodeSpec("오룡역", .gate, metro: true),
            NodeSpec("테미오래", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.36),
            (0.52, 0.28),
            (0.62, 0.26),
            (0.66, 0.38),
            (0.60, 0.50),
            (0.36, 0.64),
            (0.72, 0.20),
            (0.52, 0.54),
            (0.44, 0.48),
            (0.48, 0.82),
            (0.24, 0.58),
            (0.68, 0.76)
        ],
        transitKind: .subway,
        transitLineHex: "#007448",
        metroLabel: "대전 1호선",
        mainRoadLabel: "중앙로",
        relicSpot: (3, "빵 봉투 속 중계 메모", "노란 종이봉투 밑바닥에 겹쳐 접힌 연구단지 출입 기록."),
        spotA: (7, "도청 계단 열쇠", "붉은 벽돌 처마 아래 낙엽에 덮인 황동 보관함 키."),
        spotB: (11, "테미오래 필름 통", "낡은 관사 우편함에 꽂힌 흑백 사진 한 장."),
        openingPolice: "부산에서 사라진 칩의 신호가 대전 은행동 한복판에서 잡혔다. 지연된 제보 영상에 속지 말고 실시간 도보망을 확인해라.",
        openingThief: "으능정이 스카이로드 아래선 시선이 분산된다. 성심당 골목을 거쳐 목척교로 빠져나갈 틈이 있다.",
        twistLine: "제보 시각 오류 확인 — 용의자는 이미 성심당을 지나 대흥동으로 빠졌다!",
        winLine: "은행동 골목의 소음 속에서도 3분의 시차를 꿰뚫어 첫 단서를 압수했다.",
        loseLine: "빵 굽는 냄새가 번진 골목 끝, 그림자는 중앙로역 계단 아래로 사라졌다.",
        cookieLine: "메모 끝에 적힌 철도 번호: '대전역 02번 홈, 소제동 옛 철길.'",
        policeOpening: [
            CutsceneBeat(id: "djj_po1", speaker: .narrator, text: "대학 졸업작품 버스 예측 장치. 시연 날 버스는 안 왔고 교수만 상을 받았다.", mood: .tense, cutsceneImageName: "cutscene_daejeon_hanbit"),
            CutsceneBeat(id: "djj_po2", speaker: .taesu, text: "교수님, 제 이름이 또 빠졌습니다. 이번엔 도망친 상금까지 제 이름표가 없네요.", mood: .tense)
        ],
        thiefOpening: [
            CutsceneBeat(id: "djj_to1", speaker: .professor, text: "내 제자가 내 논문을 가로챘네! 성심당 줄 끝까지 숨어서라도 찾아야 해.", mood: .tense, cutsceneImageName: "cutscene_daejeon_hanbit")
        ],
        policeTwist: [
            CutsceneBeat(id: "djj_pt1", speaker: .taesu, text: "오탈자까지 똑같아… '대중교통의 핵심은 정시 퇴근이다'.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "djj_tt1", speaker: .professor, text: "이 문장은 내 독창적인 철학일세! …아, 원본이 한태수 거였나?", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "djj_pw1", speaker: .professor, text: "조서에 공동 저자로 이름 올려 주겠네. 제1저자는 당연히 나고.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "djj_pl1", speaker: .narrator, text: "튀김소보로 냄새가 골목을 메운 3분 사이, 교수님은 중앙로역으로 사라졌다.", mood: .tense),
            CutsceneBeat(id: "djj_pl2", speaker: .professor, text: "역시 현장 감각이 3분 늦는군, 한태수. 논문 보완해서 다시 제출하게.", mood: .warm)
        ],
        thiefWin: [CutsceneBeat(id: "djj_tw1", speaker: .professor, text: "한태수, 논문 수정 요청 보냈네. 마감은 어제였어.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "djj_tl1", speaker: .taesu, text: "오탈자까지 내 건데, 교수님이 제 논문 들고 성심당 줄까지 서십니까?", mood: .tense),
            CutsceneBeat(id: "djj_tl2", speaker: .professor, text: "허, 연구윤리 심의 전에 붙잡히다니. 제1저자는 자네 이름 먼저 적어 두지.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "djj_ck1", speaker: .narrator, text: "튀김소보로 봉투 아래 연구실 메모 — '진짜최종 파일 금지 · 차 조교'.", mood: .twist)]
    )

    public static let daejeonDonggu: ChapterDefinition = makeChapter(
        id: "daejeon_donggu",
        index: 16,
        code: "EP.04-2",
        districtName: "대전 동구",
        districtTag: "대전동구",
        title: "대전역 이중 수하물 전표",
        subtitle: "가락국수 김 사이로 스쳐 간 화물칸 — 같은 번호의 운송장이 두 장 찍혔다",
        gimmick: .dualWaybill,
        gimmickSummary: "가짜와 진짜 운송장 제보가 동시에 뜹니다! 현장 교차 확인으로 가려내세요.",
        timeOfDay: .dawn,
        biome: .industrialHighway,
        layout: .grid,
        stampId: "stamp_daejeon_garakguksu",
        majorRelic: relicDaejeonHanbit,
        cutsceneImage: "cutscene_daejeon_hanbit",
        nodes: [
            NodeSpec("대전동부경찰서", .facility, facility: "경찰서"),
            NodeSpec("대전역", .station, metro: true),
            NodeSpec("중앙시장", .facility, facility: "전통시장"),
            NodeSpec("소제동 철도관사", .landmark),
            NodeSpec("대동역", .station),
            NodeSpec("신흥역", .station, metro: true),
            NodeSpec("대전복합터미널", .gate, metro: true),
            NodeSpec("우송대 삼거리", .junction),
            NodeSpec("가오동 네거리", .junction),
            NodeSpec("식장산 진입로", .gate),
            NodeSpec("판암역", .gate, metro: true),
            NodeSpec("대청호 전망길", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.56),
            (0.28, 0.44),
            (0.20, 0.48),
            (0.36, 0.34),
            (0.44, 0.46),
            (0.52, 0.60),
            (0.32, 0.18),
            (0.56, 0.34),
            (0.60, 0.74),
            (0.82, 0.78),
            (0.72, 0.58),
            (0.86, 0.34)
        ],
        transitKind: .subway,
        transitLineHex: "#007448",
        metroLabel: "대전 1호선·경부선",
        mainRoadLabel: "동서대로",
        relicSpot: (3, "소제동 철길 보관함", "낡은 붉은 벽돌 관사 뒤편, 떼어 낸 나무판 안쪽."),
        spotA: (2, "중앙시장 수하물표", "아침 생선 트럭 옆에 떨어진 찢긴 송장 조각."),
        spotB: (11, "대청호 새벽 쪽지", "안개 낀 정자 기둥 뒤에 끼어 둔 방수 봉투."),
        openingPolice: "대전역 화물 플랫폼에서 두 장의 운송장이 동시에 접수됐다. 하나는 시장으로, 하나는 소제동으로 향했다.",
        openingThief: "새벽 기차가 떠나는 틈을 타 가짜 전표를 흘린다. 복합터미널이나 판암역 쪽으로 빠지면 시간이 벌린다.",
        twistLine: "운송장 대조 경보 — 붉은 도장이 찍힌 화물은 대전역이 아니라 소제동에 있다!",
        winLine: "안개 걷힌 대전역 앞에서 가짜 전표를 걷어 내고 진짜 장부를 손에 넣었다.",
        loseLine: "경부선 하행 열차의 기적 소리가 새벽 공기를 가르며 멀어졌다.",
        cookieLine: "장부 마지막 페이지엔 둔산 정부청사 출입 코드 네 자리가 적혀 있었다.",
        policeOpening: [
            CutsceneBeat(id: "djd_po1", speaker: .professor, text: "자네가 이 시간에 여기 올 줄 알았네.", mood: .tense, cutsceneImageName: "cutscene_daejeon_hanbit"),
            CutsceneBeat(id: "djd_po2", speaker: .taesu, text: "그거 제가 짰잖아요. 버스 예측 알고리즘.", mood: .warm)
        ],
        thiefOpening: [
            CutsceneBeat(id: "djd_to1", speaker: .professor, text: "논문 표지처럼 운송장도 두 장이면 안전하지. 소제동 철길로 간다.", mood: .tense, cutsceneImageName: "cutscene_daejeon_hanbit")
        ],
        policeTwist: [
            CutsceneBeat(id: "djd_pt1", speaker: .taesu, text: "연구비 영수증에 '인천행 악기 운송비 · 한태오'가 두 장… 교수님, 이거 뭡니까?", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "djd_tt1", speaker: .professor, text: "허, 한태수 자네 개명했나? 얼굴이 똑같아서 두 번 준 줄 알았지.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "djd_pw1", speaker: .taesu, text: "가락국수 불기 전에 잡았습니다. 이제 진짜 저자란에 제 이름 쓰시죠.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "djd_pl1", speaker: .narrator, text: "경부선 하행 기적 소리에 묻혀, 진짜 운송장은 소제동 새벽 안개로 떠났다.", mood: .tense),
            CutsceneBeat(id: "djd_pl2", speaker: .taesu, text: "'인천행 악기 운송비 · 한태오'… 영수증 두 장, 끝내 놓쳤다.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "djd_tw1", speaker: .professor, text: "인용 표시만 빼면 감쪽같군! 다음 정거장은 둔산이네.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "djd_tl1", speaker: .taesu, text: "이중 전표로 눈속임하셨죠? 대전역 가락국수 다 불기 전에 압수합니다.", mood: .tense),
            CutsceneBeat(id: "djd_tl2", speaker: .professor, text: "차 조교 말이 맞았군. '진짜최종' 파일은 건드리는 게 아니었어.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "djd_ck1", speaker: .chaDaeri, text: "진짜최종 파일 금지라고 몇 번을 말했습니까, 한태수 씨…", mood: .twist)]
    )

    public static let daejeonSeogu: ChapterDefinition = makeChapter(
        id: "daejeon_seogu",
        index: 17,
        code: "EP.04-3",
        districtName: "대전 서구",
        districtTag: "대전서구",
        title: "둔산 격자 도로의 감시망",
        subtitle: "반듯한 바둑판 도로, 모든 사거리에 설치된 카메라가 동시에 고개를 돌린다",
        gimmick: .cctvSweep,
        gimmickSummary: "둔산 간선도로 CCTV가 일정 주기로 전 구간을 스캔합니다!",
        timeOfDay: .day,
        biome: .metroDowntown,
        layout: .grid,
        stampId: "stamp_daejeon_kalguksu",
        majorRelic: relicDaejeonHanbit,
        cutsceneImage: "cutscene_daejeon_hanbit",
        nodes: [
            NodeSpec("대전둔산경찰서", .facility, facility: "경찰서"),
            NodeSpec("시청역", .station, metro: true),
            NodeSpec("정부대전청사", .facility, facility: "은행"),
            NodeSpec("보라매공원", .landmark),
            NodeSpec("갤러리아 타임월드", .landmark),
            NodeSpec("탄방역", .station, metro: true),
            NodeSpec("월평역", .gate, metro: true),
            NodeSpec("둔산동 먹자골목", .facility, facility: "식당"),
            NodeSpec("갈마네거리", .junction),
            NodeSpec("용문역", .gate),
            NodeSpec("갑천대교", .gate, metro: true),
            NodeSpec("남선공원", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.56, 0.32),
            (0.60, 0.44),
            (0.46, 0.20),
            (0.56, 0.26),
            (0.42, 0.40),
            (0.66, 0.54),
            (0.24, 0.32),
            (0.48, 0.50),
            (0.30, 0.54),
            (0.72, 0.66),
            (0.18, 0.24),
            (0.76, 0.78)
        ],
        transitKind: .subway,
        transitLineHex: "#007448",
        metroLabel: "대전 1호선",
        mainRoadLabel: "둔산대로",
        relicSpot: (2, "청사 암호 카드", "정문 분수대 건너편 안내 데스크 뒷면의 비접촉 카드."),
        spotA: (7, "둔산동 칼국수 영수증", "점심 장부가 꽂힌 카운터 옆 종이 조각."),
        spotB: (11, "남선공원 송신기", "나무 계단 끝 소나무 밑에 묻힌 작은 비콘."),
        openingPolice: "둔산 신도시는 모든 교차로가 직각으로 뚫려 있다. CCTV 스캔 타이밍을 잡아 보라매공원 중앙을 봉쇄해라.",
        openingThief: "반듯한 격자 도로는 오히려 읽기 쉽다. 카메라가 멎는 짧은 틈을 타 갑천대교를 건넌다.",
        twistLine: "정부청사 일대 스캔 주기 가속! 도심 전 구간에 적색 신호가 켜졌다.",
        winLine: "칼 같은 격자 도로 위에서 한 치의 오차도 없이 청사 출입 카드를 확보했다.",
        loseLine: "갑천대교 너머 유성 방면으로 붉은 후미등이 순식간에 멀어졌다.",
        cookieLine: "카드 칩 속 로그 파일: '목표 지점 — 유성 엑스포 한빛탑.'",
        policeOpening: [
            CutsceneBeat(id: "djs_po1", speaker: .taesu, text: "Q, 새 영상에 내 말 또 잘렸던데. '저 판에 낄 생각 없습니다'였잖아.", mood: .tense, cutsceneImageName: "cutscene_daejeon_hanbit"),
            CutsceneBeat(id: "djs_po2", speaker: .q, text: "잘린 문장 뒤에 진짜 출구가 있다고 말씀드렸잖아요. 조회수 1회짜리니까요.", mood: .tense)
        ],
        thiefOpening: [
            CutsceneBeat(id: "djs_to1", speaker: .professor, text: "한태수, 계산 잘하게. 갑천대교 넘어가면 내 설계도는 영원히 자네 손에서 떠난다.", mood: .tense, cutsceneImageName: "cutscene_daejeon_hanbit")
        ],
        policeTwist: [
            CutsceneBeat(id: "djs_pt1", speaker: .taesu, text: "Q… 자르는 습관, 대구 그날이랑 똑같네. 앞뒤 2초 공백, 잘린 문장, 그리고 조회수 1회.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "djs_tt1", speaker: .professor, text: "시연 영상 찍은 졸업생 명단에… 윤해진? 허, 같은 연구실이었군.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "djs_pw1", speaker: .taesu, text: "설계도는 압수입니다. 조서나 쓰러 가시죠, 교수님.", mood: .tense)],
        policeLose: [
            CutsceneBeat(id: "djs_pl1", speaker: .narrator, text: "둔산 바둑판 도로 끝 갑천대교 너머로, 청사 카드 신호가 붉게 꺼졌다.", mood: .tense),
            CutsceneBeat(id: "djs_pl2", speaker: .q, text: "3분 잘린 영상만 믿었잖아요. 다음 구역에서 교수님 꼬리를 잡으셔야죠.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "djs_tw1", speaker: .professor, text: "학위 논문은 갑천 너머 유성서 이어서 쓰세.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "djs_tl1", speaker: .taesu, text: "격자 도로 사각은 제가 짰습니다. 갑천대교 넘기 전에 정지하십시오.", mood: .tense),
            CutsceneBeat(id: "djs_tl2", speaker: .professor, text: "내 제자가 만든 CCTV에 내가 걸리다니… 감점일세, 그래도 훌륭하네.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "djs_ck1", speaker: .narrator, text: "시연 영상 졸업생 명단에 밑줄 하나 — '촬영 보조: 윤해진'.", mood: .twist)]
    )

    public static let daejeonYuseong: ChapterDefinition = makeChapter(
        id: "daejeon_yuseong",
        index: 18,
        code: "EP.04-4",
        districtName: "대전 유성구",
        districtTag: "유성구",
        title: "한빛탑 아래 바뀐 다리",
        subtitle: "연구단지 불빛과 온천 김이 피어오르는 밤, 엑스포 다리 끝의 접선지가 뒤바뀐다",
        gimmick: .fountainShift,
        gimmickSummary: "분수 공연 종료 시점마다 탈출 출구가 반대편 갑천변으로 바뀝니다!",
        timeOfDay: .nightRain,
        biome: .metroDowntown,
        layout: .harbor,
        stampId: "stamp_daejeon_onsen",
        majorRelic: relicDaejeonHanbit,
        cutsceneImage: "cutscene_daejeon_hanbit",
        nodes: [
            NodeSpec("유성경찰서", .facility, facility: "경찰서"),
            NodeSpec("유성온천역", .station, metro: true),
            NodeSpec("엑스포다리", .landmark),
            NodeSpec("한빛탑 광장", .landmark),
            NodeSpec("카이스트 정문", .facility, facility: "은행"),
            NodeSpec("갑천역", .station, metro: true),
            NodeSpec("충남대 정문", .gate, metro: true),
            NodeSpec("유성온천 족욕장", .facility, facility: "식당"),
            NodeSpec("봉명동 카페거리", .junction),
            NodeSpec("대덕연구단지", .gate),
            NodeSpec("월드컵경기장역", .gate, metro: true),
            NodeSpec("수통골 입구", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.38, 0.44),
            (0.34, 0.58),
            (0.68, 0.44),
            (0.74, 0.38),
            (0.58, 0.34),
            (0.50, 0.60),
            (0.38, 0.32),
            (0.30, 0.66),
            (0.46, 0.52),
            (0.64, 0.18),
            (0.16, 0.36),
            (0.14, 0.64)
        ],
        transitKind: .subway,
        transitLineHex: "#007448",
        metroLabel: "대전 1호선·유성선",
        mainRoadLabel: "대학로",
        relicSpot: (4, "연구소 서버 열쇠", "경비실 옆 우산꽂이 아래 붉은 태그가 달린 USB."),
        spotA: (7, "온천 족욕장 메모", "김 서린 벤치 아래 방수 지퍼백에 담긴 도면."),
        spotB: (11, "수통골 빗속 단말기", "계곡 다리 난간 안쪽에 숨긴 낡은 휴대전화."),
        openingPolice: "전국 CCTV 시간표의 심장부가 한빛탑 광장에 숨겨졌다. 엑스포다리 출구가 닫히기 전에 유성온천역부터 틀어막아라.",
        openingThief: "유성 밤비 속에선 모든 빛이 두 개로 번진다. 분수 공연이 끝나는 순간 갑천 너머 예비 통로로 뛴다.",
        twistLine: "엑스포 광장 음악분수가 멈췄다! 갑천 북측 출구가 닫히고 남측 통로가 열렸다.",
        winLine: "한빛탑 조명이 비추는 광장 한가운데서 궤도 칩의 봉인을 풀어 냈다.",
        loseLine: "온천 수증기 뒤로 우산을 접은 그림자가 대덕연구단지 쪽으로 스며들었다.",
        cookieLine: "단말기 화면에 뜬 다음 도시 좌표: '광주 동구 — ACC 빛의 광장.'",
        policeOpening: [
            CutsceneBeat(id: "djy_po1", speaker: .q, text: "Q가 예측한 도착 시각과 실제 지하철 시각이 갈립니다. 진짜 시간표는 교수님 손에 있어요.", mood: .tense, cutsceneImageName: "cutscene_daejeon_hanbit"),
            CutsceneBeat(id: "djy_po2", speaker: .taesu, text: "내 졸업작품이 내 발목을 잡네. 온천 김 걷히기 전에 잡는다.", mood: .normal)
        ],
        thiefOpening: [
            CutsceneBeat(id: "djy_to1", speaker: .professor, text: "자네가 짠 예측 식이 틀린 적 있나? 분수 멈출 때 남측 출구로 빠지면 정확해.", mood: .tense, cutsceneImageName: "cutscene_daejeon_hanbit")
        ],
        policeTwist: [
            CutsceneBeat(id: "djy_pt1", speaker: .professor, text: "세 사람이 한 문장을 똑같이 틀렸지. '대중교통의 핵심은 정시 퇴근이다.'", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "djy_tt1", speaker: .q, text: "앞에 두어 마디만 잘라 쓰면 다들 다음 편 보러 오시거든요.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "djy_pw1", speaker: .taesu, text: "정시 퇴근은 글렀고, 교수님 궤도 칩만 압수합니다.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "djy_pl1", speaker: .narrator, text: "유성 온천 김 뒤로 분수 불빛이 꺼지며, 궤도 칩 신호가 연구단지로 스며들었다.", mood: .tense),
            CutsceneBeat(id: "djy_pl2", speaker: .taesu, text: "내 알고리즘에 내가 졌다… 정시 퇴근은 오늘도 물 건너갔군.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "djy_tw1", speaker: .professor, text: "족욕탕 옆 영수증 챙겼나? '인천행 악기 운송비 · 한태오'!", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "djy_tl1", speaker: .taesu, text: "남측 출구 전환, 예상했습니다. 교수님, 칩 주시고 족욕탕서 쉬시죠.", mood: .tense),
            CutsceneBeat(id: "djy_tl2", speaker: .professor, text: "고집도 논문 때랑 똑같군. 좋아, 연구실 열쇠는 자네한테 맡기겠네.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "djy_ck1", speaker: .narrator, text: "연구실 벽에 붙은 낡은 메모 — '진짜최종 파일 금지 · 차 조교'.", mood: .twist)]
    )

    public static let daejeonFinale: ChapterDefinition = makeChapter(
        id: "daejeon_finale",
        index: 19,
        code: "EP.04-FINAL",
        districtName: "대전 전역",
        districtTag: "대전",
        title: "한빛탑 궤도 칩의 밤",
        subtitle: "국토의 중심 대전, 두 대의 수송차가 엑스포다리와 대전역에서 동시에 움직인다",
        gimmick: .finaleConvoy,
        gimmickSummary: "대전 전역 수송차 1·2호 합류! 205초 안에 한빛탑 궤도 칩을 확보하세요.",
        timeOfDay: .nightRain,
        biome: .metroDowntown,
        layout: .finale,
        stampId: "stamp_daejeon_finale_hanbit",
        majorRelic: relicDaejeonHanbit,
        cutsceneImage: "cutscene_daejeon_hanbit",
        nodes: [
            NodeSpec("대전경찰청", .facility, facility: "경찰서"),
            NodeSpec("대전역", .station, metro: true),
            NodeSpec("성심당 본점", .facility, facility: "식당"),
            NodeSpec("한빛탑", .landmark),
            NodeSpec("정부청사", .facility, facility: "은행"),
            NodeSpec("유성온천", .station, metro: true),
            NodeSpec("서대전역", .gate, metro: true),
            NodeSpec("엑스포다리", .junction),
            NodeSpec("카이스트", .junction),
            NodeSpec("대전IC", .gate),
            NodeSpec("호남선 터미널", .gate, metro: true),
            NodeSpec("식장산 전망대", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.48, 0.38),
            (0.68, 0.64),
            (0.64, 0.68),
            (0.38, 0.26),
            (0.44, 0.34),
            (0.20, 0.42),
            (0.52, 0.74),
            (0.42, 0.30),
            (0.32, 0.32),
            (0.82, 0.30),
            (0.24, 0.60),
            (0.86, 0.80)
        ],
        transitKind: .subway,
        transitLineHex: "#007448",
        metroLabel: "대전 광역망",
        mainRoadLabel: "갑천도시고속도로",
        relicSpot: (3, "한빛탑 궤도 칩", "전망탑 아래 빗물 고인 배선함, 파란 LED가 켜진 금속 칩."),
        spotA: (4, "청사 동기화 표", "중앙 로비 기둥 뒤에 붙은 전국 중계 시간표."),
        spotB: (11, "식장산 관측 노트", "야경 전망대 철제 난간 밑에 묶인 비닐 노트."),
        openingPolice: "대전의 모든 신호등이 한빛탑과 연결됐다. 배후의 두 수송차가 호남선으로 빠지기 전에 반드시 궤도 칩을 압수해라.",
        openingThief: "궤도 칩만 손에 넣으면 전국 카메라 2초 공백의 주인이 바뀐다. 가짜 수송차 뒤를 따라 빛고을로 넘어간다.",
        twistLine: "한빛탑 상부 조명이 세 번 점멸했다 — 대전역과 유성 수송차가 동시에 출발했다!",
        winLine: "빗줄기 가른 한빛탑 아래서 전국 감시망의 시간표를 되찾았다.",
        loseLine: "호남선 고속도로 램프로 흰 봉고차 한 대가 광주 방면으로 사라졌다.",
        cookieLine: "궤도 칩의 첫 재생 화면엔 광주 ACC 빛의 광장 지하 도면이 떠올랐다.",
        policeOpening: [
            CutsceneBeat(id: "djf_po1", speaker: .professor, text: "자네가 이 시간에 여기 올 줄 알았네, 한태수.", mood: .tense, cutsceneImageName: "cutscene_daejeon_hanbit"),
            CutsceneBeat(id: "djf_po2", speaker: .taesu, text: "그거 제가 짰잖아요. 이제 수송차 두 대 다 제가 멈춥니다.", mood: .tense, cutsceneImageName: "cutscene_daejeon_hanbit")
        ],
        thiefOpening: [
            CutsceneBeat(id: "djf_to1", speaker: .professor, text: "논문도, 예측 장치도, 마지막 칩도 — 정시 퇴근하기 전에 건너편으로 넘겨야 해.", mood: .tense, cutsceneImageName: "cutscene_daejeon_hanbit")
        ],
        policeTwist: [
            CutsceneBeat(id: "djf_pt1", speaker: .taesu, text: "교수님, 영수증의 '한태오'… 나 개명 안 했어요. 대체 누구입니까?", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "djf_tt1", speaker: .q, text: "인천행 악기 운송비 두 장. 곧 같은 얼굴이 한 프레임에 겹칠 거예요.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "djf_pw1", speaker: .professor, text: "조서에 공동 저자로 이름 올려 두겠네. 제1저자는 자네 해라, 이번엔.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "djf_pl1", speaker: .narrator, text: "한빛탑 점멸 뒤로 흰 봉고차가 호남선 램프를 타고 광주로 빠져나갔다.", mood: .tense),
            CutsceneBeat(id: "djf_pl2", speaker: .professor, text: "기회는 아직 있네, 한태수. 광주 빛의 광장서 다음 학기 개강하지.", mood: .warm)
        ],
        thiefWin: [CutsceneBeat(id: "djf_tw1", speaker: .professor, text: "논문 수정 마감은 어제였지만… 잘 도망쳤네, 제자.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "djf_tl1", speaker: .taesu, text: "대전 전역 수송차 두 대, 전부 세웠습니다. 이제 남의 연구로 도망 못 갑니다.", mood: .tense),
            CutsceneBeat(id: "djf_tl2", speaker: .professor, text: "결국 정시 퇴근엔 실패했군… 인용은 꼭 '한태수 외 0명'으로 해 주게.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "djf_ck1", speaker: .sora, text: "태수야, 고교 방송반 시절 잊은 건 아니지? 내 광주 전시장 경매 진행 좀 봐 줘. 함정이 기다린다.", mood: .warm)]
    )

    // MARK: - 광주광역시 (5 Chapters, Indices 18...22)

    public static let gwangjuDonggu: ChapterDefinition = makeChapter(
        id: "gwangju_donggu",
        index: 20,
        code: "EP.05-1",
        districtName: "광주 동구",
        districtTag: "광주동구",
        title: "충장로와 빛의 광장",
        subtitle: "인파로 북적이는 충장로와 금남로 지하 통로 사이, 필름의 첫 조각이 나타났다",
        gimmick: .hanokCrowd,
        gimmickSummary: "충장로·대인시장 인파가 골목 이동을 늦추고 시민 제보를 잦게 만듭니다!",
        timeOfDay: .day,
        biome: .historicMarket,
        layout: .market,
        stampId: "stamp_gwangju_jumeokbap",
        majorRelic: relicGwangjuAcc,
        cutsceneImage: "cutscene_gwangju_acc",
        nodes: [
            NodeSpec("광주동부경찰서", .facility, facility: "경찰서"),
            NodeSpec("금남로4가역", .station, metro: true),
            NodeSpec("ACC 빛의광장", .landmark),
            NodeSpec("충장로 거리", .landmark),
            NodeSpec("대인시장", .facility, facility: "전통시장"),
            NodeSpec("남광주역", .station, metro: true),
            NodeSpec("예술의거리", .gate, metro: true),
            NodeSpec("구시청 사거리", .junction),
            NodeSpec("무등산 입구", .junction),
            NodeSpec("소태역", .gate),
            NodeSpec("학동 증심사입구", .gate, metro: true),
            NodeSpec("지산유원지", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.44, 0.46),
            (0.36, 0.34),
            (0.40, 0.50),
            (0.28, 0.48),
            (0.52, 0.20),
            (0.58, 0.62),
            (0.22, 0.36),
            (0.34, 0.60),
            (0.84, 0.62),
            (0.72, 0.74),
            (0.80, 0.78),
            (0.82, 0.34)
        ],
        transitKind: .subway,
        transitLineHex: "#009088",
        metroLabel: "광주 1호선",
        mainRoadLabel: "금남로",
        relicSpot: (2, "빛의 광장 아세테이트", "지하 계단 옆 유리 난간 안쪽에 접힌 반투명 필름."),
        spotA: (4, "대인시장 주먹밥 메모", "야시장 셔터 사이 붉은 고무줄로 묶인 쪽지."),
        spotB: (11, "지산유원지 엽서", "리프트 매표소 아래 젖은 안내 팸플릿 속."),
        openingPolice: "대전 칩의 좌표가 광주 ACC 빛의 광장으로 이어졌다. 충장로 인파가 불어나기 전에 금남로 출입구를 막아라.",
        openingThief: "예술의거리에서 대인시장으로 돌면 골목이 겹친다. 필름 조각을 챙겨 남구 양림동으로 빠져야 한다.",
        twistLine: "충장로 거리 공연이 시작되며 수십 명의 시민 제보가 한꺼번에 쏟아졌다!",
        winLine: "햇살 가득한 빛의 광장에서 숨겨 둔 지하 설계 필름의 첫 장을 확보했다.",
        loseLine: "예술의거리 좁은 골목 끝, 그림자 하나가 대인시장 인파에 녹아들었다.",
        cookieLine: "필름 모서리의 연필 글씨: '양림동 펭귄마을, 시계가 거꾸로 도는 골목.'",
        policeOpening: [
            CutsceneBeat(id: "gjd_po1", speaker: .narrator, text: "광주 VIP 전시장 개막일. \"작가님, 잠깐만요!\" 외치자 검은 정장들이 일제히 출구를 막았다.", mood: .warm, cutsceneImageName: "cutscene_gwangju_acc"),
            CutsceneBeat(id: "gjd_po2", speaker: .haejin, text: "위작을 잡으실 거예요, 관장을 잡으실 거예요? 조명 각도가 달라요.", mood: .twist, cutsceneImageName: "cutscene_gwangju_acc"),
            CutsceneBeat(id: "gjd_po3", speaker: .taesu, text: "피아니스트가 왜 우리 교가를 치는데…! 일단 저 옆 전시장 드레스부터 잡습니다.", mood: .tense)
        ],
        thiefOpening: [
            CutsceneBeat(id: "gjd_to1", speaker: .sora, text: "식장 안 신부는 대역이야. 내 그림에 남의 이름 붙여 판 신랑 개인전, 오늘 털고 나온다!", mood: .tense, cutsceneImageName: "cutscene_gwangju_acc")
        ],
        policeTwist: [
            CutsceneBeat(id: "gjd_pt1", speaker: .haejin, text: "무전기 잡아요. 정문과 후문으로 흰 드레스 두 벌이 동시에 나갔어요.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "gjd_tt1", speaker: .sora, text: "부케에 물감 묻은 쪽이 진짜 나야, 태수야! …첫사랑 체포하는 기분 어때?", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "gjd_pw1", speaker: .sora, text: "호송차 타기 전에 비자금 봉투부터 돌려준다. 이번 거래는 취소야.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "gjd_pl1", speaker: .narrator, text: "대인시장 인파 속으로 흰 드레스 두 벌이 갈라지며 붓자국도 사라졌다.", mood: .tense),
            CutsceneBeat(id: "gjd_pl2", speaker: .haejin, text: "손가락 세 번 접었을 때 잡았어야죠. 조명 꺼졌어요, 마이크.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "gjd_tw1", speaker: .sora, text: "신혼여행 사진 보냈다. 옆자리에 신랑 대신 내 그림 앉아 있어.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "gjd_tl1", speaker: .taesu, text: "물감 묻은 부케, 숨겨도 다 보였다. 소라야, 신랑 개인전 말고 경찰서 가자.", mood: .warm),
            CutsceneBeat(id: "gjd_tl2", speaker: .sora, text: "첫사랑한테 수갑 채우니까 속 시원하냐? …그래도 내 그림은 꼭 지켜 줘.", mood: .warm)
        ],
        cookieBeats: [
            CutsceneBeat(id: "gjd_ck1", speaker: .haejin, text: "카메라 돌아가면 손가락 세 번 접는 거, 신부 울기 전에 끊는 내 신호예요.", mood: .warm),
            CutsceneBeat(id: "gjd_ck2", speaker: .myeongja, text: "해진아, 문자 왔다 — '액자만 얼마 받는지 물어봐라.'", mood: .twist)
        ]
    )

    public static let gwangjuNamgu: ChapterDefinition = makeChapter(
        id: "gwangju_namgu",
        index: 21,
        code: "EP.05-2",
        districtName: "광주 남구",
        districtTag: "광주남구",
        title: "양림동 새벽과 펭귄의 시계",
        subtitle: "옛 벽돌집 골목에서 들어온 제보는 항상 몇 분 늦다 — 누군가 시계를 돌려놓았다",
        gimmick: .delayedFootage,
        gimmickSummary: "목격 영상이 지연 도착합니다! 오래된 골목 흔적을 따라 실제 위치를 예측하세요.",
        timeOfDay: .dawn,
        biome: .historicMarket,
        layout: .market,
        stampId: "stamp_gwangju_yangnim_burger",
        majorRelic: relicGwangjuAcc,
        cutsceneImage: "cutscene_gwangju_acc",
        nodes: [
            NodeSpec("광주남부경찰서", .facility, facility: "경찰서"),
            NodeSpec("양림동 오거리", .station, metro: true),
            NodeSpec("펭귄마을", .landmark),
            NodeSpec("사직공원", .landmark),
            NodeSpec("광주천 다리", .junction),
            NodeSpec("백운광장", .station, metro: true),
            NodeSpec("양림동 선교사묘원", .gate, metro: true),
            NodeSpec("이장우가옥", .facility, facility: "전통시장"),
            NodeSpec("봉선동 시장", .facility, facility: "식당"),
            NodeSpec("진월동 교차로", .gate),
            NodeSpec("효천역", .gate, metro: true),
            NodeSpec("푸른길 공원 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.42, 0.54),
            (0.50, 0.32),
            (0.56, 0.28),
            (0.38, 0.24),
            (0.66, 0.22),
            (0.34, 0.46),
            (0.48, 0.38),
            (0.58, 0.36),
            (0.66, 0.56),
            (0.44, 0.72),
            (0.24, 0.82),
            (0.74, 0.72)
        ],
        transitKind: .subway,
        transitLineHex: "#009088",
        metroLabel: "남구 순환선",
        mainRoadLabel: "대남대로",
        relicSpot: (2, "펭귄마을 시계 필름", "벽면에 걸린 낡은 괘종시계 뒷판을 열면 나오는 조각."),
        spotA: (7, "가옥 돌담 메모", "이끼 낀 돌담 틈에 끼워 둔 갈색 봉투."),
        spotB: (11, "푸른길 열차표", "폐선 철길 벤치 밑에 눌려 있던 반쪽 승차권."),
        openingPolice: "양림동 골목 CCTV 시각이 실제보다 3분 느리게 찍혀 있다. 지연 제보에 속지 말고 광주천 다리 쪽을 선제 차단해라.",
        openingThief: "새벽 안개가 낮게 깔린 골목은 시야를 가린다. 사직공원과 백운광장을 거쳐 상무지구로 달아난다.",
        twistLine: "시간 조작 확인! 방금 찍힌 사직공원 영상은 이미 3분 전 장면이었다.",
        winLine: "고요한 새벽의 펭귄마을에서 멈춰 있던 시계 뒤의 진실을 꺼내 들었다.",
        loseLine: "광주천 물안개 너머, 발자국은 이미 백운광장 외곽으로 흩어졌다.",
        cookieLine: "괘종시계 속에서 나온 봉투엔 '상무지구 5·18기념공원 야간 접속 코드'가 적혀 있었다.",
        policeOpening: [
            CutsceneBeat(id: "gjn_po1", speaker: .haejin, text: "현장 무전기 아직 안 돌려줬네요? 사직공원 조명은 제가 잡을게요.", mood: .warm, cutsceneImageName: "cutscene_gwangju_acc"),
            CutsceneBeat(id: "gjn_po2", speaker: .taesu, text: "무대감독님이 경찰보다 동선을 잘 보시네. 3분 느린 시계부터 맞춥니다.", mood: .tense)
        ],
        thiefOpening: [
            CutsceneBeat(id: "gjn_to1", speaker: .sora, text: "액자 뒷면에 배 회장이 아들에게 보낸 축하 문구가 찍혀 있어. 이건 꼭 세상에 보여야 해.", mood: .tense, cutsceneImageName: "cutscene_gwangju_acc")
        ],
        policeTwist: [
            CutsceneBeat(id: "gjn_pt1", speaker: .haejin, text: "교수님, 또 제자 이름 빼셨어요? …아, 방금 통화 끊었어요.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "gjn_tt1", speaker: .sora, text: "고교 방송반 시절 별명 '마이크'… 태수야, 그림 구석에 니 이름 숨겨 뒀다.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "gjn_pw1", speaker: .haejin, text: "손가락 세 번 접으면 멈추기로 했잖아요. 오늘 촬영은 여기까지예요.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "gjn_pl1", speaker: .narrator, text: "양림동 벽돌담 안개 사이로 괘종시계만 멈춘 채 필름이 사라졌다.", mood: .tense),
            CutsceneBeat(id: "gjn_pl2", speaker: .sora, text: "3분 늦은 시계도 못 맞추면 이번 수사는 다음에도 낙제야, 태수야.", mood: .warm)
        ],
        thiefWin: [CutsceneBeat(id: "gjn_tw1", speaker: .sora, text: "펭귄마을 시계 뒤 필름은 챙겼어. 세탁 대금은 계좌로 쏜다!", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "gjn_tl1", speaker: .haejin, text: "사직공원 조명 잡았어요. 소라 씨, 펭귄마을 시계 필름 이리 주세요.", mood: .warm),
            CutsceneBeat(id: "gjn_tl2", speaker: .sora, text: "무대감독님 눈썰미가 경찰보다 무섭네. 태수야, 이 사람 놓치지 마라.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "gjn_ck1", speaker: .myeongja, text: "문자 하나 더 — '그림 말고 액자만 얼마 받는지 꼭 물어봐라.'", mood: .warm),
                      CutsceneBeat(id: "gjn_ck2", speaker: .q, text: "(시청 기록 · 조회수 1회 — 제보 음성 끝이 2초 공백과 함께 뚝 잘려 있다.)", mood: .twist)]
    )

    public static let gwangjuSeogu: ChapterDefinition = makeChapter(
        id: "gwangju_seogu",
        index: 22,
        code: "EP.05-3",
        districtName: "광주 서구",
        districtTag: "광주서구",
        title: "상무지구의 불 꺼지지 않는 밤",
        subtitle: "대로변 유리 빌딩 사이로 관제 카메라가 순차적으로 빗줄기를 가른다",
        gimmick: .cctvSweep,
        gimmickSummary: "상무지구와 터미널 일대 CCTV가 주기적으로 전 구역을 훑습니다!",
        timeOfDay: .nightRain,
        biome: .metroDowntown,
        layout: .grid,
        stampId: "stamp_gwangju_oritang",
        majorRelic: relicGwangjuAcc,
        cutsceneImage: "cutscene_gwangju_acc",
        nodes: [
            NodeSpec("광주서부경찰서", .facility, facility: "경찰서"),
            NodeSpec("상무역", .station, metro: true),
            NodeSpec("5·18기념공원", .landmark),
            NodeSpec("김대중센터", .facility, facility: "은행"),
            NodeSpec("광천터미널", .gate),
            NodeSpec("운천역", .station, metro: true),
            NodeSpec("치평동 거리", .gate, metro: true),
            NodeSpec("오리탕 골목", .facility, facility: "식당"),
            NodeSpec("화정역", .junction),
            NodeSpec("농성역", .gate),
            NodeSpec("양동시장", .gate, metro: true),
            NodeSpec("무각사 입구", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.34, 0.42),
            (0.36, 0.56),
            (0.44, 0.36),
            (0.16, 0.54),
            (0.68, 0.28),
            (0.46, 0.66),
            (0.28, 0.48),
            (0.74, 0.46),
            (0.62, 0.62),
            (0.76, 0.60),
            (0.84, 0.48),
            (0.30, 0.72)
        ],
        transitKind: .subway,
        transitLineHex: "#009088",
        metroLabel: "광주 1호선",
        mainRoadLabel: "상무대로",
        relicSpot: (3, "센터 보관실 카드", "유리 회전문 옆 우편함 맨 아래에 꽂힌 흰색 패스."),
        spotA: (7, "오리탕 골목 쪽지", "포장마차 메뉴판 뒷면에 적힌 터미널 플랫폼 번호."),
        spotB: (11, "무각사 석등 메모", "빗방울이 고인 돌계단 옆 방수 필름 조각."),
        openingPolice: "광천터미널 발권 기록에 강필구의 옛 가명이 올라왔다. CCTV 스캔 주기에 맞춰 상무역을 포위해라.",
        openingThief: "유리 건물 네온 아래서 발각되면 끝이다. 5·18기념공원 어둠 속을 지나 북구 전남대로 올라간다.",
        twistLine: "광천터미널 일대 카메라 전원이 재부팅되며 4방향 동시 스캔이 시작됐다!",
        winLine: "빗속 상무대로 한복판에서 배후의 터미널 경유 장부를 확보했다.",
        loseLine: "양동시장 불빛 뒤로 검은 세단 한 대가 고속버스를 가로질러 사라졌다.",
        cookieLine: "터미널 발권표에 찍힌 마지막 정류장: '전남대 후문, 챔피언스필드.'",
        policeOpening: [
            CutsceneBeat(id: "gjs_po1", speaker: .taesu, text: "방금 지나간 발권표에… 군대 동기 강필구 옛 가명이 적혀 있어.", mood: .tense, cutsceneImageName: "cutscene_gwangju_acc"),
            CutsceneBeat(id: "gjs_po2", speaker: .haejin, text: "조명보다 CCTV가 매섭네요. 스캔 멎는 틈에 같이 움직여요.", mood: .normal)
        ],
        thiefOpening: [
            CutsceneBeat(id: "gjs_to1", speaker: .sora, text: "위작을 팔아 치운 배후는 배 회장 라인이야. 내 그림 값 받기 전엔 못 멈춰.", mood: .tense, cutsceneImageName: "cutscene_gwangju_acc")
        ],
        policeTwist: [
            CutsceneBeat(id: "gjs_pt1", speaker: .haejin, text: "우리 엄마 문자인데… '그 그림 액자, 진품이면 경매장부터 들르라'네요.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "gjs_tt1", speaker: .q, text: "광천터미널 카메라 4방향 동시 스캔! 오리탕 골목으로 몸 숨기세요.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "gjs_pw1", speaker: .taesu, text: "오리탕 냄비 앞에서 휴전 10분만 합시다, 무대감독님.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "gjs_pl1", speaker: .narrator, text: "양동시장 네온 뒤로 검은 세단이 고속버스 사이를 뚫고 사라졌다.", mood: .tense),
            CutsceneBeat(id: "gjs_pl2", speaker: .taesu, text: "강필구 옛 가명까지 나왔는데… 광천터미널 카메라 틈을 못 막았다.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "gjs_tw1", speaker: .sora, text: "내 그림은 내가 지켜. 다음엔 위작 감정 말고 정상적인 송신 암호를 부탁해!", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "gjs_tl1", speaker: .taesu, text: "상무대로 스캔 주기 딱 맞췄다. 소라야, 배 회장 액자 뒤에 숨을 데 없다.", mood: .tense),
            CutsceneBeat(id: "gjs_tl2", speaker: .sora, text: "그래도 오리탕은 먹고 조서 써라. 첫사랑한테 굶기는 법이 어딨냐.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "gjs_ck1", speaker: .baeChairman, text: "VIP 자선 경매 액자 하나 찾는데 뭐 이렇게 시끄럽노?", mood: .twist)]
    )

    public static let gwangjuBukgu: ChapterDefinition = makeChapter(
        id: "gwangju_bukgu",
        index: 23,
        code: "EP.05-4",
        districtName: "광주 북구",
        districtTag: "광주북구",
        title: "전남대 후문의 이중 화물표",
        subtitle: "광주역에서 말바우시장까지, 똑같은 이름표가 달린 상자 두 개가 움직인다",
        gimmick: .dualWaybill,
        gimmickSummary: "진짜와 가짜 운송장 제보가 동시에 뜹니다! 두 곳을 교차 검증하세요.",
        timeOfDay: .day,
        biome: .metroDowntown,
        layout: .grid,
        stampId: "stamp_gwangju_toast",
        majorRelic: relicGwangjuAcc,
        cutsceneImage: "cutscene_gwangju_acc",
        nodes: [
            NodeSpec("광주북부경찰서", .facility, facility: "경찰서"),
            NodeSpec("광주역", .station, metro: true),
            NodeSpec("전남대 정문", .landmark),
            NodeSpec("전남대 후문", .facility, facility: "식당"),
            NodeSpec("말바우시장", .facility, facility: "전통시장"),
            NodeSpec("용봉동 교차로", .station, metro: true),
            NodeSpec("챔피언스필드", .gate, metro: true),
            NodeSpec("중외공원", .landmark),
            NodeSpec("운암동 사거리", .junction),
            NodeSpec("동광주IC", .gate),
            NodeSpec("각화동 터미널", .gate, metro: true),
            NodeSpec("국립박물관", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.56, 0.50),
            (0.46, 0.74),
            (0.48, 0.56),
            (0.54, 0.44),
            (0.76, 0.54),
            (0.38, 0.42),
            (0.28, 0.62),
            (0.26, 0.42),
            (0.18, 0.38),
            (0.78, 0.22),
            (0.84, 0.36),
            (0.34, 0.26)
        ],
        transitKind: .subway,
        transitLineHex: "#009088",
        metroLabel: "광주 북부 순환선",
        mainRoadLabel: "설죽로",
        relicSpot: (4, "말바우시장 밀봉 상자", "철물점 앞 노란 좌판 아래 묶여 있던 낡은 도면 통."),
        spotA: (3, "후문 토스트 쪽지", "철판 앞 번호표 17번 뒤에 적힌 창고 좌표."),
        spotB: (11, "박물관 정원 메모", "넓은 잔디밭 벤치 밑에 테이프로 붙인 필름 조각."),
        openingPolice: "광주역 하역장에서 두 개의 동일 화물표가 발급됐다. 하나는 전남대 후문, 하나는 말바우시장으로 빠져나갔다.",
        openingThief: "캠퍼스 골목과 시장 좌판 사이를 오가면 시선이 엇갈린다. 동광주IC가 열리기 전에 도면 통을 챙긴다.",
        twistLine: "운송장 대조 완료 — 전남대 상자는 빈 껍데기, 진짜 필름은 말바우시장에 있다!",
        winLine: "햇살 쏟아지는 용봉동 거리에서 이중 화물표의 함정을 간파했다.",
        loseLine: "챔피언스필드 함성 너머로 수하물 트럭 한 대가 고속도로로 빠져나갔다.",
        cookieLine: "도면 통 안쪽에 적힌 한 줄: '광주의 모든 빛은 다시 ACC 지하로 모인다.'",
        policeOpening: [
            CutsceneBeat(id: "gjb_po1", speaker: .haejin, text: "상자가 두 개인데 둘 다 '신랑 측 축하 화물'로 적혀 있어요. 둘 중 하나는 대역이에요.", mood: .tense, cutsceneImageName: "cutscene_gwangju_acc"),
            CutsceneBeat(id: "gjb_po2", speaker: .taesu, text: "대역 신부처럼? 이번엔 물감 냄새 맡아서라도 진짜를 잡는다.", mood: .warm)
        ],
        thiefOpening: [
            CutsceneBeat(id: "gjb_to1", speaker: .sora, text: "하객들 박수 소리 아직도 귀에 울려. 말바우시장 쪽 상자가 진짜 내 그림이다.", mood: .tense, cutsceneImageName: "cutscene_gwangju_acc")
        ],
        policeTwist: [
            CutsceneBeat(id: "gjb_pt1", speaker: .haejin, text: "전남대 상자 열었더니… 대역 거래용 가짜 감정서만 들어 있네요.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "gjb_tt1", speaker: .sora, text: "액자 뒤에 배 회장 사인이 또 있어. 이 집안, 다 얽혀 있구나.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "gjb_pw1", speaker: .taesu, text: "첫사랑 그림 지켜 주려다 무대감독님이랑 팀 먹었네.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "gjb_pl1", speaker: .narrator, text: "챔피언스필드 함성 너머로 진짜 상자를 실은 화물차가 동광주IC를 넘었다.", mood: .tense),
            CutsceneBeat(id: "gjb_pl2", speaker: .haejin, text: "전남대 상자엔 가짜 부케만 남았네요. 말바우시장 쪽을 놓쳤어요.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "gjb_tw1", speaker: .sora, text: "해진 씨 잘 잡아 둬, 태수야. 니 같은 형사 옆엔 저런 사람이 딱이야.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "gjb_tl1", speaker: .taesu, text: "말바우시장 노란 좌판, 대역 신부 부케보단 물감 냄새가 진했다.", mood: .warm),
            CutsceneBeat(id: "gjb_tl2", speaker: .sora, text: "두 번 속일 순 없나 보네. 알았어, 이 도면 통은 네 손에 맡길게.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "gjb_ck1", speaker: .haejin, text: "다음에도 렌즈 가리고 손가락 세 번 접으면, 그냥 도망칠 줄 알아요.", mood: .warm)]
    )

    public static let gwangjuFinale: ChapterDefinition = makeChapter(
        id: "gwangju_finale",
        index: 24,
        code: "EP.05-FINAL",
        districtName: "광주 전역",
        districtTag: "광주",
        title: "빛의 광장 최종 설계도",
        subtitle: "동구·남구·서구·북구를 가로지르는 두 대의 수송차가 빛의 광장 위에서 엇갈린다",
        gimmick: .finaleConvoy,
        gimmickSummary: "광주 전역 1·2호 수송차 합류! 205초 안에 설계 필름을 사수하세요.",
        timeOfDay: .nightRain,
        biome: .historicMarket,
        layout: .finale,
        stampId: "stamp_gwangju_finale_acc",
        majorRelic: relicGwangjuAcc,
        cutsceneImage: "cutscene_gwangju_acc",
        nodes: [
            NodeSpec("광주경찰청", .facility, facility: "경찰서"),
            NodeSpec("광주송정역", .station, metro: true),
            NodeSpec("ACC 빛의광장", .landmark),
            NodeSpec("충장로", .landmark),
            NodeSpec("상무지구", .junction),
            NodeSpec("광주역", .station, metro: true),
            NodeSpec("양림동", .gate, metro: true),
            NodeSpec("광천터미널", .junction),
            NodeSpec("전남대", .junction),
            NodeSpec("서광주IC", .gate),
            NodeSpec("광주공항 연결선", .gate, metro: true),
            NodeSpec("무등산 전망대", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.38, 0.48),
            (0.14, 0.66),
            (0.64, 0.54),
            (0.58, 0.52),
            (0.32, 0.52),
            (0.60, 0.36),
            (0.58, 0.66),
            (0.48, 0.42),
            (0.64, 0.26),
            (0.24, 0.34),
            (0.16, 0.78),
            (0.86, 0.68)
        ],
        transitKind: .subway,
        transitLineHex: "#009088",
        metroLabel: "광주 광역망",
        mainRoadLabel: "빛고을대로",
        relicSpot: (2, "빛의 광장 설계 필름", "지하 광장 중앙 배선 함에 봉인된 투명 아세테이트 원본."),
        spotA: (6, "양림동 마지막 편지", "강필구가 남긴 젖은 사과문 사본과 항구 도장."),
        spotB: (11, "무등산 송신 메모", "구름 걸친 정상 안내판 뒤에 숨겨 둔 인천 좌표."),
        openingPolice: "광주의 모든 불빛이 ACC 위로 모인다. 이중 수송차가 서해 쪽으로 빠져나가기 전에 빛의 광장을 완전히 봉쇄해라.",
        openingThief: "강필구가 왜 모두를 속였는지 이제야 보인다. 설계 필름을 들고 마지막 바다, 인천으로 향한다.",
        twistLine: "빛의 광장 LED 천장이 일제히 점멸했다 — 송정역과 광주역 수송차가 교차 진입한다!",
        winLine: "젖은 보도블록 위로 반사된 빛 속에서 광주의 마지막 설계 필름을 되찾았다.",
        loseLine: "서해안 고속도로 너머로 인천행 화물 신호가 깜빡이며 멀어졌다.",
        cookieLine: "필름 구석의 개항장 인장 — '다음 무대, 인천 개항장 제3부두.'",
        policeOpening: [
            CutsceneBeat(id: "gjf_po1", speaker: .haejin, text: "신부 잡으실 거예요, 저랑 끝까지 뛰실 거예요? 조명 지금 바뀝니다.", mood: .warm, cutsceneImageName: "cutscene_gwangju_acc"),
            CutsceneBeat(id: "gjf_po2", speaker: .taesu, text: "둘 다 안 놓칩니다. 송정역·광주역 교차선, 오늘 닫습니다.", mood: .tense, cutsceneImageName: "cutscene_gwangju_acc")
        ],
        thiefOpening: [
            CutsceneBeat(id: "gjf_to1", speaker: .sora, text: "남의 이름 붙여 팔던 액자는 이제 끝이야. 빛의 광장에서 진짜 작가를 밝힌다.", mood: .tense, cutsceneImageName: "cutscene_gwangju_acc")
        ],
        policeTwist: [
            CutsceneBeat(id: "gjf_pt1", speaker: .haejin, text: "필름 모서리 인장 봤어요? 강필구랑… 우리 엄마 경매장 거래처가 똑같아요.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "gjf_tt1", speaker: .q, text: "서해안 고속도로 위로 다음 표적이 떴습니다 — 인천공항 도착 게이트.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "gjf_pw1", speaker: .sora, text: "고마워, 마이크. 인자 우리 교가 말고 엔딩곡 틀자.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "gjf_pl1", speaker: .narrator, text: "빛의 광장 천장이 꺼지자 서해안 고속도로 끝으로 인천행 신호가 점멸했다.", mood: .tense),
            CutsceneBeat(id: "gjf_pl2", speaker: .haejin, text: "강필구 인장과 엄마 경매장 거래처… 빛고을서 못 닫은 문이 인천으로 열려요.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "gjf_tw1", speaker: .sora, text: "비자금 돌려줬으니 빚진 거 없지? 인천에서 똑같은 얼굴 보고 놀라지나 마.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "gjf_tl1", speaker: .taesu, text: "송정역과 광주역 교차선 닫았다. 소라야, 이제 네 이름표 돌려받을 차례야.", mood: .warm),
            CutsceneBeat(id: "gjf_tl2", speaker: .sora, text: "고마워, 마이크. 비자금은 다 갚았으니까 인천 가서 해진 씨 손 꼭 잡아.", mood: .warm)
        ],
        cookieBeats: [
            CutsceneBeat(id: "gjf_ck1", speaker: .myeongja, text: "해진아, 너 오늘 그 형사 때문에 웃었지? 다음엔 인천공항서 보자.", mood: .warm),
            CutsceneBeat(id: "gjf_ck2", speaker: .haejin, text: "손가락 세 번 접는 거… 혹시 나중에 우리 다시 마주치면 그땐 끊지 마요.", mood: .warm)
        ]
    )

    // MARK: - 인천광역시 (5 Chapters, Indices 23...27)

    public static let incheonJunggu: ChapterDefinition = makeChapter(
        id: "incheon_junggu",
        index: 25,
        code: "EP.06-1",
        districtName: "인천 중구",
        districtTag: "인천중구",
        title: "개항장 붉은 홍등과 돌계단",
        subtitle: "차이나타운과 월미도 사이, 바닷바람 속에 위조 여권의 첫 도장이 찍혔다",
        gimmick: .hanokCrowd,
        gimmickSummary: "개항장·차이나타운 주말 인파가 골목을 메워 이동 속도와 제보 빈도를 바꿉니다!",
        timeOfDay: .dawn,
        biome: .harborCoast,
        layout: .harbor,
        stampId: "stamp_incheon_jjajang",
        majorRelic: relicIncheonPassport,
        cutsceneImage: "cutscene_incheon_bridge",
        nodes: [
            NodeSpec("인천중부경찰서", .facility, facility: "경찰서"),
            NodeSpec("인천역", .station, metro: true),
            NodeSpec("차이나타운", .landmark),
            NodeSpec("개항장 거리", .landmark),
            NodeSpec("신포국제시장", .facility, facility: "전통시장"),
            NodeSpec("동인천역", .station, metro: true),
            NodeSpec("월미도 선착장", .gate, metro: true),
            NodeSpec("송월동 동화마을", .landmark),
            NodeSpec("자유공원", .junction),
            NodeSpec("인천항 제1부두", .gate),
            NodeSpec("연안부두", .gate, metro: true),
            NodeSpec("월미전망대", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.56, 0.44),
            (0.48, 0.34),
            (0.50, 0.40),
            (0.54, 0.50),
            (0.64, 0.62),
            (0.76, 0.38),
            (0.20, 0.36),
            (0.42, 0.28),
            (0.58, 0.36),
            (0.42, 0.58),
            (0.26, 0.78),
            (0.14, 0.26)
        ],
        transitKind: .subway,
        transitLineHex: "#7CA8D5",
        metroLabel: "1호선·수인분당선",
        mainRoadLabel: "개항로",
        relicSpot: (3, "개항장 창고 인장", "붉은 벽돌 구 세관 창고 처마 밑에 숨겨 둔 철제 스탬프."),
        spotA: (2, "차이나타운 홍등 메모", "춘장 냄새 나는 골목 끝 철문 아래 끼운 종이."),
        spotB: (11, "월미전망대 망원경 쪽지", "바닷바람에 젖지 않게 비닐로 싼 출국 날짜표."),
        openingPolice: "한태수와 백동구, 두 이름이 겹쳐 찍힌 밀항 여권이 개항장에서 발견됐다. 차이나타운 인파를 뚫고 제1부두를 막아라.",
        openingThief: "개항장 돌계단과 동화마을 골목은 바닷안개에 감싸여 있다. 월미도나 연안부두로 빠져나갈 길을 열어라.",
        twistLine: "신포시장과 차이나타운 양쪽에서 동시에 닮은꼴 목격 제보가 쏟아진다!",
        winLine: "새벽 해무가 걷힌 개항장 앞에서 위조 여권의 첫 출처인 철제 인장을 압수했다.",
        loseLine: "월미도 기적 소리가 울리며 작은 어선 한 척이 서해 안개 속으로 사라졌다.",
        cookieLine: "스탬프 뒷면엔 주안역과 신기시장 골목 지도가 거꾸로 찍혀 있었다.",
        policeOpening: [
            CutsceneBeat(id: "icj_po1", speaker: .narrator, text: "공항에서 바이올린을 들고 뛴 남자가 한태수 얼굴이다. 태수는 도착 즉시 본인 체포됐다.", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_incheon_bridge"),
            CutsceneBeat(id: "icj_po2", speaker: .taesu, text: "엄마, 내 쌍둥이가? …30초 뒤 머리 빗고 와서 '방송 나가나?' 하네.", mood: .warm),
            CutsceneBeat(id: "icj_po3", speaker: .haejin, text: "나 방금 당신한테 안겼는데.", mood: .tense),
            CutsceneBeat(id: "icj_po4", speaker: .taesu, text: "나 지금 수갑 차고 있는데.", mood: .twist)
        ],
        thiefOpening: [
            CutsceneBeat(id: "icj_to1", speaker: .taeo, text: "케이스 안 아기 사진 둘… 부산의 형 태식이 뒤에 '둘 다 내 동생'이라 눌러 썼다.", mood: .warm, cutsceneImageName: "cutscene_incheon_bridge")
        ],
        policeTwist: [
            CutsceneBeat(id: "icj_pt1", speaker: .taesu, text: "왼손으로 활 드는 놈이 한태오, 오른손잡이가 나다. 닮은꼴 제보 두 개 다 잘 봐.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "icj_tt1", speaker: .taeo, text: "내 휴대폰에도 매달 만 원씩 찍혀 있어. 보낸 사람… 부산의 큰형.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "icj_pw1", speaker: .taesu, text: "어머니가 단톡방에 너 초대하셨다. 첫 메시지: '큰형한테 만 원 보내라'.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "icj_pl1", speaker: .narrator, text: "월미도 뱃고동과 짙은 해무 뒤로 똑같은 얼굴의 남자가 배를 탔다.", mood: .tense),
            CutsceneBeat(id: "icj_pl2", speaker: .taesu, text: "내 수갑 풀자마자 태오를 놓치다니… 엄마 단톡방에 뭐라 쓰냐.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "icj_tw1", speaker: .taeo, text: "형, 수갑 잘 차고 있어! 단톡방서 큰형한테 만 원 보냈다.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "icj_tl1", speaker: .taesu, text: "왼손으로 활 드는 순간 끝이었다, 태오야. 일단 제1부두서 얘기 좀 하자.", mood: .warm),
            CutsceneBeat(id: "icj_tl2", speaker: .taeo, text: "아씨, 형 경찰이라 진짜 빠르네. 큰형 사진은 케이스 안쪽에 있어.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "icj_ck1", speaker: .narrator, text: "다음 연주 예약 — '제주 왕관 제작 기념 연주, 세공 담당 명자'.", mood: .twist)]
    )

    public static let incheonMichuhol: ChapterDefinition = makeChapter(
        id: "incheon_michuhol",
        index: 26,
        code: "EP.06-2",
        districtName: "인천 미추홀구",
        districtTag: "미추홀",
        title: "주안역과 3분 느린 뒷골목",
        subtitle: "인하대 후문에서 신기시장까지, 모든 제보 사진이 3분 전의 그림자를 비춘다",
        gimmick: .delayedFootage,
        gimmickSummary: "초동 영상이 지연 도착합니다! 단서 시간차를 계산해 실제 경로를 선점하세요.",
        timeOfDay: .day,
        biome: .metroDowntown,
        layout: .market,
        stampId: "stamp_incheon_dakgangjeong",
        majorRelic: relicIncheonPassport,
        cutsceneImage: "cutscene_incheon_bridge",
        nodes: [
            NodeSpec("미추홀경찰서", .facility, facility: "경찰서"),
            NodeSpec("주안역", .station, metro: true),
            NodeSpec("신기시장", .facility, facility: "전통시장"),
            NodeSpec("인하대 정문", .landmark),
            NodeSpec("도화동 물류거리", .junction),
            NodeSpec("시민공원역", .station, metro: true),
            NodeSpec("인천시청 방면", .gate, metro: true),
            NodeSpec("주안 먹자골목", .facility, facility: "식당"),
            NodeSpec("제물포역", .junction),
            NodeSpec("문학경기장", .gate),
            NodeSpec("학익동", .gate, metro: true),
            NodeSpec("수봉공원 전망대", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.42, 0.56),
            (0.58, 0.24),
            (0.62, 0.44),
            (0.26, 0.62),
            (0.34, 0.34),
            (0.68, 0.38),
            (0.82, 0.46),
            (0.54, 0.32),
            (0.42, 0.26),
            (0.68, 0.78),
            (0.28, 0.76),
            (0.44, 0.44)
        ],
        transitKind: .subway,
        transitLineHex: "#7CA8D5",
        metroLabel: "인천 1·2호선",
        mainRoadLabel: "경인로",
        relicSpot: (2, "신기시장 엽전 봉투", "시장 입구 닭강정 가게 옆 우편함에 숨긴 위조 사진판."),
        spotA: (3, "인하대 도서관 메모", "비룡탑 아래 벤치 다리에 감겨 있던 흰 테이프."),
        spotB: (11, "수봉공원 계단 열쇠", "오래된 전망대 난간 틈에 꽂힌 철제 락커 키."),
        openingPolice: "주안역 주변 CCTV 서버가 해킹되어 3분씩 지연되고 있다. 화면이 아닌 골목 동선으로 추적해라.",
        openingThief: "지연된 화면 덕분에 세 걸음 먼저 움직일 수 있다. 문학경기장을 거쳐 부평 지하상가로 스며든다.",
        twistLine: "서버 복구 완료 — 주안 먹자골목 영상은 이미 3분 전 기록으로 밝혀졌다!",
        winLine: "시간의 틈새를 정확히 읽어 미추홀 위조 사진판을 확보했다.",
        loseLine: "문학경기장 불빛 너머, 용의자의 신호가 부평 방면으로 빠르게 흩어졌다.",
        cookieLine: "락커 키 번호표엔 '부평 지하상가 B구역 47번 출구'가 새겨져 있었다.",
        policeOpening: [
            CutsceneBeat(id: "icm_po1", speaker: .haejin, text: "수배 전단에 똑같은 얼굴이 두 개 떴어요. 어느 쪽이 당신이에요?", mood: .tense, cutsceneImageName: "cutscene_incheon_bridge"),
            CutsceneBeat(id: "icm_po2", speaker: .taesu, text: "배에 닭강정 묻힌 쪽? 아니, 오른손잡이 쪽! 왼손으로 활 들면 태오야.", mood: .warm)
        ],
        thiefOpening: [
            CutsceneBeat(id: "icm_to1", speaker: .taeo, text: "교수님 시연회서 연주했다가 태수랑 똑같아서 사례비 두 번 받은 줄 알았대.", mood: .warm, cutsceneImageName: "cutscene_incheon_bridge")
        ],
        policeTwist: [
            CutsceneBeat(id: "icm_pt1", speaker: .taesu, text: "주안 골목 3분 전 영상… 태오가 방금 내 얼굴로 검문소까지 통과했어.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "icm_tt1", speaker: .taeo, text: "형, 큰형 장부 건드리면 배 회장 라인이 가만 안 둘 거래.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "icm_pw1", speaker: .taesu, text: "잡았다, 동생아. 일단 경찰서 가서 엄마랑 영상통화부터 하자.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "icm_pl1", speaker: .narrator, text: "주안역 3분 시차 사이로 닭강정 냄새와 위조 사진판이 부평으로 흘렀다.", mood: .tense),
            CutsceneBeat(id: "icm_pl2", speaker: .haejin, text: "방금 제 앞에 선 사람… 또 당신 얼굴로 웃고 갔어요.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "icm_tw1", speaker: .taeo, text: "입양 간 집이 달라도 도망치는 폼은 유전이네!", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "icm_tl1", speaker: .taesu, text: "내 얼굴 빌려 밀반출한 대가, 이자 쳐서 수갑으로 갚아 준다.", mood: .tense),
            CutsceneBeat(id: "icm_tl2", speaker: .taeo, text: "쌍둥이 형제한테도 자비가 없네. 알았어, 장부 원본은 네가 챙겨.", mood: .tense)
        ],
        cookieBeats: [CutsceneBeat(id: "icm_ck1", speaker: .haejin, text: "녹화 기사 손에 토끼 스티커 카메라 봤어요. 우리 다음 작전에서도 저걸로 찍어 달라고 할까요?", mood: .warm)]
    )

    public static let incheonBupyeong: ChapterDefinition = makeChapter(
        id: "incheon_bupyeong",
        index: 27,
        code: "EP.06-3",
        districtName: "인천 부평구",
        districtTag: "부평구",
        title: "부평 지하상가와 빈 셔틀",
        subtitle: "끝없이 이어진 출구와 정체된 도로, 빈 택시들이 같은 비상등을 깜빡인다",
        gimmick: .festivalJam,
        gimmickSummary: "퇴근길 교통 정체와 빈 차량 미끼가 도심 추격전을 뒤흔듭니다!",
        timeOfDay: .nightRain,
        biome: .industrialHighway,
        layout: .grid,
        stampId: "stamp_incheon_naengmyeon",
        majorRelic: relicIncheonPassport,
        cutsceneImage: "cutscene_incheon_bridge",
        nodes: [
            NodeSpec("부평경찰서", .facility, facility: "경찰서"),
            NodeSpec("부평역", .station, metro: true),
            NodeSpec("부평지하상가", .landmark),
            NodeSpec("부평시장", .facility, facility: "전통시장"),
            NodeSpec("부평구청역", .station),
            NodeSpec("삼산월드체육관", .station, metro: true),
            NodeSpec("굴포천역", .gate, metro: true),
            NodeSpec("테마의거리", .facility, facility: "식당"),
            NodeSpec("산곡동", .junction),
            NodeSpec("부평IC", .gate),
            NodeSpec("청천동 공단", .gate, metro: true),
            NodeSpec("원적산 입구", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.48, 0.48),
            (0.52, 0.62),
            (0.54, 0.56),
            (0.50, 0.40),
            (0.48, 0.28),
            (0.76, 0.24),
            (0.80, 0.38),
            (0.62, 0.52),
            (0.28, 0.44),
            (0.60, 0.18),
            (0.26, 0.24),
            (0.16, 0.68)
        ],
        transitKind: .subway,
        transitLineHex: "#7CA8D5",
        metroLabel: "인천 1호선·7호선",
        mainRoadLabel: "부평대로",
        relicSpot: (2, "지하상가 B47 보관증", "47번 출구 계단 밑 사물함 뒤에 붙여 둔 밀항 브로커 번호."),
        spotA: (3, "부평시장 냉면 영수증", "기름 묻은 주문서 뒷면에 적힌 송도 수로 시간."),
        spotB: (11, "원적산 약수터 쪽지", "빗물받이 처마 안쪽에 묶인 검은 비닐봉지."),
        openingPolice: "부평역 앞 교차로가 빈 차량들로 마비됐다. 지하상가 출구 수십 곳을 뚫고 진짜 신호를 가려내야 한다.",
        openingThief: "출구 하나마다 숨을 곳이 열 개다. 빈 택시 미끼로 시선을 묶어 두고 송도 연수구로 빠져나간다.",
        twistLine: "부평대로 비상등 차량 세 대가 모두 무인 주차 미끼로 확인됐다!",
        winLine: "미로 같은 부평 지하상가 끝자락에서 밀항 브로커의 직통 번호를 손에 넣었다.",
        loseLine: "굴포천 빗길 너머, 붉은 테일램프 두 개가 송도 해안도로로 달아났다.",
        cookieLine: "메모 끝에 적힌 시간: '송도 센트럴파크 야간 수로 정각.'",
        policeOpening: [
            CutsceneBeat(id: "icb_po1", speaker: .taesu, text: "해진아, 이번엔 진짜 나 맞아. 지하상가 47번 출구에서 만나자.", mood: .tense, cutsceneImageName: "cutscene_incheon_bridge"),
            CutsceneBeat(id: "icb_po2", speaker: .haejin, text: "그럼 바이올린 케이스 없는 쪽으로 알고 있을게요. 손가락 세 번 접어 봐요.", mood: .warm)
        ],
        thiefOpening: [
            CutsceneBeat(id: "icb_to1", speaker: .taeo, text: "빈 택시 미끼 세 대면 형도 헷갈리겠지. 다음 일정은 제주 왕관 세공 연주다.", mood: .tense, cutsceneImageName: "cutscene_incheon_bridge")
        ],
        policeTwist: [
            CutsceneBeat(id: "icb_pt1", speaker: .narrator, text: "단톡방 알림 — 엄마가 태오를 초대했다. 첫 메시지: '큰형한테 만 원 보내라'.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "icb_tt1", speaker: .taeo, text: "어머니, 방송 나가는 거 아니죠? …아, 태수 형이랑 진짜 닮았네.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "icb_pw1", speaker: .taesu, text: "가족 단톡방에서 만 원 정산 끝내고, 이제 송도로 넘어가자.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "icb_pl1", speaker: .narrator, text: "빈 택시 비상등이 빗길에 번지고, 47번 출구 너머 발자국이 끊겼다.", mood: .tense),
            CutsceneBeat(id: "icb_pl2", speaker: .taesu, text: "부평 지하상가 미로에 당했다. 해진아, 송도 수로 쪽 먼저 막자.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "icb_tw1", speaker: .taeo, text: "제주 왕관 연주비 나오면 큰형한테 두 배로 보낼게!", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "icb_tl1", speaker: .haejin, text: "바이올린 케이스 들고 지하상가 뛰는 사람은 한 명뿐이에요, 태오 씨.", mood: .warm),
            CutsceneBeat(id: "icb_tl2", speaker: .taeo, text: "형수님한테 잡히니 반항 못 하겠네. 제주 왕관 연주 표는 취소할게.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "icb_ck1", speaker: .myeongja, text: "태오 군 연주 좋더라. 근데 세공 맡은 내 금관… 왜 자꾸 누가 훔치러 오냐?", mood: .twist),
                      CutsceneBeat(id: "icb_ck2", speaker: .taesu, text: "(Q가 보낸 부평역 제보 영상 — 문장 끝이 2초 공백으로 잘려 있고, 조회수는 또 1회였다.)", mood: .twist)]
    )

    public static let incheonYeonsu: ChapterDefinition = makeChapter(
        id: "incheon_yeonsu",
        index: 28,
        code: "EP.06-4",
        districtName: "인천 연수구",
        districtTag: "연수구",
        title: "송도 수로와 열린 대교",
        subtitle: "유리 타워 숲 사이 인공 수로에 밤안개가 차오르며 탈출 항로가 전환된다",
        gimmick: .fountainShift,
        gimmickSummary: "야간 경관 조명이 꺼지는 순간 탈출 출구가 인천대교 쪽 예비 선착장으로 바뀝니다!",
        timeOfDay: .nightRain,
        biome: .harborCoast,
        layout: .harbor,
        stampId: "stamp_incheon_songdo_coffee",
        majorRelic: relicIncheonPassport,
        cutsceneImage: "cutscene_incheon_bridge",
        nodes: [
            NodeSpec("연수경찰서", .facility, facility: "경찰서"),
            NodeSpec("센트럴파크역", .station, metro: true),
            NodeSpec("송도센트럴파크", .landmark),
            NodeSpec("송도컨벤시아", .facility, facility: "은행"),
            NodeSpec("인천대교 진입로", .landmark),
            NodeSpec("테크노파크역", .station, metro: true),
            NodeSpec("트리플스트리트", .gate, metro: true),
            NodeSpec("송도 한옥마을", .facility, facility: "식당"),
            NodeSpec("캠퍼스타운역", .junction),
            NodeSpec("인천대교 톨게이트", .gate),
            NodeSpec("송도달빛축제공원", .gate, metro: true),
            NodeSpec("솔찬공원 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.42, 0.24),
            (0.48, 0.44),
            (0.46, 0.52),
            (0.58, 0.42),
            (0.22, 0.58),
            (0.68, 0.52),
            (0.72, 0.62),
            (0.38, 0.42),
            (0.76, 0.44),
            (0.14, 0.48),
            (0.34, 0.70),
            (0.28, 0.80)
        ],
        transitKind: .subway,
        transitLineHex: "#7CA8D5",
        metroLabel: "인천 1호선",
        mainRoadLabel: "컨벤시아대로",
        relicSpot: (3, "컨벤시아 출국 명부", "유리 로비 안내판 뒤편 자석 케이스 속 명단."),
        spotA: (7, "한옥마을 커피 메모", "젖은 나무 처마 끝에 꽂아 둔 톨게이트 통과 코드."),
        spotB: (11, "솔찬공원 해상 비콘", "바다 끝 철조망 기둥에 걸린 방수 송신기."),
        openingPolice: "송도 수로 보트 선착장이 밀항 접선지로 지목됐다. 경관 조명이 꺼져 출구가 바뀌기 전에 인천대교를 막아라.",
        openingThief: "마천루 불빛이 수로에 거꾸로 비친다. 신호가 전환되는 틈을 타 톨게이트 너머 본선으로 뛴다.",
        twistLine: "센트럴파크 수로 조명이 꺼졌다! 기존 출구가 봉쇄되고 인천대교 통로가 열렸다.",
        winLine: "안개 낀 송도 수로변에서 출국자 명단 원본을 완전히 확보했다.",
        loseLine: "거대한 인천대교 사장교 너머, 흰 선박의 경고등이 어둠 속으로 사라졌다.",
        cookieLine: "송신기 마지막 좌표는 딱 한 곳 — '서울, 그리고 남산.'",
        policeOpening: [
            CutsceneBeat(id: "icy_po1", speaker: .taesu, text: "내 얼굴이 송도 수로에 또 떴다고? 엄마한테 머리 빗고 나오지 말라고 전해 줘.", mood: .tense, cutsceneImageName: "cutscene_incheon_bridge"),
            CutsceneBeat(id: "icy_po2", speaker: .haejin, text: "유리 타워 조명 꺼지면 인천대교 쪽 출구가 열려요. 둘 다 잡을 준비 하세요.", mood: .normal)
        ],
        thiefOpening: [
            CutsceneBeat(id: "icy_to1", speaker: .taeo, text: "바이올린 왼손 활 잡은 거 들키면 끝이다. 송도 한옥마을 커피 한 잔만 하고 뛴다.", mood: .warm, cutsceneImageName: "cutscene_incheon_bridge")
        ],
        policeTwist: [
            CutsceneBeat(id: "icy_pt1", speaker: .haejin, text: "녹화 기사 손에 들린 토끼 스티커 카메라… 저거 대구 옥분이네 있던 거 아니에요?", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "icy_tt1", speaker: .taeo, text: "그 카메라 주인이 내 다음 연주도 예약했어. 세공 담당… 윤해진 엄마 명자.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "icy_pw1", speaker: .taesu, text: "명단 확보. 해진아, 다음 작전엔 저 카메라는 절대 쓰지 말자.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "icy_pl1", speaker: .narrator, text: "송도 수로 조명이 꺼지자 인천대교 안개 속으로 흰 선박이 미끄러졌다.", mood: .tense),
            CutsceneBeat(id: "icy_pl2", speaker: .haejin, text: "토끼 스티커 카메라 든 녹화 기사… 대구 옥분 이모네 물건 맞았어요.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "icy_tw1", speaker: .taeo, text: "인천대교 안개 속에서 인사한다. 형수님, 잘 부탁해요!", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "icy_tl1", speaker: .taesu, text: "송도 안개 뚫고 잡았다. 태오야, 커피 한 잔 마시고 토끼 카메라 얘기해.", mood: .warm),
            CutsceneBeat(id: "icy_tl2", speaker: .taeo, text: "난 연주만 했어, 형! 그 카메라 주인은… 서울서 직접 만날 거야.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "icy_ck1", speaker: .narrator, text: "해진이 토끼 스티커 카메라를 가리키는 순간, 태수가 물을 뿜었다.", mood: .warm)]
    )

    public static let incheonFinale: ChapterDefinition = makeChapter(
        id: "incheon_finale",
        index: 29,
        code: "EP.06-FINAL",
        districtName: "인천 전역",
        districtTag: "인천",
        title: "인천대교 안개 속의 여권",
        subtitle: "개항장에서 송도까지, 서해를 가로지르는 이중 수송차가 안개 속에서 마주친다",
        gimmick: .finaleConvoy,
        gimmickSummary: "인천 전역 1·2호 수송차 분산 합류! 205초 안에 밀항 여권을 확보하세요.",
        timeOfDay: .nightRain,
        biome: .harborCoast,
        layout: .finale,
        stampId: "stamp_incheon_finale_port",
        majorRelic: relicIncheonPassport,
        cutsceneImage: "cutscene_incheon_bridge",
        nodes: [
            NodeSpec("인천경찰청", .facility, facility: "경찰서"),
            NodeSpec("인천역", .station, metro: true),
            NodeSpec("인천대교", .landmark),
            NodeSpec("부평역", .junction),
            NodeSpec("송도센트럴파크", .junction),
            NodeSpec("주안역", .station, metro: true),
            NodeSpec("개항장 제3부두", .gate, metro: true),
            NodeSpec("월미도", .junction),
            NodeSpec("인천시청", .junction),
            NodeSpec("인천공항 고속선", .gate),
            NodeSpec("경인고속도로 진입", .gate, metro: true),
            NodeSpec("영종도 해안끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.58, 0.50),
            (0.38, 0.36),
            (0.24, 0.68),
            (0.76, 0.26),
            (0.48, 0.80),
            (0.64, 0.44),
            (0.36, 0.44),
            (0.28, 0.30),
            (0.62, 0.56),
            (0.14, 0.34),
            (0.84, 0.36),
            (0.18, 0.52)
        ],
        transitKind: .subway,
        transitLineHex: "#7CA8D5",
        metroLabel: "인천 광역망",
        mainRoadLabel: "제2경인고속도로",
        relicSpot: (2, "개항장 밀항 여권", "인천대교 교각 점검구 안쪽에 방수 포장된 두 사람의 여권."),
        spotA: (6, "제3부두 출항 허가증", "붉은 컨테이너 자물쇠 뒤에 걸린 최종 승선표."),
        spotB: (11, "영종도 끝 등대 쪽지", "강풍 속에 꽂혀 있던 서울역행 심야 열차표."),
        openingPolice: "서해 해무가 인천대교를 통째로 덮었다. 밀항 여권의 주인을 밝히기 위해 항만과 공항 고속선을 동시에 차단해라.",
        openingThief: "이 여권은 도주가 아니라 마지막 구조 계획이었다. 안개가 짙은 지금, 경인고속도로를 타고 서울로 들어간다.",
        twistLine: "인천대교 주탑 경광등이 붉게 번졌다 — 부두와 공항 수송차가 동시에 교차한다!",
        winLine: "거대한 다리 위 빗줄기 속에서 두 친구의 이름이 겹친 여권의 진실을 되찾았다.",
        loseLine: "경인고속도로 짙은 안개 너머, 다음 목적지 '서울 광화문'의 불빛이 떠올랐다.",
        cookieLine: "승선표 뒷면의 마지막 줄: '최종장 — 서울 남산 신호탑에서 모든 걸 끝낸다.'",
        policeOpening: [
            CutsceneBeat(id: "icf_po1", speaker: .haejin, text: "나 방금 당신한테 안겼는데.", mood: .tense, cutsceneImageName: "cutscene_incheon_bridge"),
            CutsceneBeat(id: "icf_po2", speaker: .taesu, text: "나 지금 수갑 차고 있는데. 태오야, 오늘 인천대교 안개 속에서 결판낸다.", mood: .twist, cutsceneImageName: "cutscene_incheon_bridge")
        ],
        thiefOpening: [
            CutsceneBeat(id: "icf_to1", speaker: .taeo, text: "부산의 큰형이 사진 뒤에 적어 뒀지. '둘 다 내 동생.' 오늘 수송차 두 대가 갈린다.", mood: .warm, cutsceneImageName: "cutscene_incheon_bridge")
        ],
        policeTwist: [
            CutsceneBeat(id: "icf_pt1", speaker: .taesu, text: "어머니 영상통화 또 왔다. 30초 빗질 끝 — '둘 다 큰형한테 만 원 보내라'.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "icf_tt1", speaker: .q, text: "제주 왕관 세공 담당 명자, 그리고 현장 카메라의 토끼 스티커까지. 이제 마지막 도시 서울입니다.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "icf_pw1", speaker: .taesu, text: "왼손 활로 딱 들켰네, 태오야. 그래도 내 얼굴 닮아서 잘생겼다.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "icf_pl1", speaker: .narrator, text: "인천대교 해무 너머로 서울역행 심야 열차의 붉은 불빛이 멀어졌다.", mood: .tense),
            CutsceneBeat(id: "icf_pl2", speaker: .taesu, text: "쌍둥이 동생도 놓치고, 토끼 카메라 주인도 놓쳤다. 이제 남산뿐이다.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "icf_tw1", speaker: .taeo, text: "단톡방 초대 고마워, 형. 큰형한테 만 원 보냈다!", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "icf_tl1", speaker: .taesu, text: "둘 다 내 동생이라던 큰형 말, 이제 알겠다. 태오야, 서울엔 같이 가자.", mood: .warm),
            CutsceneBeat(id: "icf_tl2", speaker: .taeo, text: "알았어, 형. 단톡방에 '큰형 만 원 입금 완료'라고 먼저 올려 둘게.", mood: .warm)
        ],
        cookieBeats: [
            CutsceneBeat(id: "icf_ck1", speaker: .haejin, text: "다음 접선에선 저 토끼 스티커 카메라로 기록해 달라고 할까요?", mood: .warm),
            CutsceneBeat(id: "icf_ck2", speaker: .narrator, text: "열차 승차권이 남산을 가리킨다 — 최종장, 서울이 열린다.", mood: .twist)
        ]
    )

    // MARK: - 서울특별시 (6 Chapters, Indices 28...33)

    public static let seoulJongno: ChapterDefinition = makeChapter(
        id: "seoul_jongno",
        index: 69,
        code: "EP.18-1",
        districtName: "서울 종로구",
        districtTag: "종로구",
        title: "광화문 돌담길의 새벽",
        subtitle: "경복궁 돌담과 북촌 한옥을 가로지르는 마지막 추적의 첫 장이 열린다",
        gimmick: .hanokCrowd,
        gimmickSummary: "광화문·북촌·광장시장 인파가 골목 이동을 늦추고 목격 제보를 늘립니다!",
        timeOfDay: .dawn,
        biome: .historicMarket,
        layout: .market,
        stampId: "stamp_seoul_seolleongtang",
        majorRelic: relicSeoulBlueprint,
        cutsceneImage: "cutscene_seoul_namsan",
        nodes: [
            NodeSpec("종로경찰서", .facility, facility: "경찰서"),
            NodeSpec("광화문역", .station, metro: true),
            NodeSpec("경복궁 돌담", .landmark),
            NodeSpec("북촌한옥마을", .landmark),
            NodeSpec("광장시장", .facility, facility: "전통시장"),
            NodeSpec("종로3가역", .station, metro: true),
            NodeSpec("청계천 광장", .gate, metro: true),
            NodeSpec("인사동 거리", .facility, facility: "식당"),
            NodeSpec("안국역", .junction),
            NodeSpec("창덕궁 앞", .gate),
            NodeSpec("동대문 연결선", .gate, metro: true),
            NodeSpec("삼청동 끝자락", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.56),
            (0.32, 0.48),
            (0.30, 0.34),
            (0.44, 0.26),
            (0.74, 0.64),
            (0.64, 0.58),
            (0.38, 0.66),
            (0.48, 0.46),
            (0.46, 0.36),
            (0.58, 0.34),
            (0.84, 0.60),
            (0.40, 0.16)
        ],
        transitKind: .subway,
        transitLineHex: "#0052A4",
        metroLabel: "서울 1·3·5호선",
        mainRoadLabel: "세종대로",
        relicSpot: (3, "북촌 기와 밑 청사진", "오래된 한옥 대문 옆 처마 끝에 말아 둔 도면 조각."),
        spotA: (4, "광장시장 새벽 영수증", "녹두전 좌판 아래 놓인 남산 송신 주파수 메모."),
        spotB: (11, "삼청동 돌계단 열쇠", "감나무 밑 돌틈에 끼워 둔 철제 제어실 키."),
        openingPolice: "전국 5개 광역시를 돌아 드디어 서울 종로에 도착했다. 돌담길과 한옥 골목이 깨기 전에 Q의 흔적을 포착해라.",
        openingThief: "광화문 새벽 안개는 짙고 골목은 오래됐다. 인사동과 청계천을 지나 용산 남산으로 향한다.",
        twistLine: "광장시장과 북촌 양쪽에서 새벽 인파가 몰리며 제보가 쉴 새 없이 울린다!",
        winLine: "푸른 새벽빛이 내려앉은 돌담길에서 남산 청사진의 첫 조각을 회수했다.",
        loseLine: "청계천 물소리 뒤로 검은 우산이 동대문 방향 지하로 사라졌다.",
        cookieLine: "도면 조각 위 붉은 화살표가 한남대교와 남산을 똑바로 가리키고 있었다.",
        policeOpening: [
            CutsceneBeat(id: "slj_po1", speaker: .narrator, text: "서울의 한 방송사에서 은색 새 모양의 순금 트로피가 사라졌다. 용의자, 백동구.", mood: .tense, cutsceneImageName: "cutscene_seoul_namsan"),
            CutsceneBeat(id: "slj_po2", speaker: .donggu, text: "태수야. 우리 어릴 때 술래 정할 때 가위바위보 했나?", mood: .warm),
            CutsceneBeat(id: "slj_po3", speaker: .taesu, text: "아니. 누가 맨날 정해 줬잖아.", mood: .twist)
        ],
        thiefOpening: [
            CutsceneBeat(id: "slj_to1", speaker: .donggu, text: "이번엔 도망 안 친다. 방송국 앞에서 태수 올 때까지 기다릴 거다. 트로피 밑판이 열쇠다.", mood: .tense, cutsceneImageName: "cutscene_seoul_namsan")
        ],
        policeTwist: [
            CutsceneBeat(id: "slj_pt1", speaker: .donggu, text: "니 그날 왜 사람 불렀노? 나 그날 진짜 자수하러 갔다.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "slj_tt1", speaker: .narrator, text: "동구가 가져온 트로피 밑판. 편집 전의 2초 원본이 조용히 재생되기 시작했다.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "slj_pw1", speaker: .taesu, text: "동구야… 니는 내가 니 팔아넘긴 줄 알고 살았나?", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "slj_pl1", speaker: .narrator, text: "북촌 기와 아래 검은 우산이 사라지며, 트로피 밑판의 원본이 닫혔다.", mood: .tense),
            CutsceneBeat(id: "slj_pl2", speaker: .donggu, text: "태수야, 30년 만에 눈앞에 뒀는데 또 놓치냐. 남산에서 기다린다.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "slj_tw1", speaker: .donggu, text: "니는 내가 니한테 거짓말한 줄 알고 살았고. 이제 남산으로 가자.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "slj_tl1", speaker: .taesu, text: "돌담길서 도망 안 친다더니 왜 뛰노, 동구야. 그 트로피 내한테 줘라.", mood: .tense),
            CutsceneBeat(id: "slj_tl2", speaker: .donggu, text: "잘 잡았다… 이 밑판 틀어 봐라. 누가 우리를 술래로 만들었는지 나온다.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "slj_ck1", speaker: .miran, text: "동전 소리 뒤에 기침까지 똑같잖아. 같은 소리를 두 번 깔았어.", mood: .twist)]
    )

    public static let seoulYongsan: ChapterDefinition = makeChapter(
        id: "seoul_yongsan",
        index: 70,
        code: "EP.18-2",
        districtName: "서울 용산구",
        districtTag: "용산구",
        title: "남산 아래 3분의 공백",
        subtitle: "N서울타워 불빛 아래, 이태원과 용산역을 오가는 영상이 3분씩 어긋난다",
        gimmick: .delayedFootage,
        gimmickSummary: "최초 목격 영상이 3분 지연됩니다! 남산 언덕의 실제 퇴로를 선점하세요.",
        timeOfDay: .nightRain,
        biome: .metroDowntown,
        layout: .grid,
        stampId: "stamp_seoul_donkatsu",
        majorRelic: relicSeoulBlueprint,
        cutsceneImage: "cutscene_seoul_namsan",
        nodes: [
            NodeSpec("용산경찰서", .facility, facility: "경찰서"),
            NodeSpec("용산역", .station, metro: true),
            NodeSpec("N서울타워", .landmark),
            NodeSpec("남산 케이블카", .landmark),
            NodeSpec("이태원 거리", .facility, facility: "식당"),
            NodeSpec("삼각지역", .station, metro: true),
            NodeSpec("한강진역", .gate, metro: true),
            NodeSpec("경리단길", .junction),
            NodeSpec("해방촌", .junction),
            NodeSpec("한남대교 북단", .gate),
            NodeSpec("반포대교 연결선", .gate, metro: true),
            NodeSpec("소월길 전망대", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.32, 0.58),
            (0.26, 0.52),
            (0.52, 0.20),
            (0.42, 0.24),
            (0.64, 0.48),
            (0.36, 0.44),
            (0.74, 0.52),
            (0.58, 0.40),
            (0.44, 0.36),
            (0.76, 0.74),
            (0.56, 0.82),
            (0.46, 0.28)
        ],
        transitKind: .subway,
        transitLineHex: "#00A5DE",
        metroLabel: "1·4·6호선",
        mainRoadLabel: "이태원로",
        relicSpot: (2, "남산 신호탑 중계키", "타워 하단 팔각정 계단 틈에 숨겨진 금속 USB."),
        spotA: (4, "이태원 네온 쪽지", "골목 입구 철문 자석함에 끼어 있는 시간표."),
        spotB: (11, "소월길 비탈길 사진", "비에 젖은 가로등 밑에 떨어진 흑백 필름."),
        openingPolice: "N서울타워 송신기가 정각을 앞두고 예열에 들어갔다. 지연된 영상 제보에 말려들지 말고 삼각지부터 좁혀라.",
        openingThief: "남산 비탈길과 해방촌 골목은 경찰 차량이 돌기 어렵다. 한강진역을 거쳐 마포 홍대로 빠진다.",
        twistLine: "남산 관제 시간 오차 발생! 이태원 영상은 이미 3분 전 지나간 자리다.",
        winLine: "서울의 밤이 한눈에 내려다보이는 남산 아래서 핵심 중계키를 탈환했다.",
        loseLine: "한남대교 위 빗물 보라색 네온 속으로 검은 그림자가 스며들었다.",
        cookieLine: "필름 뒷면에 적힌 다음 접선지: '홍대입구 연남동, 마포대교 북단.'",
        policeOpening: [
            CutsceneBeat(id: "sly_po1", speaker: .taesu, text: "야간 순찰차 교대 영수증… 그 순찰차가 왜 우리 뒷문에 섰는지 이제 알았다.", mood: .tense, cutsceneImageName: "cutscene_seoul_namsan"),
            CutsceneBeat(id: "sly_po2", speaker: .donggu, text: "그날 화면을 5초만 더 틀었으면, 경찰 두 명이 흰 봉지 들고 나오는 게 보였을 텐데.", mood: .twist)
        ],
        thiefOpening: [
            CutsceneBeat(id: "sly_to1", speaker: .donggu, text: "재연 드라마 《아는 사람만 잡습니다》 제작자 Q. 이제 그 편집실 불을 끌 시간이다.", mood: .tense, cutsceneImageName: "cutscene_seoul_namsan")
        ],
        policeTwist: [
            CutsceneBeat(id: "sly_pt1", speaker: .taesu, text: "그날 그냥 오게 두지 그랬어요.", mood: .tense, triggerBlackAndWhiteSlash: true),
            CutsceneBeat(id: "sly_pt2", speaker: .q, text: "그날 둘이 밥 먹고 화해하면, 나는 또 빠지잖아.", mood: .twist)
        ],
        thiefTwist: [
            CutsceneBeat(id: "sly_tt1", speaker: .narrator, text: "Q의 무전기가 처음으로 3초간 완전한 침묵에 잠겼다.", mood: .tense, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "sly_pw1", speaker: .taesu, text: "남산 중계키 확보. 이제 아무도 우리 말을 두 번 자르지 못한다.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "sly_pl1", speaker: .narrator, text: "한남대교 보라색 빗줄기 뒤로 3분 전 블랙박스가 조용히 꺼졌다.", mood: .tense),
            CutsceneBeat(id: "sly_pl2", speaker: .q, text: "그날 5초만 더 보려 했잖아요. 아직 때가 아니에요, 형사님.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "sly_tw1", speaker: .donggu, text: "해진 씨한테 녹음 사본 보냈다. 이제 마포 방송국으로 간다!", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "sly_tl1", speaker: .taesu, text: "남산 비탈길, 어릴 때보다 숨 차네. 동구야, 교동 뒷문 순찰차 얘기 다 듣자.", mood: .warm),
            CutsceneBeat(id: "sly_tl2", speaker: .donggu, text: "그래… 잡혔으니까 이제 말하자. 우린 둘 다 속아서 서른 해를 뛰었다.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "sly_ck1", speaker: .okbun, text: "정산 장부 첫 장 빛에 비춰 봐. '동구 1, 태수 1' 밑에… 칼로 긁어 지운 이름 하나.", mood: .twist)]
    )

    public static let seoulMapo: ChapterDefinition = makeChapter(
        id: "seoul_mapo",
        index: 71,
        code: "EP.18-3",
        districtName: "서울 마포구",
        districtTag: "마포구",
        title: "홍대 네온과 빈 무대 트럭",
        subtitle: "버스킹 음악과 비가 뒤섞인 밤, 비상등 켠 장비 트럭들이 홍대 거리를 막는다",
        gimmick: .festivalJam,
        gimmickSummary: "거리 공연 인파 정체와 빈 차량 미끼가 도주 동선을 숨깁니다!",
        timeOfDay: .nightRain,
        biome: .metroDowntown,
        layout: .market,
        stampId: "stamp_seoul_tteokbokki",
        majorRelic: relicSeoulBlueprint,
        cutsceneImage: "cutscene_seoul_namsan",
        nodes: [
            NodeSpec("마포경찰서", .facility, facility: "경찰서"),
            NodeSpec("홍대입구역", .station, metro: true),
            NodeSpec("연남동 경의선숲길", .landmark),
            NodeSpec("합정역", .station),
            NodeSpec("망원시장", .facility, facility: "전통시장"),
            NodeSpec("상수역", .station, metro: true),
            NodeSpec("마포대교 북단", .gate, metro: true),
            NodeSpec("홍대 걷고싶은거리", .facility, facility: "식당"),
            NodeSpec("상암 DMC", .junction),
            NodeSpec("양화대교", .gate),
            NodeSpec("월드컵경기장", .gate, metro: true),
            NodeSpec("하늘공원 전망대", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.56, 0.58),
            (0.50, 0.44),
            (0.46, 0.34),
            (0.42, 0.54),
            (0.28, 0.46),
            (0.54, 0.62),
            (0.76, 0.72),
            (0.52, 0.50),
            (0.18, 0.22),
            (0.32, 0.72),
            (0.20, 0.34),
            (0.14, 0.46)
        ],
        transitKind: .subway,
        transitLineHex: "#00A84D",
        metroLabel: "2·6호선·공항철도",
        mainRoadLabel: "양화로",
        relicSpot: (4, "망원시장 앰프 코드", "시장 끝 음향가게 셔터 아래 숨겨 둔 주파수 표."),
        spotA: (2, "숲길 벤치 메모", "연남동 빗물 고인 나무 의자 밑 방수 수첩."),
        spotB: (11, "하늘공원 바람개비 쪽지", "억새밭 입구 안내판 뒤에 묶어 둔 단서."),
        openingPolice: "홍대 걷고싶은거리 한복판에 번호판 없는 음향 트럭들이 줄지어 섰다. 빈 차량 미끼를 피해 진짜 신호를 잡아라.",
        openingThief: "음악 소리가 사이렌을 덮어 주는 밤이다. 망원시장과 상암을 지나 강남 테헤란로로 건너간다.",
        twistLine: "홍대 앞 비상등 트럭 네 대가 전부 원격 제어 빈 차량으로 밝혀졌다!",
        winLine: "젖은 버스킹 무대 뒤편에서 서울 전역 주파수 조율표를 확보했다.",
        loseLine: "마포대교 빗줄기 너머, 붉은 테일램프가 한강 남단으로 빠르게 흘러갔다.",
        cookieLine: "주파수 표의 다음 채널: '강남 테헤란로, 삼성 코엑스.'",
        policeOpening: [
            CutsceneBeat(id: "slm_po1", speaker: .haejin, text: "상암 DMC 생방송 편성표예요. 오늘 본방 제목이 《아는 사람만 잡습니다》 최종회.", mood: .tense, cutsceneImageName: "cutscene_seoul_namsan"),
            CutsceneBeat(id: "slm_po2", speaker: .taesu, text: "내가 먼저 메일 보냈잖아. 안 보냈으면 어쩔 뻔했노?", mood: .tense)
        ],
        thiefOpening: [
            CutsceneBeat(id: "slm_to1", speaker: .mincheol, text: "접선소 구석 두 번째 카메라, 내가 찍어 둔 거 아직 안 지웠어!", mood: .tense, cutsceneImageName: "cutscene_seoul_namsan")
        ],
        policeTwist: [
            CutsceneBeat(id: "slm_pt1", speaker: .q, text: "폴더 이름? '한태수_합격하면_보여줄것'. 그 옆엔 '불합격하면_보여줄것'까지 있지.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "slm_tt1", speaker: .q, text: "니 성격에 추리 문제 틀리고 그냥 자겠나? 그 조회수 1회가 니야.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "slm_pw1", speaker: .taesu, text: "내 인생으로 드라마를 찍었어? …좋아, 최종회 대본 내가 다시 쓴다.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "slm_pl1", speaker: .narrator, text: "홍대 버스킹 음악에 사이렌이 묻히고, 상암 본방 카운트다운이 시작됐다.", mood: .tense),
            CutsceneBeat(id: "slm_pl2", speaker: .q, text: "'불합격하면_보여줄것' 폴더, 아직 안 지웠어요. 강남에서 봐요.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "slm_tw1", speaker: .donggu, text: "민철이 보조 카메라에 찍힌 원본 챙겼다. 강남으로 튄다!", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "slm_tl1", speaker: .taesu, text: "내 인생으로 드라마를 찍었으니 출연료는 줘야지. 민철이 테이프 넘겨라.", mood: .tense),
            CutsceneBeat(id: "slm_tl2", speaker: .mincheol, text: "잡혔으니까 원본 통째로 줄게! 토끼 스티커 카메라, 아직 안 지웠어.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "slm_ck1", speaker: .pilgu, text: "태수야, 나 오늘도 니 대신 뛰고 있다! 비자금 30만 원 채워 넣은 건 안 잊었제?", mood: .warm)]
    )

    public static let seoulGangnam: ChapterDefinition = makeChapter(
        id: "seoul_gangnam",
        index: 72,
        code: "EP.18-4",
        districtName: "서울 강남구",
        districtTag: "강남구",
        title: "테헤란로 유리 숲의 감시",
        subtitle: "잠들지 않는 강남역과 코엑스 사이, 수십 대의 카메라가 순차적으로 거리를 훑는다",
        gimmick: .cctvSweep,
        gimmickSummary: "테헤란로 간선도로의 고밀도 CCTV가 주기적으로 위치를 드러냅니다!",
        timeOfDay: .nightRain,
        biome: .metroDowntown,
        layout: .grid,
        stampId: "stamp_seoul_ramen",
        majorRelic: relicSeoulBlueprint,
        cutsceneImage: "cutscene_seoul_namsan",
        nodes: [
            NodeSpec("강남경찰서", .facility, facility: "경찰서"),
            NodeSpec("강남역", .station, metro: true),
            NodeSpec("테헤란로", .junction),
            NodeSpec("삼성코엑스", .facility, facility: "은행"),
            NodeSpec("선릉역", .station),
            NodeSpec("역삼역", .station, metro: true),
            NodeSpec("신사가로수길", .gate, metro: true),
            NodeSpec("압구정 로데오", .landmark),
            NodeSpec("봉은사역", .junction),
            NodeSpec("영동대교 남단", .gate),
            NodeSpec("잠실종합운동장", .gate, metro: true),
            NodeSpec("선정릉 돌담 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.34, 0.58),
            (0.28, 0.74),
            (0.48, 0.68),
            (0.72, 0.56),
            (0.54, 0.62),
            (0.40, 0.72),
            (0.20, 0.38),
            (0.36, 0.28),
            (0.68, 0.48),
            (0.64, 0.22),
            (0.84, 0.50),
            (0.56, 0.50)
        ],
        transitKind: .subway,
        transitLineHex: "#00A84D",
        metroLabel: "2·9호선·분당선",
        mainRoadLabel: "테헤란로",
        relicSpot: (3, "코엑스 서버 키카드", "지하 별마당 통로 옆 유리 기둥 아래 놓인 검은 카드."),
        spotA: (6, "가로수길 카페 쪽지", "비를 피한 테라스 탁자 밑에 붙인 암호 메모."),
        spotB: (11, "선정릉 돌담 봉투", "고즈넉한 숲길 끝 비석 옆 방수 지퍼백."),
        openingPolice: "마천루 아래 모든 도로가 고해상도 CCTV로 덮여 있다. 스캔 사각을 계산해 코엑스 서버실 접근을 막아라.",
        openingThief: "불빛이 너무 밝은 곳에선 오히려 빠른 차가 눈에 안 띈다. 선릉과 봉은사를 지나 송파 잠실로 빠져나간다.",
        twistLine: "테헤란로 전 구간 인공지능 번호판 인식 스캔이 2배 속도로 전환됐다!",
        winLine: "번쩍이는 빌딩 숲 한가운데서 배후의 자금·통신 서버 카드를 탈취했다.",
        loseLine: "영동대교 너머, 흰 세단 한 대가 잠실 석촌호수 쪽으로 미끄러지듯 사라졌다.",
        cookieLine: "서버 카드 속 최종 접속 지점: '잠실 석촌호수, 그리고 다시 남산.'",
        policeOpening: [
            CutsceneBeat(id: "slg_po1", speaker: .q, text: "너거 둘은 30년 동안 한 번이라도 나한테 물어봤나? 나도 한 판 껴 줄까, 그 말 한 번을 안 하더라.", mood: .twist, cutsceneImageName: "cutscene_seoul_namsan"),
            CutsceneBeat(id: "slg_po2", speaker: .taesu, text: "영희야… 그래서 전국 사람들 다 동원해서 우리 세 명만 다시 세웠나?", mood: .tense)
        ],
        thiefOpening: [
            CutsceneBeat(id: "slg_to1", speaker: .donggu, text: "테헤란로 CCTV가 미쳐 돈다. 서버 카드만 뽑으면 구영희 편집본 다 깐다.", mood: .tense, cutsceneImageName: "cutscene_seoul_namsan")
        ],
        policeTwist: [
            CutsceneBeat(id: "slg_pt1", speaker: .q, text: "나한테 당신 지인들을 누가 다 소개해 줬게요? …그 현장 무전기 내려놓지.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "slg_tt1", speaker: .haejin, text: "동창, 직장, 군대까지 다 넘겼어요. 미안해요… 우리 집에까지 카메라 달 줄은 몰랐어.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "slg_pw1", speaker: .taesu, text: "해진아, 손가락 세 번 접던 신호… 그게 네가 멈추려던 순간이었구나.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "slg_pl1", speaker: .narrator, text: "테헤란로 번호판 스캔망 뒤로 영희의 검은 세단이 영동대교를 넘었다.", mood: .tense),
            CutsceneBeat(id: "slg_pl2", speaker: .q, text: "나도 한 판 껴 달라는 말, 이번에도 늦었네요. 석촌호수서 끝내요.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "slg_tw1", speaker: .donggu, text: "서버 카드 땄다. 이제 마지막 문, 석촌호수로 간다.", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "slg_tl1", speaker: .taesu, text: "해진아, 명단 넘긴 거 미안해할 시간 없다. 영희 편집실 문 열러 간다.", mood: .tense),
            CutsceneBeat(id: "slg_tl2", speaker: .donggu, text: "좋아, 수갑 차고라도 남산 간다. 이번엔 셋이 같이 끝내자, 영희까지.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "slg_ck1", speaker: .bomi, text: "아빠, 엄마랑 생방송 전까지 비밀이라 했어요. 내가 옆에서 따로 내보낼게요.", mood: .warm)]
    )

    public static let seoulSongpa: ChapterDefinition = makeChapter(
        id: "seoul_songpa",
        index: 73,
        code: "EP.18-5",
        districtName: "서울 송파구",
        districtTag: "송파구",
        title: "석촌호수의 닫히는 수문",
        subtitle: "잠실 타워 아래 맑은 낮빛, 호수 공연이 끝나면 남북 탈출로가 완전히 뒤바뀐다",
        gimmick: .fountainShift,
        gimmickSummary: "특정 시각마다 기존 탈출 출구가 닫히고 올림픽공원·잠실대교로 전환됩니다!",
        timeOfDay: .day,
        biome: .metroDowntown,
        layout: .harbor,
        stampId: "stamp_seoul_bungeoppang",
        majorRelic: relicSeoulBlueprint,
        cutsceneImage: "cutscene_seoul_namsan",
        nodes: [
            NodeSpec("송파경찰서", .facility, facility: "경찰서"),
            NodeSpec("잠실역", .station, metro: true),
            NodeSpec("석촌호수", .landmark),
            NodeSpec("송리단길", .facility, facility: "식당"),
            NodeSpec("방이먹자골목", .facility, facility: "전통시장"),
            NodeSpec("잠실새내역", .station, metro: true),
            NodeSpec("잠실대교 남단", .gate, metro: true),
            NodeSpec("올림픽공원", .landmark),
            NodeSpec("몽촌토성역", .junction),
            NodeSpec("올림픽대로 진입", .gate),
            NodeSpec("가락시장역", .gate, metro: true),
            NodeSpec("평화의문 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.44, 0.56),
            (0.46, 0.44),
            (0.48, 0.52),
            (0.54, 0.60),
            (0.62, 0.46),
            (0.28, 0.46),
            (0.36, 0.20),
            (0.76, 0.40),
            (0.66, 0.36),
            (0.20, 0.26),
            (0.54, 0.80),
            (0.72, 0.52)
        ],
        transitKind: .subway,
        transitLineHex: "#00A84D",
        metroLabel: "2·8·9호선",
        mainRoadLabel: "올림픽로",
        relicSpot: (7, "올림픽공원 설계 파편", "평화의문 뒤편 대리석 벤치 아래 끼워 둔 금속 판."),
        spotA: (3, "송리단길 붕어빵 봉투", "노란 종이봉투 안에 접혀 있던 마지막 만남 시간."),
        spotB: (11, "평화의문 열쇠", "넓은 광장 끝 안내 기둥 밑 방수 상자."),
        openingPolice: "이제 최종장까지 딱 한 구역 남았다. 석촌호수 수변 통로가 바뀌기 전에 잠실역과 올림픽공원을 동시에 죄어라.",
        openingThief: "잠실 바람이 매섭다. 전환 신호가 울리는 순간 잠실대교를 넘어 마지막 약속 장소로 향한다.",
        twistLine: "석촌호수 중앙 분수가 멈췄다 — 남측 출구가 닫히고 잠실대교 방면이 열렸다!",
        winLine: "푸른 하늘 아래 빛나는 잠실대교 앞에서 최종 청사진의 마지막 조각을 맞췄다.",
        loseLine: "올림픽대로 햇빛 속으로 검은 오토바이 한 대가 남산 방향으로 빠져나갔다.",
        cookieLine: "모든 조각이 맞물렸다 — 오늘 자정, 서울 전역과 N서울타워에서 마지막 밤이 시작된다.",
        policeOpening: [
            CutsceneBeat(id: "sls_po1", speaker: .bomi, text: "아빠, 첫 월급으로 산 운동화 끈 단단히 묶었죠? 이제 한 구역 남았어요.", mood: .warm, cutsceneImageName: "cutscene_seoul_namsan"),
            CutsceneBeat(id: "sls_po2", speaker: .taesu, text: "봄이야, 이 아빠 마지막 추격 보고 와라. 잠실대교 열리기 전에 끝낸다.", mood: .tense)
        ],
        thiefOpening: [
            CutsceneBeat(id: "sls_to1", speaker: .donggu, text: "미란이 캠코더, 민철이 보조 카메라, 옥분 이모 메모리 카드… 다 한 시간축에 맞춰 뒀다.", mood: .tense, cutsceneImageName: "cutscene_seoul_namsan")
        ],
        policeTwist: [
            CutsceneBeat(id: "sls_pt1", speaker: .miran, text: "둘이 놀았다고? 그럼 화면은 누가 찍었는데? — '경찰 준비. 도둑 준비. 자, 큐!'", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        thiefTwist: [
            CutsceneBeat(id: "sls_tt1", speaker: .okbun, text: "옥분 이모가 14년간 보관한 원본 봉투 속 메모리 카드… 인자 꺼낼 때 됐다.", mood: .twist, triggerBlackAndWhiteSlash: true)
        ],
        policeWin: [CutsceneBeat(id: "sls_pw1", speaker: .taesu, text: "마지막 조각 맞았다. 이제 남산으로 가자 — 세 번째 아이 이름 부르러.", mood: .warm)],
        policeLose: [
            CutsceneBeat(id: "sls_pl1", speaker: .narrator, text: "석촌호수 수문이 닫히고, 잠실대교 너머 남산의 불빛만 홀로 남았다.", mood: .tense),
            CutsceneBeat(id: "sls_pl2", speaker: .bomi, text: "아빠, 놓쳐도 괜찮아요. 생방송 직전에 내가 옆에서 원본 내보낼게요.", mood: .tense)
        ],
        thiefWin: [CutsceneBeat(id: "sls_tw1", speaker: .donggu, text: "빈 트로피에 원본 녹음 넣었다. 다음은 최종장 《그럼 나는 언제 놀아?》!", mood: .warm)],
        thiefLose: [
            CutsceneBeat(id: "sls_tl1", speaker: .taesu, text: "마지막 조각까지 챙겼다. 동구야, 이제 구영희 이름 부르러 남산 가자.", mood: .warm),
            CutsceneBeat(id: "sls_tl2", speaker: .donggu, text: "옥분 이모 메모리 카드도 주머니에 있어. 영희야, 이제 도망 못 친다.", mood: .warm)
        ],
        cookieBeats: [CutsceneBeat(id: "sls_ck1", speaker: .q, text: "다들 같은 다리에서 만나요. 이번엔 아무도 시각을 설명해 주지 않을게요.", mood: .twist)]
    )

    public static let seoulFinale: ChapterDefinition = makeChapter(
        id: "seoul_finale",
        index: 74,
        code: "EP.18-FINAL",
        districtName: "서울 전역",
        districtTag: "서울",
        title: "그럼 나는 언제 놀아?",
        subtitle: "트로피 밑판의 2초 원본과 옥분 이모의 메모리 카드 — 세 번째 아이 구영희가 웃던 마지막 밤",
        gimmick: .finaleConvoy,
        gimmickSummary: "서울 전역 최종전! 이중 수송차가 합류하는 205초 동안 남산 신호탑의 원본을 사수하세요.",
        timeOfDay: .nightRain,
        biome: .metroDowntown,
        layout: .finale,
        stampId: "stamp_seoul_finale_namsan",
        majorRelic: relicSeoulBlueprint,
        cutsceneImage: "cutscene_seoul_namsan",
        nodes: [
            NodeSpec("서울경찰청", .facility, facility: "경찰서"),
            NodeSpec("서울역", .station, metro: true),
            NodeSpec("N서울타워", .landmark),
            NodeSpec("광화문", .landmark),
            NodeSpec("홍대입구", .junction),
            NodeSpec("용산역", .station, metro: true),
            NodeSpec("마포대교", .gate, metro: true),
            NodeSpec("반포대교", .junction),
            NodeSpec("강남역", .junction),
            NodeSpec("잠실역", .gate),
            NodeSpec("김포공항 연결선", .gate, metro: true),
            NodeSpec("남산 팔각정 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.40, 0.20),
            (0.36, 0.38),
            (0.48, 0.44),
            (0.42, 0.28),
            (0.24, 0.34),
            (0.34, 0.50),
            (0.26, 0.60),
            (0.50, 0.64),
            (0.64, 0.78),
            (0.84, 0.72),
            (0.12, 0.44),
            (0.56, 0.46)
        ],
        transitKind: .subway,
        transitLineHex: "#00A84D",
        metroLabel: "수도권 광역망",
        mainRoadLabel: "강변북로·올림픽대로",
        relicSpot: (2, "남산 신호탑 최종 청사진", "빗물 젖은 신호탑 메인 배전함 안, 12개의 빛이 합쳐진 원본."),
        spotA: (3, "광화문 마지막 지령", "세종대로 지하 통로 끝, Q가 남긴 마지막 카메라 메모리."),
        spotB: (11, "팔각정 새벽 메모", "대구 중구 교동 야간 거점으로 향하는 두 장의 기차표."),
        openingPolice: "대구 중구의 새벽 다섯 시 이십 분부터 시작된 긴 밤이 이곳 서울에서 끝난다.",
        openingThief: "트로피 밑판의 2초 원본, 위장 신고로 불러 세운 빈 교대 순찰차, 그리고 구영희의 진짜 이름.",
        twistLine: "Q의 정체는 옥분이네 딸 구영희 — 해진의 명단, 민철의 두 번째 카메라, 옥분 이모의 메모리 카드가 동시에 열린다!",
        winLine: "야, 영희야. 인자 니가 해라.",
        loseLine: "새벽빛이 한강을 가르는 사이, 세 그릇 값이 옥분의 계좌에 조용히 입금됐다.",
        cookieLine: "아빠, 끝났어. 이제 밥 먹자.",
        policeOpening: [
            CutsceneBeat(id: "slf_po1", speaker: .donggu, text: "태수야, 트로피 밑판 틀어 봐. 그날 뒷문 순찰차는 Q가 위장 신고로 불러 세운 빈 교대차였어. \"지원 불러 놓고 혼자 왔다고 거짓말할 순 없잖아요.\"", mood: .twist, cutsceneImageName: "cutscene_seoul_namsan"),
            CutsceneBeat(id: "slf_po2", speaker: .q, text: "그날 둘이 밥 먹고 화해하면, 나는 또 빠지잖아. …Q, 옥분 이모 딸 구영희야.", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_seoul_namsan", portraitOverride: "portrait_q_unmasked"),
            CutsceneBeat(id: "slf_po3", speaker: .taesu, text: "동구야, 30년 오해 오늘 다 푼다. 영희가 보낸 다리 메시지 믿고 뛸지, 3분 전 블랙박스로 우회할지 지금 정한다!", mood: .tense)
        ],
        thiefOpening: [
            CutsceneBeat(id: "slf_to1", speaker: .donggu, text: "방송국 앞에서 기다렸다가 해진 씨한테 녹음 사본 보냈다. 이제 구영희 본방 화면에 원본을 겹친다!", mood: .tense, cutsceneImageName: "cutscene_seoul_namsan"),
            CutsceneBeat(id: "slf_to2", speaker: .q, text: "너거 둘은 30년 동안 나한테 한 번이라도 물어봤나? 나도 한 판 껴 줄까, 그 말 한 번을 안 하더라.", mood: .twist, triggerBlackAndWhiteSlash: true, portraitOverride: "portrait_q_unmasked")
        ],
        policeTwist: [
            CutsceneBeat(id: "slf_pt1", speaker: .haejin, text: "1단 · 동창, 직장, 군대 명단을 넘긴 건 나였어요. 미안해요, 이혼은 그대로 남아요.", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_seoul_namsan"),
            CutsceneBeat(id: "slf_pt2", speaker: .mincheol, text: "2단 · 토끼 스티커 보조 카메라! 세 손가락 접고 끊은 뒤에도 찍힌 원본이 여기 있어.", mood: .twist),
            CutsceneBeat(id: "slf_pt3", speaker: .okbun, text: "3단 · 영희야, 엄마 내 편이라며? 그래서 니가 자른 데까지 다 보여 줄라꼬. 메모리 카드, 나도 좀 보자.", mood: .warm, cutsceneImageName: "cutscene_daegu_finale")
        ],
        thiefTwist: [
            CutsceneBeat(id: "slf_tt1", speaker: .haejin, text: "1단 명단, 2단 민철이 보조 카메라 — 미란이 캠코더와 한 시각에 맞췄어.", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_seoul_namsan"),
            CutsceneBeat(id: "slf_tt2", speaker: .okbun, text: "3단 내 메모리 카드까지 다 깐다. 영희 니가 혼자 밥 먹은 날, 엄마도 보자.", mood: .warm, cutsceneImageName: "cutscene_daegu_finale")
        ],
        policeWin: [
            CutsceneBeat(id: "slf_pw1", speaker: .narrator, text: "치안총감 취임식 단상. 태수가 낡은 수첩 양면을 펼쳤다. 둘 다 신고자 '구영희'.", mood: .warm, cutsceneImageName: "cutscene_seoul_namsan"),
            CutsceneBeat(id: "slf_pw2", speaker: .taesu, text: "옛 테이프 속 어린 목소리 — \"야, 영희야. 인자 니가 해라.\"", mood: .warm)
        ],
        policeLose: [
            CutsceneBeat(id: "slf_pl1", speaker: .narrator, text: "빈 트로피와 원본 녹음만 방송국에 남았다. 영희의 방송이 멈추고 봄이의 송출만 남았다.", mood: .tense)
        ],
        thiefWin: [
            CutsceneBeat(id: "slf_tw1", speaker: .narrator, text: "사라진 전설, 목격 기록 없음. 다음 날 교동 금고에 봉인된 원본 테이프가 도착했다.", mood: .tense, cutsceneImageName: "cutscene_seoul_namsan"),
            CutsceneBeat(id: "slf_tw2", speaker: .donggu, text: "야, 영희야. 인자 니가 해라. 뒷부분, 진짜 자르지 마라.", mood: .warm)
        ],
        thiefLose: [
            CutsceneBeat(id: "slf_tl1", speaker: .taesu, text: "수갑보다 밥이 먼저다, 동구야. 영희도 데려가자.", mood: .warm)
        ],
        cookieBeats: [
            CutsceneBeat(id: "slf_ck1", speaker: .narrator, text: "옛 테이프가 돌아간다 — \"야, 영희야. 인자 니가 해라.\"", mood: .warm, cutsceneImageName: "cutscene_daegu_finale"),
            CutsceneBeat(id: "slf_ck2", speaker: .okbun, text: "또 지고 나서 지울라 카제? — 엄마, 뒤에 거는 진짜 틀지 마.", mood: .warm, cutsceneImageName: "cutscene_daegu_finale"),
            CutsceneBeat(id: "slf_ck3", speaker: .bomi, text: "Q의 '다음 회에 계속'을 봄이가 지운다. — 아빠, 끝났어. 이제 밥 먹자.", mood: .warm, cutsceneImageName: "cutscene_seoul_namsan")
        ]
    )

    // MARK: - Grouped City Exports

    public static let busanChapters: [ChapterDefinition] = [
        busanJunggu,
        busanBusanjin,
        busanHaeundae,
        busanFinale
    ]

    public static let daejeonChapters: [ChapterDefinition] = [
        daejeonJunggu,
        daejeonDonggu,
        daejeonSeogu,
        daejeonYuseong,
        daejeonFinale
    ]

    public static let gwangjuChapters: [ChapterDefinition] = [
        gwangjuDonggu,
        gwangjuNamgu,
        gwangjuSeogu,
        gwangjuBukgu,
        gwangjuFinale
    ]

    public static let incheonChapters: [ChapterDefinition] = [
        incheonJunggu,
        incheonMichuhol,
        incheonBupyeong,
        incheonYeonsu,
        incheonFinale
    ]

    public static let seoulChapters: [ChapterDefinition] = [
        seoulJongno,
        seoulYongsan,
        seoulMapo,
        seoulGangnam,
        seoulSongpa,
        seoulFinale
    ]

    public static let allNewChapters: [ChapterDefinition] =
        [daeguSeogu] + busanChapters + daejeonChapters + gwangjuChapters + incheonChapters + seoulChapters

    public static func defaultMapBaseAsset(for chapterId: String) -> String {
        if chapterId == "daegu_seogu" { return "map_daegu_seogu_base" }
        if chapterId.hasPrefix("busan_") { return "map_busan_base" }
        if chapterId.hasPrefix("ulsan_") { return "map_ulsan_base" }
        if chapterId.hasPrefix("daejeon_") { return "map_daejeon_base" }
        if chapterId.hasPrefix("gwangju_") { return "map_gwangju_base" }
        if chapterId.hasPrefix("incheon_") { return "map_incheon_base" }
        if chapterId.hasPrefix("gyeongju_") || chapterId.hasPrefix("gb_") { return "map_gyeongbuk_base" }
        if chapterId.hasPrefix("gn_") { return "map_gyeongnam_base" }
        if chapterId.hasPrefix("jb_") { return "map_jeonbuk_base" }
        if chapterId.hasPrefix("jn_") { return "map_jeonnam_base" }
        if chapterId.hasPrefix("sejong_") { return "map_sejong_base" }
        if chapterId.hasPrefix("cb_") { return "map_chungbuk_base" }
        if chapterId.hasPrefix("cn_") { return "map_chungnam_base" }
        if chapterId.hasPrefix("gw_") { return "map_gangwon_base" }
        if chapterId.hasPrefix("gg_") { return "map_gyeonggi_base" }
        if chapterId.hasPrefix("jj_") { return "map_jeju_base" }
        if chapterId.hasPrefix("ulleung_") { return "map_ulleungdo_base" }
        if chapterId.hasPrefix("seoul_") { return "map_seoul_base" }
        return "map_ch01_junggu_base"
    }
}
