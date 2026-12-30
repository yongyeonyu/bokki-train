import Foundation

public enum NationalScenarios {
    // MARK: - Additional National Relics (Total 8: 6 Daegu + 2 National)

    public static let busanEnvelopeRelic = TreasureRelic(
        id: "relic_busan_envelope",
        order: 7,
        title: "만 원짜리 송금 봉투",
        subtitle: "부산 영도구 · 영도대교 부두",
        chapterId: "busan_yeongdo",
        imageAssetName: "relic_busan_envelope",
        policeNote: "매달 만 원씩 찍힌 송금 내역. 수취인 끝 글자가 각각 '수'와 '오'로 적힌 봉투 두 장.",
        thiefNote: "형 태식이 등록금을 마련하려 짐을 나르며 끝까지 동생 넥타이만 걱정하던 기록.",
        qClue: "부두 사무실 벽의 '배 회장님 쾌유 기원' 사진 — 휠체어 남자의 시계에 '전역 D-1'."
    )

    public static let gyeongjuCrownRelic = TreasureRelic(
        id: "relic_gyeongju_crown",
        order: 8,
        title: "고미술 금관 모형",
        subtitle: "경북 경주시 · 황리단길",
        chapterId: "gyeongju_hwangridan",
        imageAssetName: "relic_gyeongju_crown",
        policeNote: "고미술 암시장 대모 명자가 경매장에서 빼돌린 위조 금관. 안쪽에 밀반출 일련번호가 각인돼 있다.",
        thiefNote: "진짜 목적이 금관이 아니었다. 경매 장부에 묻힌 자금 세탁 명단을 챙겨 빠져나온 판이다.",
        qClue: "경매장 장부 첫 거래처는 배 회장 계열의 유령 갤러리. 수행원 명단에 '강필구'."
    )

    public static let allRelics: [TreasureRelic] = DaeguScenarios.allRelics + [
        busanEnvelopeRelic,
        gyeongjuCrownRelic
    ] + MetroScenarios.metroRelics + ProvinceScenarios.provinceRelics + ExpandedNationalScenarios.expandedRelics

    // MARK: - 8 Regional Stamps (1 per Chapter)

    public static let allStamps: [RegionalStamp] = [
        RegionalStamp(
            id: "stamp_junggu_gukbap",
            chapterId: "ch01_junggu",
            title: "교동 04:40 봉인표",
            districtName: "대구 중구",
            iconSymbol: "flame.fill",
            flavorText: "수송차 한 대가 증발한 새벽, 2초 빈 CCTV 프레임에 찍힌 첫 번째 증거."
        ),
        RegionalStamp(
            id: "stamp_donggu_chicken",
            chapterId: "ch02_donggu",
            title: "평화시장 17번 전표",
            districtName: "대구 동구",
            iconSymbol: "doc.text.fill",
            flavorText: "닭똥집 골목 기름종이에 적힌 숫자와 71번 열차의 밤."
        ),
        RegionalStamp(
            id: "stamp_suseong_lake",
            chapterId: "ch03_suseong",
            title: "수성못 마지막 분수",
            districtName: "대구 수성구",
            iconSymbol: "drop.fill",
            flavorText: "물기둥이 꺼지는 1분, 북문과 남문이 뒤바뀌던 비 오는 밤."
        ),
        RegionalStamp(
            id: "stamp_bukgu_bulgogi",
            chapterId: "ch04_bukgu",
            title: "칠성 연탄불고기",
            districtName: "대구 북구",
            iconSymbol: "eye.fill",
            flavorText: "관제 CCTV 25초 주기를 뚫고 잘려 나간 2초를 되찾은 골목."
        ),
        RegionalStamp(
            id: "stamp_dalseo_eWorld",
            chapterId: "ch05_dalseo",
            title: "두류 야외음악당 티켓",
            districtName: "대구 달서·달성",
            iconSymbol: "music.note",
            flavorText: "축제 인파 속 비상등 켜진 빈 차가 남긴 아홉 장의 좌표."
        ),
        RegionalStamp(
            id: "stamp_daegu_nine",
            chapterId: "ch06_finale",
            title: "토끼 귀 카메라 도장",
            districtName: "대구 전역",
            iconSymbol: "camera.fill",
            flavorText: "아홉 장의 제보를 하나로 묶어 낸 대구의 마지막 밤."
        ),
        RegionalStamp(
            id: "stamp_busan_milmyeon",
            chapterId: "busan_yeongdo",
            title: "영도 부두 밀면",
            districtName: "부산 영도구",
            iconSymbol: "ferry.fill",
            flavorText: "이제니돈써 — 영도대교가 올라가는 틈을 타 건넌 형제의 바다."
        ),
        RegionalStamp(
            id: "stamp_gyeongju_bread",
            chapterId: "gyeongju_hwangridan",
            title: "황리단길 암시장 인장",
            districtName: "경북 경주시",
            iconSymbol: "crown.fill",
            flavorText: "고미술 암시장 대모 명자의 금관 인장. 자금 세탁 루트가 안동·포항으로 갈라진다."
        )
    ] + MetroScenarios.metroStamps + ProvinceScenarios.provinceStamps + ExpandedNationalScenarios.expandedStamps

    public static func stamp(for chapterId: String) -> RegionalStamp? {
        allStamps.first(where: { $0.chapterId == chapterId })
    }

    // MARK: - 12 Medals (Dopamine & Mastery Achievements)

    public static let allMedals: [MedalDef] = [
        MedalDef(id: "medal_first_win", title: "첫 번째 수사 기록", conditionText: "아무 챕터에서 첫 승리", iconSymbol: "star.fill", colorHex: "#F59E0B"),
        MedalDef(id: "medal_s_rank", title: "전설의 한 프레임", conditionText: "S등급 달성", iconSymbol: "crown.fill", colorHex: "#FBBF24"),
        MedalDef(id: "medal_bluff_master", title: "허위 배차의 달인", conditionText: "한 판에 허위 배차 2회 이상 성공", iconSymbol: "car.side.fill", colorHex: "#F97316"),
        MedalDef(id: "medal_near_miss_ace", title: "아슬아슬 곡예사", conditionText: "한 판에 니어미스 2회 이상", iconSymbol: "bolt.fill", colorHex: "#38BDF8"),
        MedalDef(id: "medal_critical_dig", title: "무음 손기술", conditionText: "보물 크리티컬 발굴 성공", iconSymbol: "hand.tap.fill", colorHex: "#A855F7"),
        MedalDef(id: "medal_combo_max", title: "심리전 연승", conditionText: "콤보 2.0x 이상 달성", iconSymbol: "flame.fill", colorHex: "#EF4444"),
        MedalDef(id: "medal_treasure_sweep", title: "유물 싹쓸이", conditionText: "한 판에 보물 2개 이상 회수", iconSymbol: "shippingbox.fill", colorHex: "#10B981"),
        MedalDef(id: "medal_clutch_hero", title: "극한의 승부수", conditionText: "포위 90% 탈출 또는 탑승 75% 검거", iconSymbol: "exclamationmark.shield.fill", colorHex: "#EC4899"),
        MedalDef(id: "medal_clean_sweep", title: "무혈 제압", conditionText: "경찰 측 120초 이내 검거 승리", iconSymbol: "lock.shield.fill", colorHex: "#2563EB"),
        MedalDef(id: "medal_ghost_escape", title: "유령 도주", conditionText: "허위 배차 성공 후 브로커 탈출", iconSymbol: "figure.run", colorHex: "#14B8A6"),
        MedalDef(id: "medal_busan_clear", title: "영도의 형제", conditionText: "부산 영도구 챕터 클리어", iconSymbol: "ferry.fill", colorHex: "#0EA5E9"),
        MedalDef(id: "medal_gyeongju_clear", title: "고미술 추격자", conditionText: "경주 황리단길 챕터 클리어", iconSymbol: "sparkles", colorHex: "#D946EF")
    ] + MetroScenarios.metroMedals + ProvinceScenarios.provinceMedals + ExpandedNationalScenarios.expandedMedals

    public static func medal(id: String) -> MedalDef? {
        allMedals.first(where: { $0.id == id })
    }

    // MARK: - EP.02-1 부산 영도구 · 영도대교의 만 원

    public static let busanYeongdo: ChapterDefinition = {
        let nodes: [MapNode] = [
            MapNode(id: 0,  name: "영도경찰서",     x: 0.24, y: 0.34, kind: .facility, facilityKind: "경찰서", districtTag: "영도구"),
            MapNode(id: 1,  name: "남포동 자갈치",  x: 0.22, y: 0.14, kind: .station, connectsToMetro: true, districtTag: "중구"),
            MapNode(id: 2,  name: "영도대교 북단",  x: 0.42, y: 0.18, kind: .junction, districtTag: "중구"),
            MapNode(id: 3,  name: "영도대교 남단",  x: 0.46, y: 0.36, kind: .landmark, districtTag: "영도구"),
            MapNode(id: 4,  name: "부산대교",       x: 0.66, y: 0.24, kind: .junction, districtTag: "영도구"),
            MapNode(id: 5,  name: "청학부두",       x: 0.72, y: 0.44, kind: .facility, facilityKind: "물류창고", districtTag: "영도구"),
            MapNode(id: 6,  name: "깡깡이 예술마을", x: 0.34, y: 0.48, kind: .facility, facilityKind: "전통시장", districtTag: "영도구"),
            MapNode(id: 7,  name: "흰여울 문화마을", x: 0.18, y: 0.68, kind: .landmark, districtTag: "영도구"),
            MapNode(id: 8,  name: "남항시장",       x: 0.44, y: 0.62, kind: .facility, facilityKind: "식당", connectsToMetro: true, districtTag: "영도구"),
            MapNode(id: 9,  name: "동삼동 부두",    x: 0.78, y: 0.72, kind: .gate, districtTag: "영도구"),
            MapNode(id: 10, name: "부산항 국제터미널", x: 0.84, y: 0.16, kind: .gate, connectsToMetro: true, districtTag: "동구"),
            MapNode(id: 11, name: "태종대 전망대",  x: 0.56, y: 0.86, kind: .landmark, isDeadEnd: true, districtTag: "영도구")
        ]

        let edges: [MapEdge] = [
            MapEdge(id: 0,  from: 0, to: 1,  roadKind: .road,     baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 1,  from: 0, to: 6,  roadKind: .road,     baseSeconds: 5.5, hasCCTV: false),
            MapEdge(id: 2,  from: 0, to: 3,  roadKind: .arterial, baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 3,  from: 1, to: 2,  roadKind: .metro,    baseSeconds: 5.0, hasCCTV: true, label: "1호선 남포"),
            MapEdge(id: 4,  from: 2, to: 3,  roadKind: .arterial, baseSeconds: 6.5, hasCCTV: true, label: "영도대교"),
            MapEdge(id: 5,  from: 2, to: 4,  roadKind: .highway,  baseSeconds: 6.5, hasCCTV: true, label: "부산대교 진입"),
            MapEdge(id: 6,  from: 4, to: 10, roadKind: .highway,  baseSeconds: 7.5, hasCCTV: true, label: "부두 고가도로"),
            MapEdge(id: 7,  from: 3, to: 4,  roadKind: .road,     baseSeconds: 6.5, hasCCTV: false, label: "영도대교 우회"),
            MapEdge(id: 8,  from: 3, to: 5,  roadKind: .arterial, baseSeconds: 7.0, hasCCTV: true),
            MapEdge(id: 9,  from: 4, to: 5,  roadKind: .road,     baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 10, from: 3, to: 6,  roadKind: .alley,    baseSeconds: 5.0, hasCCTV: false),
            MapEdge(id: 11, from: 6, to: 8,  roadKind: .road,     baseSeconds: 5.5, hasCCTV: false),
            MapEdge(id: 12, from: 6, to: 7,  roadKind: .alley,    baseSeconds: 7.0, hasCCTV: false, label: "절영 해안길"),
            MapEdge(id: 13, from: 7, to: 8,  roadKind: .road,     baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 14, from: 8, to: 5,  roadKind: .road,     baseSeconds: 7.5, hasCCTV: false),
            MapEdge(id: 15, from: 8, to: 11, roadKind: .road,     baseSeconds: 7.5, hasCCTV: false),
            MapEdge(id: 16, from: 5, to: 9,  roadKind: .arterial, baseSeconds: 8.0, hasCCTV: true, label: "동삼 해안대로"),
            MapEdge(id: 17, from: 8, to: 9,  roadKind: .arterial, baseSeconds: 8.5, hasCCTV: true),
            MapEdge(id: 18, from: 11, to: 9, roadKind: .alley,    baseSeconds: 8.0, hasCCTV: false),
            MapEdge(id: 19, from: 1, to: 10, roadKind: .metro,    baseSeconds: 8.5, hasCCTV: true, label: "연안 셔틀선")
        ]

        return MapGeographyCatalog.calibrate(ChapterDefinition(
            id: "busan_yeongdo",
            index: 7,
            code: "EP.02-1",
            districtName: "부산 영도구",
            title: "영도대교의 만 원",
            subtitle: "매달 만 원씩 보내라던 형, 그 송금 내역이 용의자 장부에 찍혔다",
            gimmick: .bridgeLift,
            gimmickSummary: "영도대교가 주기적으로 개폐됩니다! 다리가 들리면 부산대교·부두로 우회하세요.",
            timeOfDay: .nightRain,
            mapBaseAsset: "map_busan_base",
            mapGlowAsset: "",
            regionPackId: "busan_yeongdo",
            biome: .harborCoast,
            biomeTag: "harborCoast",
            stampId: "stamp_busan_milmyeon",
            isFreeTrial: false,
            recommendedMinutes: 6,
            nodes: nodes,
            edges: edges,
            metroLoopNodeIds: [1, 8, 10],
            transitKind: .subway,
            transitLineHex: "#F06A00",
            policeStartNode: 0,
            policeStartNodeSecondary: 4,
            thiefStartNode: 6,
            extractionNodeIds: [9, 10],
            alternateExtractionNodeIds: [1],
            treasureSpots: [
                TreasureSpot(
                    id: "busan_spot_relic",
                    title: "만 원짜리 송금 봉투",
                    riddle: "용접 불꽃이 식지 않는 깡깡이 부두, 녹슨 사무실 캐비닛 맨 뒤.",
                    nodeId: 5,
                    isMajorRelic: true,
                    relicId: busanEnvelopeRelic.id
                ),
                TreasureSpot(
                    id: "busan_spot_a",
                    title: "자갈치 운송 전표",
                    riddle: "비린내와 경적이 겹치는 남포동 새벽 어판장 기둥 뒤.",
                    nodeId: 1
                ),
                TreasureSpot(
                    id: "busan_spot_b",
                    title: "태종대 부두 열쇠",
                    riddle: "파도 소리가 가장 거센 남쪽 끝 등대 난간 아래.",
                    nodeId: 11
                )
            ],
            majorRelic: busanEnvelopeRelic,
            policeOpeningCutscene: [
                CutsceneBeat(id: "bpo1", speaker: .narrator, text: "부산항에서 사라진 선박 부품. 송금 내역에 한태수의 이름이 매달 만 원씩 찍혀 있었다.", mood: .tense, cutsceneImageName: "cutscene_busan_bridge"),
                CutsceneBeat(id: "bpo2", speaker: .taesik, text: "그래야 니가 나중에 내한테 해 준 게 있다 아이가. 영도대교 올라가기 전에 먼저 와라.", mood: .warm, cutsceneImageName: "cutscene_busan_bridge"),
                CutsceneBeat(id: "bpo3", speaker: .taesu, text: "형, 집 소 팔아 등록금 댔다매! — 소는 애초에 없었다, 대구 아파트 12층이었다고?", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_busan_bridge")
            ],
            thiefOpeningCutscene: [
                CutsceneBeat(id: "bto1", speaker: .taesik, text: "니 졸업시키고 손 씻을랬다. 이 봉투 두 장만 지키면 진짜 마지막이다.", mood: .warm, cutsceneImageName: "cutscene_busan_bridge"),
                CutsceneBeat(id: "bto2", speaker: .q, text: "영도대교 개폐 경보! 다리가 들리면 부산대교·청학부두로 돌아가세요.", mood: .tense, cutsceneImageName: "cutscene_busan_bridge")
            ],
            policeTwistCutscene: [
                CutsceneBeat(id: "bpt1", speaker: .taesik, text: "네가 빚없이 버틴 건 운이 아니다. 내가 영도 쇠갈고리 잡고 부두에서 밀수 상자 날랐다.", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_busan_bridge"),
                CutsceneBeat(id: "bpt2", speaker: .taesu, text: "형, 그 피 묻은 돈은 오늘부로 끊는다. 배 회장 장부, 내 손으로 뒤집어엎을 거야.", mood: .tense, cutsceneImageName: "cutscene_busan_bridge")
            ],
            thiefTwistCutscene: [
                CutsceneBeat(id: "btt1", speaker: .taesik, text: "동생이 공무원인데 어찌 얼굴을 드노… 그래도 '수'와 '오' 봉투는 끝까지 챙겨야지.", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_busan_bridge")
            ],
            policeWinCutscene: [
                CutsceneBeat(id: "bpw1", speaker: .narrator, text: "형은 수갑 찬 손으로 동생의 삐뚤어진 넥타이를 조용히 고쳐 주었다.", mood: .warm),
                CutsceneBeat(id: "bpw2", speaker: .taesik, text: "수고했다, 우리 동생. 이제 형 걱정 말고 네 일 봐라.", mood: .warm)
            ],
            policeLoseCutscene: [
                CutsceneBeat(id: "bpl1", speaker: .narrator, text: "멀어지는 배 위에서 휴대전화가 울린다. 입금 10,000원 — 입금자명 '이제니돈써'.", mood: .warm)
            ],
            thiefWinCutscene: [
                CutsceneBeat(id: "btw1", speaker: .taesik, text: "배에서 마지막 만 원 돌려보낸다. 입금자명은 '이제니돈써'. 잘 살아라, 동생아.", mood: .warm)
            ],
            thiefLoseCutscene: [
                CutsceneBeat(id: "btl1", speaker: .taesu, text: "넥타이는 내가 직접 맬 테니까, 이제 형 짐 좀 내려놔라.", mood: .warm)
            ],
            cookieCutscene: [
                CutsceneBeat(id: "bck1", speaker: .narrator, text: "부두 사무실 벽의 '배 회장님 쾌유 기원' 사진. 휠체어 손잡이 손목에 '전역 D-1' 시계.", mood: .twist),
                CutsceneBeat(id: "bck2", speaker: .taesik, text: "용돈 봉투 두 장… 수취인 끝 글자가 각각 '수'와 '오'다.", mood: .twist)
            ]
        ))
    }()

    // MARK: - EP.02-2 경주 황리단길 · 암시장의 금관

    public static let gyeongjuHwangridan: ChapterDefinition = {
        let nodes: [MapNode] = [
            MapNode(id: 0,  name: "경주경찰서",     x: 0.24, y: 0.24, kind: .facility, facilityKind: "경찰서", districtTag: "경주"),
            MapNode(id: 1,  name: "황리단길 입구",  x: 0.42, y: 0.46, kind: .landmark, districtTag: "경주"),
            MapNode(id: 2,  name: "대릉원 돌담길",  x: 0.56, y: 0.36, kind: .landmark, districtTag: "경주"),
            MapNode(id: 3,  name: "첨성대 광장",    x: 0.64, y: 0.54, kind: .junction, districtTag: "경주"),
            MapNode(id: 4,  name: "한옥 경매장",    x: 0.36, y: 0.34, kind: .facility, facilityKind: "은행", districtTag: "경주"),
            MapNode(id: 5,  name: "동궁과 월지",    x: 0.78, y: 0.48, kind: .landmark, districtTag: "경주"),
            MapNode(id: 6,  name: "중앙시장",       x: 0.22, y: 0.52, kind: .facility, facilityKind: "전통시장", connectsToMetro: true, districtTag: "경주"),
            MapNode(id: 7,  name: "경주고속터미널", x: 0.16, y: 0.74, kind: .gate, connectsToMetro: true, districtTag: "경주"),
            MapNode(id: 8,  name: "포석정 삼거리",  x: 0.46, y: 0.74, kind: .junction, districtTag: "경주"),
            MapNode(id: 9,  name: "보문단지 입구",  x: 0.84, y: 0.22, kind: .gate, districtTag: "경주"),
            MapNode(id: 10, name: "교촌 한옥마을",  x: 0.58, y: 0.78, kind: .facility, facilityKind: "식당", districtTag: "경주"),
            MapNode(id: 11, name: "경주역 셔틀",    x: 0.76, y: 0.82, kind: .station, isDeadEnd: true, connectsToMetro: true, districtTag: "경주")
        ]

        let edges: [MapEdge] = [
            MapEdge(id: 0,  from: 0, to: 4,  roadKind: .road,     baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 1,  from: 0, to: 6,  roadKind: .arterial, baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 2,  from: 0, to: 2,  roadKind: .arterial, baseSeconds: 8.5, hasCCTV: true),
            MapEdge(id: 3,  from: 4, to: 1,  roadKind: .alley,    baseSeconds: 5.0, hasCCTV: false, label: "밀거래 골목"),
            MapEdge(id: 4,  from: 4, to: 2,  roadKind: .road,     baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 5,  from: 6, to: 1,  roadKind: .road,     baseSeconds: 5.5, hasCCTV: false),
            MapEdge(id: 6,  from: 6, to: 7,  roadKind: .metro,    baseSeconds: 6.0, hasCCTV: true, label: "순환 셔틀"),
            MapEdge(id: 7,  from: 1, to: 2,  roadKind: .alley,    baseSeconds: 5.0, hasCCTV: false, label: "황리단길"),
            MapEdge(id: 8,  from: 1, to: 3,  roadKind: .road,     baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 9,  from: 1, to: 8,  roadKind: .road,     baseSeconds: 6.5, hasCCTV: false),
            MapEdge(id: 10, from: 2, to: 3,  roadKind: .road,     baseSeconds: 5.5, hasCCTV: false),
            MapEdge(id: 11, from: 2, to: 9,  roadKind: .highway,  baseSeconds: 8.0, hasCCTV: true, label: "보문로"),
            MapEdge(id: 12, from: 3, to: 5,  roadKind: .road,     baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 13, from: 5, to: 9,  roadKind: .arterial, baseSeconds: 7.5, hasCCTV: true),
            MapEdge(id: 14, from: 3, to: 10, roadKind: .alley,    baseSeconds: 6.5, hasCCTV: false),
            MapEdge(id: 15, from: 7, to: 8,  roadKind: .arterial, baseSeconds: 7.0, hasCCTV: true),
            MapEdge(id: 16, from: 8, to: 10, roadKind: .road,     baseSeconds: 5.5, hasCCTV: false),
            MapEdge(id: 17, from: 10, to: 11, roadKind: .road,    baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 18, from: 5, to: 11, roadKind: .arterial, baseSeconds: 8.5, hasCCTV: true),
            MapEdge(id: 19, from: 7, to: 11, roadKind: .metro,    baseSeconds: 9.0, hasCCTV: true, label: "경주 급행 셔틀")
        ]

        return MapGeographyCatalog.calibrate(ChapterDefinition(
            id: "gyeongju_hwangridan",
            index: 30,
            code: "EP.07-1",
            districtName: "경북 경주시",
            title: "암시장의 금관",
            subtitle: "경매장이 털렸다. 판을 짠 대모 명자가 붉은 인장을 남기고 사라졌다",
            gimmick: .hanokCrowd,
            gimmickSummary: "황리단길 관광객 인파가 골목 이동을 늦추고, 시민 목격 제보가 잦아집니다!",
            timeOfDay: .dawn,
            mapBaseAsset: "map_gyeongbuk_base",
            mapGlowAsset: "",
            regionPackId: "gyeongju_hwangridan",
            biome: .historicMarket,
            biomeTag: "historicMarket",
            stampId: "stamp_gyeongju_bread",
            isFreeTrial: false,
            recommendedMinutes: 6,
            nodes: nodes,
            edges: edges,
            metroLoopNodeIds: [6, 7, 11, 7],
            transitKind: .rail,
            transitLineHex: "#2563EB",
            policeStartNode: 0,
            policeStartNodeSecondary: 5,
            thiefStartNode: 4,
            extractionNodeIds: [7, 9],
            alternateExtractionNodeIds: [11],
            treasureSpots: [
                TreasureSpot(
                    id: "gyeongju_spot_relic",
                    title: "암시장의 금관 모형",
                    riddle: "한옥 경매장 뒷마당, 이중 장부와 밀반출 도장이 숨겨진 장독대 아래.",
                    nodeId: 2,
                    isMajorRelic: true,
                    relicId: gyeongjuCrownRelic.id
                ),
                TreasureSpot(
                    id: "gyeongju_spot_a",
                    title: "경매장 위조 감정서",
                    riddle: "황리단길 가장 붐비는 골목 안쪽, 붉은 인장이 찍힌 봉투가 숨겨진 두 번째 탁자 아래.",
                    nodeId: 1
                ),
                TreasureSpot(
                    id: "gyeongju_spot_b",
                    title: "안동·포항 운송장",
                    riddle: "옛 우물이 보이는 교촌 한옥마을 처마 끝.",
                    nodeId: 10
                )
            ],
            majorRelic: gyeongjuCrownRelic,
            policeOpeningCutscene: [
                CutsceneBeat(id: "gpo1", speaker: .narrator, text: "새벽 안개가 깔린 한옥 경매장. 금관 하나와 함께 자금 세탁 원본 장부가 감쪽같이 사라졌다.", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_gyeongju_hanok"),
                CutsceneBeat(id: "gpo2", speaker: .myeongja, text: "수사관 양반, 세 번이나 내 판에 와서 아직도 뒷면 도장을 못 읽었어?", mood: .tense, cutsceneImageName: "cutscene_gyeongju_hanok"),
                CutsceneBeat(id: "gpo3", speaker: .taesu, text: "이번엔 놓치지 않습니다. 황리단길 출구 전부 봉쇄합니다.", mood: .tense, cutsceneImageName: "cutscene_gyeongju_hanok")
            ],
            thiefOpeningCutscene: [
                CutsceneBeat(id: "gto1", speaker: .myeongja, text: "고미술 바닥에서 위조는 죄가 아니야, 걸리는 게 죄지. 장부 들고 안동선으로 뺀다.", mood: .tense, cutsceneImageName: "cutscene_gyeongju_hanok"),
                CutsceneBeat(id: "gto2", speaker: .q, text: "황리단길 인파가 몰렸습니다. 목격 제보가 평소보다 빠르게 쌓이니 서두르세요.", mood: .normal, cutsceneImageName: "cutscene_gyeongju_hanok")
            ],
            policeTwistCutscene: [
                CutsceneBeat(id: "gpt1", speaker: .haejin, text: "저 여자, 내가 쫓던 불법 경매 브로커 명자야! 금관보다 뒷면 계좌번호가 진짜야!", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_gyeongju_hanok")
            ],
            thiefTwistCutscene: [
                CutsceneBeat(id: "gtt1", speaker: .myeongja, text: "새벽 인파 속에 섞이면 그만이다. 쫓아오는 놈 실력이나 확인해 보자꾸나.", mood: .tense, cutsceneImageName: "cutscene_gyeongju_hanok")
            ],
            policeWinCutscene: [
                CutsceneBeat(id: "gpw1", speaker: .myeongja, text: "손이 빠르네. 하지만 배 회장한테 넘긴 진짜 장부는 벌써 포항으로 떠났다.", mood: .tense)
            ],
            policeLoseCutscene: [
                CutsceneBeat(id: "gpl1", speaker: .narrator, text: "안개 속으로 사라진 검은 세단. 경매장 바닥엔 붉은 밀랍 봉인 한 조각만 남았다.", mood: .tense)
            ],
            thiefWinCutscene: [
                CutsceneBeat(id: "gtw1", speaker: .myeongja, text: "금관도, 장부도 내 손에 있다. 다음 접선지는 안동 월영교다.", mood: .tense)
            ],
            thiefLoseCutscene: [
                CutsceneBeat(id: "gtl1", speaker: .taesu, text: "명자, 경매장 판은 끝났다. 안동·포항에 깔아 둔 계좌 전부 불어.", mood: .tense)
            ],
            cookieCutscene: [
                CutsceneBeat(id: "gck1", speaker: .myeongja, text: "장부 뒷장의 수행원 이름 '강필구'… 배 회장 휠체어를 밀던 놈이 왜 네 옛 동기야?", mood: .twist)
            ]
        ))
    }()

    // MARK: - Unified Catalogs (75 Chapters across 18 Regions)

    public static let daeguExpandedChapters: [ChapterDefinition] = [
        DaeguScenarios.ch01Junggu,
        DaeguScenarios.ch02Donggu,
        DaeguScenarios.ch03Suseong,
        DaeguScenarios.ch04Bukgu,
        MetroScenarios.daeguSeogu,
        DaeguScenarios.ch05Dalseo,
        DaeguScenarios.ch06Finale
    ].map(MapGeographyCatalog.calibrate)

    public static let busanAllChapters: [ChapterDefinition] = ([busanYeongdo] + MetroScenarios.busanChapters).map(MapGeographyCatalog.calibrate)

    public static let gyeongbukAllChapters: [ChapterDefinition] = ([gyeongjuHwangridan] + ProvinceScenarios.gyeongbukChapters).map(MapGeographyCatalog.calibrate)

    public static let allChapters: [ChapterDefinition] =
        (daeguExpandedChapters
        + busanAllChapters
        + ExpandedNationalScenarios.ulsanChapters
        + MetroScenarios.daejeonChapters
        + MetroScenarios.gwangjuChapters
        + MetroScenarios.incheonChapters
        + gyeongbukAllChapters
        + ProvinceScenarios.gyeongnamChapters
        + ProvinceScenarios.jeonbukChapters
        + ProvinceScenarios.jeonnamChapters
        + ExpandedNationalScenarios.sejongChapters
        + ProvinceScenarios.chungbukChapters
        + ProvinceScenarios.chungnamChapters
        + ProvinceScenarios.gangwonChapters
        + ProvinceScenarios.gyeonggiChapters
        + ProvinceScenarios.jejuChapters
        + ExpandedNationalScenarios.ulleungChapters
        + MetroScenarios.seoulChapters).map(MapGeographyCatalog.calibrate)

    public static let provinces: [ProvinceGroup] = [
        ProvinceGroup(id: "daegu", name: "대구광역시", chapters: daeguExpandedChapters),
        ProvinceGroup(id: "busan", name: "부산광역시", chapters: busanAllChapters),
        ProvinceGroup(id: "ulsan", name: "울산광역시", chapters: ExpandedNationalScenarios.ulsanChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "daejeon", name: "대전광역시", chapters: MetroScenarios.daejeonChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "gwangju", name: "광주광역시", chapters: MetroScenarios.gwangjuChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "incheon", name: "인천광역시", chapters: MetroScenarios.incheonChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "gyeongbuk", name: "경상북도", chapters: gyeongbukAllChapters),
        ProvinceGroup(id: "gyeongnam", name: "경상남도", chapters: ProvinceScenarios.gyeongnamChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "jeonbuk", name: "전북특별자치도", chapters: ProvinceScenarios.jeonbukChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "jeonnam", name: "전라남도", chapters: ProvinceScenarios.jeonnamChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "sejong", name: "세종특별자치시", chapters: ExpandedNationalScenarios.sejongChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "chungbuk", name: "충청북도", chapters: ProvinceScenarios.chungbukChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "chungnam", name: "충청남도", chapters: ProvinceScenarios.chungnamChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "gangwon", name: "강원특별자치도", chapters: ProvinceScenarios.gangwonChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "gyeonggi", name: "경기도", chapters: ProvinceScenarios.gyeonggiChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "jeju", name: "제주특별자치도", chapters: ProvinceScenarios.jejuChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "ulleungdo", name: "울릉도·독도", chapters: ExpandedNationalScenarios.ulleungChapters.map(MapGeographyCatalog.calibrate)),
        ProvinceGroup(id: "seoul", name: "서울특별시", chapters: MetroScenarios.seoulChapters.map(MapGeographyCatalog.calibrate))
    ]

    public static func chapter(id: String) -> ChapterDefinition {
        allChapters.first(where: { $0.id == id }) ?? DaeguScenarios.ch01Junggu
    }
}
