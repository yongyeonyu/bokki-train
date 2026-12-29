import Foundation

/// 3 newly added Korean regions completing full 18-region / 75-chapter national coverage:
/// - 울산광역시 (EP.03, 3 chapters: 남구·동구·울주)
/// - 세종특별자치시 (EP.11, 2 chapters: 정부세종청사·조치원)
/// - 울릉도·독도 (EP.17, 3 chapters: 도동항·나리분지·독도)
public enum ExpandedNationalScenarios {
    // MARK: - 3 New Major Relics (Total: 23)

    public static let relicUlsanWhaleLedger = TreasureRelic(
        id: "relic_ulsan_whale_ledger",
        order: 21,
        title: "태화강 조선소 비자금 장부",
        subtitle: "울산 남구·울주 · 장생포~간절곶",
        chapterId: "ulsan_ulju",
        imageAssetName: "relic_ulsan_whale_ledger",
        policeNote: "배 회장의 첫 하청 계약서 뒷면에 숨겨진 퇴직금 이중 장부. 파란 끈 두 번 매듭 자국이 선명하다.",
        thiefNote: "이 판에 낀 놈 치고 깨끗한 놈 없다. 형 태식의 떼인 돈 첫 송금지가 바로 울산 조선소였다.",
        qClue: "장부 끝 여백에 적힌 한 줄: '큰 판은 언제나 동해 끝에서 한 번 더 뒤집힌다 — 간절곶 정각'."
    )

    public static let relicSejongBrtSeal = TreasureRelic(
        id: "relic_sejong_brt_seal",
        order: 22,
        title: "행정수도 직인·BRT 마스터키",
        subtitle: "세종특별자치시 · 이응다리·조치원",
        chapterId: "sejong_jochiwon",
        imageAssetName: "relic_sejong_brt_seal",
        policeNote: "정부세종청사 외곽 바로타 BRT 노선표를 조작할 때 쓴 황동 마스터키와 낡은 직인 인장.",
        thiefNote: "도로가 반듯할수록 밑장빼기도 깔끔하다. 3분 전 영상이 아니라 신호등 자체가 누군가의 패였다.",
        qClue: "인장 안쪽에 새겨진 부서 코드가 충북 청주 물류회사 '차 대리'의 발령 문서와 정확히 맞물린다."
    )

    public static let relicUlleungDokdoBeacon = TreasureRelic(
        id: "relic_ulleung_dokdo_beacon",
        order: 23,
        title: "동해 독도 등대 암호판",
        subtitle: "울릉도·독도 · 도동항~독도 등대",
        chapterId: "ulleung_dokdo",
        imageAssetName: "relic_ulleung_dokdo_beacon",
        policeNote: "동해 최동단 등대 배전함 뒤에서 나온 구리 암호판. 전국 17개 권역의 마지막 중계 주파수가 각인됐다.",
        thiefNote: "뭍에선 도망칠 골목이라도 있지, 바닷길엔 오직 한 배뿐이다. 여기서 패를 안 까면 영영 못 나간다.",
        qClue: "암호판 뒷면에 손톱으로 긁은 마지막 좌표: '서울 남산 방송국 — 생방송 10분 전, 판을 다 깐다'."
    )

    public static let expandedRelics: [TreasureRelic] = [
        relicUlsanWhaleLedger,
        relicSejongBrtSeal,
        relicUlleungDokdoBeacon
    ]

    // MARK: - 8 New Regional Stamps (Total: 75)

    public static let expandedStamps: [RegionalStamp] = [
        RegionalStamp(id: "stamp_ulsan_whale", chapterId: "ulsan_namgu", title: "장생포 언양불고기", districtName: "울산 남구", iconSymbol: "flame.fill", flavorText: "태화강 야경 아래 숯불 향처럼 짙게 깔린 조선소 판돈의 냄새."),
        RegionalStamp(id: "stamp_ulsan_bangeojin", chapterId: "ulsan_donggu", title: "방어진 회센터 도장", districtName: "울산 동구", iconSymbol: "ferry.fill", flavorText: "대왕암 파도 소리 위로 들려온 울산대교의 묵직한 경적."),
        RegionalStamp(id: "stamp_ulsan_ganjeolgot", chapterId: "ulsan_ulju", title: "간절곶 첫해 우표", districtName: "울산 울주군", iconSymbol: "sun.horizon.fill", flavorText: "한반도에서 가장 먼저 해가 뜨는 곶, 가장 먼저 뒤집힌 장부."),
        RegionalStamp(id: "stamp_sejong_ieung", chapterId: "sejong_hall", title: "이응다리 야간 인장", districtName: "세종특별자치시", iconSymbol: "circle.dashed", flavorText: "금강 위 둥근 다리처럼 돌고 도는 바로타 BRT 순환선의 비밀."),
        RegionalStamp(id: "stamp_sejong_jochiwon", chapterId: "sejong_jochiwon", title: "조치원 복숭아 전표", districtName: "세종 조치원", iconSymbol: "tram.fill", flavorText: "옛 철길 건널목 앞 시장 골목에서 주워 든 '진짜최종' 발령서."),
        RegionalStamp(id: "stamp_ulleung_squid", chapterId: "ulleung_dodong", title: "도동항 오징어 호롱", districtName: "경북 울릉군 도동", iconSymbol: "anchor.circle.fill", flavorText: "바위 절벽 사이 불빛 하나, 육지로 돌아갈 배는 하루 한 번뿐이다."),
        RegionalStamp(id: "stamp_ulleung_nari", chapterId: "ulleung_nari", title: "나리분지 더덕 주먹밥", districtName: "경북 울릉군 북면", iconSymbol: "mountain.2.fill", flavorText: "안개 낀 성인봉 아래 분화구 마을에 숨겨진 마지막 우회로."),
        RegionalStamp(id: "stamp_ulleung_dokdo", chapterId: "ulleung_dokdo", title: "독도 등대 최동단 인장", districtName: "독도 동도·서도", iconSymbol: "light.beacon.max.fill", flavorText: "동해 끝자락에서 마침내 들통난 설계자의 밑장.")
    ]

    // MARK: - 3 New Regional Mastery Medals (Total: 27)

    public static let expandedMedals: [MedalDef] = [
        MedalDef(id: "medal_ulsan_clear", title: "태화강 승부사", conditionText: "울산광역시 구역 클리어", iconSymbol: "flame.fill", colorHex: "#0054A6"),
        MedalDef(id: "medal_sejong_clear", title: "금강 보행교의 설계자", conditionText: "세종특별자치시 구역 클리어", iconSymbol: "circle.dashed", colorHex: "#10B981"),
        MedalDef(id: "medal_ulleung_clear", title: "동해 최동단 승부사", conditionText: "울릉도·독도 구역 클리어", iconSymbol: "light.beacon.max.fill", colorHex: "#06B6D4")
    ]

    private static func beat(
        _ id: String, _ speaker: CharacterSpeaker, _ text: String, _ mood: CutsceneMood = .normal,
        slash: Bool = false, img: String? = nil
    ) -> CutsceneBeat {
        CutsceneBeat(id: id, speaker: speaker, text: text, mood: mood, triggerBlackAndWhiteSlash: slash, cutsceneImageName: img)
    }

    private static func withCutscenes(
        _ base: ChapterDefinition,
        policeOpening: [CutsceneBeat],
        thiefOpening: [CutsceneBeat],
        policeTwist: [CutsceneBeat],
        thiefTwist: [CutsceneBeat],
        policeWin: [CutsceneBeat],
        policeLose: [CutsceneBeat],
        thiefWin: [CutsceneBeat],
        thiefLose: [CutsceneBeat],
        cookie: [CutsceneBeat]
    ) -> ChapterDefinition {
        ChapterDefinition(
            id: base.id, index: base.index, code: base.code, districtName: base.districtName,
            title: base.title, subtitle: base.subtitle, gimmick: base.gimmick,
            gimmickSummary: base.gimmickSummary, timeOfDay: base.timeOfDay,
            mapBaseAsset: base.mapBaseAsset, mapGlowAsset: base.mapGlowAsset,
            regionPackId: base.regionPackId, biome: base.biome, biomeTag: base.biomeTag,
            stampId: base.stampId, isFreeTrial: base.isFreeTrial,
            recommendedMinutes: base.recommendedMinutes,
            nodes: base.nodes, edges: base.edges, metroLoopNodeIds: base.metroLoopNodeIds,
            transitKind: base.transitKind, transitLineHex: base.transitLineHex,
            policeStartNode: base.policeStartNode, policeStartNodeSecondary: base.policeStartNodeSecondary,
            thiefStartNode: base.thiefStartNode,
            extractionNodeIds: base.extractionNodeIds, alternateExtractionNodeIds: base.alternateExtractionNodeIds,
            treasureSpots: base.treasureSpots, majorRelic: base.majorRelic,
            policeOpeningCutscene: policeOpening, thiefOpeningCutscene: thiefOpening,
            policeTwistCutscene: policeTwist, thiefTwistCutscene: thiefTwist,
            policeWinCutscene: policeWin, policeLoseCutscene: policeLose,
            thiefWinCutscene: thiefWin, thiefLoseCutscene: thiefLose,
            cookieCutscene: cookie
        )
    }

    // MARK: - EP.03 울산광역시 (3 Chapters, Indices 12–14)

    public static let ulsanNamgu: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "ulsan_namgu",
        index: 12,
        code: "EP.03-1",
        districtName: "울산 남구",
        districtTag: "울산남구",
        title: "태화강 판돈의 첫 장",
        subtitle: "십리대숲의 낮바람과 태화강역 동해선, 배 회장의 떼인 돈이 처음 묻힌 자리",
        gimmick: .dualWaybill,
        gimmickSummary: "삼산동 화물표와 장생포 선적장부, 두 장의 운송장이 동시에 뜹니다!",
        timeOfDay: .day,
        biome: .metroDowntown,
        layout: .grid,
        stampId: "stamp_ulsan_whale",
        majorRelic: relicUlsanWhaleLedger,
        cutsceneImage: "cutscene_busan_bridge",
        nodes: [
            MetroScenarios.NodeSpec("울산남부경찰서", .facility, facility: "경찰서"),
            MetroScenarios.NodeSpec("태화강역", .station, metro: true),
            MetroScenarios.NodeSpec("십리대숲", .landmark),
            MetroScenarios.NodeSpec("삼산동 번화가", .junction),
            MetroScenarios.NodeSpec("시외버스터미널", .gate),
            MetroScenarios.NodeSpec("태화강 국가정원", .station, metro: true),
            MetroScenarios.NodeSpec("울산대공원", .gate, metro: true),
            MetroScenarios.NodeSpec("공업탑 로터리", .junction),
            MetroScenarios.NodeSpec("야음시장", .facility, facility: "전통시장"),
            MetroScenarios.NodeSpec("여천천 사거리", .gate),
            MetroScenarios.NodeSpec("신정동 덕하선", .station, metro: true),
            MetroScenarios.NodeSpec("장생포 고래특구", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.36, 0.44), (0.82, 0.34), (0.20, 0.16), (0.64, 0.36),
            (0.68, 0.48), (0.44, 0.18), (0.18, 0.66), (0.34, 0.60),
            (0.54, 0.62), (0.76, 0.62), (0.66, 0.80), (0.88, 0.84)
        ],
        transitKind: .subway,
        transitLineHex: "#0054A6",
        metroLabel: "동해선 광역전철",
        mainRoadLabel: "삼산로·번영로",
        relicSpot: (4, "터미널 이중 전표", "매표소 옆 낡은 사물함 12번, 태화강 조선소 하청 도장이 찍힌 봉투."),
        spotA: (8, "야음시장 밀거래 쪽지", "철문 틈새에 끼워 둔 태화강역 막차 시각과 접선 암호."),
        spotB: (11, "장생포 부두 메모", "고래 박물관 난간 밑에 묶인 울산대교 출항 번호."),
        openingPolice: "부산 영도에서 나온 파란 끈 송장. 그 첫 번째 발송지가 울산 삼산동이다.",
        openingThief: "남의 피 묻은 퇴직금으로 판 키우는 놈, 오늘 내가 두 배로 되받는다.",
        twistLine: "배 회장이 휠체어에서 일어나기 전에, 가짜 운송장 한 장부터 태워라!",
        winLine: "대낮의 태화강변에서 조선소 비자금의 첫 번째 꼬리를 밟았다.",
        loseLine: "장생포 부두 너머로 뱃고동 소리만 한 번 울리고 판이 접혔다.",
        cookieLine: "장부 뒷장의 직인 — '울산 동구 방어진항 · 야간 선박 인계'."
    ),
    policeOpening: [
        beat("uln_po1", .narrator, "부산에서 건진 파란 끈의 출처는 울산이었다. 태화강 건너 공장 굴뚝 위로 한낮의 연기부터 차갑다.", .tense, img: "cutscene_busan_bridge"),
        beat("uln_po2", .q, "한태수 형사님, 이 바닥은 말입니다. 누가 먼저 패를 까느냐가 아니라 누가 끝까지 표정을 숨기느냐예요.", .normal, img: "cutscene_busan_bridge"),
        beat("uln_po3", .taesu, "형님 떼인 퇴직금이 여기 묻혔으면, 내 오늘 전철표 두 장 끊어서라도 다 걷어 온다.", .twist, slash: true, img: "cutscene_busan_bridge")
    ],
    thiefOpening: [
        beat("uln_to1", .baeChairman, "야, 태수 형님한테 전해라. 울산에선 묻지 말고 더블로 간다. 장부 두 장 뿌렸으니 골라 잡아라.", .tense, img: "cutscene_busan_bridge"),
        beat("uln_to2", .q, "동해선 광역전철과 삼산로가 열렸습니다. 삼산동·장생포 이중 운송장에 주의하십시오.", .normal, img: "cutscene_busan_bridge")
    ],
    policeTwist: [
        beat("uln_pt1", .baeChairman, "자네, 눈은 빠른데 손이 아직 순경이야. 진짜 장부는 방금 태화강역 1번 칸에 실었지.", .twist, slash: true, img: "cutscene_busan_bridge"),
        beat("uln_pt2", .taesu, "회장님, 목소리 떨리시는데요. 휠체어 브레이크부터 푸시죠.", .tense, img: "cutscene_busan_bridge")
    ],
    thiefTwist: [
        beat("uln_tt1", .baeChairman, "하, 저놈 눈매가 영 형님을 닮았어. 야음시장으로 돌아서 장생포 배 띄워라!", .twist, slash: true, img: "cutscene_busan_bridge")
    ],
    policeWin: [
        beat("uln_pw1", .taesu, "삼산동 화물표, 원본 맞네요. 회장님, 이제 동구로 넘어가시죠.", .warm),
        beat("uln_pw2", .baeChairman, "허허, 성깔 있네. 그래서 형님이 자넬 아꼈구나.", .warm)
    ],
    policeLose: [
        beat("uln_pl1", .narrator, "동해선 전동차 문이 닫히는 찰나, 삼산로 건너편으로 검은 세단 한 대가 미끄러져 사라졌다.", .tense)
    ],
    thiefWin: [
        beat("uln_tw1", .baeChairman, "이 판은 내가 딴다. 다음 판은 방어진 밤바다에서 다시 깔아 보자고.", .warm)
    ],
    thiefLose: [
        beat("uln_tl1", .taesu, "고래특구 끝자락, 막다른 길입니다. 판돈 여기 다 내려놓으세요.", .warm)
    ],
    cookie: [
        beat("uln_ck1", .narrator, "장부 뒷장 붉은 직인 — '울산 동구 방어진항 · 야간 선박 인계, 02시 10분'.", .twist, img: "cutscene_busan_bridge")
    ])

    public static let ulsanDonggu: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "ulsan_donggu",
        index: 13,
        code: "EP.03-2",
        districtName: "울산 동구",
        districtTag: "울산동구",
        title: "방어진 밤바다의 밑장",
        subtitle: "비 젖은 조선소 크레인 아래, 울산대교 건너 슬도 등대로 향하는 마지막 연락선",
        gimmick: .delayedFootage,
        gimmickSummary: "해풍과 빗줄기로 방어진 부두 CCTV가 3분 지연됩니다!",
        timeOfDay: .nightRain,
        biome: .harborCoast,
        layout: .harbor,
        stampId: "stamp_ulsan_bangeojin",
        majorRelic: relicUlsanWhaleLedger,
        cutsceneImage: "cutscene_yeosu_nightsea",
        nodes: [
            MetroScenarios.NodeSpec("울산동부경찰서", .facility, facility: "경찰서"),
            MetroScenarios.NodeSpec("방어진항 선착장", .station, metro: true),
            MetroScenarios.NodeSpec("현대중공업 정문", .landmark),
            MetroScenarios.NodeSpec("일산해수욕장", .landmark),
            MetroScenarios.NodeSpec("화정동 사거리", .junction),
            MetroScenarios.NodeSpec("울산대교 전망대", .gate, metro: true),
            MetroScenarios.NodeSpec("꽃바위 항구", .gate, metro: true),
            MetroScenarios.NodeSpec("남목시장", .facility, facility: "전통시장"),
            MetroScenarios.NodeSpec("방어진 회센터", .facility, facility: "식당"),
            MetroScenarios.NodeSpec("대왕암공원", .gate),
            MetroScenarios.NodeSpec("주전 몽돌해변", .station, metro: true),
            MetroScenarios.NodeSpec("슬도 등대 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.34), (0.64, 0.78), (0.18, 0.24), (0.68, 0.42),
            (0.44, 0.56), (0.20, 0.68), (0.48, 0.80), (0.34, 0.22),
            (0.68, 0.68), (0.86, 0.48), (0.76, 0.16), (0.88, 0.84)
        ],
        transitKind: .ferry,
        transitLineHex: "#0EA5E9",
        metroLabel: "방어진 연안항로",
        mainRoadLabel: "방어진순환도로",
        relicSpot: (2, "조선소 야간 출입증", "크레인 그림자 아래 경비 초소 뒤, 기름 냄새 배어 있는 쇠 통."),
        spotA: (8, "회센터 수조 메모", "파란 양동이 밑에 비닐로 싼 연락선 출항 시각."),
        spotB: (11, "슬도 등대 편지", "거센 동해 파도 너머 울주 간절곶을 가리키는 쪽지."),
        openingPolice: "비 오는 방어진항. CCTV는 3분 전 장면인데 배는 이미 닻을 올린다.",
        openingThief: "울산대교 아래로 스며들면 그만이야. 판돈 떼먹고 뭍으로 나갈 생각 말아라.",
        twistLine: "배 회장의 부하가 방금 배에서 내렸다 — 진짜 물건은 대왕암 너머 슬도에 있다!",
        winLine: "빗속 방어진 연안항로를 틀어막고 야간 인계 명단을 손에 넣었다.",
        loseLine: "슬도 등대 불빛 뒤로 연락선 흰 꼬리가 어두운 수평선에 지워졌다.",
        cookieLine: "명단 끝줄: '최종 정산 장소 — 울주 간절곶, 해 뜨기 전'."
    ),
    policeOpening: [
        beat("uld_po1", .narrator, "동해에서 불어온 밤비가 울산대교를 때린다. 뭍에선 잡기 힘든 판이 항구로 옮겨 갔다.", .tense, img: "cutscene_yeosu_nightsea"),
        beat("uld_po2", .q, "해안 CCTV가 3분씩 밀리고 있습니다. 눈으로 보이는 그림자 말고 배 고동 소리를 쫓으세요.", .normal, img: "cutscene_yeosu_nightsea"),
        beat("uld_po3", .taesu, "저 크레인 밑에 형님 땀이 몇 방울인데… 오늘 밤 바닷길 다 잠급니다.", .tense, img: "cutscene_yeosu_nightsea")
    ],
    thiefOpening: [
        beat("uld_to1", .baeChairman, "방어진 밤바다는 밑장을 빼도 파도가 다 덮어 줘. 형사 놈이 대왕암 돌 때 나는 꽃바위로 빠진다.", .tense, img: "cutscene_yeosu_nightsea"),
        beat("uld_to2", .q, "연안 여객선 항로가 가동됩니다. 항구 선착장을 거쳐 해안으로 우회할 수 있습니다.", .normal, img: "cutscene_yeosu_nightsea")
    ],
    policeTwist: [
        beat("uld_pt1", .taesu, "잠깐, 방금 정박한 연락선은 빈 배잖아! 대왕암 너머 슬도 쪽으로 돌렸어!", .twist, slash: true, img: "cutscene_yeosu_nightsea"),
        beat("uld_pt2", .baeChairman, "허, 제법이네! 근데 내 배엔 예비 닻이 하나 더 있지!", .normal, img: "cutscene_yeosu_nightsea")
    ],
    thiefTwist: [
        beat("uld_tt1", .baeChairman, "저기 슬도 등대 밑에 경비정이 붙었다! 회센터 뒷골목으로 꺾어!", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ],
    policeWin: [
        beat("uld_pw1", .taesu, "빈 배로 눈 돌리는 수법, 이제 안 통합니다. 인계 명단 압수합니다.", .warm)
    ],
    policeLose: [
        beat("uld_pl1", .narrator, "빗속 파도가 모든 자국을 지웠다. 수평선 끝 간절곶 쪽에서 붉은 신호탄이 한 번 올랐다.", .tense)
    ],
    thiefWin: [
        beat("uld_tw1", .baeChairman, "파도가 내 편이구만. 다음 판은 해 뜨기 전 간절곶이다.", .warm)
    ],
    thiefLose: [
        beat("uld_tl1", .taesu, "연안항로 차단 완료. 이제 울주 KTX역으로 가서 끝을 냅시다.", .warm)
    ],
    cookie: [
        beat("uld_ck1", .narrator, "인계 명단 하단의 거친 필체 — '울주 간절곶 우체통 · 첫해 뜰 때 마지막 판'.", .twist, img: "cutscene_yeosu_nightsea")
    ])

    public static let ulsanUlju: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "ulsan_ulju",
        index: 14,
        code: "EP.03-FINAL",
        districtName: "울산 울주군",
        districtTag: "울주",
        title: "간절곶 첫해의 빅매치",
        subtitle: "울산 피날레 — KTX울산역에서 간절곶까지, 이중 수송차가 새벽 공단을 가른다",
        gimmick: .finaleConvoy,
        gimmickSummary: "울산 전역 피날레! 이중 수송차가 205초 안에 동해 끝으로 빠져나갑니다.",
        timeOfDay: .dawn,
        biome: .industrialHighway,
        layout: .finale,
        stampId: "stamp_ulsan_ganjeolgot",
        majorRelic: relicUlsanWhaleLedger,
        cutsceneImage: "cutscene_gangwon_coast",
        nodes: [
            MetroScenarios.NodeSpec("울주경찰서", .facility, facility: "경찰서"),
            MetroScenarios.NodeSpec("KTX울산역", .station, metro: true),
            MetroScenarios.NodeSpec("언양읍성", .landmark),
            MetroScenarios.NodeSpec("영남알프스 입구", .landmark),
            MetroScenarios.NodeSpec("언양불고기거리", .facility, facility: "식당"),
            MetroScenarios.NodeSpec("범서 굴화역", .station, metro: true),
            MetroScenarios.NodeSpec("온산국가산단", .gate, metro: true),
            MetroScenarios.NodeSpec("웅촌 삼거리", .junction),
            MetroScenarios.NodeSpec("서생해안 교차로", .junction),
            MetroScenarios.NodeSpec("진하해수욕장", .gate),
            MetroScenarios.NodeSpec("남창역", .station, metro: true),
            MetroScenarios.NodeSpec("간절곶 등대 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.34), (0.26, 0.24), (0.14, 0.36), (0.12, 0.62),
            (0.24, 0.48), (0.64, 0.16), (0.76, 0.56), (0.48, 0.58),
            (0.68, 0.72), (0.86, 0.66), (0.58, 0.84), (0.88, 0.86)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "경부고속선 KTX",
        mainRoadLabel: "울산고속도로·국도31",
        relicSpot: (2, "조선소 비자금 장부", "언양읍성 돌틈 안, 파란 끈으로 두 번 동여맨 최종 원본."),
        spotA: (4, "불고기집 계산서", "기름 묻은 뒷면에 적힌 KTX울산역 수하물 번호."),
        spotB: (11, "간절곶 우체통 편지", "대전 유성 연구단지로 부쳐진 봉투 — 다음 판은 대전이다."),
        openingPolice: "새벽의 간절곶. 떼인 퇴직금 장부를 실은 수송차 두 대가 동시에 시동을 걸었다.",
        openingThief: "살아남고 싶으면 패를 잘 섞어라. 간절곶 해 뜨기 전에 내 몫 챙긴다.",
        twistLine: "배 회장의 속내 — '자네 형 태식이한테 주려던 돈, 난 애초에 떼먹은 적 없네. 중간에 누가 뺐지!'",
        winLine: "붉은 첫해 아래 울산의 비자금 장부를 온전히 회수했다.",
        loseLine: "수평선 너머로 해가 떠오르는 사이, 배 회장은 대전행 열차표를 흔들며 사라졌다.",
        cookieLine: "장부 끝의 수령인 도장 — '대전 유성 · 대학 연구실 교수'."
    ),
    policeOpening: [
        beat("ulu_po1", .narrator, "동해에서 가장 먼저 해가 뜨는 간절곶. 어젯밤 깔아 둔 판이 이제 진짜 주인을 찾는다.", .tense, img: "cutscene_gangwon_coast"),
        beat("ulu_po2", .q, "이중 수송차가 KTX울산역과 온산산단에서 동시 출발했습니다. 205초 안에 패를 뒤집으세요.", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    thiefOpening: [
        beat("ulu_to1", .baeChairman, "밑장 뺀 놈이 누군지 알고 싶나? 그럼 간절곶까지 죽어라 뛰어 와 봐라.", .tense, img: "cutscene_gangwon_coast")
    ],
    policeTwist: [
        beat("ulu_pt1", .baeChairman, "태수야, 태식이 퇴직금… 내가 중간에서 뗀 게 아냐. 대전 연구실 놈이 송금표를 갈아 끼웠어!", .twist, slash: true, img: "cutscene_gangwon_coast"),
        beat("ulu_pt2", .taesu, "내 은사님이… 그 판의 설계자였단 말입니까?!", .tense, img: "cutscene_gangwon_coast")
    ],
    thiefTwist: [
        beat("ulu_tt1", .baeChairman, "KTX 타고 대전으로 뛴다. 진짜 주인 얼굴은 유성 한빛탑 밑에서 봐라!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    policeWin: [
        beat("ulu_pw1", .taesu, "장부 회수 완료. 다음 판은 대전입니다, 교수님.", .warm),
        beat("ulu_pw2", .baeChairman, "조심해라. 글 아는 놈이 밑장 빼면 그게 제일 무섭다.", .warm)
    ],
    policeLose: [
        beat("ulu_pl1", .narrator, "간절곶 붉은 해 위로 배 회장의 한마디가 바람에 실렸다. '대전서 봐라, 성깔 있는 순경.'", .tense)
    ],
    thiefWin: [
        beat("ulu_tw1", .baeChairman, "이 판 돈은 형님 몫까지 얹어서 대전으로 넘긴다.", .warm)
    ],
    thiefLose: [
        beat("ulu_tl1", .taesu, "해 뜨기 전에 정리 끝. 이제 KTX 타고 대전으로 올라갑니다.", .warm)
    ],
    cookie: [
        beat("ulu_ck1", .narrator, "장부 맨 뒤 젖은 송금표 — 수신처: '대전광역시 유성구 · 대덕 연구단지'.", .twist, slash: true, img: "cutscene_daejeon_hanbit")
    ])

    public static let ulsanChapters: [ChapterDefinition] = [
        ulsanNamgu,
        ulsanDonggu,
        ulsanUlju
    ]

    // MARK: - EP.11 세종특별자치시 (2 Chapters, Indices 46–47)

    public static let sejongHall: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "sejong_hall",
        index: 45,
        code: "EP.11-1",
        districtName: "세종 행정중심",
        districtTag: "세종",
        title: "이응다리 위 도는 패",
        subtitle: "금강을 원으로 감싼 보행교와 정시 운행 바로타 BRT, 빈틈없는 도시의 설계자",
        gimmick: .cctvSweep,
        gimmickSummary: "정부세종청사 일대 CCTV와 BRT 신호가 25초 주기로 전 구역을 훑습니다!",
        timeOfDay: .day,
        biome: .metroDowntown,
        layout: .grid,
        stampId: "stamp_sejong_ieung",
        majorRelic: relicSejongBrtSeal,
        cutsceneImage: "cutscene_daejeon_hanbit",
        nodes: [
            MetroScenarios.NodeSpec("세종경찰청", .facility, facility: "경찰서"),
            MetroScenarios.NodeSpec("정부세종청사", .station, metro: true),
            MetroScenarios.NodeSpec("도담동 도램마을", .junction),
            MetroScenarios.NodeSpec("어진동 복합청사", .landmark),
            MetroScenarios.NodeSpec("국립세종수목원", .landmark),
            MetroScenarios.NodeSpec("세종호수공원", .station, metro: true),
            MetroScenarios.NodeSpec("나성동 어반아트리움", .gate, metro: true),
            MetroScenarios.NodeSpec("한솔동 첫마을", .junction),
            MetroScenarios.NodeSpec("이응다리 금강교", .landmark),
            MetroScenarios.NodeSpec("세종시청", .facility, facility: "은행"),
            MetroScenarios.NodeSpec("반곡동 국책단지", .station, metro: true),
            MetroScenarios.NodeSpec("금강 수변 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.24, 0.24), (0.48, 0.34), (0.42, 0.16), (0.60, 0.24),
            (0.82, 0.22), (0.72, 0.38), (0.28, 0.56), (0.18, 0.72),
            (0.56, 0.62), (0.62, 0.78), (0.84, 0.72), (0.44, 0.86)
        ],
        transitKind: .brt,
        transitLineHex: "#10B981",
        metroLabel: "바로타 BRT 순환선",
        mainRoadLabel: "한누리대로",
        relicSpot: (1, "청사 직인 보관표", "행정동 우편함 밑, 금강보행교 조감도에 끼워 둔 황동 키."),
        spotA: (5, "호수공원 벤치 메모", "물안개 건너 이응다리 북단으로 가는 BRT 배차 시각."),
        spotB: (11, "수변 데크 편지", "조치원 옛 철길을 가리키는 붉은 잉크 좌표."),
        openingPolice: "세종엔 골목이 없다. 반듯한 한누리대로 위에서 CCTV 주기를 읽어 설계자의 손을 잡아라.",
        openingThief: "모두가 정시대로 움직인다고 믿을 때가 제일 빼기 좋은 법이지. BRT 한 칸 먼저 탄다.",
        twistLine: "Q가 짚은 빈틈 — '여기 신호등, 누가 수동으로 12초씩 돌려놨어요!'",
        winLine: "대낮의 이응다리 한복판에서 BRT 조작 마스터키를 압수했다.",
        loseLine: "둥근 보행교 너머로 초록빛 급행버스 한 대가 흔적 없이 멀어졌다.",
        cookieLine: "마스터키 뒷면 각인: '조치원역 · 구 철도 물류창고'."
    ),
    policeOpening: [
        beat("sjh_po1", .narrator, "전남을 지나 올라온 행정수도 세종. 반듯한 직선 도로 위엔 도둑도 경찰도 숨을 틈이 없다.", .tense, img: "cutscene_daejeon_hanbit"),
        beat("sjh_po2", .q, "이 도시는 지하철 대신 바로타 BRT가 심장입니다. 순환 신호가 갈리는 12초를 잡으세요.", .normal, img: "cutscene_daejeon_hanbit"),
        beat("sjh_po3", .taesu, "길 반듯한 판일수록 밑장빼기 자국이 더 잘 보이는 법이죠.", .twist, slash: true, img: "cutscene_daejeon_hanbit")
    ],
    thiefOpening: [
        beat("sjh_to1", .chaDaeri, "태수야, 여기선 인턴 시절 '진짜최종' 같은 실수 안 한다. BRT 시간표가 내 패다.", .tense, img: "cutscene_daejeon_hanbit"),
        beat("sjh_to2", .q, "바로타 BRT 전용차로가 열립니다. CCTV 스캔이 멎을 때 교차로를 통과하세요.", .normal, img: "cutscene_daejeon_hanbit")
    ],
    policeTwist: [
        beat("sjh_pt1", .taesu, "차 대리님! 이응다리 원형 길 위에서 같은 신호가 세 번 겹쳤습니다. 거기 계시죠!", .twist, slash: true, img: "cutscene_daejeon_hanbit"),
        beat("sjh_pt2", .chaDaeri, "원래 큰 판은 제자리로 돌아오는 법이야. 조치원서 마저 보자!", .normal, img: "cutscene_daejeon_hanbit")
    ],
    thiefTwist: [
        beat("sjh_tt1", .chaDaeri, "세종시청 앞 카메라가 빨갛게 물들었다. 금강 수변 끝까지 돌아서 빠져야겠어!", .twist, slash: true, img: "cutscene_daejeon_hanbit")
    ],
    policeWin: [
        beat("sjh_pw1", .taesu, "BRT 마스터키 확보했습니다. 다음은 조치원 옛 철길입니다.", .warm)
    ],
    policeLose: [
        beat("sjh_pl1", .narrator, "초록색 급행 BRT가 금강 다리를 건너 조치원 방면으로 멀어졌다.", .tense)
    ],
    thiefWin: [
        beat("sjh_tw1", .chaDaeri, "반듯한 길에서도 눈 감으면 지는 거야. 조치원 시장에서 한 판 더 하지.", .warm)
    ],
    thiefLose: [
        beat("sjh_tl1", .taesu, "한누리대로 신호표, 원상복구 완료. 이제 조치원으로 가시죠.", .warm)
    ],
    cookie: [
        beat("sjh_ck1", .narrator, "직인 케이스 속에서 나온 오래된 종이 — '조치원역 · 경부·충북선 환승 화물칸'.", .twist, img: "cutscene_daejeon_hanbit")
    ])

    public static let sejongJochiwon: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "sejong_jochiwon",
        index: 46,
        code: "EP.11-FINAL",
        districtName: "세종 조치원",
        districtTag: "조치원",
        title: "조치원 환승 철길의 승부",
        subtitle: "세종 피날레 — 경부선과 충북선이 갈라지는 분기점, 두 대의 수송차가 엇갈린다",
        gimmick: .finaleConvoy,
        gimmickSummary: "세종 피날레! 조치원·오송 연결선으로 이중 수송차가 205초 질주합니다!",
        timeOfDay: .dawn,
        biome: .ruralStation,
        layout: .finale,
        stampId: "stamp_sejong_jochiwon",
        majorRelic: relicSejongBrtSeal,
        cutsceneImage: "cutscene_gangwon_coast",
        nodes: [
            MetroScenarios.NodeSpec("조치원지구대", .facility, facility: "경찰서"),
            MetroScenarios.NodeSpec("조치원역", .station, metro: true),
            MetroScenarios.NodeSpec("고려대 세종캠", .landmark),
            MetroScenarios.NodeSpec("홍익대 세종캠", .landmark),
            MetroScenarios.NodeSpec("조치원 전통시장", .facility, facility: "전통시장"),
            MetroScenarios.NodeSpec("오송 연결선", .station, metro: true),
            MetroScenarios.NodeSpec("내판역 폐선", .gate, metro: true),
            MetroScenarios.NodeSpec("연서 삼거리", .junction),
            MetroScenarios.NodeSpec("부강역 진입로", .junction),
            MetroScenarios.NodeSpec("청주 방면 IC", .gate),
            MetroScenarios.NodeSpec("부강 화물기지", .station, metro: true),
            MetroScenarios.NodeSpec("합강정 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.32, 0.34), (0.50, 0.42), (0.20, 0.20), (0.68, 0.18),
            (0.40, 0.48), (0.82, 0.36), (0.34, 0.68), (0.22, 0.56),
            (0.62, 0.68), (0.86, 0.56), (0.76, 0.80), (0.48, 0.86)
        ],
        transitKind: .rail,
        transitLineHex: "#0284C7",
        metroLabel: "경부·충북선",
        mainRoadLabel: "국도1·세종로",
        relicSpot: (4, "복숭아 상자 직인", "조치원 시장 좌판 밑, 붉은 보자기로 싼 행정수도 직인."),
        spotA: (1, "환승 승강장 쪽지", "플랫폼 4번 기둥 뒤에 붙인 청주 물류창고 주소."),
        spotB: (11, "합강정 새벽 메모", "금강과 미호강이 만나는 끝자락에 남긴 차 대리의 명함."),
        openingPolice: "경부선과 충북선이 갈라지는 조치원. 여기서 놓치면 청주 물류기지로 곧장 넘어간다.",
        openingThief: "여기가 판을 넘기는 갈림길이다. 오송 연결선 기적 소리 울리면 내 차례다.",
        twistLine: "오송으로 빠진 수송차는 미끼 — 진짜 직인은 전통시장 짐칸에 실려 있었다!",
        winLine: "새벽 안개가 걷히는 조치원역에서 행정수도 직인을 온전히 되찾았다.",
        loseLine: "기적 소리 한 번과 함께 충북선 급행열차가 청주 방면으로 시야에서 지워졌다.",
        cookieLine: "명함 뒷면: '충북 청주 물류회사 · 차 대리 — 진짜최종(83) 개방 예고'."
    ),
    policeOpening: [
        beat("sjj_po1", .narrator, "금강과 미호강이 겹치는 조치원 새벽역. 충청의 모든 선로가 여기서 두 갈래로 찢어진다.", .tense, img: "cutscene_gangwon_coast"),
        beat("sjj_po2", .q, "이중 수송차가 조치원역과 오송 연결선으로 갈렸습니다. 진짜 직인이 탄 쪽을 잡아내세요.", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    thiefOpening: [
        beat("sjj_to1", .chaDaeri, "후배님, 철길은 한 번 잘못 갈아타면 끝이야. 난 충북선 타고 청주 가서 83번째 파일 깐다!", .tense, img: "cutscene_gangwon_coast")
    ],
    policeTwist: [
        beat("sjj_pt1", .taesu, "오송 연결선은 빈 깡통! 시장 골목 복숭아 상자에서 쇠 냄새가 납니다!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    thiefTwist: [
        beat("sjj_tt1", .chaDaeri, "들켰군! 합강정 끝자락까지 돌아서 청주 IC 뚫는다!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    policeWin: [
        beat("sjj_pw1", .taesu, "조치원 판은 여기까지. 대리님, 이제 청주 가서 커피 한잔하시죠.", .warm)
    ],
    policeLose: [
        beat("sjj_pl1", .narrator, "충북선 철길 위로 긴 기적 소리가 번지고, 차 대리의 그림자는 청주로 넘어갔다.", .tense)
    ],
    thiefWin: [
        beat("sjj_tw1", .chaDaeri, "잘 가라 조치원! 청주에서 '진짜최종' 열어 줄게.", .warm)
    ],
    thiefLose: [
        beat("sjj_tl1", .taesu, "환승 차단 성공. 이제 충북 청주로 갑니다.", .warm)
    ],
    cookie: [
        beat("sjj_ck1", .narrator, "젖은 명함 한 장 — '충북 청주 물류회사 · 진짜최종_(83) · 차 대리'.", .twist, slash: true, img: "cutscene_gangwon_coast")
    ])

    public static let sejongChapters: [ChapterDefinition] = [
        sejongHall,
        sejongJochiwon
    ]

    // MARK: - EP.17 울릉도·독도 (3 Chapters, Indices 66–68)

    public static let ulleungDodong: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "ulleung_dodong",
        index: 66,
        code: "EP.17-1",
        districtName: "울릉 도동·저동",
        districtTag: "울릉도동",
        title: "도동항 절벽의 마지막 배",
        subtitle: "제주에서 날아온 서울 택배의 발송지 — 바위 절벽을 끼고 도는 동해 쾌속선의 항구",
        gimmick: .delayedFootage,
        gimmickSummary: "동해 해풍과 파도로 도동·저동항 CCTV가 3분 지연됩니다!",
        timeOfDay: .day,
        biome: .harborCoast,
        layout: .harbor,
        stampId: "stamp_ulleung_squid",
        majorRelic: relicUlleungDokdoBeacon,
        cutsceneImage: "cutscene_jeju_basalt",
        nodes: [
            MetroScenarios.NodeSpec("울릉경찰서", .facility, facility: "경찰서"),
            MetroScenarios.NodeSpec("도동항 터미널", .station, metro: true),
            MetroScenarios.NodeSpec("도동약수공원", .landmark),
            MetroScenarios.NodeSpec("독도전망 케이블카", .landmark),
            MetroScenarios.NodeSpec("봉래폭포", .junction),
            MetroScenarios.NodeSpec("저동항 촛대바위", .station, metro: true),
            MetroScenarios.NodeSpec("사동항 부두", .gate, metro: true),
            MetroScenarios.NodeSpec("행남해안산책로", .junction),
            MetroScenarios.NodeSpec("울릉 오징어골목", .facility, facility: "전통시장"),
            MetroScenarios.NodeSpec("내수전 전망대", .gate),
            MetroScenarios.NodeSpec("가두봉 등대", .station, metro: true),
            MetroScenarios.NodeSpec("촛대바위 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.48, 0.50), (0.64, 0.72), (0.36, 0.36), (0.28, 0.54),
            (0.56, 0.24), (0.80, 0.42), (0.22, 0.80), (0.78, 0.64),
            (0.58, 0.58), (0.84, 0.20), (0.36, 0.84), (0.88, 0.50)
        ],
        transitKind: .ferry,
        transitLineHex: "#06B6D4",
        metroLabel: "동해 쾌속선 항로",
        mainRoadLabel: "울릉순환로",
        relicSpot: (8, "오징어 건조대 쪽지", "바람에 흔들리는 마른 오징어 줄 끝, 방수 비닐 속 암호 조각."),
        spotA: (1, "여객선 승선 명부", "포항·묵호에서 건너온 명단 맨 아랫줄의 빈 칸."),
        spotB: (11, "촛대바위 하단 메모", "내일 새벽 나리분지로 넘어가는 산길 좌표."),
        openingPolice: "제주에서 건네받은 서울 택배의 진짜 발송지는 울릉도였다. 배 끊기기 전에 도동항부터 막아라.",
        openingThief: "뭍에서 16개 판을 치고 왔으면 이 섬 하나쯤은 우습지. 파도 거세지기 전에 나리분지로 넘긴다.",
        twistLine: "승선 명부 빈 칸에 찍힌 지문 — 백동구도, 옥분 이모도 아닌 제3의 손이었다!",
        winLine: "한낮의 도동항 절벽 위에서 동해 암호판의 첫 조각을 붙잡았다.",
        loseLine: "행남해안산책로 아래 파도 소리에 모든 발자국이 잠겼다.",
        cookieLine: "승선 명부 뒷면: '성인봉 너머 나리분지 · 일주 순환버스 종점'."
    ),
    policeOpening: [
        beat("uldg_po1", .narrator, "제주를 뒤로하고 뱃길 3시간. 깎아지른 절벽 사이 도동항에 동해의 푸른 바람이 들이친다.", .tense, img: "cutscene_jeju_basalt"),
        beat("uldg_po2", .q, "이 섬엔 지하철도 기차도 없습니다. 항구와 쾌속선 항로만 끊으면 도망칠 곳은 산 하나뿐이에요.", .normal, img: "cutscene_jeju_basalt"),
        beat("uldg_po3", .taesu, "서울 생방송 가기 전, 여기서 판돈의 출처부터 깐다.", .twist, slash: true, img: "cutscene_jeju_basalt")
    ],
    thiefOpening: [
        beat("uldg_to1", .donggu, "태수야, 여기까지 쫓아온 정성 봐서 힌트 하나 주마. 오징어 냄새 따라 절벽 위로 올라와라.", .tense, img: "cutscene_jeju_basalt"),
        beat("uldg_to2", .q, "동해 쾌속선 항로가 가동됩니다. 파도 때문에 CCTV는 3분 지연됩니다.", .normal, img: "cutscene_jeju_basalt")
    ],
    policeTwist: [
        beat("uldg_pt1", .taesu, "승선 명부 이 지문… 동구도 아니잖아! 섬 안에 먼저 들어와 있던 사람이 더 있어!", .twist, slash: true, img: "cutscene_jeju_basalt")
    ],
    thiefTwist: [
        beat("uldg_tt1", .donggu, "아차, 나보다 한 발 먼저 온 놈이 있구만. 봉래폭포 넘어 나리분지로 뛴다!", .twist, slash: true, img: "cutscene_jeju_basalt")
    ],
    policeWin: [
        beat("uldg_pw1", .taesu, "첫 조각 회수. 이제 성인봉을 넘어 나리분지로 갑니다.", .warm)
    ],
    policeLose: [
        beat("uldg_pl1", .narrator, "저동항 촛대바위 너머로 작은 어선 한 척이 하얀 물보라를 가르고 떠났다.", .tense)
    ],
    thiefWin: [
        beat("uldg_tw1", .donggu, "이 섬 바람 시원하네. 나리분지 안개 속에서 한 판 더 보자.", .warm)
    ],
    thiefLose: [
        beat("uldg_tl1", .taesu, "배 끊기기 전에 잡았다. 성인봉 길, 같이 올라가자 동구야.", .warm)
    ],
    cookie: [
        beat("uldg_ck1", .narrator, "승선권 뒷면의 젖은 낙서 — '나리분지 너머, 독도로 가는 마지막 배'." , .twist, img: "cutscene_jeju_basalt")
    ])

    public static let ulleungNari: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "ulleung_nari",
        index: 67,
        code: "EP.17-2",
        districtName: "울릉 나리분지",
        districtTag: "울릉북면",
        title: "성인봉 안개의 외길",
        subtitle: "화산이 빚은 유일한 평지 나리분지 — 안개 속 일주 순환버스에 숨은 설계자의 흔적",
        gimmick: .hanokCrowd,
        gimmickSummary: "안개와 탐방객 인파가 성인봉 고갯길 이동을 늦춥니다!",
        timeOfDay: .dawn,
        biome: .ruralStation,
        layout: .market,
        stampId: "stamp_ulleung_nari",
        majorRelic: relicUlleungDokdoBeacon,
        cutsceneImage: "cutscene_gangwon_coast",
        nodes: [
            MetroScenarios.NodeSpec("북면파출소", .facility, facility: "경찰서"),
            MetroScenarios.NodeSpec("천부항 버스정류장", .station, metro: true),
            MetroScenarios.NodeSpec("나리분지 억새길", .landmark),
            MetroScenarios.NodeSpec("성인봉 정상", .landmark),
            MetroScenarios.NodeSpec("너와집 식당", .facility, facility: "식당"),
            MetroScenarios.NodeSpec("삼선암 관음도", .gate, metro: true),
            MetroScenarios.NodeSpec("현포항", .station, metro: true),
            MetroScenarios.NodeSpec("태하 모노레일", .junction),
            MetroScenarios.NodeSpec("통구미 거북바위", .junction),
            MetroScenarios.NodeSpec("죽도 전망대", .gate),
            MetroScenarios.NodeSpec("남양항", .station, metro: true),
            MetroScenarios.NodeSpec("알봉 분화구 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.24), (0.52, 0.14), (0.50, 0.36), (0.50, 0.56),
            (0.42, 0.42), (0.78, 0.18), (0.26, 0.22), (0.14, 0.46),
            (0.24, 0.72), (0.86, 0.46), (0.48, 0.84), (0.62, 0.38)
        ],
        transitKind: .brt,
        transitLineHex: "#14B8A6",
        metroLabel: "울릉 일주순환버스",
        mainRoadLabel: "울릉순환로 북부",
        relicSpot: (4, "너와집 천장 편지", "더덕 향 나는 낡은 처마 아래, 구리 암호판의 두 번째 조각."),
        spotA: (1, "천부 버스표", "일주버스 막차 시각 뒤에 찍힌 붉은 도장."),
        spotB: (11, "알봉 분화구 메모", "독도 등대 배전함 열쇠 번호가 적힌 쪽지."),
        openingPolice: "새벽 안개가 분화구 안에 고였다. 섬 한 바퀴 순환버스가 끊기기 전에 동선을 좁혀라.",
        openingThief: "화산이 만든 이 그릇 안에선 소리도 안 샌다. 성인봉 넘어가면 바로 독도 가는 배다.",
        twistLine: "너와집에서 발견된 오래된 캠코더 충전기 — 서울 방송국 로고가 찍혀 있었다!",
        winLine: "안개 낀 나리분지 억새밭 끝에서 독도행 배편의 시간표를 확보했다.",
        loseLine: "삼선암 너머로 일주버스 후미등이 붉게 번진 채 사라졌다.",
        cookieLine: "마지막 행선지 — '동해 최동단, 독도 동도 선착장'."
    ),
    policeOpening: [
        beat("uln2_po1", .narrator, "울릉도 유일의 평지, 나리분지. 성인봉을 감싼 새벽 안개가 시야를 지운다.", .tense, img: "cutscene_gangwon_coast"),
        beat("uln2_po2", .q, "이 구간엔 울릉 일주순환버스뿐입니다. 안개 속 탐방객 제보를 엮어서 앞을 막으세요.", .normal, img: "cutscene_gangwon_coast")
    ],
    thiefOpening: [
        beat("uln2_to1", .donggu, "이 섬은 한 바퀴 돌면 다시 제자리야. 그러니까 제일 먼저 밑장 뺀 놈이 이긴다.", .tense, img: "cutscene_gangwon_coast")
    ],
    policeTwist: [
        beat("uln2_pt1", .taesu, "이 충전기… 서울 남산 방송국 로고잖아! 모든 판이 애초에 서울 생방송을 향해 짜여 있었어!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    thiefTwist: [
        beat("uln2_tt1", .donggu, "현포항 쪽으로 빠지면 사동항 독도 배 탈 수 있어. 서둘러!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    policeWin: [
        beat("uln2_pw1", .taesu, "이제 남은 건 동해 끝, 독도 하나뿐입니다.", .warm)
    ],
    policeLose: [
        beat("uln2_pl1", .narrator, "성인봉 너머 뱃고동 소리가 새벽 안개를 갈랐다. 독도로 가는 배가 이미 움직인다.", .tense)
    ],
    thiefWin: [
        beat("uln2_tw1", .donggu, "독도 등대 아래서 마지막으로 보자, 태수야.", .warm)
    ],
    thiefLose: [
        beat("uln2_tl1", .taesu, "순환버스 정지. 이제 독도 배는 우리가 먼저 탑니다.", .warm)
    ],
    cookie: [
        beat("uln2_ck1", .narrator, "배전함 열쇠에 묶인 태그: '동해 최동단 · 독도 동도 등대, 자정 폭우 속'." , .twist, slash: true, img: "cutscene_jeju_basalt")
    ])

    public static let ulleungDokdo: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "ulleung_dokdo",
        index: 68,
        code: "EP.17-FINAL",
        districtName: "울릉·독도 해역",
        districtTag: "독도",
        title: "독도 등대의 최동단 승부",
        subtitle: "울릉도·독도 피날레 — 폭우 쏟아지는 동해 한복판, 서도와 동도 사이에서 마지막 패가 깔린다",
        gimmick: .finaleConvoy,
        gimmickSummary: "동해 최동단 결전! 이중 연락선이 사동항과 독도 선착장 사이를 205초 질주합니다!",
        timeOfDay: .nightRain,
        biome: .harborCoast,
        layout: .finale,
        stampId: "stamp_ulleung_dokdo",
        majorRelic: relicUlleungDokdoBeacon,
        cutsceneImage: "cutscene_jeju_basalt",
        nodes: [
            MetroScenarios.NodeSpec("해상경비초소", .facility, facility: "경찰서"),
            MetroScenarios.NodeSpec("사동항 출항부두", .station, metro: true),
            MetroScenarios.NodeSpec("저동항 방파제", .landmark),
            MetroScenarios.NodeSpec("서도 어민숙소", .landmark),
            MetroScenarios.NodeSpec("탕건봉 해안", .junction),
            MetroScenarios.NodeSpec("동도 선착장", .station, metro: true),
            MetroScenarios.NodeSpec("울릉–독도 해협", .gate, metro: true),
            MetroScenarios.NodeSpec("삼형제굴바위", .junction),
            MetroScenarios.NodeSpec("몽돌해변", .junction),
            MetroScenarios.NodeSpec("독도 경비대", .gate),
            MetroScenarios.NodeSpec("동해 북방선", .station, metro: true),
            MetroScenarios.NodeSpec("독도 등대 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.42, 0.42), (0.14, 0.72), (0.18, 0.24), (0.64, 0.30),
            (0.72, 0.16), (0.82, 0.62), (0.34, 0.78), (0.66, 0.56),
            (0.78, 0.46), (0.88, 0.38), (0.58, 0.84), (0.90, 0.78)
        ],
        transitKind: .ferry,
        transitLineHex: "#38BDF8",
        metroLabel: "울릉–독도 비상항로",
        mainRoadLabel: "동해 해상 회랑",
        relicSpot: (9, "독도 등대 암호판", "최동단 경비대 배전함 뒤, 전국 17개 권역의 중계표를 하나로 묶는 구리판."),
        spotA: (1, "사동항 무전 로그", "폭우 속 출항 허가를 내린 서울 방송국 직통 번호."),
        spotB: (11, "독도 등대 편지", "딱 한 줄 — '이젠 뭍으로 돌아가자. 남산 방송국 생방송 10분 전'."),
        openingPolice: "대한민국 동쪽 끝 독도. 빗줄기 속에서 이중 연락선이 닻을 올렸다.",
        openingThief: "더 갈 동쪽도 없다. 이 배가 넘어가면 다음은 서울 남산 생방송이다.",
        twistLine: "Q의 첫 고백 — '독도 등대가 마지막 중계소였어요. 이제 정말, 더는 잘라 낼 2초도 없네요.'",
        winLine: "폭우 속 독도 등대 아래서 동해 최동단 암호판을 완벽히 확보했다.",
        loseLine: "거친 파도를 가른 연락선이 어둠 너머 서울행 헬기장과 교신하며 사라졌다.",
        cookieLine: "암호판의 마지막 점등 — EP.18 서울 남산 방송국 그랜드 피날레 개막."
    ),
    policeOpening: [
        beat("uldk_po1", .narrator, "폭우 쏟아지는 동해 한가운데. 대한민국의 가장 동쪽 바위섬, 서도와 동도가 불빛에 드러난다.", .tense, img: "cutscene_jeju_basalt"),
        beat("uldk_po2", .taesu, "동구야, 여기서 더 도망가면 바다야. 판 다 끝내고 서울로 같이 가자.", .twist, slash: true, img: "cutscene_jeju_basalt"),
        beat("uldk_po3", .q, "이중 연락선이 사동항과 동도 선착장에서 동시에 출항했습니다. 마지막 바닷길을 끊으세요.", .tense, img: "cutscene_jeju_basalt")
    ],
    thiefOpening: [
        beat("uldk_to1", .donggu, "더 물러설 뭍도 없다, 태수야. 독도 등대 불이 꺼지기 전에 내 손안의 패를 보여 줄게.", .tense, img: "cutscene_jeju_basalt")
    ],
    policeTwist: [
        beat("uldk_pt1", .q, "……독도 등대가 제 마지막 중계소였어요. 이제 정말, 더는 잘라 낼 2초도 없네요.", .twist, slash: true, img: "cutscene_jeju_basalt"),
        beat("uldk_pt2", .taesu, "Q님… 그 말투, 어디서 많이 들은 것 같은데. 남산에서 얼굴 봅시다.", .tense, img: "cutscene_seoul_namsan")
    ],
    thiefTwist: [
        beat("uldk_tt1", .donggu, "서울 방송국 생방송 열리기 전에 이 암호판만 건네면 된다. 몽돌해변 돌아서 등대로 뛴다!", .twist, slash: true, img: "cutscene_jeju_basalt")
    ],
    policeWin: [
        beat("uldk_pw1", .taesu, "전국 팔도에서 모은 패, 다 이 손에 있다. 이제 마지막 판 — 서울로 갑니다.", .warm),
        beat("uldk_pw2", .donggu, "남산 방송국 앞에서 기다릴게. 마지막 판, 거기서 끝장내자.", .tense)
    ],
    policeLose: [
        beat("uldk_pl1", .narrator, "독도 등대의 회전등이 빗줄기를 가를 때, 암호판의 불빛은 이미 서울 남산을 향하고 있었다.", .tense)
    ],
    thiefWin: [
        beat("uldk_tw1", .donggu, "이제 진짜 끝이다, 태수야. 서울 남산 생방송에서 다 까 버리자.", .warm)
    ],
    thiefLose: [
        beat("uldk_tl1", .taesu, "독도 최동단에서 체포 완료. ……아니, 같이 서울 방송국 가자, 친구야.", .warm)
    ],
    cookie: [
        beat("uldk_ck1", .narrator, "구리 암호판의 모든 불이 켜지고, 단 하나의 목적지가 점멸한다 — 'EP.18 서울 남산 방송국 최종전'.", .twist, slash: true, img: "cutscene_seoul_namsan")
    ])

    public static let ulleungChapters: [ChapterDefinition] = [
        ulleungDodong,
        ulleungNari,
        ulleungDokdo
    ]

    public static let allNewChapters: [ChapterDefinition] = ulsanChapters + sejongChapters + ulleungChapters
}
