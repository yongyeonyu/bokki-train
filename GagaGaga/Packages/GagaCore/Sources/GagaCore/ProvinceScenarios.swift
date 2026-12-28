import Foundation

public enum ProvinceScenarios {
    private typealias NodeSpec = MetroScenarios.NodeSpec

    private static func beat(
        _ id: String,
        _ speaker: CharacterSpeaker,
        _ text: String,
        _ mood: CutsceneMood = .normal,
        slash: Bool = false,
        img: String? = nil
    ) -> CutsceneBeat {
        CutsceneBeat(
            id: id,
            speaker: speaker,
            text: text,
            mood: mood,
            triggerBlackAndWhiteSlash: slash,
            cutsceneImageName: img
        )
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
            id: base.id,
            index: base.index,
            code: base.code,
            districtName: base.districtName,
            title: base.title,
            subtitle: base.subtitle,
            gimmick: base.gimmick,
            gimmickSummary: base.gimmickSummary,
            timeOfDay: base.timeOfDay,
            mapBaseAsset: base.mapBaseAsset,
            mapGlowAsset: base.mapGlowAsset,
            regionPackId: base.regionPackId,
            biome: base.biome,
            biomeTag: base.biomeTag,
            stampId: base.stampId,
            isFreeTrial: base.isFreeTrial,
            recommendedMinutes: base.recommendedMinutes,
            nodes: base.nodes,
            edges: base.edges,
            metroLoopNodeIds: base.metroLoopNodeIds,
            transitKind: base.transitKind,
            transitLineHex: base.transitLineHex,
            policeStartNode: base.policeStartNode,
            policeStartNodeSecondary: base.policeStartNodeSecondary,
            thiefStartNode: base.thiefStartNode,
            extractionNodeIds: base.extractionNodeIds,
            alternateExtractionNodeIds: base.alternateExtractionNodeIds,
            treasureSpots: base.treasureSpots,
            majorRelic: base.majorRelic,
            policeOpeningCutscene: policeOpening,
            thiefOpeningCutscene: thiefOpening,
            policeTwistCutscene: policeTwist,
            thiefTwistCutscene: thiefTwist,
            policeWinCutscene: policeWin,
            policeLoseCutscene: policeLose,
            thiefWinCutscene: thiefWin,
            thiefLoseCutscene: thiefLose,
            cookieCutscene: cookie
        )
    }

    // MARK: - 8 New Province Major Relics (Orders 13–20; Total across NationalScenarios: 20)

    public static let relicGyeongnamYudeung = TreasureRelic(
        id: "relic_gyeongnam_yudeung",
        order: 13,
        title: "진주 유등 암호등",
        subtitle: "경남 거제시 · 거가대교·남해안 항로",
        chapterId: "gn_geoje",
        imageAssetName: "relic_gyeongnam_yudeung",
        policeNote: "남강 유등축제 등불 안쪽에 새겨진 모스 부호. 거제 조선소 야간 선적 일정과 일치한다.",
        thiefNote: "불빛이 물 위에 비치는 각도로만 읽히는 이중 암호. 낮에 보면 그냥 예쁜 등불일 뿐.",
        qClue: "등불 심지 안쪽에 감긴 좌표가 서쪽 남해안으로 이어진다 — '여수 밤바다 구항 4번 부두'."
    )

    public static let relicJeonnamYeosuLog = TreasureRelic(
        id: "relic_jeonnam_yeosu_log",
        order: 14,
        title: "여수 밤바다 항해일지",
        subtitle: "전남 담양군 · 죽녹원·남해안 종단",
        chapterId: "jn_damyang",
        imageAssetName: "relic_jeonnam_yeosu_log",
        policeNote: "거문도에서 여수 돌산대교를 거쳐 담양 대숲 창고로 옮겨진 화물의 10년 치 운항 기록.",
        thiefNote: "선장 대신 백동구의 필체로 마지막 세 줄이 적혀 있다. 누군가 돌아올 날짜만 지워졌다.",
        qClue: "일지 마지막 장 사이에 끼워진 붉은 한지 조각 — '전주 한옥마을 공방, 북쪽으로 올라가라'."
    )

    public static let relicJeonbukHanji = TreasureRelic(
        id: "relic_jeonbuk_hanji",
        order: 15,
        title: "전주 한지 밀서",
        subtitle: "전북 익산시 · 익산역 호남선 환승축",
        chapterId: "jb_iksan",
        imageAssetName: "relic_jeonbuk_hanji",
        policeNote: "빛에 비추어야만 글자가 드러나는 닥종이 밀서. 전주·군산·익산 세 도시의 공증 인장이 찍혀 있다.",
        thiefNote: "이 종이 한 장이면 오래된 배 회장의 차명 장부가 통째로 열릴 줄 알았는데… 절반이 더 있었다.",
        qClue: "물에 적시니 나타나는 다음 행선지: '충주호 수문 통제실 — 제천 철길 아래 열쇠'."
    )

    public static let relicChungbukLakeKey = TreasureRelic(
        id: "relic_chungbuk_lake_key",
        order: 16,
        title: "충주호 수문 열쇠",
        subtitle: "충북 제천시 · 의림지·충주호 내륙 회랑",
        chapterId: "cb_jecheon",
        imageAssetName: "relic_chungbuk_lake_key",
        policeNote: "구식 황동 수문 열쇠. 손잡이 안쪽에 '1998-청풍' 각인과 세 개의 톱니 홈이 파여 있다.",
        thiefNote: "호수 수위가 낮아지는 새벽에만 열리는 옛 철도 지하 보관함의 물리적 열쇠.",
        qClue: "열쇠 고리에 매달린 청동 고리 — '공주 공산성 백제 가마터에서 쌍둥이 인장을 찾아라'."
    )

    public static let relicChungnamBaekjeSeal = TreasureRelic(
        id: "relic_chungnam_baekje_seal",
        order: 17,
        title: "공산성 청동 인장",
        subtitle: "충남 태안군 · 안면도·서해 낙조 항로",
        chapterId: "cn_taean",
        imageAssetName: "relic_chungnam_baekje_seal",
        policeNote: "금강 유역에서 발견된 복제 청동 인장. 실제 문화재는 안전하고, 속이 비어 마이크로필름이 들어 있다.",
        thiefNote: "장모 명자가 상견례 금관보다 먼저 숨겨 두었던 진짜 유품. 가문의 이름이 걸려 있다.",
        qClue: "필름 속 잡음 섞인 주파수 표기: 'FM 97.3 · 대관령 정상 송신탑, 동쪽으로 뛰어라'."
    )

    public static let relicGangwonRadio = TreasureRelic(
        id: "relic_gangwon_radio",
        order: 18,
        title: "대관령 무전 테이프",
        subtitle: "강원 원주시 · 치악산·영동 관문",
        chapterId: "gw_wonju",
        imageAssetName: "relic_gangwon_radio",
        policeNote: "눈보라 속 춘천·강릉·속초·원주 네 개 중계국을 돌며 녹음된 90분짜리 카세트 무전 테이프.",
        thiefNote: "사건 당일 밤 'Q'가 직접 육성으로 남긴 유일한 증거. 지워진 3분 구간에 태수의 이름이 들린다.",
        qClue: "테이프 끝부분에 녹음된 웅장한 종소리 — '수원화성 팔달문 지하 아치, 수도권 최종 봉쇄'."
    )

    public static let relicGyeonggiGateMap = TreasureRelic(
        id: "relic_gyeonggi_gate_map",
        order: 19,
        title: "수원화성 비밀도면",
        subtitle: "경기 파주시 · 임진각·수도권 종착선",
        chapterId: "gg_paju",
        imageAssetName: "relic_gyeonggi_gate_map",
        policeNote: "수원화성 성곽 배수로와 성남·고양·용인·파주를 잇는 수도권 외곽 비상 동선 청사진.",
        thiefNote: "서울 남산 신호탑 청사진의 외곽 보완본. 이 도면 없이는 한반도 끝섬까지 건널 수 없다.",
        qClue: "도면 최남단 여백에 찍힌 검은 구멍 도장 — '현무암이 우는 섬, 제주 성산일출봉'."
    )

    public static let relicJejuBasaltCompass = TreasureRelic(
        id: "relic_jeju_basalt_compass",
        order: 20,
        title: "성산일출봉 현무암 나침반",
        subtitle: "제주 전역 · 성산일출봉·올레 완주선",
        chapterId: "jj_finale",
        imageAssetName: "relic_jeju_basalt_compass",
        policeNote: "자성을 띤 제주 현무암을 깎아 만든 원형 나침반. 바늘이 북쪽이 아닌 대구의 한 국밥집을 가리킨다.",
        thiefNote: "전국 15개 광역지자체, 예순일곱 번의 밤을 건넌 마지막 유물. 이제 더 도망칠 바다는 없다.",
        qClue: "20/20 전국 유물 회수 완료! 이제 마지막 한 곳 — 서울 남산 신호탑에서 진짜 이름을 부를 시간이다."
    )

    public static let provinceRelics: [TreasureRelic] = [
        relicGyeongnamYudeung,
        relicJeonnamYeosuLog,
        relicJeonbukHanji,
        relicChungbukLakeKey,
        relicChungnamBaekjeSeal,
        relicGangwonRadio,
        relicGyeonggiGateMap,
        relicJejuBasaltCompass
    ]

    // MARK: - 33 New Regional Food / Culture Stamps (Total across NationalScenarios: 67, 1 per Chapter)

    public static let provinceStamps: [RegionalStamp] = [
        // 경북 (3)
        RegionalStamp(id: "stamp_gb_andong_jjimdak", chapterId: "gb_andong", title: "안동 찜닭", districtName: "경북 안동시", iconSymbol: "flame.fill", flavorText: "구시장 찜닭 골목 당면 사이로 건넨 양념 묻은 한지 쪽지."),
        RegionalStamp(id: "stamp_gb_pohang_gwamegi", chapterId: "gb_pohang", title: "포항 과메기", districtName: "경북 포항시", iconSymbol: "fish.fill", flavorText: "호미곶 칼바람에 말린 쫀득한 한 점과 구룡포 부두의 번호."),
        RegionalStamp(id: "stamp_gb_gumi_ramen", chapterId: "gb_gumi", title: "구미 라면축제", districtName: "경북 구미시", iconSymbol: "sparkles", flavorText: "금오산 아래 붉은 국물 향기가 공단 야간 추격을 덮던 밤."),

        // 경남 (4)
        RegionalStamp(id: "stamp_gn_changwon_agujjim", chapterId: "gn_changwon", title: "창원 아구찜", districtName: "경남 창원시", iconSymbol: "flame", flavorText: "마산 오동동 골목 아삭한 콩나물 밑에 감춘 조선소 출입증."),
        RegionalStamp(id: "stamp_gn_jinju_bibimbap", chapterId: "gn_jinju", title: "진주 비빔밥", districtName: "경남 진주시", iconSymbol: "leaf.fill", flavorText: "남강 유등 불빛 아래 오색 고명처럼 흩어진 단서를 비벼 모았다."),
        RegionalStamp(id: "stamp_gn_tongyeong_gimbap", chapterId: "gn_tongyeong", title: "통영 충무김밥", districtName: "경남 통영시", iconSymbol: "takeoutbag.and.cup.and.straw.fill", flavorText: "강구안 뱃길 앞에서 손에 쥔 이쑤시개 하나와 오징어 무침."),
        RegionalStamp(id: "stamp_gn_geoje_meongge", chapterId: "gn_geoje", title: "거제 멍게비빔밥", districtName: "경남 거제시", iconSymbol: "ferry.fill", flavorText: "거가대교 해무 너머, 바다 내음 가득한 경남 종점의 도장."),

        // 전남 (4)
        RegionalStamp(id: "stamp_jn_yeosu_gatkimchi", chapterId: "jn_yeosu", title: "여수 갓김치", districtName: "전남 여수시", iconSymbol: "moon.stars.fill", flavorText: "밤바다 포차 위 알싸한 갓김치 한 젓가락과 돌산대교의 신호."),
        RegionalStamp(id: "stamp_jn_suncheon_kkomak", chapterId: "jn_suncheon", title: "순천 꼬막정식", districtName: "전남 순천시", iconSymbol: "sun.horizon.fill", flavorText: "갈대밭 붉은 노을 사이 갯벌에서 건져 올린 묵직한 봉인."),
        RegionalStamp(id: "stamp_jn_mokpo_nakji", chapterId: "jn_mokpo", title: "목포 세발낙지", districtName: "전남 목포시", iconSymbol: "water.waves", flavorText: "유달산 자락 새벽 어시장, 참기름 향이 스민 마지막 출항 명부."),
        RegionalStamp(id: "stamp_jn_damyang_tteokgalbi", chapterId: "jn_damyang", title: "담양 떡갈비", districtName: "전남 담양군", iconSymbol: "tree.fill", flavorText: "대숲 바람 소리와 숯불 연기 너머 남도의 밤을 닫는 인장."),

        // 전북 (3)
        RegionalStamp(id: "stamp_jb_jeonju_kongnamul", chapterId: "jb_jeonju", title: "전주 콩나물국밥", districtName: "전북 전주시", iconSymbol: "cup.and.saucer.fill", flavorText: "남부시장 새벽 모주 한 잔과 수란 그릇 밑에 접힌 한지 밀서."),
        RegionalStamp(id: "stamp_jb_gunsan_jjamppong", chapterId: "jb_gunsan", title: "군산 짬뽕", districtName: "전북 군산시", iconSymbol: "flame.fill", flavorText: "근대항 붉은 벽돌 골목을 따라 번지던 불향과 철길 경적."),
        RegionalStamp(id: "stamp_jb_iksan_ssanghwa", chapterId: "jb_iksan", title: "익산 쌍화차", districtName: "전북 익산시", iconSymbol: "tram.fill", flavorText: "호남선 기차 기다리며 손 녹이던 대추 가득 한 사발의 증언."),

        // 충북 (3)
        RegionalStamp(id: "stamp_cb_cheongju_tteokgalbi", chapterId: "cb_cheongju", title: "청주 직지떡갈비", districtName: "충북 청주시", iconSymbol: "book.closed.fill", flavorText: "금속활자의 고장에서 찍어 낸 선명하고 묵직한 내륙의 기록."),
        RegionalStamp(id: "stamp_cb_chungju_applepie", chapterId: "cb_chungju", title: "충주 사과파이", districtName: "충북 충주시", iconSymbol: "drop.fill", flavorText: "충주호 댐 바람을 맞으며 나눠 든 달콤하고 바삭한 휴식."),
        RegionalStamp(id: "stamp_cb_jecheon_odeng", chapterId: "cb_jecheon", title: "제천 빨간오뎅", districtName: "충북 제천시", iconSymbol: "flame", flavorText: "겨울 의림지 야시장 매운 국물 위로 피어난 황동 열쇠의 단서."),

        // 충남 (4)
        RegionalStamp(id: "stamp_cn_cheonan_hodu", chapterId: "cn_cheonan", title: "천안 호두과자", districtName: "충남 천안시", iconSymbol: "bag.fill", flavorText: "경부선 열차에서 건네받은 뜨끈한 봉투 속 0.5초의 암호."),
        RegionalStamp(id: "stamp_cn_gongju_chestnut", chapterId: "cn_gongju", title: "공주 알밤빵", districtName: "충남 공주시", iconSymbol: "building.columns.fill", flavorText: "공산성 야간 성벽길, 고소한 밤 내음과 백제 청동 인장의 흔적."),
        RegionalStamp(id: "stamp_cn_boryeong_clam", chapterId: "cn_boryeong", title: "보령 조개구이", districtName: "충남 보령시", iconSymbol: "sun.max.fill", flavorText: "대천해변 불꽃놀이 아래 타닥타닥 터지던 서해안 야간 추격."),
        RegionalStamp(id: "stamp_cn_taean_gegukji", chapterId: "cn_taean", title: "태안 게국지", districtName: "충남 태안군", iconSymbol: "anchor.circle.fill", flavorText: "안면도 붉은 낙조가 물들인 항구에서 닫은 충남의 마지막 밤."),

        // 강원 (4)
        RegionalStamp(id: "stamp_gw_chuncheon_dakgalbi", chapterId: "gw_chuncheon", title: "춘천 닭갈비", districtName: "강원 춘천시", iconSymbol: "flame.fill", flavorText: "명동 골목 무쇠판 위 양배추 향기와 의암호 물안개 속 추적."),
        RegionalStamp(id: "stamp_gw_gangneung_sundubu", chapterId: "gw_gangneung", title: "강릉 초당순두부", districtName: "강원 강릉시", iconSymbol: "cloud.fog.fill", flavorText: "동해 바닷물로 간을 맞춘 새벽 두부, 송정 해변의 첫 주파수."),
        RegionalStamp(id: "stamp_gw_sokcho_ojingeo", chapterId: "gw_sokcho", title: "속초 오징어순대", districtName: "강원 속초시", iconSymbol: "fish.fill", flavorText: "아바이마을 갯배 위 찰진 노릇노릇한 기억과 설악산의 바람."),
        RegionalStamp(id: "stamp_gw_wonju_chueotang", chapterId: "gw_wonju", title: "원주 추어탕", districtName: "강원 원주시", iconSymbol: "radio.fill", flavorText: "치악산 고개 아래 들깨 가루 듬뿍, 마지막 무전 테이프의 인장."),

        // 경기 (5)
        RegionalStamp(id: "stamp_gg_suwon_galbi", chapterId: "gg_suwon", title: "수원 왕갈비", districtName: "경기 수원시", iconSymbol: "crown.fill", flavorText: "화성 행궁 성곽 불빛 아래 묵직한 양념 향과 비밀도면의 첫 장."),
        RegionalStamp(id: "stamp_gg_seongnam_kalguksu", chapterId: "gg_seongnam", title: "성남 모란칼국수", districtName: "경기 성남시", iconSymbol: "fork.knife.circle.fill", flavorText: "오일장 북적이는 인파 속에서 놓치지 않은 은밀한 환승 표식."),
        RegionalStamp(id: "stamp_gg_goyang_yeolmu", chapterId: "gg_goyang", title: "고양 일산열무국수", districtName: "경기 고양시", iconSymbol: "leaf.fill", flavorText: "호수공원 밤바람에 시원하게 말아 올린 수도권 북부 수사선."),
        RegionalStamp(id: "stamp_gg_yongin_sundae", chapterId: "gg_yongin", title: "용인 백암순대", districtName: "경기 용인시", iconSymbol: "car.side.fill", flavorText: "고속도로 나들목 곁, 야간 교대조처럼 뜨거운 마지막 정비소."),
        RegionalStamp(id: "stamp_gg_paju_dubu", chapterId: "gg_paju", title: "파주 장단콩두부", districtName: "경기 파주시", iconSymbol: "map.fill", flavorText: "임진각 철조망 너머 안개 걷힐 때 손에 쥔 수도권 완주 인장."),

        // 제주 (3)
        RegionalStamp(id: "stamp_jj_heukdwaeji", chapterId: "jj_jejusi", title: "제주 흑돼지", districtName: "제주 제주시", iconSymbol: "flame.fill", flavorText: "동문시장 밤바람, 멜젓 끓는 냄비 옆에서 시작된 최남단 추격."),
        RegionalStamp(id: "stamp_jj_hallabong", chapterId: "jj_seogwipo", title: "서귀포 한라봉", districtName: "제주 서귀포시", iconSymbol: "sun.max.fill", flavorText: "주황빛 돌담길 사이 상큼한 향기가 감추고 있던 마지막 열쇠."),
        RegionalStamp(id: "stamp_jj_olle_finale", chapterId: "jj_finale", title: "제주 올레 완주 도장", districtName: "제주 전역", iconSymbol: "flag.checkered.circle.fill", flavorText: "대구에서 제주까지, 예순일곱 밤의 전국 대추격 그랜드 완주!")
    ]

    // MARK: - 8 New Province Mastery Medals (Total across NationalScenarios: 24)

    public static let provinceMedals: [MedalDef] = [
        MedalDef(id: "medal_gyeongnam_clear", title: "남해안 수호자", conditionText: "경상남도 구역 클리어", iconSymbol: "ferry.fill", colorHex: "#0284C7"),
        MedalDef(id: "medal_jeonnam_clear", title: "여수 밤바다 추적자", conditionText: "전라남도 구역 클리어", iconSymbol: "moon.stars.fill", colorHex: "#6366F1"),
        MedalDef(id: "medal_jeonbuk_clear", title: "호남 한지 감식반", conditionText: "전라북도 구역 클리어", iconSymbol: "doc.text.fill", colorHex: "#D97706"),
        MedalDef(id: "medal_chungbuk_clear", title: "충주호 내륙 사냥꾼", conditionText: "충청북도 구역 클리어", iconSymbol: "drop.fill", colorHex: "#0891B2"),
        MedalDef(id: "medal_chungnam_clear", title: "백제 인장 회수단", conditionText: "충청남도 구역 클리어", iconSymbol: "building.columns.fill", colorHex: "#EA580C"),
        MedalDef(id: "medal_gangwon_clear", title: "대관령 무전 요원", conditionText: "강원특별자치도 구역 클리어", iconSymbol: "radio.fill", colorHex: "#14B8A6"),
        MedalDef(id: "medal_gyeonggi_clear", title: "수도권 성곽 수비대", conditionText: "경기도 구역 클리어", iconSymbol: "shield.checkered", colorHex: "#7C3AED"),
        MedalDef(id: "medal_jeju_clear", title: "제주 올레 그랜드 마스터", conditionText: "제주특별자치도 구역 클리어", iconSymbol: "flag.checkered", colorHex: "#E11D48")
    ]

    // MARK: - 경상북도 추가 (3 Chapters, Indices 34–36)

    public static let gbAndong: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gb_andong",
        index: 31,
        code: "EP.07-2",
        districtName: "경북 안동시",
        districtTag: "안동",
        title: "월영교 안개의 유서",
        subtitle: "하회마을 고택에서 사라진 한지 두루마리, 낙동강 물안개 속 목조 다리를 건넌다",
        gimmick: .hanokCrowd,
        gimmickSummary: "안동 구시장과 하회 인파가 골목 속도를 늦추고 제보가 자주 울립니다.",
        timeOfDay: .dawn,
        biome: .historicMarket,
        layout: .market,
        stampId: "stamp_gb_andong_jjimdak",
        majorRelic: NationalScenarios.gyeongjuCrownRelic,
        cutsceneImage: "cutscene_gyeongju_hanok",
        nodes: [
            NodeSpec("안동경찰서", .facility, facility: "경찰서"),
            NodeSpec("안동역", .station, metro: true),
            NodeSpec("안동 구시장", .facility, facility: "전통시장"),
            NodeSpec("월영교 북단", .landmark),
            NodeSpec("월영교 남단", .landmark),
            NodeSpec("하회마을 입구", .facility, facility: "식당", metro: true),
            NodeSpec("탈춤공원", .gate, metro: true),
            NodeSpec("안동댐 전망대", .junction),
            NodeSpec("도산서원 갈림길", .junction),
            NodeSpec("안동터미널", .gate),
            NodeSpec("서안동 IC", .gate, metro: true),
            NodeSpec("부용대 절벽 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.44, 0.30),
            (0.34, 0.36),
            (0.48, 0.38),
            (0.64, 0.38),
            (0.68, 0.50),
            (0.16, 0.58),
            (0.44, 0.52),
            (0.82, 0.24),
            (0.62, 0.16),
            (0.28, 0.44),
            (0.16, 0.36),
            (0.24, 0.66)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "안동 순환버스",
        mainRoadLabel: "경동로·낙동강변",
        relicSpot: (3, "종택 금관 영수증", "월영교 물안개에 젖은 난간 밑, 고택 경매장의 붉은 직인."),
        spotA: (2, "찜닭 골목 전표", "뜨거운 김 오르는 구시장 간판 뒤 숨겨진 연락 번호."),
        spotB: (11, "부용대 쪽지", "낙동강이 굽이도는 절벽 끝에서 내려다본 다음 항로."),
        openingPolice: "경주 상견례 김치 따귀 다음 날, 예비 장모 명자가 안동 월영교에 또 나타났다.",
        openingThief: "한태수, 세 번이나 내 사건을 맡고도 얼굴을 못 알아봐? 이런 눈썰미로 내 딸 머리 자른 건 알아보겠나.",
        twistLine: "자네, 해진이 오늘 뭐 달라졌나? ……어머님이 수배됐습니다.",
        winLine: "찜닭 냄새보다 진한 장모님 배추김치 냄새 덕에 결국 붙잡았다.",
        loseLine: "물안개가 월영교를 삼킨 사이, 혼전 계약서 초안만 난간에 펄럭였다.",
        cookieLine: "하객 명단 구석, 명자가 붉은 펜으로 동그라미를 친 이름 — '강필구'."
    ),
    policeOpening: [
        beat("gb_andong_po1", .narrator, "경주 상견례 다음 날. 한태수의 오른쪽 뺨엔 아직 배추김치 양념 자국이 희미하다.", .tense, img: "cutscene_gyeongju_hanok"),
        beat("gb_andong_po2", .myeongja, "자네, 해진이 오늘 뭐 달라졌나?", .twist, slash: true, img: "cutscene_gyeongju_hanok"),
        beat("gb_andong_po3", .taesu, "……어머님이 수배됐습니다.", .normal, img: "cutscene_gyeongju_hanok")
    ],
    thiefOpening: [
        beat("gb_andong_to1", .myeongja, "사위가 경찰이라서 싫은 게 아니다. 내 사건을 세 번 맡고도 날 못 알아본 눈썰미가 싫은 거다.", .tense, img: "cutscene_gyeongju_hanok"),
        beat("gb_andong_to2", .q, "안동 구시장과 하회 인파가 골목을 늦추고 제보가 자주 울립니다.", .normal, img: "cutscene_gyeongju_hanok")
    ],
    policeTwist: [
        beat("gb_andong_pt1", .haejin, "한 선배, 아니 오빠! 하회탈 쓴 똑같은 한복이 세 명이에요! 근데 셋 다 엄마 걸음걸이예요!", .twist, slash: true, img: "cutscene_gyeongju_hanok"),
        beat("gb_andong_pt2", .taesu, "배추김치 냄새 나는 쪽이 진짜 어머님이다! 월영교 북단 막아!", .tense, img: "cutscene_gyeongju_hanok")
    ],
    thiefTwist: [
        beat("gb_andong_tt1", .myeongja, "하회탈 세 개면 우리 사위 눈은 사흘은 헛돈다. 월영교 안개로 빠져라.", .twist, slash: true, img: "cutscene_gyeongju_hanok")
    ],
    policeWin: [
        beat("gb_andong_pw1", .taesu, "어머님, 잡았습니다! 아, 해진이 앞머리도 조금 다듬었네요!", .warm),
        beat("gb_andong_pw2", .myeongja, "……뒷머리다, 이 멍청한 놈아. 일단 수갑은 풀어 놔라.", .normal)
    ],
    policeLose: [
        beat("gb_andong_pl1", .myeongja, "이 눈썰미로 내 딸을 맡기겠다고? 포항 부두에서 재시험 보자.", .tense)
    ],
    thiefWin: [
        beat("gb_andong_tw1", .myeongja, "안동 찜닭 하나 포장해 가라. 사위 몫엔 당면만 빼고.", .warm)
    ],
    thiefLose: [
        beat("gb_andong_tl1", .haejin, "엄마, 이제 그만 뛰세요. 한태수 얼굴이 김치 색이 됐어요.", .warm)
    ],
    cookie: [
        beat("gb_andong_ck1", .myeongja, "경매장 장부를 덮자 사위 쪽 하객 명단이 보인다. 어머님이 한 이름에 동그라미를 친다 — '강필구'.", .twist, slash: true, img: "cutscene_gyeongju_hanok")
    ])

    public static let gbPohang: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gb_pohang",
        index: 32,
        code: "EP.07-3",
        districtName: "경북 포항시",
        districtTag: "포항",
        title: "죽도시장 새벽 경매",
        subtitle: "영일만 파도와 용광로 불빛 사이, 과메기 상자에 섞여 들어온 철강 항만 밀서",
        gimmick: .cctvSweep,
        gimmickSummary: "영일만항과 포스코대로 CCTV가 주기적으로 동선을 훑어 지나갑니다.",
        timeOfDay: .nightRain,
        biome: .harborCoast,
        layout: .harbor,
        stampId: "stamp_gb_pohang_gwamegi",
        majorRelic: NationalScenarios.gyeongjuCrownRelic,
        cutsceneImage: "cutscene_gyeongju_hanok",
        nodes: [
            NodeSpec("포항북부경찰서", .facility, facility: "경찰서"),
            NodeSpec("포항역", .station, metro: true),
            NodeSpec("죽도시장", .facility, facility: "전통시장"),
            NodeSpec("영일대해수욕장", .landmark),
            NodeSpec("스페이스워크", .landmark),
            NodeSpec("포스코 정문", .facility, facility: "물류창고", metro: true),
            NodeSpec("구룡포항", .gate, metro: true),
            NodeSpec("호미곶 삼거리", .junction),
            NodeSpec("형산강 교차로", .junction),
            NodeSpec("포항터미널", .gate),
            NodeSpec("영일만항 부두", .gate, metro: true),
            NodeSpec("호미곶 등대 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.38, 0.34),
            (0.34, 0.22),
            (0.44, 0.42),
            (0.50, 0.30),
            (0.56, 0.22),
            (0.56, 0.60),
            (0.76, 0.72),
            (0.84, 0.52),
            (0.46, 0.52),
            (0.36, 0.48),
            (0.58, 0.14),
            (0.88, 0.42)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "포항 해안순환선",
        mainRoadLabel: "포스코대로·해안로",
        relicSpot: (2, "어판장 철강 전표", "죽도시장 수협 경매판 뒷면에 붙어 있던 항만 반출 허가증."),
        spotA: (4, "스페이스워크 열쇠", "강철 계단 꼭대기 야경 바람에 흔들리던 작은 사물함 키."),
        spotB: (11, "상생의 손 메모", "동해 첫 해가 닿는 끝자락에 눌어붙은 소금기 어린 기록."),
        openingPolice: "비린내와 쇳내가 뒤섞인 포항 밤부두. 증거 사진 속 휠체어 손잡이에 낯익은 시계가 찍혔다.",
        openingThief: "배 회장 휠체어 밀던 걔가 왜 니 동기고? 수협 경매 호각 울리면 시계 주인까지 다 불어 주마.",
        twistLine: "증거 사진을 확대하자 선명하게 드러난 시계 각인 — '전역 D-1'!",
        winLine: "동해안 철의 도시에서 항만 감정 장부와 전역 시계의 연결을 확인했다.",
        loseLine: "구룡포 방파제 너머 파도 소리에 숨은 어선이 하객 명단째 사라졌다.",
        cookieLine: "하객 명단 뒷장 메모: '배 회장 아들 결혼식 액자 감정 — 다음은 구미 공단'."
    ),
    policeOpening: [
        beat("gb_pohang_po1", .haejin, "한태수 씨, 엄마가 죽도시장 경매판 뒤에 액자 감정 장부를 숨겨 뒀대요.", .tense, img: "cutscene_gyeongju_hanok"),
        beat("gb_pohang_po2", .myeongja, "그전에 사위, 이 하객 명단에 동그라미 친 '강필구'. 배 회장 휠체어 밀던 걔가 왜 니 동기고?", .twist, slash: true, img: "cutscene_gyeongju_hanok"),
        beat("gb_pohang_po3", .taesu, "필구랑은 군대 동기인데요? ……잠깐, 휠체어를 밀었다고요?", .tense, img: "cutscene_gyeongju_hanok")
    ],
    thiefOpening: [
        beat("gb_pohang_to1", .myeongja, "배 회장 아들 결혼식 액자를 감정했던 날, 내 눈이 두 번 찍었다. 그 손목의 시계.", .tense, img: "cutscene_gyeongju_hanok"),
        beat("gb_pohang_to2", .q, "영일만항 CCTV 스캔 주기에 맞춰 움직이세요. 15초마다 부두가 비어 있습니다.", .normal, img: "cutscene_gyeongju_hanok")
    ],
    policeTwist: [
        beat("gb_pohang_pt1", .q, "증거 사진 확대 완료. 손잡이를 잡은 손목의 시계 각인은 — '전역 D-1'.", .twist, slash: true, img: "cutscene_busan_bridge"),
        beat("gb_pohang_pt2", .taesu, "부산 부두 사진에서도 봤던 시계잖아! 영일만항 부두 CCTV 바로 돌려!", .tense, img: "cutscene_gyeongju_hanok")
    ],
    thiefTwist: [
        beat("gb_pohang_tt1", .myeongja, "크레인 경보 울리고 조명등 점멸! 내 사위, 과메기 냄새나 더 맡고 가거라.", .twist, slash: true, img: "cutscene_gyeongju_hanok")
    ],
    policeWin: [
        beat("gb_pohang_pw1", .taesu, "장모님, 어판장 전표 확보했습니다. 이제 필구 얘기도 다 해 주세요.", .warm),
        beat("gb_pohang_pw2", .myeongja, "눈썰미가 50점까진 올라왔네. 나머지는 구미 공단에서 마저 채워라.", .normal)
    ],
    policeLose: [
        beat("gb_pohang_pl1", .narrator, "구룡포 방파제 너머 파도 소리에 숨은 어선이 '전역 D-1' 메모와 함께 수평선을 넘었다.", .tense)
    ],
    thiefWin: [
        beat("gb_pohang_tw1", .myeongja, "과메기 한 쌈 싸 놓고 간다. 딸 굶기지 말고 밥 잘 챙겨 먹어라.", .warm)
    ],
    thiefLose: [
        beat("gb_pohang_tl1", .taesu, "어머님, 이제 제가 모시겠습니다. 처가댁으로요.", .warm)
    ],
    cookie: [
        beat("gb_pohang_ck1", .narrator, "화물 송장 수신처가 내륙으로 꺾였다 — '구미 국가산단 야간 라면 거리 · 사위 최종 면접'.", .twist, img: "cutscene_gyeongju_hanok")
    ])

    public static let gbGumi: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gb_gumi",
        index: 33,
        code: "EP.07-FINAL",
        districtName: "경북 구미시",
        districtTag: "구미",
        title: "금오산의 붉은 야간선",
        subtitle: "경북 종착 피날레 — 전자공단과 구미역 사이, 이중 수송차가 붉은 네온을 가른다",
        gimmick: .finaleConvoy,
        gimmickSummary: "경북 피날레! 이중 수송차가 합류하는 205초 동안 핵심 물증을 지켜 내세요.",
        timeOfDay: .nightRain,
        biome: .industrialHighway,
        layout: .finale,
        stampId: "stamp_gb_gumi_ramen",
        majorRelic: NationalScenarios.gyeongjuCrownRelic,
        cutsceneImage: "cutscene_gyeongju_hanok",
        nodes: [
            NodeSpec("구미경찰서", .facility, facility: "경찰서"),
            NodeSpec("구미역", .station, metro: true),
            NodeSpec("구미 새마을중앙시장", .facility, facility: "전통시장"),
            NodeSpec("금오산 저수지", .landmark),
            NodeSpec("구미공단 1단지", .facility, facility: "물류창고"),
            NodeSpec("구미IC", .gate, metro: true),
            NodeSpec("낙동강 체육공원", .gate, metro: true),
            NodeSpec("인동 광장", .junction),
            NodeSpec("옥계 사거리", .junction),
            NodeSpec("남구미IC", .gate),
            NodeSpec("사곡역 연결선", .station, metro: true),
            NodeSpec("금오산 정상 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.42, 0.34),
            (0.42, 0.24),
            (0.46, 0.38),
            (0.24, 0.60),
            (0.58, 0.52),
            (0.44, 0.46),
            (0.66, 0.40),
            (0.76, 0.54),
            (0.78, 0.30),
            (0.54, 0.72),
            (0.44, 0.66),
            (0.16, 0.74)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "대경선 급행망",
        mainRoadLabel: "경부고속·산업대로",
        relicSpot: (4, "경북 총괄 운송 원장", "구미 1단지 빈 컨테이너 안에 봉인된 경주·안동·포항 통합 장부."),
        spotA: (2, "라면 축제 부스 쪽지", "매운 국물 김이 피어오르는 천막 아래 숨겨 둔 열차 표."),
        spotB: (11, "금오산 봉우리 메모", "경북의 마지막 밤을 닫고 남쪽 창원으로 향하는 새벽 지령."),
        openingPolice: "경주·안동·포항을 돌아 구미 공단까지 왔다. 오늘 장모님의 상견례 재시험에 종지부를 찍는다!",
        openingThief: "잡히면 결혼 허락, 놓치면 혼전 계약서. 자네 운명도 내 뜀박질 속도에 달렸다, 한태수!",
        twistLine: "구미IC와 남구미IC에서 두 대의 수송차가 동시에 비상등을 켰다!",
        winLine: "장모님이 고개를 끄덕였다. 겨우 결혼을 허락받았다!",
        loseLine: "우편함에 꽂힌 혼전 계약서 — 제1조 '명절에 일 얘기 금지.'",
        cookieLine: "남쪽 창원 발송장 위에 겹쳐진 이름 — 배 회장과 신랑 측 전우 '강필구'."
    ),
    policeOpening: [
        beat("gb_gumi_po1", .narrator, "경북 최종 결전. 구미 공단 야간 네온 아래, 한태수의 상견례 재시험이 시작된다.", .tense, img: "cutscene_gyeongju_hanok"),
        beat("gb_gumi_po2", .myeongja, "수배 사진에서 내 얼굴만 지워 놓고 상견례한 건 미안했다. 근데 금관 되찾기 전엔 결혼 없다!", .twist, slash: true, img: "cutscene_gyeongju_hanok"),
        beat("gb_gumi_po3", .taesu, "어머님, 오늘 잡으면 결혼 허락하시는 겁니다? 해진아, 퇴로 싹 다 막아!", .tense, img: "cutscene_gyeongju_hanok")
    ],
    thiefOpening: [
        beat("gb_gumi_to1", .myeongja, "이중 수송차로 사위 녀석 마지막 눈썰미를 시험해 보지. 못 잡으면 계약서 쓸 준비해라.", .tense, img: "cutscene_gyeongju_hanok"),
        beat("gb_gumi_to2", .q, "경북 피날레! 이중 수송차가 합류하는 205초 결전입니다.", .normal, img: "cutscene_gyeongju_hanok")
    ],
    policeTwist: [
        beat("gb_gumi_pt1", .q, "구미IC와 남구미IC에서 화물 수송차 두 대가 동시에 비상등을 켰습니다!", .twist, slash: true, img: "cutscene_gyeongju_hanok"),
        beat("gb_gumi_pt2", .taesu, "배추김치랑 라면 국물 냄새 섞인 쪽이 진짜 어머님 차다! 밟아!", .tense, img: "cutscene_gyeongju_hanok")
    ],
    thiefTwist: [
        beat("gb_gumi_tt1", .myeongja, "사위가 생각보다 끈질기네. 이러다 정말 우리 집 김치 냉장고 열쇠 주겠어.", .twist, slash: true, img: "cutscene_gyeongju_hanok")
    ],
    policeWin: [
        beat("gb_gumi_pw1", .myeongja, "……그래, 뛸 줄은 아는 놈이네. 결혼 허락한다. 대신 해진이 앞머리 자르면 3초 안에 말해라.", .warm),
        beat("gb_gumi_pw2", .taesu, "충성! 아니, 감사합니다 어머님!", .warm)
    ],
    policeLose: [
        beat("gb_gumi_pl1", .narrator, "다음 날 우편으로 도착한 혼전 계약서. 제1조 — '명절에 일 얘기 금지.'", .tense),
        beat("gb_gumi_pl2", .haejin, "한태수 씨, 서명하세요. 펜 드렸어요.", .warm)
    ],
    thiefWin: [
        beat("gb_gumi_tw1", .myeongja, "혼전 계약서 제1조 '명절에 일 얘기 금지.' 제2조 '수갑은 현관 밖에.' 등기로 보냈다.", .warm)
    ],
    thiefLose: [
        beat("gb_gumi_tl1", .haejin, "엄마, 이제 진짜 제 결혼식 준비하셔도 돼요. 이 사람 쓸 만해요.", .warm)
    ],
    cookie: [
        beat("gb_gumi_ck1", .narrator, "장부 마지막 줄에 동그라미 쳐진 '강필구', 그리고 낯익은 한 줄 — '창원 · 배 회장님 휠체어 수리비 청구 건'.", .twist, slash: true, img: "cutscene_busan_bridge")
    ])

    public static let gyeongbukChapters: [ChapterDefinition] = [
        gbAndong,
        gbPohang,
        gbGumi
    ]

    // MARK: - 경상남도 (4 Chapters, Indices 37–40)

    public static let gnChangwon: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gn_changwon",
        index: 34,
        code: "EP.08-1",
        districtName: "경남 창원시",
        districtTag: "창원",
        title: "창원대로의 원형 함정",
        subtitle: "반듯한 계획도시 한가운데, 마산 어시장과 진해 군항을 잇는 정체된 밤의 교차로",
        gimmick: .festivalJam,
        gimmickSummary: "창원광장·대로 야간 정체로 차량 이동이 느려지고 빈 차량 미끼가 섞입니다.",
        timeOfDay: .nightRain,
        biome: .industrialHighway,
        layout: .grid,
        stampId: "stamp_gn_changwon_agujjim",
        majorRelic: relicGyeongnamYudeung,
        cutsceneImage: "cutscene_yeosu_nightsea",
        nodes: [
            NodeSpec("경남경찰청", .facility, facility: "경찰서"),
            NodeSpec("창원중앙역", .station, metro: true),
            NodeSpec("창원광장", .junction),
            NodeSpec("상남시장", .facility, facility: "식당"),
            NodeSpec("마산 오동동", .facility, facility: "전통시장"),
            NodeSpec("진해루", .landmark, metro: true),
            NodeSpec("마산어시장", .gate, metro: true),
            NodeSpec("용지호수", .landmark),
            NodeSpec("성산구 공단", .facility, facility: "물류창고"),
            NodeSpec("마산역", .gate),
            NodeSpec("창원터널 입구", .gate, metro: true),
            NodeSpec("귀산동 카페거리 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.52, 0.28),
            (0.58, 0.22),
            (0.52, 0.38),
            (0.58, 0.46),
            (0.26, 0.48),
            (0.62, 0.76),
            (0.22, 0.58),
            (0.52, 0.30),
            (0.64, 0.56),
            (0.24, 0.34),
            (0.80, 0.36),
            (0.72, 0.78)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "창원 간선버스",
        mainRoadLabel: "창원대로·해안대로",
        relicSpot: (2, "원형 광장 암호표", "창원광장 신호 제어함 문 안쪽에 자석으로 붙여 둔 군항 도면."),
        spotA: (4, "오동동 아구찜 전표", "매콤한 양념 자국이 묻은 마산 부두 하역 영수증."),
        spotB: (11, "귀산동 바다 메모", "마창대교 야경이 한눈에 내려다보이는 방파제 끝자락."),
        openingPolice: "노인이 휠체어에서 벌떡 일어나 금형 가방을 들고 뛴다. 딱지에 적힌 글씨 — '한태수 대리 반납 요망'!",
        openingThief: "한 대리, 지금 나 혼자 뛰는 거 안 보여? 내 쫓는 경찰차 주행 일지나 써 놔!",
        twistLine: "창원광장 로터리 한복판에서 배 회장이 휠체어를 던지고 100미터 전력 질주를 시작했다!",
        winLine: "체포하자마자 배 회장이 수갑 영수증을 경비 처리해 달라고 요구했다.",
        loseLine: "창원터널을 빠져나간 배 회장이 불합격 문자를 보냈다 — '당사 재입사에 관심을…'",
        cookieLine: "진해루에서 건진 초대장 뒷면 — 다음은 진해 결혼식 축의금 가방의 사나이, 강필구."
    ),
    policeOpening: [
        beat("gn_changwon_po1", .narrator, "창원광장 CCTV. 휠체어에 앉아 있던 노인이 벌떡 일어나 금형 가방을 들고 뛰기 시작한다.", .tense, img: "cutscene_busan_bridge"),
        beat("gn_changwon_po2", .taesu, "저 뛰는 자세보다 가방 딱지가 더 익숙하다…… '한태수 대리 반납 요망'?! 사장님?!", .twist, slash: true, img: "cutscene_busan_bridge"),
        beat("gn_changwon_po3", .baeChairman, "한 대리, 지금 나 혼자 뛰는 거 안 보여?", .normal, img: "cutscene_busan_bridge"),
        beat("gn_changwon_po4", .taesu, "보여서 쫓아갑니다!", .tense, img: "cutscene_busan_bridge")
    ],
    thiefOpening: [
        beat("gn_changwon_to1", .baeChairman, "직원은 가족이라매. 근데 왜 가족이 전 사장을 수갑으로 잡으려 드냐고!", .tense, img: "cutscene_busan_bridge"),
        beat("gn_changwon_to2", .baeChairman, "아 그리고 한 대리, 지금 나 쫓는 경찰차 주행 일지 결재 올려 놔라.", .normal, img: "cutscene_busan_bridge")
    ],
    policeTwist: [
        beat("gn_changwon_pt1", .q, "창원대로 전 구간 정체! 배 회장이 빈 휠체어만 로터리에 굴려 미끼를 뿌렸습니다!", .twist, slash: true, img: "cutscene_yeosu_nightsea"),
        beat("gn_changwon_pt2", .taesu, "저 연세에 나보다 빠르시면 어떡해요! 퇴직금 들고 어디 가시는 겁니까!", .tense, img: "cutscene_yeosu_nightsea")
    ],
    thiefTwist: [
        beat("gn_changwon_tt1", .baeChairman, "야, 무릎 아픈 척하느라 3년 고생했다! 상남동 네온 아래로 먼저 뛴다!", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ],
    policeWin: [
        beat("gn_changwon_pw1", .baeChairman, "에이, 잡혔네. 한 대리, 이 수갑은 법인카드로 경비 처리해 줘라.", .warm),
        beat("gn_changwon_pw2", .taesu, "저 퇴사했다니까요, 사장님!", .normal)
    ],
    policeLose: [
        beat("gn_changwon_pl1", .narrator, "배 회장이 창원터널 너머로 사라진 직후, 한태수 휴대폰에 문자 한 통이 울렸다.", .tense),
        beat("gn_changwon_pl2", .baeChairman, "[안내] 당사 재입사에 관심을 가져 주셔서 감사하오나, 금번 채용에서는 모시기 어렵게…", .normal)
    ],
    thiefWin: [
        beat("gn_changwon_tw1", .baeChairman, "한 대리한테 불합격 문자 예약 발송 완료. 애는 착한데 체력이 예전 같지 않네.", .warm)
    ],
    thiefLose: [
        beat("gn_changwon_tl1", .taesu, "사장님, 밀린 퇴직금은 조사실 커피 값으로 퉁치진 않겠습니다.", .warm)
    ],
    cookie: [
        beat("gn_changwon_ck1", .baeChairman, "금형 상자 밑에서 떨어진 초대장 하나 — '진해 결혼식 축의금 담당 · 강필구'. 걔 내 휠체어 밀던 놈 아니냐?", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ])

    public static let gnJinju: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gn_jinju",
        index: 35,
        code: "EP.08-2",
        districtName: "경남 진주시",
        districtTag: "진주",
        title: "남강 유등의 붉은 암호",
        subtitle: "수천 개의 유등이 강물 위를 흐르는 밤, 등불 한 개만 거꾸로 떠내려간다",
        gimmick: .fountainShift,
        gimmickSummary: "유등 점등 주기가 끝나면 주요 탈출 출구가 남문에서 북문으로 전환됩니다!",
        timeOfDay: .nightRain,
        biome: .historicMarket,
        layout: .market,
        stampId: "stamp_gn_jinju_bibimbap",
        majorRelic: relicGyeongnamYudeung,
        cutsceneImage: "cutscene_yeosu_nightsea",
        nodes: [
            NodeSpec("진주경찰서", .facility, facility: "경찰서"),
            NodeSpec("진주역", .station, metro: true),
            NodeSpec("진주성 공북문", .landmark),
            NodeSpec("촉석루", .landmark),
            NodeSpec("진주 중앙시장", .facility, facility: "전통시장"),
            NodeSpec("남강 유등부두", .facility, facility: "식당", metro: true),
            NodeSpec("진주교", .gate, metro: true),
            NodeSpec("천수교", .junction),
            NodeSpec("혁신도시 광장", .junction),
            NodeSpec("진주고속터미널", .gate),
            NodeSpec("서진주IC", .gate, metro: true),
            NodeSpec("선학산 전망대 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.38),
            (0.50, 0.76),
            (0.42, 0.46),
            (0.44, 0.52),
            (0.50, 0.44),
            (0.54, 0.54),
            (0.48, 0.60),
            (0.34, 0.56),
            (0.74, 0.62),
            (0.56, 0.38),
            (0.20, 0.34),
            (0.68, 0.24)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "남강 셔틀라인",
        mainRoadLabel: "진주대로·강변로",
        relicSpot: (3, "촉석루 암호등 조각", "남강 물빛이 가장 짙은 촉석루 기둥 아래 묶인 등불 하나."),
        spotA: (4, "비빔밥집 보관함", "중앙시장 놋그릇 가게 벽장 속에 감춘 항로 수첩."),
        spotB: (11, "선학산 야경 메모", "유등 행렬을 한눈에 비추는 전망대 난간의 붉은 실."),
        openingPolice: "진해 결혼식 축의금 가방을 들고 뛴 헬멧남! '야, 너 몇 월 군번이야?' 한마디에 관등성명이 터졌다!",
        openingThief: "태수 결혼식인 줄 모르고 훔쳤다가 동기들 이름 보고 양심 찔려 내 돈 30만 원 더 넣었다!",
        twistLine: "피해 신고액보다 회수된 축의금이 30만 원 더 많아 형사들이 수사를 처음부터 다시 한다!",
        winLine: "강필구가 수갑 찬 채 단체 사진에 섰다. 옆에서 태수가 어이없어 웃었다.",
        loseLine: "필구가 유등 물결 사이로 사라지며 외쳤다 — '결혼 축하한다, 동기야!'",
        cookieLine: "진주성 등불 심지에 적힌 다음 접선지 — '통영항 · 보조 사회자 오민철'."
    ),
    policeOpening: [
        beat("gn_jinju_po1", .narrator, "진해 결혼식에서 사라진 축의금 가방. 헬멧남이 남강 유등 행렬 속으로 뛴다.", .tense, img: "cutscene_yeosu_nightsea"),
        beat("gn_jinju_po2", .taesu, "무전 키고! 야, 너 몇 월 군번이야?!", .tense, img: "cutscene_yeosu_nightsea"),
        beat("gn_jinju_po3", .pilgu, "충성! ○○년 5월 군번 강필구입니다! ……아 망했다, 반사적으로 튀어나왔네!", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ],
    thiefOpening: [
        beat("gn_jinju_to1", .pilgu, "내 전문이 결혼식 축의금이지, 동기 결혼식은 아니라고! 봉투 열었다가 죄책감 폭발해서 내 30만 원까지 쑤셔 넣었다.", .tense, img: "cutscene_yeosu_nightsea"),
        beat("gn_jinju_to2", .pilgu, "태수야, 나 오늘도 니 대신 뛰고 있다!", .warm, img: "cutscene_yeosu_nightsea")
    ],
    policeTwist: [
        beat("gn_jinju_pt1", .haejin, "한태수 씨, 큰일 났어요! 신고액보다 가방 속 현금이 30만 원 더 많아서 수사 처음부터 다시 써야 한대요!", .twist, slash: true, img: "cutscene_yeosu_nightsea"),
        beat("gn_jinju_pt2", .taesu, "강필구 이 자식아, 휴가 때 대신 근무 서 준 건 고마운데 30만 원 때문에 밤새게 만드냐! 내도 뛰고 있어!", .tense, img: "cutscene_yeosu_nightsea")
    ],
    thiefTwist: [
        beat("gn_jinju_tt1", .pilgu, "유등 점등이 꺼지면서 출구가 남문에서 북문으로 뒤집혔다! 내 30만 원 돌려받을 때까지 못 잡혀!", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ],
    policeWin: [
        beat("gn_jinju_pw1", .pilgu, "태수야, 수갑 차고 찍은 단체 사진 인화하면 한 장 보내 줘라. 해진 씨한테도 안부 전하고.", .warm),
        beat("gn_jinju_pw2", .taesu, "알았다, 동기야. 30만 원은 영수증 끊어서 돌려줄게.", .warm)
    ],
    policeLose: [
        beat("gn_jinju_pl1", .narrator, "꺼져 가는 유등 사이로 필구의 보트가 멀어졌다. 가방엔 '신랑 측 전우 일동 300,000원' 메모만 남았다.", .tense)
    ],
    thiefWin: [
        beat("gn_jinju_tw1", .pilgu, "축의금 더 넣고 쫓기는 놈은 전국에 나뿐일 거다. 잘 살아라, 태수야!", .warm)
    ],
    thiefLose: [
        beat("gn_jinju_tl1", .haejin, "필구 씨, 밥은 먹고 도망치세요. 신부 측 식권 한 장 남겨 놨어요.", .warm)
    ],
    cookie: [
        beat("gn_jinju_ck1", .pilgu, "배 회장 수행기사 시절 명자 어머님께 받은 시계를 내려놓자, 축의대 옆 보조 사회자가 마이크를 두 번 친다. — '아아, 한태수의 편지를…'", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ])

    public static let gnTongyeong: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gn_tongyeong",
        index: 36,
        code: "EP.08-3",
        districtName: "경남 통영시",
        districtTag: "통영",
        title: "동피랑 골목의 뱃노래",
        subtitle: "벽화 계단을 뛰어내려 강구안 항구로, 충무김밥 종이봉투가 건넨 출항 시간표",
        gimmick: .hanokCrowd,
        gimmickSummary: "중앙시장·동피랑 관광객 인파가 골목을 늦추고 목격 제보가 잦아집니다.",
        timeOfDay: .day,
        biome: .harborCoast,
        layout: .harbor,
        stampId: "stamp_gn_tongyeong_gimbap",
        majorRelic: relicGyeongnamYudeung,
        cutsceneImage: "cutscene_yeosu_nightsea",
        nodes: [
            NodeSpec("통영경찰서", .facility, facility: "경찰서"),
            NodeSpec("통영종합터미널", .station, metro: true),
            NodeSpec("강구안 항구", .landmark),
            NodeSpec("동피랑 벽화마을", .landmark),
            NodeSpec("통영 중앙시장", .facility, facility: "전통시장"),
            NodeSpec("서피랑 99계단", .facility, facility: "식당", metro: true),
            NodeSpec("통영대교", .gate, metro: true),
            NodeSpec("미륵산 케이블카", .junction),
            NodeSpec("도남동 마리나", .junction),
            NodeSpec("통영여객터미널", .gate),
            NodeSpec("거북선 부두", .gate, metro: true),
            NodeSpec("달아공원 일몰 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.44, 0.28),
            (0.38, 0.20),
            (0.50, 0.44),
            (0.58, 0.42),
            (0.50, 0.48),
            (0.42, 0.44),
            (0.46, 0.58),
            (0.42, 0.72),
            (0.62, 0.62),
            (0.56, 0.54),
            (0.66, 0.48),
            (0.26, 0.82)
        ],
        transitKind: .ferry,
        transitLineHex: "#0EA5E9",
        metroLabel: "한려수도 셔틀",
        mainRoadLabel: "통영해안로·대교",
        relicSpot: (2, "강구안 항해표", "거북선 모형 뱃머리 아래, 밧줄 더미 사이에 끼운 코팅 지도."),
        spotA: (4, "충무김밥 전표", "시장 좌판 오징어 무침 통 밑에 깔린 기밀 승선권."),
        spotB: (11, "달아공원 노을 쪽지", "다도해 섬들 사이로 마지막 배가 건널 좌표를 적은 종이."),
        openingPolice: "동피랑 좁은 계단 너머로 울려 퍼진 마이크 소리 — '아아, 한태수의 편지를 낭독하겠습니다!'",
        openingThief: "보조 사회자 민철이 토끼 귀 붙은 보조 카메라를 들고 뛴다. 해진은 손가락 세 번 접는 신호를 보냈다.",
        twistLine: "꺼지기 직전 화면 속 신부의 마지막 한마디 — '선배, 약속했잖아요.'",
        winLine: "한려수도의 보석 같은 항구에서 출항 명부와 두 번째 카메라의 흔적을 잡았다.",
        loseLine: "통영대교 너머 잔물결 위로 쾌속정이 하얀 꼬리를 남기며 거제로 향했다.",
        cookieLine: "승선권 뒷면 도장: '거제 거가대교 야간 통행권 — 신혼여행 차와 휠체어가 동시에 뜬다'."
    ),
    policeOpening: [
        beat("gn_tongyeong_po1", .mincheol, "아아, 마이크 테스트! 신랑 한태수의 중학교 공개 고백 편지를 낭독하겠습니다!", .tense, img: "cutscene_yeosu_nightsea"),
        beat("gn_tongyeong_po2", .taesu, "전원 뽑아!! 당장 뽑아!! 해진아, 내 대신 코드 좀!", .tense, img: "cutscene_yeosu_nightsea"),
        beat("gn_tongyeong_po3", .pilgu, "태수야, 보조 사회자 대타 구해 놓은 건 난데…… 미안, 애가 저럴 줄 몰랐다!", .normal, img: "cutscene_yeosu_nightsea")
    ],
    thiefOpening: [
        beat("gn_tongyeong_to1", .pilgu, "강구안 항구엔 뱃고동, 동피랑엔 내 발소리. 30만 원 양심은 진주에 두고 왔으니까 이번엔 전력이다.", .tense, img: "cutscene_yeosu_nightsea"),
        beat("gn_tongyeong_to2", .q, "중앙시장·동피랑 관광객 인파가 골목을 늦추고 목격 제보가 잦아집니다.", .normal, img: "cutscene_yeosu_nightsea")
    ],
    policeTwist: [
        beat("gn_tongyeong_pt1", .haejin, "잠깐, 폐백실 구석에 두 번째 카메라가 돌고 있었어요. 손가락을 세 번 접었는데…… 안 꺼졌어요.", .twist, slash: true, img: "cutscene_yeosu_nightsea"),
        beat("gn_tongyeong_pt2", .mincheol, "토끼 귀 붙은 이 보조 카메라는 내 밥줄이라고! 안 놔!", .tense, img: "cutscene_yeosu_nightsea")
    ],
    thiefTwist: [
        beat("gn_tongyeong_tt1", .pilgu, "충무김밥 봉투 속에 낀 승선권! 여객터미널 관광객들 틈으로 스며든다!", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ],
    policeWin: [
        beat("gn_tongyeong_pw1", .taesu, "출항 명부 확보! 필구야, 그 보조 카메라만은 민철이 손에서 떼 놔라.", .warm),
        beat("gn_tongyeong_pw2", .pilgu, "야, 걔가 토끼 귀 스티커 목숨 걸고 지키던데?", .normal)
    ],
    policeLose: [
        beat("gn_tongyeong_pl1", .narrator, "통영대교 너머 잔물결 위로 쾌속정이 멀어졌다. 뱃머리엔 오징어 무침 통이 하나 남았다.", .tense)
    ],
    thiefWin: [
        beat("gn_tongyeong_tw1", .pilgu, "거제에서 뵙겠습니다, 동기님. 신혼여행 차 닦아 놓을게요.", .warm)
    ],
    thiefLose: [
        beat("gn_tongyeong_tl1", .taesu, "동기 사랑 나라 사랑. 이제 거제로 가자, 필구야.", .warm)
    ],
    cookie: [
        beat("gn_tongyeong_ck1", .narrator, "화면이 꺼지기 직전, 렌즈를 본 신부가 조용히 입술을 뗐다. — '선배, 약속했잖아요.'", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ])

    public static let gnGeoje: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gn_geoje",
        index: 37,
        code: "EP.08-FINAL",
        districtName: "경남 거제시",
        districtTag: "거제",
        title: "거가대교의 유등 암호등",
        subtitle: "경남 피날레 — 바다 위 대교와 조선소 골리앗 크레인 사이, 마지막 암호등이 빛난다",
        gimmick: .finaleConvoy,
        gimmickSummary: "경남 피날레! 이중 수송차가 거가대교와 항만으로 갈라지는 205초 결전!",
        timeOfDay: .nightRain,
        biome: .harborCoast,
        layout: .finale,
        stampId: "stamp_gn_geoje_meongge",
        majorRelic: relicGyeongnamYudeung,
        cutsceneImage: "cutscene_yeosu_nightsea",
        nodes: [
            NodeSpec("거제경찰서", .facility, facility: "경찰서"),
            NodeSpec("고현터미널", .station, metro: true),
            NodeSpec("거제 조선소", .facility, facility: "물류창고"),
            NodeSpec("바람의 언덕", .landmark),
            NodeSpec("포로수용소 유적", .landmark),
            NodeSpec("거가대교 입구", .gate, metro: true),
            NodeSpec("장승포항", .gate, metro: true),
            NodeSpec("옥포 중앙시장", .facility, facility: "전통시장"),
            NodeSpec("매미성 해안", .junction),
            NodeSpec("거제대교", .gate),
            NodeSpec("지세포항", .station, metro: true),
            NodeSpec("해금강 절벽 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.36),
            (0.48, 0.42),
            (0.64, 0.34),
            (0.46, 0.82),
            (0.50, 0.50),
            (0.76, 0.16),
            (0.76, 0.48),
            (0.66, 0.40),
            (0.82, 0.28),
            (0.20, 0.32),
            (0.72, 0.60),
            (0.56, 0.84)
        ],
        transitKind: .ferry,
        transitLineHex: "#0EA5E9",
        metroLabel: "거제 해안순환선",
        mainRoadLabel: "거제대로·거가대로",
        relicSpot: (2, "진주 유등 암호등", "거제 조선소 야간 창고 안, 바다에 비춰야만 읽히는 진짜 암호등."),
        spotA: (7, "멍게비빔밥 전표", "옥포 시장 새벽 경매대에서 건넨 선적 번호표."),
        spotB: (11, "해금강 등대 쪽지", "전남 여수 밤바다 구항으로 향하는 다음 바다의 초대장."),
        openingPolice: "진해·창원 길이 막히자 신혼여행 차가 유일한 픽업 차량이 됐다! 필구랑 배 회장, 오늘 둘 다 잡는다!",
        openingThief: "휠체어에서 뛰어내린 배 회장과 축의금 더 넣은 필구. 신혼여행 차에 깡통 달고 거가대교로 밟는다!",
        twistLine: "거가대교 위에서 깡통 소리가 요란하게 울리고, 배 회장이 수갑 경비 처리를 요구하며 내달렸다!",
        winLine: "필구는 수갑 찬 채 단체 사진에 섰고, 배 회장은 수갑을 경비 처리했다.",
        loseLine: "신혼여행 차 뒤의 깡통 소리만 멀어졌다. 윤해진은 혼자 공항버스를 탔다.",
        cookieLine: "유등 암호등 모스 부호 해석: '여수 밤바다 — 자전거 모임 거북이 번개 출동'."
    ),
    policeOpening: [
        beat("gn_geoje_po1", .narrator, "경남 피날레. 진해·창원 도로가 통제되자 신혼여행 차가 유일한 도주 차량이 됐다.", .tense, img: "cutscene_yeosu_nightsea"),
        beat("gn_geoje_po2", .baeChairman, "한 대리, 지금 나 혼자 뛰는 거 안 보여? 거가대교 통행료도 영수증 챙겨 놔!", .twist, slash: true, img: "cutscene_yeosu_nightsea"),
        beat("gn_geoje_po3", .taesu, "보여서 쫓아갑니다! 필구 너도 그 신혼여행 차에서 내려!", .tense, img: "cutscene_yeosu_nightsea")
    ],
    thiefOpening: [
        beat("gn_geoje_to1", .pilgu, "사장님, 왜 신혼여행 차 뒤에 깡통이 스무 개나 매달려 있습니까?!", .tense, img: "cutscene_yeosu_nightsea"),
        beat("gn_geoje_to2", .baeChairman, "그래야 결혼식 분위기 나지! 밟아, 강 기사! 오늘 수갑은 경비 처리 안 한다!", .normal, img: "cutscene_yeosu_nightsea")
    ],
    policeTwist: [
        beat("gn_geoje_pt1", .q, "거가대교와 거제대교 양쪽에서 수송차 비상등이 동시에 번쩍였습니다!", .twist, slash: true, img: "cutscene_yeosu_nightsea"),
        beat("gn_geoje_pt2", .taesu, "딸랑거리는 깡통 소리 나는 쪽이 진짜 신혼여행 차다! 전 차량 추격!", .tense, img: "cutscene_yeosu_nightsea")
    ],
    thiefTwist: [
        beat("gn_geoje_tt1", .pilgu, "태수야, 깡통 소리 시끄럽지? 신혼여행 잘 다녀와라! 아니, 나도 모르겠다!", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ],
    policeWin: [
        beat("gn_geoje_pw1", .pilgu, "동기야, 수갑 찬 채 단체 사진 브이(V) 해도 되나?", .warm),
        beat("gn_geoje_pw2", .baeChairman, "한 대리, 내 수갑도 품의서 올려서 경비 처리해라.", .warm)
    ],
    policeLose: [
        beat("gn_geoje_pl1", .narrator, "신혼여행 차 뒤에 매달린 깡통 소리가 거가대교 너머로 멀어졌다.", .tense),
        beat("gn_geoje_pl2", .haejin, "……저 혼자 공항버스 탈게요. 30만 원 넣은 친구분한테 안부 전하세요.", .warm)
    ],
    thiefWin: [
        beat("gn_geoje_tw1", .pilgu, "깡통 소리 울리며 탈출 성공! 해진 씨, 공항버스 요금 이체했습니다!", .warm)
    ],
    thiefLose: [
        beat("gn_geoje_tl1", .taesu, "전역 D-1 시계랑 수갑 둘 다 확보했다. 이제 서쪽 남해로 간다.", .warm)
    ],
    cookie: [
        beat("gn_geoje_ck1", .narrator, "암호등 모스 부호 해석: '전남 여수 밤바다 — 새벽 자전거 모임 거북이, 초보라살살 개인 최고 기록 갱신'.", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ])

    public static let gyeongnamChapters: [ChapterDefinition] = [
        gnChangwon,
        gnJinju,
        gnTongyeong,
        gnGeoje
    ]

    // MARK: - 전라남도 (4 Chapters, Indices 41–44)

    public static let jnYeosu: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "jn_yeosu",
        index: 41,
        code: "EP.10-1",
        districtName: "전남 여수시",
        districtTag: "여수",
        title: "돌산대교의 밤바다 신호",
        subtitle: "노래처럼 흘러가는 낭만포차의 불빛 아래, 붉은 등대가 두 번 깜빡이면 거래가 시작된다",
        gimmick: .delayedFootage,
        gimmickSummary: "해무가 CCTV 렌즈에 끼어 목격 제보가 3분씩 지연되어 도착합니다!",
        timeOfDay: .nightRain,
        biome: .harborCoast,
        layout: .harbor,
        stampId: "stamp_jn_yeosu_gatkimchi",
        majorRelic: relicJeonnamYeosuLog,
        cutsceneImage: "cutscene_yeosu_nightsea",
        nodes: [
            NodeSpec("여수경찰서", .facility, facility: "경찰서"),
            NodeSpec("여수엑스포역", .station, metro: true),
            NodeSpec("이순신광장", .landmark),
            NodeSpec("돌산대교", .landmark),
            NodeSpec("여수 낭만포차", .facility, facility: "식당"),
            NodeSpec("오동도 입구", .gate, metro: true),
            NodeSpec("교동시장", .facility, facility: "전통시장", metro: true),
            NodeSpec("해상케이블카", .junction),
            NodeSpec("여수 구항", .facility, facility: "물류창고"),
            NodeSpec("여천국가산단", .gate),
            NodeSpec("국동항 부두", .gate, metro: true),
            NodeSpec("향일암 절벽 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.32, 0.38),
            (0.66, 0.44),
            (0.58, 0.50),
            (0.60, 0.62),
            (0.66, 0.54),
            (0.80, 0.52),
            (0.52, 0.48),
            (0.68, 0.60),
            (0.62, 0.56),
            (0.28, 0.22),
            (0.44, 0.58),
            (0.74, 0.84)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "여수 야간해안선",
        mainRoadLabel: "돌산로·이순신대로",
        relicSpot: (4, "포차 항해 쪽지", "낭만포차 알싸한 갓김치 통 밑에 비닐로 밀봉된 구항 출항 기록."),
        spotA: (2, "거북선 모형 단서", "이순신광장 조형물 뒷면에 적힌 세 자리 해상 주파수."),
        spotB: (11, "향일암 새벽 메모", "남해 수평선 너머로 번진 첫 햇살과 숨겨 둔 열쇠."),
        openingPolice: "보석 전시장 강도 직후 자전거 모임 '거북이' 앱에 뜬 '초보라살살'의 개인 최고 기록!",
        openingThief: "맨날 자전거가 무겁다더니? 그날그날 금 시세에 따라 좀 달라요.",
        twistLine: "출발지 보석 전시장, 도착지 픽업 차량 옆! 언덕에서 태수가 등을 밀어 주던 그 회원이다!",
        winLine: "밤바다 해무를 뚫고 '초보라살살'의 페달 흔적을 붙잡았다.",
        loseLine: "돌산대교 불빛 아래로 따릉이 종소리처럼 맑은 웃음소리만 멀어졌다.",
        cookieLine: "헬멧 안쪽 명패 — '배 회장님 차녀 · 후계자 시험 수험생'."
    ),
    policeOpening: [
        beat("jn_yeosu_po1", .narrator, "여수 보석 전시장 도난 직후. 한태수의 새벽 자전거 모임 '거북이' 앱이 울렸다.", .tense, img: "cutscene_yeosu_nightsea"),
        beat("jn_yeosu_po2", .q, "알림: '초보라살살' 회원님이 개인 최고 기록(PR)을 달성했습니다! 출발지 전시장 → 도착지 픽업 차량 옆.", .twist, slash: true, img: "cutscene_yeosu_nightsea"),
        beat("jn_yeosu_po3", .taesu, "내가 언덕마다 등 밀어 주던 그 배수진 씨라고?! 오늘 오운완이 아니라 체포완이다!", .tense, img: "cutscene_yeosu_nightsea")
    ],
    thiefOpening: [
        beat("jn_yeosu_to1", .chobora, "아차, 자전거 앱 자동 기록 꺼 두는 걸 깜빡했다! ……오빠, 잠깐만 봐줘요.", .tense, img: "cutscene_yeosu_nightsea"),
        beat("jn_yeosu_to2", .q, "해무가 CCTV 렌즈에 끼어 목격 제보가 3분씩 지연되어 도착합니다.", .normal, img: "cutscene_yeosu_nightsea")
    ],
    policeTwist: [
        beat("jn_yeosu_pt1", .taesu, "수진 씨, 맨날 자전거가 무겁다더니 그게 보석 무게였어요?", .twist, slash: true, img: "cutscene_yeosu_nightsea"),
        beat("jn_yeosu_pt2", .chobora, "그날그날 금 시세에 따라 좀 달라요.", .normal, img: "cutscene_yeosu_nightsea")
    ],
    thiefTwist: [
        beat("jn_yeosu_tt1", .chobora, "해무 경보 발효! 낭만포차 기타 소리랑 파도 소리에 페달 소리를 숨겨야지!", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ],
    policeWin: [
        beat("jn_yeosu_pw1", .chobora, "오빠, 그래도 언덕 밀어 줬던 정이 있는데…… 갓김치 한 통 드릴까요?", .warm),
        beat("jn_yeosu_pw2", .taesu, "시세 확인 끝날 때까지 증거물로 압수합니다.", .normal)
    ],
    policeLose: [
        beat("jn_yeosu_pl1", .narrator, "돌산대교 해무 속으로 기어 변속 소리만 경쾌하게 멀어졌다. 앱엔 '오늘도 오운완!' 댓글이 달렸다.", .tense)
    ],
    thiefWin: [
        beat("jn_yeosu_tw1", .chobora, "오빠, 내일 새벽 라이딩 번개는 쉴게요. 짐이 좀 무거워요.", .warm)
    ],
    thiefLose: [
        beat("jn_yeosu_tl1", .taesu, "다음엔 평지에서 탑시다. 끌바 안 해도 되게.", .warm)
    ],
    cookie: [
        beat("jn_yeosu_ck1", .chobora, "보석 전시장이 누구 거냐고요? 우리 아빠 거예요. ……순천 갈대밭에서 단톡방 알림이 울렸다.", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ])

    public static let jnSuncheon: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "jn_suncheon",
        index: 42,
        code: "EP.10-2",
        districtName: "전남 순천시",
        districtTag: "순천",
        title: "갈대밭 노을의 밀담",
        subtitle: "끝없이 일렁이는 순천만 갈대숲, 철새 떼가 날아오르는 순간 빈 가방이 바뀐다",
        gimmick: .dualWaybill,
        gimmickSummary: "아랫장 화물과 순천역 수하물, 두 개의 가짜 운송장이 동시에 뜹니다!",
        timeOfDay: .dawn,
        biome: .ruralStation,
        layout: .market,
        stampId: "stamp_jn_suncheon_kkomak",
        majorRelic: relicJeonnamYeosuLog,
        cutsceneImage: "cutscene_yeosu_nightsea",
        nodes: [
            NodeSpec("순천경찰서", .facility, facility: "경찰서"),
            NodeSpec("순천역", .station, metro: true),
            NodeSpec("순천만 국가정원", .landmark),
            NodeSpec("순천만 습지", .landmark),
            NodeSpec("순천 아랫장", .facility, facility: "전통시장"),
            NodeSpec("드라마촬영장", .facility, facility: "식당", metro: true),
            NodeSpec("낙안읍성", .gate, metro: true),
            NodeSpec("연향동 교차로", .junction),
            NodeSpec("조례동 광장", .junction),
            NodeSpec("순천IC", .gate),
            NodeSpec("동순천IC", .gate, metro: true),
            NodeSpec("용산전망대 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.50, 0.34),
            (0.56, 0.42),
            (0.48, 0.62),
            (0.48, 0.74),
            (0.52, 0.48),
            (0.36, 0.36),
            (0.16, 0.54),
            (0.62, 0.52),
            (0.66, 0.42),
            (0.74, 0.32),
            (0.82, 0.38),
            (0.56, 0.82)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "순천 생태셔틀",
        mainRoadLabel: "백강로·남승룡로",
        relicSpot: (3, "갈대숲 수하물 표", "습지 나무 데크 아래, 방수 주머니에 매달린 항해일지 사본."),
        spotA: (4, "꼬막정식 영수증", "아랫장 식당 계산대 뒷면에 적힌 두 개의 화물 번호."),
        spotB: (11, "용산전망대 메모", "S자 물길 너머 목포항을 가리키는 붉은 화살표."),
        openingPolice: "정체가 밝혀졌다! '초보라살살'은 바로 배 회장의 딸이자 후계자 시험 수험생이었다!",
        openingThief: "아빠가 '내 힘으로 1억 벌기' 시험을 냈는데, 단톡방에 조건이 추가됐다 — '합법적으로.'",
        twistLine: "배 회장의 긴급 공지: '단톡방 추가 조건 — 합법적으로. 그리고 제발 자전거 PR 꺼 놔라!'",
        winLine: "이중 운송장의 거짓말을 간파하고 진짜 가방을 붙잡았다.",
        loseLine: "노을 붉은 갈대숲 너머로 진짜 가방은 목포 국도로 떠났다.",
        cookieLine: "배수진 휴대폰에 뜬 발신자 — 광주 신랑, 그녀의 남동생."
    ),
    policeOpening: [
        beat("jn_suncheon_po1", .narrator, "순천만 습지의 붉은 노을. '초보라살살' 배수진의 진짜 신분이 조회됐다.", .tense, img: "cutscene_yeosu_nightsea"),
        beat("jn_suncheon_po2", .haejin, "한태수 씨! 그 회원님, 배 회장님 딸이래요! 후계자 시험 과제가 '내 힘으로 1억 벌어 오기'래요!", .twist, slash: true, img: "cutscene_yeosu_nightsea"),
        beat("jn_suncheon_po3", .taesu, "자기 집 보석 전시장을 털어서 1억을 만든다고요? 부녀가 쌍으로 기발하시네!", .tense, img: "cutscene_yeosu_nightsea")
    ],
    thiefOpening: [
        beat("jn_suncheon_to1", .baeChairman, "[가족 단톡방] 딸아, 과제 조건 하나 추가한다. '합법적으로.'", .twist, slash: true, img: "cutscene_yeosu_nightsea"),
        beat("jn_suncheon_to2", .chobora, "아빠, 그 말을 여수에서 훔치기 전에 했어야죠! 운송장 두 개로 시선 돌려야겠다.", .tense, img: "cutscene_yeosu_nightsea")
    ],
    policeTwist: [
        beat("jn_suncheon_pt1", .q, "아랫장 화물과 순천역 수하물, 두 개의 운송장이 동시에 떴습니다! 철새 떼가 일제히 날아오릅니다!", .twist, slash: true, img: "cutscene_yeosu_nightsea"),
        beat("jn_suncheon_pt2", .taesu, "자전거 오일 냄새 배어 있는 쪽이 수진 씨 진짜 가방이다! 데크 양쪽 다 막아!", .tense, img: "cutscene_yeosu_nightsea")
    ],
    thiefTwist: [
        beat("jn_suncheon_tt1", .chobora, "갈대가 키보다 높아서 다행이지. 아빠한테 1억만 맞출 테니 눈감아 줘요, 오빠.", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ],
    policeWin: [
        beat("jn_suncheon_pw1", .taesu, "1억 달성 축하드립니다. 단, 경찰서 조서 작성부터 합법적으로 하시죠.", .warm),
        beat("jn_suncheon_pw2", .chobora, "아빠한테 '미션 실패' 말고 '체포 경험 +1'이라고 써도 될까요?", .normal)
    ],
    policeLose: [
        beat("jn_suncheon_pl1", .narrator, "갈대숲 그림자가 길어지는 사이, 진짜 가방은 이미 서쪽 목포 국도로 떠났다.", .tense)
    ],
    thiefWin: [
        beat("jn_suncheon_tw1", .chobora, "목포에서 한 번 더 치고 정산 끝낸다! 아빠, 카톡 확인해요!", .warm)
    ],
    thiefLose: [
        beat("jn_suncheon_tl1", .baeChairman, "[가족 단톡방] 딸아, 벌금은 네 용돈에서 깐다.", .warm)
    ],
    cookie: [
        beat("jn_suncheon_ck1", .chobora, "어? 동생한테 전화 오네. 광주 신랑인 그 녀석, 갑자기 왜 찾는 거야?", .twist, img: "cutscene_gwangju_acc")
    ])

    public static let jnMokpo: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "jn_mokpo",
        index: 43,
        code: "EP.10-3",
        districtName: "전남 목포시",
        districtTag: "목포",
        title: "유달산 새벽 뱃고동",
        subtitle: "목포대교 아래 검은 물결, 근대역사거리의 마지막 전당포가 오래된 열쇠를 내놓는다",
        gimmick: .cctvSweep,
        gimmickSummary: "목포항과 대교 CCTV가 일정 주기로 서해 부두 일대를 스캔합니다.",
        timeOfDay: .nightRain,
        biome: .harborCoast,
        layout: .grid,
        stampId: "stamp_jn_mokpo_nakji",
        majorRelic: relicJeonnamYeosuLog,
        cutsceneImage: "cutscene_yeosu_nightsea",
        nodes: [
            NodeSpec("목포경찰서", .facility, facility: "경찰서"),
            NodeSpec("목포역", .station, metro: true),
            NodeSpec("유달산 입구", .landmark),
            NodeSpec("근대역사거리", .landmark),
            NodeSpec("목포종합수산시장", .facility, facility: "전통시장"),
            NodeSpec("목포대교", .gate, metro: true),
            NodeSpec("평화광장", .gate, metro: true),
            NodeSpec("갓바위", .junction),
            NodeSpec("하당 신도시", .junction),
            NodeSpec("목포연안여객선", .gate),
            NodeSpec("삼학도 부두", .station, metro: true),
            NodeSpec("유달산 일등바위 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.44, 0.48),
            (0.32, 0.56),
            (0.24, 0.54),
            (0.28, 0.62),
            (0.36, 0.66),
            (0.16, 0.66),
            (0.64, 0.68),
            (0.70, 0.66),
            (0.64, 0.48),
            (0.24, 0.68),
            (0.42, 0.72),
            (0.20, 0.48)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "호남선 종점망",
        mainRoadLabel: "영산로·목포대교",
        relicSpot: (3, "전당포 항구 금고표", "근대역사거리 붉은 벽돌 처마 밑, 오래된 열쇠가 든 놋쇠 함."),
        spotA: (4, "세발낙지 수조 쪽지", "수산시장 야간 경매인이 남긴 목포대교 통과 시각."),
        spotB: (11, "일등바위 메모", "다도해 바람을 맞으며 적은 마지막 집결지 — 담양 죽녹원."),
        openingPolice: "배 회장 딸 배수진이 동생의 전화를 끊자마자 차단해 버렸다! 금고표 속 장부 인쇄자는 '차 대리'!",
        openingThief: "동생이 '누나, 아버지 퇴직금 장부까지 가져왔어?' 하길래 바로 차단했다. 내 이름은 '차 대리'가 아냐!",
        twistLine: "장부 끝자락의 손글씨 — '차 대리님, 교수님이 조교 시절 밀린 돈은 주셨어요?'",
        winLine: "항구의 끝 목포에서 근대 전당포의 비밀 열쇠와 차 대리의 장부를 확보했다.",
        loseLine: "삼학도 수로 너머 첫 여객선이 장부를 싣고 안개 속으로 출항했다.",
        cookieLine: "장부 인쇄자 '차 대리' — 충북 청주 물류회사로 이어지는 복선의 시작."
    ),
    policeOpening: [
        beat("jn_mokpo_po1", .narrator, "목포 근대역사거리. 도청된 통화 녹음 속에서 수진의 남동생, 광주 신랑이 다급히 묻는다.", .tense, img: "cutscene_yeosu_nightsea"),
        beat("jn_mokpo_po2", .culprit, "누나, 아버지 퇴직금 장부까지 가져왔어?!", .tense, img: "cutscene_gwangju_acc"),
        beat("jn_mokpo_po3", .chobora, "뚝. [차단 완료] 내 갈 길 가는데 동생 잔소리는 사절이야.", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ],
    thiefOpening: [
        beat("jn_mokpo_to1", .chobora, "목포대교 조명 꺼지는 틈에 전당포에서 장부만 빼낸다. 근데 이 장부…… 누가 뽑은 거지?", .tense, img: "cutscene_yeosu_nightsea"),
        beat("jn_mokpo_to2", .q, "목포항과 대교 CCTV가 일정 주기로 서해 부두 일대를 스캔합니다.", .normal, img: "cutscene_yeosu_nightsea")
    ],
    policeTwist: [
        beat("jn_mokpo_pt1", .taesu, "잠깐, 전당포 금고표 밑의 인쇄자 이름이…… '차 대리'?! 내 첫 인턴 사수?!", .twist, slash: true, img: "cutscene_yeosu_nightsea"),
        beat("jn_mokpo_pt2", .chaDaeri, "(장부 끝 손글씨) '차 대리님, 교수님이 조교 시절 밀린 돈은 주셨어요?'", .normal, img: "cutscene_daejeon_hanbit")
    ],
    thiefTwist: [
        beat("jn_mokpo_tt1", .chobora, "아빠 퇴직금 장부 인쇄자가 왜 울산 회사랑 엮여 있는 거야? 삼학도 부두로 뛴다!", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ],
    policeWin: [
        beat("jn_mokpo_pw1", .taesu, "차 대리님…… 회사에서 돌아가셨다더니 이 장부는 대체 어떻게 인쇄하신 겁니까.", .warm),
        beat("jn_mokpo_pw2", .chobora, "어머 오빠, 거기 적힌 사람 알아요? 인쇄 날짜가 최근인데?", .normal)
    ],
    policeLose: [
        beat("jn_mokpo_pl1", .narrator, "삼학도 수로 너머 첫 여객선이 짙은 안개를 가르며 출발했다. 장부엔 '차 대리' 서명만 선명했다.", .tense)
    ],
    thiefWin: [
        beat("jn_mokpo_tw1", .chobora, "동생 차단 잘했다. 담양 죽녹원에서 이 장부 주인 좀 찾아봐야겠어.", .warm)
    ],
    thiefLose: [
        beat("jn_mokpo_tl1", .taesu, "차 대리님 장부, 담양까지 끝까지 쫓아갑니다.", .warm)
    ],
    cookie: [
        beat("jn_mokpo_ck1", .narrator, "금고표 뒷면의 푸른 대나무 도장: '전남 담양 — 그리고 다음 지역에서 만날 옛 인연, 차 대리'.", .twist, img: "cutscene_yeosu_nightsea")
    ])

    public static let jnDamyang: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "jn_damyang",
        index: 44,
        code: "EP.10-FINAL",
        districtName: "전남 담양군",
        districtTag: "담양",
        title: "죽녹원 바람의 항해일지",
        subtitle: "전남 피날레 — 사각거리는 대숲과 메타세쿼이아 길 끝에서 10년 치 항해일지가 열린다",
        gimmick: .finaleConvoy,
        gimmickSummary: "전남 피날레! 이중 수송차가 대숲 외곽을 갈라 달리는 205초 결전!",
        timeOfDay: .dawn,
        biome: .ruralStation,
        layout: .finale,
        stampId: "stamp_jn_damyang_tteokgalbi",
        majorRelic: relicJeonnamYeosuLog,
        cutsceneImage: "cutscene_yeosu_nightsea",
        nodes: [
            NodeSpec("담양경찰서", .facility, facility: "경찰서"),
            NodeSpec("담양터미널", .station, metro: true),
            NodeSpec("죽녹원 정문", .landmark),
            NodeSpec("메타세쿼이아 길", .landmark),
            NodeSpec("관방제림", .facility, facility: "식당"),
            NodeSpec("담양 떡갈비거리", .facility, facility: "전통시장", metro: true),
            NodeSpec("소쇄원 입구", .gate, metro: true),
            NodeSpec("담양호 입구", .junction),
            NodeSpec("추월산 갈림길", .junction),
            NodeSpec("담양IC", .gate),
            NodeSpec("북광주 연결선", .gate, metro: true),
            NodeSpec("대숲 전망정 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.44, 0.52),
            (0.48, 0.58),
            (0.52, 0.44),
            (0.62, 0.48),
            (0.56, 0.52),
            (0.44, 0.64),
            (0.70, 0.74),
            (0.68, 0.24),
            (0.56, 0.16),
            (0.32, 0.56),
            (0.28, 0.78),
            (0.58, 0.36)
        ],
        transitKind: .brt,
        transitLineHex: "#10B981",
        metroLabel: "담양 생태순환선",
        mainRoadLabel: "추성로·담양로",
        relicSpot: (2, "여수 밤바다 항해일지", "죽녹원 가장 깊은 정자 마룻바닥 밑, 대나무 통 속에 봉인된 원본."),
        spotA: (5, "떡갈비 골목 영수증", "숯불 향기 사이로 전해진 10년 전 첫 선적 영수증."),
        spotB: (11, "대숲 전망정 메모", "북쪽 충북 청주 물류회사를 가리키는 체불 장부 인쇄 영수증."),
        openingPolice: "여수·순천·목포를 돌아 담양 대숲이다! 동호회원들이 '오늘도 오운완!' 인사할 때마다 위치가 뜬다!",
        openingThief: "망했다, 대숲마다 '거북이' 동호회원들이 물병 들고 인사한다! 제보가 너무 자주 뜬다!",
        twistLine: "회장의 단톡방 공지 — 사유: '번개 모임에 경찰 열두 명 데려옴.'",
        winLine: "초보라살살이 단톡방에서 강퇴됐다. 10년 치 여수 항해일지는 온전히 회수됐다.",
        loseLine: "이번엔 한태수가 단톡방에서 강퇴됐다. 사유 — '번개 모임에 경찰 열두 명 데려옴.'",
        cookieLine: "일지 사이에 끼워진 급여 장부 인쇄본 — 충북 청주 물류회사, 첫 인턴 사수 '차 대리'가 살아 있다."
    ),
    policeOpening: [
        beat("jn_damyang_po1", .narrator, "전남 최종 결전. 죽녹원 대숲과 메타세쿼이아 길 사이, '거북이' 모임 번개 공지가 울렸다.", .tense, img: "cutscene_yeosu_nightsea"),
        beat("jn_damyang_po2", .taesu, "회원님들, 오늘도 오운완! ……아 아니, 저기 자전거 탄 분 목격하시면 제보 부탁드립니다!", .tense, img: "cutscene_yeosu_nightsea"),
        beat("jn_damyang_po3", .chobora, "아 왜 담양 대숲까지 회원이 서른 명이나 있냐고요! 다들 인사 좀 그만해요!", .normal, img: "cutscene_yeosu_nightsea")
    ],
    thiefOpening: [
        beat("jn_damyang_to1", .chobora, "자전거 타면서 '회원님 화이팅!' 들으면 고마운데, 지금은 그게 다 목격 제보라고!", .tense, img: "cutscene_yeosu_nightsea"),
        beat("jn_damyang_to2", .q, "전남 피날레! 이중 수송차가 대숲 외곽을 갈라 달리는 205초 결전입니다.", .normal, img: "cutscene_yeosu_nightsea")
    ],
    policeTwist: [
        beat("jn_damyang_pt1", .q, "메타세쿼이아 가로수길과 담양IC에서 두 대의 수송차가 동시에 출발했습니다!", .twist, slash: true, img: "cutscene_yeosu_nightsea"),
        beat("jn_damyang_pt2", .taesu, "금 시세 따라 무거워진 자전거를 실은 쪽이 진짜다! 소쇄원 앞까지 쫓아!", .tense, img: "cutscene_yeosu_nightsea")
    ],
    thiefTwist: [
        beat("jn_damyang_tt1", .chobora, "아빠, '합법적으로' 조건 다음엔 그냥 면접으로 뽑아 주면 안 돼요?", .twist, slash: true, img: "cutscene_yeosu_nightsea")
    ],
    policeWin: [
        beat("jn_damyang_pw1", .narrator, "알림: '초보라살살' 님이 모임장에게 강퇴당했습니다. 여수 항해일지를 완전히 회수했다.", .warm),
        beat("jn_damyang_pw2", .chobora, "오빠…… 다음엔 제가 언덕에서 오빠 밀어 드릴게요.", .warm)
    ],
    policeLose: [
        beat("jn_damyang_pl1", .narrator, "알림: '한태수' 님이 모임장에게 강퇴당했습니다.", .tense),
        beat("jn_damyang_pl2", .taesu, "강퇴 사유가…… '번개 모임에 경찰 열두 명 데려옴.'?! 너무하네!", .normal)
    ],
    thiefWin: [
        beat("jn_damyang_tw1", .chobora, "오빠 죄송해요! 회장이 '번개 모임에 경찰 열두 명 데려옴' 사유로 오빠 강퇴했어요!", .warm)
    ],
    thiefLose: [
        beat("jn_damyang_tl1", .taesu, "강퇴는 제가 면제받았네요. 항해일지 속 체불 장부 인쇄지가 청주를 가리킵니다.", .warm)
    ],
    cookie: [
        beat("jn_damyang_ck1", .narrator, "일지 사이에 끼워진 급여 장부 인쇄본 — 하단 서명: '충북 청주 물류회사 · 인쇄자 차 대리'.", .twist, slash: true, img: "cutscene_gangwon_coast")
    ])

    public static let jeonnamChapters: [ChapterDefinition] = [
        jnYeosu,
        jnSuncheon,
        jnMokpo,
        jnDamyang
    ]

    // MARK: - 전라북도 (3 Chapters, Indices 45–47)

    public static let jbJeonju: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "jb_jeonju",
        index: 38,
        code: "EP.09-1",
        districtName: "전북 전주시",
        districtTag: "전주",
        title: "한옥마을의 투과 밀서",
        subtitle: "비 온 뒤 젖은 기와지붕과 남부시장 야시장 사이, 빛에 비춰야만 읽히는 닥종이 편지",
        gimmick: .hanokCrowd,
        gimmickSummary: "전주 한옥마을·야시장 인파가 이동 속도를 늦추고 제보가 잦아집니다.",
        timeOfDay: .nightRain,
        biome: .historicMarket,
        layout: .market,
        stampId: "stamp_jb_jeonju_kongnamul",
        majorRelic: relicJeonbukHanji,
        cutsceneImage: "cutscene_suwon_hwaseong",
        nodes: [
            NodeSpec("전주완산경찰서", .facility, facility: "경찰서"),
            NodeSpec("전주역", .station, metro: true),
            NodeSpec("전주한옥마을", .landmark),
            NodeSpec("경기전 돌담", .landmark),
            NodeSpec("남부시장 야시장", .facility, facility: "전통시장"),
            NodeSpec("객사길", .facility, facility: "식당", metro: true),
            NodeSpec("전동성당", .gate, metro: true),
            NodeSpec("풍남문 광장", .junction),
            NodeSpec("덕진공원 연못", .junction),
            NodeSpec("전주고속터미널", .gate),
            NodeSpec("서전주IC", .gate, metro: true),
            NodeSpec("오목대 정자 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.44, 0.54),
            (0.66, 0.22),
            (0.58, 0.58),
            (0.52, 0.56),
            (0.46, 0.64),
            (0.46, 0.44),
            (0.50, 0.60),
            (0.50, 0.66),
            (0.40, 0.26),
            (0.28, 0.36),
            (0.18, 0.46),
            (0.66, 0.60)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "전주 한옥셔틀",
        mainRoadLabel: "팔달로·기린대로",
        relicSpot: (3, "경기전 한지 조각", "빗물에 젖어 글자가 비치는 돌담 틈 닥종이 편지."),
        spotA: (4, "콩나물국밥 전표", "남부시장 새벽 솥뚜껑 옆에서 건네받은 은밀한 주문서."),
        spotB: (11, "오목대 밤바람 메모", "한옥 기와 바다 위로 붉은 도장을 남긴 다음 행선지."),
        openingPolice: "딸 봄이의 첫돌잔치에서 돌반지가 사라졌다! 사회자 오민철의 입 모양 — '한태수 바보.'",
        openingThief: "중학교 때 교내 방송으로 내 흑역사 읽던 놈이 누구였냐! 봄이 돌반지로 정산 좀 받자!",
        twistLine: "걸려 온 전화: '아이가 바뀌었습니다' — 두 집안이 얼어붙은 순간, '성장 동영상에요.'",
        winLine: "젖은 기와지붕 아래에서 첫돌 돌반지와 투과 밀서를 되찾았다.",
        loseLine: "우산 바다 속으로 뛰어든 민철이 돌반지 주머니를 흔들며 군산으로 사라졌다.",
        cookieLine: "닥종이 투과 문구: '군산 경암동 철길마을 — 성장 동영상 원본이 거기 있다'."
    ),
    policeOpening: [
        beat("jb_jeonju_po1", .narrator, "딸 한봄의 첫돌. 전주 한옥 잔치집에서 돌반지가 통째로 사라졌다.", .tense, img: "cutscene_suwon_hwaseong"),
        beat("jb_jeonju_po2", .taesu, "CCTV 확대해 봐! 반지 쓸어 담는 저 사회자 입 모양…… '한태수 바보'?! 오민철 이 자식!", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("jb_jeonju_po3", .mincheol, "중학교 때 내 공개 고백 편지를 교내 방송으로 읽은 원수 한태수! 오늘 이자까지 받는다!", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefOpening: [
        beat("jb_jeonju_to1", .mincheol, "결혼식 때는 전원 뽑아서 실패했지? 이번엔 돌잔치다, 한태수 바보!", .tense, img: "cutscene_suwon_hwaseong"),
        beat("jb_jeonju_to2", .q, "전주 한옥마을·야시장 인파가 이동 속도를 늦추고 제보가 잦아집니다.", .normal, img: "cutscene_suwon_hwaseong")
    ],
    policeTwist: [
        beat("jb_jeonju_pt1", .haejin, "여보!! 전화 왔어요! '아이가 바뀌었습니다'래요! 빨리 병원으로…", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("jb_jeonju_pt2", .narrator, "잠시 침묵. 수화기 너머 사진사의 차분한 목소리. — '성장 동영상에요.'", .normal, img: "cutscene_suwon_hwaseong"),
        beat("jb_jeonju_pt3", .taesu, "……심장 떨어질 뻔했네. 민철이 저 놈부터 잡아!", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefTwist: [
        beat("jb_jeonju_tt1", .mincheol, "어, 성장 동영상 파일이 바뀌었다고? 잠깐, 그거 틀면 안 되는데!", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ],
    policeWin: [
        beat("jb_jeonju_pw1", .taesu, "돌반지 회수 완료! 오민철, 중학교 때 일은 나중에 얘기하고 반지부터 내놔.", .warm),
        beat("jb_jeonju_pw2", .haejin, "봄이 돌잔치인데 두 분 다 좀 진정하세요. 콩나물국밥 드시고 가요.", .warm)
    ],
    policeLose: [
        beat("jb_jeonju_pl1", .narrator, "남부시장 야시장 인파 속으로 뛰어든 민철이 돌반지를 품에 안고 객사길 네온 너머로 사라졌다.", .tense)
    ],
    thiefWin: [
        beat("jb_jeonju_tw1", .mincheol, "봄이 첫돌은 진심으로 축하한다. 반지 값은 군산에서 정산한다!", .warm)
    ],
    thiefLose: [
        beat("jb_jeonju_tl1", .taesu, "돌반지는 지켰다. 근데 사진사님…… 성장 동영상 그거 정말 바뀐 거 맞죠?", .normal)
    ],
    cookie: [
        beat("jb_jeonju_ck1", .narrator, "바뀐 성장 동영상이 군산 철길마을로 넘어갔다. 거기에 중학교 방송실의 진짜 가해자가 찍혀 있었다.", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ])

    public static let jbGunsan: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "jb_gunsan",
        index: 39,
        code: "EP.09-2",
        districtName: "전북 군산시",
        districtTag: "군산",
        title: "철길마을의 붉은 짬뽕",
        subtitle: "시간이 멈춘 근대역사거리와 경암동 좁은 철길, 낡은 곡물 창고에 숨은 공증 인장",
        gimmick: .delayedFootage,
        gimmickSummary: "항구 해무와 낡은 카메라 탓에 CCTV 제보가 3분 지연되어 도착합니다.",
        timeOfDay: .dawn,
        biome: .harborCoast,
        layout: .harbor,
        stampId: "stamp_jb_gunsan_jjamppong",
        majorRelic: relicJeonbukHanji,
        cutsceneImage: "cutscene_suwon_hwaseong",
        nodes: [
            NodeSpec("군산경찰서", .facility, facility: "경찰서"),
            NodeSpec("군산역", .station, metro: true),
            NodeSpec("경암동 철길마을", .landmark),
            NodeSpec("근대역사박물관", .landmark),
            NodeSpec("이성당 골목", .facility, facility: "식당"),
            NodeSpec("군산 내항", .facility, facility: "물류창고", metro: true),
            NodeSpec("월명공원", .gate, metro: true),
            NodeSpec("은파호수공원", .junction),
            NodeSpec("수송동 광장", .junction),
            NodeSpec("군산터미널", .gate),
            NodeSpec("새만금 방조제 입구", .gate, metro: true),
            NodeSpec("초원사진관 앞 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.48, 0.42),
            (0.72, 0.24),
            (0.56, 0.38),
            (0.42, 0.28),
            (0.46, 0.34),
            (0.40, 0.22),
            (0.28, 0.34),
            (0.44, 0.64),
            (0.48, 0.54),
            (0.58, 0.44),
            (0.16, 0.72),
            (0.34, 0.32)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "군산 해안순환선",
        mainRoadLabel: "대학로·새만금로",
        relicSpot: (2, "철길 침목 밀봉함", "녹슨 철길 침목 사이에 감춰진 1990년대 공증 인장."),
        spotA: (4, "짬뽕집 번호표", "매운 불향이 퍼지는 계산대 아래 숨겨 둔 화물표."),
        spotB: (11, "사진관 현상 봉투", "흑백 필름 속에 남은 익산역 환승 플랫폼의 흔적."),
        openingPolice: "바뀐 성장 동영상에서 밝혀진 원조 가해자! 중학교 때 민철의 편지를 먼저 읽은 건 태수였다!",
        openingThief: "내가 니한테 당한 게 얼만데! 그걸 왜 우리 애 돌반지로 정산하노!",
        twistLine: "성장 동영상 엔딩 크레딧에 스쳐 지나간 두 줄 — '아역 나미란 · 촬영 구○희'!",
        winLine: "시간이 멈춘 군산 철길에서 공증 인장과 진짜 엔딩 크레딧을 확보했다.",
        loseLine: "새만금 방조제 끝없는 직선 도로 너머로 민철의 그림자가 멀어졌다.",
        cookieLine: "현상 봉투 뒷면 메모: '익산역 — 경품 자전거 협찬자가 기다린다'."
    ),
    policeOpening: [
        beat("jb_gunsan_po1", .narrator, "군산 초원사진관 앞. 바뀐 성장 동영상에 중학교 방송실 장면이 재생된다.", .tense, img: "cutscene_suwon_hwaseong"),
        beat("jb_gunsan_po2", .mincheol, "내가 니한테 당한 게 얼만데! 내 고백 편지 먼저 읽은 게 너잖아!", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("jb_gunsan_po3", .taesu, "……아, 그걸 왜 우리 애 돌반지로 정산하노!", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefOpening: [
        beat("jb_gunsan_to1", .mincheol, "드디어 진실이 나왔구만! 원조 가해자 한태수 씨, 반성문부터 쓰고 뛰어라!", .tense, img: "cutscene_suwon_hwaseong"),
        beat("jb_gunsan_to2", .q, "항구 해무와 낡은 카메라 탓에 CCTV 제보가 3분 지연되어 도착합니다.", .normal, img: "cutscene_suwon_hwaseong")
    ],
    policeTwist: [
        beat("jb_gunsan_pt1", .haejin, "잠깐, 바뀐 성장 동영상 맨 끝 크레딧 봐요! — '아역 나미란 · 촬영 구○희'?!", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("jb_gunsan_pt2", .taesu, "나미란? 우리 초등학교 학예회 그 애? ……구○희는 또 누구야?", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefTwist: [
        beat("jb_gunsan_tt1", .mincheol, "금강 하구 안개 밀려온다! 나미란이랑 구○희 얘긴 나중에 하고 일단 뛴다!", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ],
    policeWin: [
        beat("jb_gunsan_pw1", .taesu, "민철아…… 내가 먼저 읽은 건 미안했다. 짬뽕 곱빼기 하나 사 줄게.", .warm),
        beat("jb_gunsan_pw2", .mincheol, "군만두까지 추가하면 용서할지 고민해 보지.", .warm)
    ],
    policeLose: [
        beat("jb_gunsan_pl1", .narrator, "새만금 방조제 끝없는 직선 도로 너머로 민철이 원조 피해자의 억울함을 싣고 사라졌다.", .tense)
    ],
    thiefWin: [
        beat("jb_gunsan_tw1", .mincheol, "중학교 흑역사 복수 1차 성공! 익산역에서 최종전이다, 한태수!", .warm)
    ],
    thiefLose: [
        beat("jb_gunsan_tl1", .haejin, "두 분 다 철길에서 그만 싸우시고, '촬영 구○희'부터 추적하죠.", .normal)
    ],
    cookie: [
        beat("jb_gunsan_ck1", .narrator, "엔딩 크레딧 '아역 나미란 · 촬영 구○희'. 그리고 사회 대타를 부탁한 사람의 문자 — 발신: 강필구.", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ])

    public static let jbIksan: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "jb_iksan",
        index: 40,
        code: "EP.09-FINAL",
        districtName: "전북 익산시",
        districtTag: "익산",
        title: "익산역 환승축의 밀서",
        subtitle: "전북 피날레 — KTX와 장항선, 호남선이 교차하는 거대한 철길 위에서 한지 밀서가 완성된다",
        gimmick: .finaleConvoy,
        gimmickSummary: "전북 피날레! 이중 수송차가 철도와 고속도로로 합류하는 205초 결전!",
        timeOfDay: .nightRain,
        biome: .ruralStation,
        layout: .finale,
        stampId: "stamp_jb_iksan_ssanghwa",
        majorRelic: relicJeonbukHanji,
        cutsceneImage: "cutscene_suwon_hwaseong",
        nodes: [
            NodeSpec("익산경찰서", .facility, facility: "경찰서"),
            NodeSpec("익산역", .station, metro: true),
            NodeSpec("미륵사지 석탑", .landmark),
            NodeSpec("왕궁리 유적", .landmark),
            NodeSpec("익산 중앙시장", .facility, facility: "전통시장"),
            NodeSpec("보석박물관", .facility, facility: "은행", metro: true),
            NodeSpec("교도소세트장", .gate, metro: true),
            NodeSpec("모현동 사거리", .junction),
            NodeSpec("영등동 광장", .junction),
            NodeSpec("익산IC", .gate),
            NodeSpec("익산공단 연결선", .station, metro: true),
            NodeSpec("배산 체육공원 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.44, 0.48),
            (0.44, 0.58),
            (0.52, 0.24),
            (0.74, 0.34),
            (0.46, 0.54),
            (0.78, 0.26),
            (0.84, 0.52),
            (0.34, 0.46),
            (0.56, 0.44),
            (0.70, 0.62),
            (0.28, 0.66),
            (0.36, 0.36)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "호남·전라 환승망",
        mainRoadLabel: "선화로·무왕로",
        relicSpot: (1, "전주 한지 밀서", "익산역 환승 통로 사물함 17번, 물에 비추면 열리는 진짜 밀서."),
        spotA: (4, "쌍화차 다방 쪽지", "따뜻한 대추 향 아래 적힌 세 번째 인장의 위치."),
        spotB: (11, "배산 정자 메모", "충북 청주·충주호를 향한 내륙 열차 시간표."),
        openingPolice: "경품 자전거를 타고 도망치는 오민철! 협찬자는 목까지 지퍼 올린 배 회장 딸이었다!",
        openingThief: "보조 바퀴 달린 경품 자전거지만 밟으면 빠르다고! 아빠가 시켜서 온 협찬품이라 성능 좋겠지!",
        twistLine: "익산역 광장에서 민철이 협찬 자전거의 보조 바퀴에 걸려 화려하게 넘어졌다!",
        winLine: "봄이가 돌잡이에서 수갑을 집었다! 해진은 한숨 쉬며 연필을 다시 쥐여 줬다.",
        loseLine: "봄이가 돌잡이에서 차 열쇠를 집었다! 해진은 또다시 연필을 다시 쥐여 줬다.",
        cookieLine: "한지 밀서에 나타난 다음 좌표 — '충북 청주 물류회사 · 차 대리'."
    ),
    policeOpening: [
        beat("jb_iksan_po1", .sora, "경품 자전거 협찬? 아빠가 시켜서 온 거예요. ……어, 저거 왜 타고 도망가요?", .normal, img: "cutscene_suwon_hwaseong"),
        beat("jb_iksan_po2", .taesu, "저 지퍼 목까지 올린 분, 여수 자전거 모임 '초보라살살' 아니야?! 민철아, 거기 서!", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("jb_iksan_po3", .mincheol, "나 잡으면 아기 돌반지랑 한지 밀서 둘 다 돌려준다! 잡아 봐라!", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefOpening: [
        beat("jb_iksan_to1", .mincheol, "경품 자전거라 조금 작긴 한데 기동성은 최고다! 익산역 환승 통로까지 쭉 밟자!", .tense, img: "cutscene_suwon_hwaseong"),
        beat("jb_iksan_to2", .q, "전북 피날레! 이중 수송차가 철도와 고속도로로 합류하는 205초 결전입니다!", .normal, img: "cutscene_suwon_hwaseong")
    ],
    policeTwist: [
        beat("jb_iksan_pt1", .q, "익산역 상·하행선과 익산IC에서 수송차가 갈렸습니다 — 그런데 민철이 보조 바퀴에 걸려 넘어졌습니다!", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("jb_iksan_pt2", .taesu, "저 놈은 보조 바퀴를 안 떼고 탔네! 한지 밀서 확보하러 전원 투입!", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefTwist: [
        beat("jb_iksan_tt1", .mincheol, "아아악! 보조 바퀴가 하수구 구멍에 꼈어! ……내 무릎!", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ],
    policeWin: [
        beat("jb_iksan_pw1", .narrator, "돌잡이 상 위. 봄이가 고사리손으로 번쩍 들어 올린 것은 — 아빠의 은색 수갑이었다.", .warm),
        beat("jb_iksan_pw2", .haejin, "안 돼, 우리 딸. 이건 아니야. (연필을 다시 쥐여 주며) 자, 연필 잡자.", .warm)
    ],
    policeLose: [
        beat("jb_iksan_pl1", .narrator, "민철은 새벽 KTX로 사라졌다. 그리고 돌잡이 상에서 봄이가 집은 것은 — 도둑의 차 열쇠였다.", .tense),
        beat("jb_iksan_pl2", .haejin, "……이것도 안 돼. 엄마 말 듣고 연필 잡자, 봄아.", .warm)
    ],
    thiefWin: [
        beat("jb_iksan_tw1", .mincheol, "돌잡이 차 열쇠 쟁탈 성공! 해진 씨, 연필로 바꿔도 우리 봄이 미래는 밝습니다!", .warm)
    ],
    thiefLose: [
        beat("jb_iksan_tl1", .bomi, "(아기 웃음) 딸깍. 수갑 소리 좋다!", .warm)
    ],
    cookie: [
        beat("jb_iksan_ck1", .narrator, "전주 한지 밀서에 물이 스며들자 드러난 다음 이름 — '충북 청주 물류회사 · 첫 인턴 사수 차 대리'.", .twist, slash: true, img: "cutscene_gangwon_coast")
    ])

    public static let jeonbukChapters: [ChapterDefinition] = [
        jbJeonju,
        jbGunsan,
        jbIksan
    ]

    // MARK: - 충청북도 (3 Chapters, Indices 48–50)

    public static let cbCheongju: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "cb_cheongju",
        index: 47,
        code: "EP.12-1",
        districtName: "충북 청주시",
        districtTag: "청주",
        title: "무심천 야간 활자",
        subtitle: "옛 연초제조창과 육거리시장 사이, 금속활자처럼 찍혀 나온 두 개의 수상한 장부",
        gimmick: .dualWaybill,
        gimmickSummary: "육거리시장 화물과 청주공항 수하물, 이중 운송장이 동시에 뜹니다.",
        timeOfDay: .nightRain,
        biome: .metroDowntown,
        layout: .grid,
        stampId: "stamp_cb_cheongju_tteokgalbi",
        majorRelic: relicChungbukLakeKey,
        cutsceneImage: "cutscene_gangwon_coast",
        nodes: [
            NodeSpec("충북경찰청", .facility, facility: "경찰서"),
            NodeSpec("오송역", .station, metro: true),
            NodeSpec("육거리종합시장", .facility, facility: "전통시장"),
            NodeSpec("문화제조창", .landmark),
            NodeSpec("성안길", .facility, facility: "식당"),
            NodeSpec("청주국제공항", .gate, metro: true),
            NodeSpec("무심천 벚꽃길", .gate, metro: true),
            NodeSpec("상당산성 입구", .junction),
            NodeSpec("수암골 벽화길", .landmark),
            NodeSpec("청주고속터미널", .gate),
            NodeSpec("서청주IC", .gate, metro: true),
            NodeSpec("문의문화재단지 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.48, 0.38),
            (0.16, 0.52),
            (0.52, 0.52),
            (0.54, 0.40),
            (0.50, 0.46),
            (0.60, 0.16),
            (0.46, 0.48),
            (0.74, 0.44),
            (0.58, 0.44),
            (0.32, 0.50),
            (0.28, 0.42),
            (0.62, 0.80)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "오송·청주 급행망",
        mainRoadLabel: "사직대로·무심서로",
        relicSpot: (3, "제조창 활자 판본", "옛 연초제조창 기둥 뒤에 감춰 둔 수문 번호 각인판."),
        spotA: (2, "육거리 떡갈비 전표", "시장 골목 끝에서 거래된 두 장의 운송장 사본."),
        spotB: (11, "대청호 쪽지", "강물 위 안개가 피어오르는 전망대의 붉은 자석."),
        openingPolice: "검은 정장까지 입고 송별회 갔던 첫 인턴 사수 차 대리가 살아 있었다! 그것도 옆 건물로 이직해서!",
        openingThief: "한태수 씨, 파일 이름이 뭐랬죠? '진짜최종_이거쓰세요_(9)'…… 그건 빈 거야!",
        twistLine: "인턴 마지막 날 한태수가 '최종'이라고 저장한 83개 파일이 청주 물류 장부에 고스란히 있었다!",
        winLine: "직지의 고장에서 83개 '최종' 파일 중 진짜 급여 가방을 찾아냈다.",
        loseLine: "청주공항 활주로 너머로 차 대리의 복수극이 한 단계 더 깊어졌다.",
        cookieLine: "활자판 구석의 경고문: '충주호 — 대학원 시절 차 조교의 밀린 돈 청구서'."
    ),
    policeOpening: [
        beat("cb_cheongju_po1", .narrator, "청주 물류회사 급여 가방 도난. 배달 서명 필체가 낯익다.", .tense, img: "cutscene_daejeon_hanbit"),
        beat("cb_cheongju_po2", .taesu, "차 대리님?! 회사에서 '이제 저희 곁에 안 계십니다' 해서 검은 정장 입고 송별회 갔었는데!", .twist, slash: true, img: "cutscene_daejeon_hanbit"),
        beat("cb_cheongju_po3", .chaDaeri, "나 옆 건물로 이직했어, 이 자식아! 오늘 내 십수 년 복수의 대상은 회장이 아니라 너야!", .tense, img: "cutscene_daejeon_hanbit")
    ],
    thiefOpening: [
        beat("cb_cheongju_to1", .chaDaeri, "인턴 마지막 날 네가 '최종'이라고 저장한 파일이 83개였어. 체불 장부가 그중 하나에 있었고!", .tense, img: "cutscene_daejeon_hanbit"),
        beat("cb_cheongju_to2", .q, "육거리시장 화물과 청주공항 수하물, 이중 운송장이 동시에 뜹니다.", .normal, img: "cutscene_gangwon_coast")
    ],
    policeTwist: [
        beat("cb_cheongju_pt1", .chaDaeri, "한태수 씨, 파일 이름이 뭐랬죠?", .twist, slash: true, img: "cutscene_daejeon_hanbit"),
        beat("cb_cheongju_pt2", .taesu, "진짜최종… 이거쓰세요… 괄호 구…", .normal, img: "cutscene_daejeon_hanbit"),
        beat("cb_cheongju_pt3", .chaDaeri, "그건 빈 거야!!", .tense, img: "cutscene_daejeon_hanbit")
    ],
    thiefTwist: [
        beat("cb_cheongju_tt1", .chaDaeri, "공항과 육거리시장 양쪽에 '진짜최종_(83)' 운송장을 뿌렸다. 어디 잘 찾아봐라!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    policeWin: [
        beat("cb_cheongju_pw1", .taesu, "사수님, 다음부턴 날짜+이니셜로 저장하겠습니다! 진짜요!", .warm),
        beat("cb_cheongju_pw2", .chaDaeri, "……그 말 듣고도 83개가 늘어난 놈이 누구였더라.", .normal)
    ],
    policeLose: [
        beat("cb_cheongju_pl1", .narrator, "청주공항 활주로 불빛 너머로 야간 비행기가 이륙했다. 폴더엔 빈 파일 83개만 남았다.", .tense)
    ],
    thiefWin: [
        beat("cb_cheongju_tw1", .chaDaeri, "이직 축하금 잘 챙겨 간다, 후배님. 조문 온 검은 정장 넥타이 잘 어울리더라.", .warm)
    ],
    thiefLose: [
        beat("cb_cheongju_tl1", .taesu, "검은 정장 세탁비 청구하시면 사비로 드리겠습니다, 차 대리님.", .warm)
    ],
    cookie: [
        beat("cb_cheongju_ck1", .narrator, "체불 장부 파일 속성이 열렸다. 작성자: '차 조교(대전 대학원 연구실)'. 다음 행선지는 충주호.", .twist, slash: true, img: "cutscene_gangwon_coast")
    ])

    public static let cbChungju: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "cb_chungju",
        index: 48,
        code: "EP.12-2",
        districtName: "충북 충주시",
        districtTag: "충주",
        title: "충주호의 잠긴 수문",
        subtitle: "짙은 물안개가 피어오르는 탄금대와 충주댐, 황동 열쇠가 물 위의 그림자를 가리킨다",
        gimmick: .cctvSweep,
        gimmickSummary: "충주댐과 탄금대교 CCTV가 주기적으로 강변 도로를 스캔합니다.",
        timeOfDay: .dawn,
        biome: .ruralStation,
        layout: .harbor,
        stampId: "stamp_cb_chungju_applepie",
        majorRelic: relicChungbukLakeKey,
        cutsceneImage: "cutscene_gangwon_coast",
        nodes: [
            NodeSpec("충주경찰서", .facility, facility: "경찰서"),
            NodeSpec("충주역", .station, metro: true),
            NodeSpec("탄금대", .landmark),
            NodeSpec("충주댐 정상", .landmark),
            NodeSpec("중앙탑 공원", .landmark),
            NodeSpec("무학시장", .facility, facility: "전통시장", metro: true),
            NodeSpec("수안보 온천", .facility, facility: "식당", metro: true),
            NodeSpec("충주호 선착장", .junction),
            NodeSpec("활옥동굴 입구", .facility, facility: "물류창고"),
            NodeSpec("충주터미널", .gate),
            NodeSpec("북충주IC", .gate, metro: true),
            NodeSpec("악어봉 전망대 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.44),
            (0.38, 0.46),
            (0.28, 0.42),
            (0.64, 0.42),
            (0.24, 0.28),
            (0.48, 0.50),
            (0.44, 0.82),
            (0.72, 0.50),
            (0.60, 0.56),
            (0.40, 0.38),
            (0.20, 0.20),
            (0.82, 0.66)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "충주호 순환버스",
        mainRoadLabel: "중원대로·호수로",
        relicSpot: (3, "수문 통제 암호표", "충주댐 난간 아래 매달려 있던 방수 황동 실린더."),
        spotA: (5, "사과파이 가게 메모", "무학시장 빵 봉투 바닥에 눌려 적힌 열쇠 보관 번호."),
        spotB: (11, "악어봉 새벽 쪽지", "안개 낀 호수를 내려다보며 남긴 제천행 열차 번호."),
        openingPolice: "차 대리는 대학원 시절 교수 밑에서 일하던 차 조교였다! 울산 회사 추천서까지 써 줬단다!",
        openingThief: "장부 하나 찾아 달랬더니 거기 취직해 버리더라? 미지급 식대 채권자 이름도 봐라 — 옥분!",
        twistLine: "구내식당 미지급 식대 여백의 손글씨 — '채권자 옥분 · 딸 첫 카메라 살 돈. 꼭 받을 것.'",
        winLine: "안개 낀 충주호에서 체불 명단과 옥분 이모의 카메라 값을 확인했다.",
        loseLine: "물안개 속 유람선 경적이 울리는 사이, 차 대리가 동굴 너머로 사라졌다.",
        cookieLine: "실린더 속 쪽지: '제천 의림지 — 최종 진술서를 제출하러 온다'."
    ),
    policeOpening: [
        beat("cb_chungju_po1", .narrator, "충주댐 새벽 물안개. 체불 장부 속 차 대리의 과거가 드러났다.", .tense, img: "cutscene_gangwon_coast"),
        beat("cb_chungju_po2", .chaDaeri, "그래, 나 니 대학원 교수 밑의 차 조교였다! 인턴이던 너 울산 회사에 추천서까지 써 줬지.", .twist, slash: true, img: "cutscene_daejeon_hanbit"),
        beat("cb_chungju_po3", .chaDaeri, "장부 하나만 찾아 달라 했더니 거기 취직해 버리더라? 속 터져 죽는 줄!", .normal, img: "cutscene_daejeon_hanbit")
    ],
    thiefOpening: [
        beat("cb_chungju_to1", .professor, "(과거 녹음) 차 조교, 이 파일 이름 '진짜최종'으로 바꿔서 올리게. 공동 저자 이름은 빼고.", .tense, img: "cutscene_daejeon_hanbit"),
        beat("cb_chungju_to2", .chaDaeri, "교수한테도 데이고 후배한테도 데이고! 오늘은 제발 내 돈 좀 챙겨 가자.", .tense, img: "cutscene_gangwon_coast")
    ],
    policeTwist: [
        beat("cb_chungju_pt1", .taesu, "잠깐, 구내식당 미지급 식대 명단에…… 채권자 '옥분'?!", .twist, slash: true, img: "cutscene_gangwon_coast"),
        beat("cb_chungju_pt2", .okbun, "(여백 손글씨) '딸 첫 카메라 살 돈. 꼭 받을 것.'", .warm, img: "cutscene_daegu_finale")
    ],
    thiefTwist: [
        beat("cb_chungju_tt1", .chaDaeri, "충주댐 방류 사이렌! 옥분 아주머니 식대부터 정산하고 제천으로 빠진다!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    policeWin: [
        beat("cb_chungju_pw1", .taesu, "옥분 이모님 딸 첫 카메라 살 돈…… 이 장부, 제천까지 가서 끝까지 확인하겠습니다.", .warm),
        beat("cb_chungju_pw2", .chaDaeri, "……그제야 경찰답네. 사과파이 하나 나눠 먹자.", .warm)
    ],
    policeLose: [
        beat("cb_chungju_pl1", .narrator, "물안개 속 유람선 경적이 울리는 사이, 차 대리의 실루엣이 활옥동굴 너머로 사라졌다.", .tense)
    ],
    thiefWin: [
        beat("cb_chungju_tw1", .chaDaeri, "아주머니 카메라 값은 꼭 지켜 드린다. 한태수, 제천에서 보자.", .warm)
    ],
    thiefLose: [
        beat("cb_chungju_tl1", .taesu, "이모 딸 카메라, 대체 누가 샀는지도 이제 곧 나오겠네요.", .normal)
    ],
    cookie: [
        beat("cb_chungju_ck1", .narrator, "충주호 실린더 속 메모: '옥분 이모의 식대 장부, 제천 의림지 조차장에서 마저 정산한다'.", .twist, img: "cutscene_gangwon_coast")
    ])

    public static let cbJecheon: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "cb_jecheon",
        index: 49,
        code: "EP.12-FINAL",
        districtName: "충북 제천시",
        districtTag: "제천",
        title: "의림지 철길의 황동 열쇠",
        subtitle: "충북 피날레 — 산과 호수가 맞닿은 철도 요충지에서 잠겨 있던 내륙 수문 열쇠가 모습을 드러낸다",
        gimmick: .finaleConvoy,
        gimmickSummary: "충북 피날레! 이중 수송차가 제천역과 청풍호로 갈라지는 205초 결전!",
        timeOfDay: .nightRain,
        biome: .ruralStation,
        layout: .finale,
        stampId: "stamp_cb_jecheon_odeng",
        majorRelic: relicChungbukLakeKey,
        cutsceneImage: "cutscene_gangwon_coast",
        nodes: [
            NodeSpec("제천경찰서", .facility, facility: "경찰서"),
            NodeSpec("제천역", .station, metro: true),
            NodeSpec("의림지 제방", .landmark),
            NodeSpec("청풍호반 케이블카", .landmark),
            NodeSpec("제천 내토시장", .facility, facility: "전통시장"),
            NodeSpec("빨간오뎅 거리", .facility, facility: "식당", metro: true),
            NodeSpec("제천 조차장", .facility, facility: "물류창고", metro: true),
            NodeSpec("박달재 입구", .junction),
            NodeSpec("의림대로 광장", .junction),
            NodeSpec("제천IC", .gate),
            NodeSpec("남제천IC", .gate, metro: true),
            NodeSpec("월악산 송계계곡 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.40),
            (0.48, 0.52),
            (0.50, 0.24),
            (0.40, 0.78),
            (0.52, 0.44),
            (0.54, 0.48),
            (0.40, 0.54),
            (0.18, 0.44),
            (0.48, 0.34),
            (0.66, 0.32),
            (0.58, 0.64),
            (0.74, 0.82)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "중앙·태백선 급행",
        mainRoadLabel: "의림대로·청풍호로",
        relicSpot: (6, "충주호 수문 열쇠", "제천 조차장 폐객차 밑바닥에 매달려 있던 진짜 황동 열쇠."),
        spotA: (5, "빨간오뎅 포장마차 표", "매운 김이 솟는 국물 통 옆에서 건넨 화물 번호."),
        spotB: (11, "박달재 밤바람 쪽지", "백제의 옛 땅 충남 공주로 향하는 다음 좌표."),
        openingPolice: "청주와 충주를 지나 제천 조차장이다. 사수 차 대리와의 '진짜최종' 결전을 끝낸다!",
        openingThief: "잡히면 진술서에 '최종' 써 주고, 탈출하면 형수님께 네 비상금 파일 이름 넘긴다!",
        twistLine: "제천역과 남제천IC에서 두 대의 수송차가 동시에 경적을 울렸다 — '진짜최종_이거쓰세요_(9)'!",
        winLine: "차 대리가 진술서 파일명에 '최종'을 적었다. 열어 보니 또 빈 페이지였다.",
        loseLine: "차 대리가 해진에게 보낸 문자 — '비상금 파일명: 진짜최종_이거쓰세요_(9)'.",
        cookieLine: "열쇠 손잡이 각인: '충남 천안 — 14년 외상 장부의 주인, 옥분 이모'."
    ),
    policeOpening: [
        beat("cb_jecheon_po1", .narrator, "충북 피날레. 제천 조차장의 차가운 밤바람 속에 빨간오뎅 김이 흩어진다.", .tense, img: "cutscene_gangwon_coast"),
        beat("cb_jecheon_po2", .taesu, "차 대리님! 오늘 이 수문 열쇠랑 식대 장부, 둘 다 회수하겠습니다!", .tense, img: "cutscene_gangwon_coast"),
        beat("cb_jecheon_po3", .chaDaeri, "그래? 나 놓치면 해진 씨한테 네 비상금 숨긴 폴더 이름 보낸다!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    thiefOpening: [
        beat("cb_jecheon_to1", .chaDaeri, "83개 '최종' 파일 중 진짜 보물은 따로 있지. 조차장 화물차 사이가 내 출구다.", .tense, img: "cutscene_gangwon_coast"),
        beat("cb_jecheon_to2", .q, "충북 피날레! 이중 수송차가 제천역과 청풍호로 갈라지는 205초 결전입니다!", .normal, img: "cutscene_gangwon_coast")
    ],
    policeTwist: [
        beat("cb_jecheon_pt1", .q, "제천역과 남제천IC에서 두 대의 수송차가 동시에 경적을 울렸습니다!", .twist, slash: true, img: "cutscene_gangwon_coast"),
        beat("cb_jecheon_pt2", .taesu, "내 비상금 폴더 이름은 해진이한테 절대 가면 안 된다! 전 역 봉쇄!", .tense, img: "cutscene_gangwon_coast")
    ],
    thiefTwist: [
        beat("cb_jecheon_tt1", .chaDaeri, "아차, 나도 어느 화물차에 열쇠 넣었는지 헷갈리네. 폴더 정리는 중요해!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    policeWin: [
        beat("cb_jecheon_pw1", .chaDaeri, "알았어, 자수할게. 진술서 파일 이름은 그냥 '최종'으로 저장해 놨다.", .warm),
        beat("cb_jecheon_pw2", .taesu, "사수님…… 이거 또 빈 파일이잖아요!!", .normal)
    ],
    policeLose: [
        beat("cb_jecheon_pl1", .narrator, "차 대리가 산바람을 가르며 떠난 직후, 해진의 휴대폰에 문자 한 통이 도착했다.", .tense),
        beat("cb_jecheon_pl2", .haejin, "한태수 씨? '진짜최종_이거쓰세요_(9)' 열어 보니까 비상금 180만 원 나오네요?", .warm)
    ],
    thiefWin: [
        beat("cb_jecheon_tw1", .chaDaeri, "해진 씨, 비상금 비밀번호는 생일이 아니라 인턴 첫 출근 날이랍니다.", .warm)
    ],
    thiefLose: [
        beat("cb_jecheon_tl1", .taesu, "비상금은 지켰다! 이제 옥분 이모님 계신 천안으로 내려간다.", .warm)
    ],
    cookie: [
        beat("cb_jecheon_ck1", .narrator, "열쇠 손잡이 각인 — 그리고 울려 온 대구 사투리의 전화. '태수야. 오늘은 가게 오지 마라.'", .twist, slash: true, img: "cutscene_daegu_finale")
    ])

    public static let chungbukChapters: [ChapterDefinition] = [
        cbCheongju,
        cbChungju,
        cbJecheon
    ]

    // MARK: - 충청남도 (4 Chapters, Indices 51–54)

    public static let cnCheonan: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "cn_cheonan",
        index: 50,
        code: "EP.13-1",
        districtName: "충남 천안시",
        districtTag: "천안",
        title: "천안삼거리의 0.5초 환승",
        subtitle: "경부선과 호남선이 나뉘는 거대한 분기점, 호두과자 봉투 속에 숨겨 둔 갈림길 신호",
        gimmick: .festivalJam,
        gimmickSummary: "천안IC와 삼거리 일대 차량 정체가 심해지고 빈 차량 미끼가 나타납니다.",
        timeOfDay: .day,
        biome: .industrialHighway,
        layout: .grid,
        stampId: "stamp_cn_cheonan_hodu",
        majorRelic: relicChungnamBaekjeSeal,
        cutsceneImage: "cutscene_suwon_hwaseong",
        nodes: [
            NodeSpec("천안서북경찰서", .facility, facility: "경찰서"),
            NodeSpec("천안아산역", .station, metro: true),
            NodeSpec("천안삼거리공원", .landmark),
            NodeSpec("독립기념관", .landmark),
            NodeSpec("천안역 지하상가", .facility, facility: "전통시장"),
            NodeSpec("신부동 터미널", .facility, facility: "식당", metro: true),
            NodeSpec("불당 신도시", .gate, metro: true),
            NodeSpec("천안IC", .junction),
            NodeSpec("성환 배밭길", .junction),
            NodeSpec("북천안IC", .gate),
            NodeSpec("두정동 먹자골목", .gate, metro: true),
            NodeSpec("태조산 전망대 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.40, 0.44),
            (0.20, 0.56),
            (0.56, 0.64),
            (0.82, 0.62),
            (0.46, 0.48),
            (0.56, 0.44),
            (0.28, 0.48),
            (0.62, 0.42),
            (0.44, 0.16),
            (0.46, 0.24),
            (0.44, 0.36),
            (0.72, 0.46)
        ],
        transitKind: .subway,
        transitLineHex: "#0052A4",
        metroLabel: "수도권 1호선 연장",
        mainRoadLabel: "경부고속·충절로",
        relicSpot: (2, "삼거리 분기 신호표", "천안삼거리 능수버들 아래 벤치 밑에 붙어 있던 환승 표식."),
        spotA: (5, "호두과자 봉투 쪽지", "따끈한 봉투 안쪽 종이 기름 위로 비치는 숫자의 나열."),
        spotB: (11, "태조산 정상 메모", "남쪽 백제 옛 도읍 공주를 가리키는 붉은 나침반."),
        openingPolice: "옥분 이모의 전화 — '태수야. 오늘은 가게 오지 마라.' CCTV 속 강도가 앞치마에 손을 닦았다!",
        openingThief: "너는 나한테 어떻게 14년을 현금영수증 한 번 안 끊고 외상을 달아?!",
        twistLine: "밥 먹을 때마다 하던 그 한마디 — '차 온다, 얼른 먹어.' 오늘은 그게 도주 픽업 예고였다!",
        winLine: "14년 외상의 단골 이모에게 수갑 대신 밥값을 처음 꺼내 들었다.",
        loseLine: "천안아산역 문이 닫히며 호두과자 봉투와 함께 '동구 1, 태수 1' 장부가 멀어졌다.",
        cookieLine: "외상 장부 첫 장, '동구 1, 태수 1' 밑에 지워진 세 번째 이름 하나가 더 있다."
    ),
    policeOpening: [
        beat("cn_cheonan_po1", .okbun, "태수야. 오늘은 가게 오지 마라.", .tense, img: "cutscene_daegu_finale"),
        beat("cn_cheonan_po2", .taesu, "이모가 내 점심시간을 어째 매번 정확히 아셨지? ……잠깐, CCTV 속 강도가 앞치마에 손을 닦았어!", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("cn_cheonan_po3", .taesu, "이모, 나한테 어떻게 이럴 수가 있어요?!", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefOpening: [
        beat("cn_cheonan_to1", .okbun, "너는 나한테 어떻게 14년을 현금영수증 한 번 안 끊고 외상을 달아?!", .twist, slash: true, img: "cutscene_daegu_finale"),
        beat("cn_cheonan_to2", .okbun, "전국 운송책들 밥 먹이고 식대 떼였다. 내 돈가방은 내가 챙긴다!", .tense, img: "cutscene_suwon_hwaseong")
    ],
    policeTwist: [
        beat("cn_cheonan_pt1", .q, "경부선 정체 속 외상 장부 뒷면 발견 — 적힌 숫자는 모두 도주 차량 도착 시각이었습니다!", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("cn_cheonan_pt2", .okbun, "차 온다, 얼른 먹어! ……오늘은 내가 탈 차 온다!", .tense, img: "cutscene_daegu_finale")
    ],
    thiefTwist: [
        beat("cn_cheonan_tt1", .okbun, "차 온다, 얼른 먹어! 첫 판부터 말해 줬잖아, 이건 픽업 예고라고!", .twist, slash: true, img: "cutscene_daegu_finale")
    ],
    policeWin: [
        beat("cn_cheonan_pw1", .okbun, "오냐, 잡혔다. 근데 14년 외상 이자는 어떻게 칠 건데?", .warm),
        beat("cn_cheonan_pw2", .taesu, "카드 됩니다, 이모…… 할부 12개월로 긁겠습니다.", .warm)
    ],
    policeLose: [
        beat("cn_cheonan_pl1", .narrator, "천안아산역 플랫폼 문이 닫히고, 매콤한 제육 냄새 대신 따끈한 호두과자 봉투만 남았다.", .tense)
    ],
    thiefWin: [
        beat("cn_cheonan_tw1", .okbun, "잘 묵고 다니라, 태수야. 달걀 두 알은 공주 가면 하나 더 얹어 줄게.", .warm)
    ],
    thiefLose: [
        beat("cn_cheonan_tl1", .taesu, "이모, 공주 가서 '동구 1, 태수 1' 밑에 지워진 이름 누구인지 꼭 보여 주세요.", .warm)
    ],
    cookie: [
        beat("cn_cheonan_ck1", .narrator, "외상 장부 첫 장을 빛에 비추자 '동구 1, 태수 1' 밑에 긁혀 지워진 세 번째 이름이 어른거렸다.", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ])

    public static let cnGongju: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "cn_gongju",
        index: 51,
        code: "EP.13-2",
        districtName: "충남 공주시",
        districtTag: "공주",
        title: "공산성 성벽의 밤그림자",
        subtitle: "금강을 내려다보는 백제의 성곽 위, 속이 빈 복제 청동 인장이 붉은 달빛에 번쩍인다",
        gimmick: .hanokCrowd,
        gimmickSummary: "백제문화제 인파가 성곽길 속도를 늦추고 목격 제보가 자주 울립니다.",
        timeOfDay: .nightRain,
        biome: .historicMarket,
        layout: .market,
        stampId: "stamp_cn_gongju_chestnut",
        majorRelic: relicChungnamBaekjeSeal,
        cutsceneImage: "cutscene_suwon_hwaseong",
        nodes: [
            NodeSpec("공주경찰서", .facility, facility: "경찰서"),
            NodeSpec("공주역", .station, metro: true),
            NodeSpec("공산성 금서루", .landmark),
            NodeSpec("무령왕릉", .landmark),
            NodeSpec("공주 산성시장", .facility, facility: "전통시장"),
            NodeSpec("제민천 골목", .facility, facility: "식당", metro: true),
            NodeSpec("금강철교", .gate, metro: true),
            NodeSpec("백제큰다리", .junction),
            NodeSpec("신관공원", .junction),
            NodeSpec("공주터미널", .gate),
            NodeSpec("서공주IC", .gate, metro: true),
            NodeSpec("공산정 성벽 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.44),
            (0.56, 0.82),
            (0.56, 0.42),
            (0.36, 0.40),
            (0.54, 0.50),
            (0.48, 0.52),
            (0.54, 0.36),
            (0.42, 0.34),
            (0.48, 0.28),
            (0.60, 0.26),
            (0.24, 0.42),
            (0.62, 0.46)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "금강 문화셔틀",
        mainRoadLabel: "백제큰길·금강변",
        relicSpot: (2, "금서루 인장 탁본", "성곽 누각 기둥 틈에서 발견한 청동 인장의 붉은 인주 자국."),
        spotA: (4, "알밤빵 봉투 메모", "산성시장 밤 판매대 아래 숨겨 둔 가마터 지도."),
        spotB: (11, "공산정 달빛 쪽지", "금강을 건너 서해 보령으로 향하는 마지막 나룻배 시각."),
        openingPolice: "외상 장부 속 대구 첫 사건 전표: '순찰차 두 분, 제육 둘, 포장.' 그리고 나타난 낯선 여자의 고백!",
        openingThief: "제가 그때 그 아기입니다! ……진정하세요, 친자 검사 아니고 초등학교 학예회요!",
        twistLine: "봄이가 이미 봉투를 뜯었지만 그건 건강검진 결과였다 — 나미란은 학예회 아기 역 동창!",
        winLine: "밤의 공산성 위에서 제육 둘 포장 전표와 학예회 원본의 정체를 풀었다.",
        loseLine: "금강철교 물안개 속으로 검은 우산과 알밤빵 봉투가 유유히 사라졌다.",
        cookieLine: "나미란의 말: '그날 제육 둘 포장값, 웬 여자가 다 냈대요.'"
    ),
    policeOpening: [
        beat("cn_gongju_po1", .okbun, "장부에서 대구 첫 사건 날 전표 찾았다. '순찰차 두 분, 제육 둘, 포장.' 그날 웬 여자가 포장값까지 다 냈어.", .tense, img: "cutscene_suwon_hwaseong"),
        beat("cn_gongju_po2", .miran, "한태수 씨, 저 기억나세요? 제가 그때 그 아기입니다.", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("cn_gongju_po3", .taesu, "……어?! 친, 친자 검사?! 나 이제 끝난 건가!", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefOpening: [
        beat("cn_gongju_to1", .miran, "오해하지 마세요, 초등학교 학예회에서 아기 역 맡았던 나미란이에요. 제작사가 무단 상영하려 해서 원본 먼저 챙겼어요.", .tense, img: "cutscene_suwon_hwaseong"),
        beat("cn_gongju_to2", .q, "백제문화제 인파가 성곽길 속도를 늦추고 목격 제보가 자주 울립니다.", .normal, img: "cutscene_suwon_hwaseong")
    ],
    policeTwist: [
        beat("cn_gongju_pt1", .bomi, "(전화) 아빠, 봉투 이미 뜯어 봤는데…… 친자 검사 아니라 건강검진 결과야. 콜레스테롤 주의래.", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("cn_gongju_pt2", .miran, "그 제육 둘 포장 전표, 보령에서 원본 테이프랑 맞춰 봐요!", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefTwist: [
        beat("cn_gongju_tt1", .miran, "금강 부교 조명 깜빡인다! 성벽 위엔 발자국 안 남지, 제민천으로 빠진다!", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ],
    policeWin: [
        beat("cn_gongju_pw1", .taesu, "학예회 아기 역이었구나…… 심장이 몇 번을 떨어졌는지 모르겠네.", .warm),
        beat("cn_gongju_pw2", .okbun, "이 녀석, 외상 총액 보고는 기절까지 하더니 심장이 약해 빠졌네!", .warm)
    ],
    policeLose: [
        beat("cn_gongju_pl1", .narrator, "금강철교 너머 물안개 속으로 검은 우산 하나가 제육 전표를 품고 사라졌다.", .tense)
    ],
    thiefWin: [
        beat("cn_gongju_tw1", .miran, "보령 조개구이 앞에서 그 테이프 돌려 볼게요. 꼭 오세요.", .warm)
    ],
    thiefLose: [
        beat("cn_gongju_tl1", .taesu, "그래, 순찰차가 제육 둘 찾으러 왔던 그날을 내 눈으로 확인한다.", .warm)
    ],
    cookie: [
        beat("cn_gongju_ck1", .okbun, "배달비 아낀다고 순찰차가 직접 왔는데, 그날 웬 여자가 제육 둘 포장값까지 다 냈어. ……내 외상 총액 본 태수는 그대로 기절했다.", .twist, img: "cutscene_daegu_finale")
    ])

    public static let cnBoryeong: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "cn_boryeong",
        index: 52,
        code: "EP.13-3",
        districtName: "충남 보령시",
        districtTag: "보령",
        title: "대천해변 불꽃의 미끼",
        subtitle: "파도 소리와 폭죽 연기 속, 조개구이 불빛 아래서 서해 밀항선이 닻을 올린다",
        gimmick: .delayedFootage,
        gimmickSummary: "바다 안개와 폭죽 연기 탓에 CCTV 제보가 3분 지연되어 도착합니다.",
        timeOfDay: .nightRain,
        biome: .harborCoast,
        layout: .harbor,
        stampId: "stamp_cn_boryeong_clam",
        majorRelic: relicChungnamBaekjeSeal,
        cutsceneImage: "cutscene_suwon_hwaseong",
        nodes: [
            NodeSpec("보령경찰서", .facility, facility: "경찰서"),
            NodeSpec("대천역", .station, metro: true),
            NodeSpec("대천해수욕장", .landmark),
            NodeSpec("머드광장", .landmark),
            NodeSpec("대천항 수산시장", .facility, facility: "전통시장"),
            NodeSpec("조개구이 거리", .facility, facility: "식당", metro: true),
            NodeSpec("보령해저터널", .gate, metro: true),
            NodeSpec("무창포 해변", .junction),
            NodeSpec("동대동 로터리", .junction),
            NodeSpec("대천IC", .gate),
            NodeSpec("오천항 부두", .gate, metro: true),
            NodeSpec("죽도 전망대 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.58, 0.44),
            (0.56, 0.38),
            (0.36, 0.46),
            (0.34, 0.52),
            (0.28, 0.40),
            (0.32, 0.48),
            (0.18, 0.36),
            (0.36, 0.78),
            (0.58, 0.50),
            (0.66, 0.40),
            (0.42, 0.18),
            (0.24, 0.72)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "장항·해안 급행선",
        mainRoadLabel: "해안도로·보령터널",
        relicSpot: (4, "대천항 밀봉 수첩", "수산시장 얼음 창고 뒤에서 건진 태안 항로 출입증."),
        spotA: (5, "조개구이 포차 쪽지", "불꽃놀이가 시작되는 정확한 시각이 적힌 종이 냅킨."),
        spotB: (11, "죽도 바다 메모", "보령해저터널 너머 안면도를 가리키는 작은 등불 그림."),
        openingPolice: "형 태식의 운송 장부와 차 대리의 식대 장부가 같은 식탁 위에서 맞춰졌다!",
        openingThief: "옥분 딸 첫 카메라 값을 대신 내 준 사람 — 부산의 운반책, 친형 한태식이었다!",
        twistLine: "영수증의 강원 배송 주소: '유찬이네, 초보 강습 15년' — 흰 트럭 부부 사진!",
        winLine: "연기와 파도를 가르며 서해 항로의 출입증과 형의 영수증을 확보했다.",
        loseLine: "보령해저터널 입구로 빨려 들어간 차가 태안 쪽 안개로 사라졌다.",
        cookieLine: "액자 뒷면의 쪽지: '엄마, 제 방송은 절대 보지 마.'"
    ),
    policeOpening: [
        beat("cn_boryeong_po1", .taesik, "태수야, 옥분 아주머니 딸 첫 카메라 살 돈…… 내가 대신 내 줬다.", .warm, img: "cutscene_busan_bridge"),
        beat("cn_boryeong_po2", .taesu, "형! 매달 만 원씩 받던 걸로 부족해서 남의 딸 카메라까지 사 줬어?", .tense, img: "cutscene_suwon_hwaseong"),
        beat("cn_boryeong_po3", .okbun, "고마웠다, 태식아. 그 덕에 우리 가시나가 밤새 밥 식을 때까지 찍고 앉았지만.", .warm, img: "cutscene_suwon_hwaseong")
    ],
    thiefOpening: [
        beat("cn_boryeong_to1", .miran, "폭죽 터지는 동안 대천항에서 영수증 원본을 챙긴다. 이 카메라 주인이 누구 딸인지 알 것 같아.", .tense, img: "cutscene_suwon_hwaseong"),
        beat("cn_boryeong_to2", .q, "바다 안개와 폭죽 연기 탓에 CCTV 제보가 3분 지연되어 도착합니다.", .normal, img: "cutscene_suwon_hwaseong")
    ],
    policeTwist: [
        beat("cn_boryeong_pt1", .okbun, "영수증 배송 주소가 강원의 스키 대여점이다 — '유찬이네, 초보 강습 15년'!", .twist, slash: true, img: "cutscene_gangwon_coast"),
        beat("cn_boryeong_pt2", .taesu, "흰색 트럭 옆에서 웃고 있는 저 부부…… 유찬 아빠 아니야?", .tense, img: "cutscene_gangwon_coast")
    ],
    thiefTwist: [
        beat("cn_boryeong_tt1", .miran, "불꽃놀이 폭음에 CCTV가 하얗게 번졌다! 보령해저터널로 태안까지 뚫는다!", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ],
    policeWin: [
        beat("cn_boryeong_pw1", .taesu, "태식 형, 감사했습니다. 태안에서 원본 영상만 확인하면 거의 다 보여요.", .warm),
        beat("cn_boryeong_pw2", .taesik, "그래, 대학원 안 가길 잘했제? 이젠 내 돈으로 조개구이 먹자.", .warm)
    ],
    policeLose: [
        beat("cn_boryeong_pl1", .narrator, "보령해저터널 입구로 빨려 들어간 차가 태안 쪽 안개로 사라졌다.", .tense)
    ],
    thiefWin: [
        beat("cn_boryeong_tw1", .miran, "태안 꽃지해변에서 Q의 재연 영상을 멈춰 볼게요. 이상한 소리가 들렸거든요.", .warm)
    ],
    thiefLose: [
        beat("cn_boryeong_tl1", .okbun, "밥 묵고 가라, 둘 다. 해저터널 들어가면 춥다.", .warm)
    ],
    cookie: [
        beat("cn_boryeong_ck1", .narrator, "흰 트럭 액자 뒷면에서 떨어진 작은 쪽지 — '엄마, 제 방송은 절대 보지 마.'", .twist, slash: true, img: "cutscene_gangwon_coast")
    ])

    public static let cnTaean: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "cn_taean",
        index: 53,
        code: "EP.13-FINAL",
        districtName: "충남 태안군",
        districtTag: "태안",
        title: "안면도 낙조의 청동 인장",
        subtitle: "충남 피날레 — 붉게 타오르는 서해안 낙조 끝에서 백제 청동 인장 속 필름이 드러난다",
        gimmick: .finaleConvoy,
        gimmickSummary: "충남 피날레! 이중 수송차가 안면대교와 항구로 갈라지는 205초 결전!",
        timeOfDay: .dawn,
        biome: .harborCoast,
        layout: .finale,
        stampId: "stamp_cn_taean_gegukji",
        majorRelic: relicChungnamBaekjeSeal,
        cutsceneImage: "cutscene_suwon_hwaseong",
        nodes: [
            NodeSpec("태안경찰서", .facility, facility: "경찰서"),
            NodeSpec("태안터미널", .station, metro: true),
            NodeSpec("안면도 꽃지해변", .landmark),
            NodeSpec("신두리 해안사구", .landmark),
            NodeSpec("태안 동부시장", .facility, facility: "전통시장"),
            NodeSpec("백사장항", .facility, facility: "식당", metro: true),
            NodeSpec("안면대교", .gate, metro: true),
            NodeSpec("만리포 해수욕장", .junction),
            NodeSpec("천리포 수목원", .junction),
            NodeSpec("안흥항", .gate),
            NodeSpec("영목항 터미널", .station, metro: true),
            NodeSpec("할미·할아비바위 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.48, 0.34),
            (0.52, 0.38),
            (0.44, 0.74),
            (0.44, 0.16),
            (0.54, 0.34),
            (0.50, 0.58),
            (0.52, 0.52),
            (0.26, 0.30),
            (0.28, 0.24),
            (0.16, 0.44),
            (0.56, 0.84),
            (0.40, 0.78)
        ],
        transitKind: .brt,
        transitLineHex: "#10B981",
        metroLabel: "태안 반도순환선",
        mainRoadLabel: "안면대로·서해안로",
        relicSpot: (2, "공산성 청동 인장", "꽃지해변 바위 틈 젖은 모래 아래 숨겨진 진짜 복제 청동 인장."),
        spotA: (4, "게국지 가게 전표", "동부시장 항아리 뚜껑 안쪽에 테이프로 감싼 필름 케이스."),
        spotB: (11, "낙조 바위 메모", "강원 대관령 FM 97.3 주파수가 적힌 작은 구리판."),
        openingPolice: "나미란이 대구 사건의 Q 재연 영상을 멈췄다 — '이 동전 소리 뒤에 기침까지 똑같지? 잘랐어!'",
        openingThief: "어느 쪽이 이겨도 한태수는 오늘 처음으로 옥분 이모한테 14년 외상값을 전부 낸다!",
        twistLine: "Q의 목소리가 흔들렸다 — 편집된 동전 소리를 처음으로 들킨 밤!",
        winLine: "조사실에서 옥분이 반찬 뚜껑을 열어 줬다. 태수는 처음으로 밥값을 전부 냈다.",
        loseLine: "빈 가게 식탁에 태수 몫의 밥 한 공기와 영수증 한 장이 남아 있었다.",
        cookieLine: "테이프 속 어린 목소리: '경찰 준비. 도둑 준비. 자, 큐!' — 다음은 강원 스키장."
    ),
    policeOpening: [
        beat("cn_taean_po1", .narrator, "충남 피날레. 안면도 꽃지해변의 붉은 낙조 아래, 나미란이 태블릿으로 Q의 재연 영상을 멈춘다.", .tense, img: "cutscene_suwon_hwaseong"),
        beat("cn_taean_po2", .miran, "이 동전 소리 들어 봐. 그 뒤에 기침까지 똑같지? 같은 소리를 두 번 깔았어. 가운데 뭘 잘랐나 본데.", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("cn_taean_po3", .taesu, "……동구랑 나 사이 그 뒷문 통화?! Q님이 그걸 편집했다고?", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefOpening: [
        beat("cn_taean_to1", .okbun, "동구랑 태수 둘 다 내 밥 먹고 큰 놈들이다. 이모는 오늘 청동 인장 챙겨서 진실 쪽으로 뛴다!", .tense, img: "cutscene_daegu_finale"),
        beat("cn_taean_to2", .q, "…… (자막을 띄우지 않는다. 안면대교와 영목항에 이중 신호만 켠다.)", .normal, img: "cutscene_suwon_hwaseong")
    ],
    policeTwist: [
        beat("cn_taean_pt1", .miran, "둘이 놀았다고? 그럼 화면은 누가 찍었는데? ……들려요, 저 어린 목소리?", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("cn_taean_pt2", .narrator, "(테이프 잡음 사이) '경찰 준비. 도둑 준비. 자, 큐!'", .twist, img: "cutscene_daegu_finale")
    ],
    thiefTwist: [
        beat("cn_taean_tt1", .okbun, "차 온다, 얼른 먹어! ……그래, 우리 애가 잘라 낸 부분까지 이제 엄마도 좀 보자.", .twist, slash: true, img: "cutscene_daegu_finale")
    ],
    policeWin: [
        beat("cn_taean_pw1", .okbun, "(조사실에서 반찬 뚜껑을 열며) 식기 전에 먹어라, 이 녀석아.", .warm),
        beat("cn_taean_pw2", .taesu, "이모, 오늘은 외상 아닙니다. 14년 치 전부 결제하겠습니다.", .warm)
    ],
    policeLose: [
        beat("cn_taean_pl1", .narrator, "빈 가게 식탁에 김이 모락모락 나는 밥 한 공기와 달걀 두 알이 놓여 있었다. 한태수는 처음으로 밥값을 전부 올려두고 나왔다.", .warm)
    ],
    thiefWin: [
        beat("cn_taean_tw1", .okbun, "밥값 받았으니까 외상 장부 찢는다! 이제 강원도 가서 유찬이네 트럭 찾아라.", .warm)
    ],
    thiefLose: [
        beat("cn_taean_tl1", .miran, "동전 소리 뒤 기침 편집, 저도 놓치지 않을게요. 강원도로 따라갑니다.", .warm)
    ],
    cookie: [
        beat("cn_taean_ck1", .narrator, "마이크로필름 속 주파수: '강원 춘천·강릉·속초·원주 — 스키 대여점 유찬이네, 초보 강습 15년'.", .twist, slash: true, img: "cutscene_gangwon_coast")
    ])

    public static let chungnamChapters: [ChapterDefinition] = [
        cnCheonan,
        cnGongju,
        cnBoryeong,
        cnTaean
    ]

    // MARK: - 강원특별자치도 (4 Chapters, Indices 55–58)

    public static let gwChuncheon: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gw_chuncheon",
        index: 54,
        code: "EP.14-1",
        districtName: "강원 춘천시",
        districtTag: "춘천",
        title: "소양강 안개의 주파수",
        subtitle: "호반의 도시 새벽 물안개, 명동 닭갈비 골목을 울리는 잡음 섞인 첫 무전 신호",
        gimmick: .delayedFootage,
        gimmickSummary: "의암호와 소양강의 짙은 물안개로 제보 영상이 3분 지연됩니다.",
        timeOfDay: .dawn,
        biome: .ruralStation,
        layout: .grid,
        stampId: "stamp_gw_chuncheon_dakgalbi",
        majorRelic: relicGangwonRadio,
        cutsceneImage: "cutscene_gangwon_coast",
        nodes: [
            NodeSpec("강원경찰청", .facility, facility: "경찰서"),
            NodeSpec("춘천역", .station, metro: true),
            NodeSpec("소양강 스카이워크", .landmark),
            NodeSpec("명동 닭갈비골목", .facility, facility: "식당"),
            NodeSpec("춘천 중앙시장", .facility, facility: "전통시장"),
            NodeSpec("남춘천역", .station, metro: true),
            NodeSpec("의암호 자전거길", .gate, metro: true),
            NodeSpec("레고랜드 입구", .junction),
            NodeSpec("강원대 후문", .junction),
            NodeSpec("춘천IC", .gate),
            NodeSpec("소양강댐 선착장", .gate, metro: true),
            NodeSpec("봉의산 전망대 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.48, 0.38),
            (0.44, 0.42),
            (0.42, 0.34),
            (0.50, 0.48),
            (0.48, 0.52),
            (0.50, 0.62),
            (0.30, 0.52),
            (0.32, 0.40),
            (0.58, 0.56),
            (0.54, 0.78),
            (0.76, 0.18),
            (0.54, 0.36)
        ],
        transitKind: .rail,
        transitLineHex: "#178C72",
        metroLabel: "경춘선 광역망",
        mainRoadLabel: "영서로·중앙로",
        relicSpot: (2, "스카이워크 송신기", "유리 바닥 아래 난간에 숨겨진 초소형 FM 무전 중계기."),
        spotA: (3, "닭갈비 골목 전표", "무쇠판 열기 속에서 전해진 다음 주파수 메모."),
        spotB: (11, "봉의산 새벽 쪽지", "안개 걷힌 호반 너머 동쪽 바다 강릉을 가리키는 화살."),
        openingPolice: "'스키 처음입니다'라며 두 시간 동안 부츠 신겨 달라던 유찬 아빠가 선수용 코스로 날아갔다!",
        openingThief: "부츠 버클 채워 준 건 정말 고마워요, 형사님! 근데 선수용 코스는 좀 타 봤어요!",
        twistLine: "등굣길 교통 봉사 파트너였던 유찬 아빠가 자선 경매 낙찰금을 들고 안개 속으로 활강했다!",
        winLine: "호반의 도시 춘천에서 유찬 아빠와 첫 번째 무전 중계기를 붙잡았다.",
        loseLine: "소양강댐 안개 속으로 흰색 트럭 한 대가 스치듯 지나갔다.",
        cookieLine: "중계기 메모: '경포대 해변 — 흰색 트럭 기사가 기다리는 주말 부부 접선지'."
    ),
    policeOpening: [
        beat("gw_chuncheon_po1", .narrator, "봄이의 초등학교 겨울 캠프. 등굣길 교통 봉사를 함께 서던 유찬 아빠가 리조트 자선 경매 낙찰금을 들고 사라졌다.", .tense, img: "cutscene_gangwon_coast"),
        beat("gw_chuncheon_po2", .pilgu, "형사님, 저 진짜 스키 처음입니다! 부츠 버클 좀 신겨 주세요!", .normal, img: "cutscene_gangwon_coast"),
        beat("gw_chuncheon_po3", .taesu, "두 시간 동안 부츠 신겨 줬더니 선수용 코스로 카빙 턴을 치고 내려가?! 이 양반아!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    thiefOpening: [
        beat("gw_chuncheon_to1", .pilgu, "교통 봉사할 때 노란 깃발 들던 실력으로 오늘은 스키 폴대 좀 휘둘렀습니다!", .tense, img: "cutscene_gangwon_coast"),
        beat("gw_chuncheon_to2", .q, "의암호와 소양강의 짙은 물안개로 제보 영상이 3분 지연됩니다.", .normal, img: "cutscene_gangwon_coast")
    ],
    policeTwist: [
        beat("gw_chuncheon_pt1", .haejin, "한태수 씨! 저 사람, 방금 상급자 슬로프에서 360도 회전하면서 손을 흔들고 갔대요!", .twist, slash: true, img: "cutscene_gangwon_coast"),
        beat("gw_chuncheon_pt2", .taesu, "두 시간 동안 무릎 꿇고 부츠 채워 준 내 허리를 돌려내! 소양강 스카이워크 막아!", .tense, img: "cutscene_gangwon_coast")
    ],
    thiefTwist: [
        beat("gw_chuncheon_tt1", .pilgu, "아이고 들켰네! 의암호 안개 짙어질 때 경춘선 타러 내려가야지!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    policeWin: [
        beat("gw_chuncheon_pw1", .pilgu, "형사님, 다음엔 진짜 초보 코스에서 배울게요. 닭갈비 볶음밥 두 개 살게요.", .warm),
        beat("gw_chuncheon_pw2", .taesu, "내일 아침 등굣길 교통 봉사, 늦으시면 벌점 두 배입니다!", .normal)
    ],
    policeLose: [
        beat("gw_chuncheon_pl1", .narrator, "소양강댐을 스쳐 지난 흰색 트럭 한 대가 짙은 안개 너머로 자취를 감췄다.", .tense)
    ],
    thiefWin: [
        beat("gw_chuncheon_tw1", .pilgu, "부츠 끈 탄탄하게 묶어 주셔서 최고 기록 나왔습니다! 감사해요, 봄이 아버님!", .warm)
    ],
    thiefLose: [
        beat("gw_chuncheon_tl1", .taesu, "잠깐, 유찬 아빠…… 저기 눈보라 속에서 달려오는 흰색 트럭, 아는 차입니까?", .normal)
    ],
    cookie: [
        beat("gw_chuncheon_ck1", .narrator, "안개 너머 경포대 쪽에서 흰색 트럭 헤드라이트가 두 번 깜빡였다. 운전석에 탄 사람은 유찬 엄마였다.", .twist, slash: true, img: "cutscene_gangwon_coast")
    ])

    public static let gwGangneung: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gw_gangneung",
        index: 55,
        code: "EP.14-2",
        districtName: "강원 강릉시",
        districtTag: "강릉",
        title: "경포대 새벽의 커피향",
        subtitle: "파도가 밀려오는 안목 커피거리와 초당순두부 마을, 젖은 카세트 껍데기가 햇빛에 반짝인다",
        gimmick: .cctvSweep,
        gimmickSummary: "동해안 해안도로와 강릉역 CCTV가 주기적으로 동선을 스캔합니다.",
        timeOfDay: .dawn,
        biome: .harborCoast,
        layout: .harbor,
        stampId: "stamp_gw_gangneung_sundubu",
        majorRelic: relicGangwonRadio,
        cutsceneImage: "cutscene_gangwon_coast",
        nodes: [
            NodeSpec("강릉경찰서", .facility, facility: "경찰서"),
            NodeSpec("강릉역", .station, metro: true),
            NodeSpec("경포대", .landmark),
            NodeSpec("안목 커피거리", .facility, facility: "식당"),
            NodeSpec("초당순두부 마을", .facility, facility: "전통시장"),
            NodeSpec("주문진항", .gate, metro: true),
            NodeSpec("오죽헌", .landmark, metro: true),
            NodeSpec("정동진 입구", .junction),
            NodeSpec("강릉 중앙시장", .junction),
            NodeSpec("강릉IC", .gate),
            NodeSpec("송정 해변길", .gate, metro: true),
            NodeSpec("헌화로 절벽 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.46),
            (0.52, 0.46),
            (0.56, 0.26),
            (0.72, 0.52),
            (0.62, 0.34),
            (0.46, 0.16),
            (0.44, 0.28),
            (0.82, 0.82),
            (0.48, 0.54),
            (0.34, 0.48),
            (0.68, 0.42),
            (0.86, 0.76)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "강릉 KTX 해안선",
        mainRoadLabel: "경강로·해안로",
        relicSpot: (3, "커피거리 테이프함", "안목 방파제가 보이는 2층 창가 아래, 에스프레소 잔 옆의 메모."),
        spotA: (4, "초당순두부 전표", "동해 간수 냄새 묻은 나무 쟁반 밑의 무전 녹취."),
        spotB: (11, "헌화로 파도 쪽지", "절벽 끝으로 불어오는 동풍 속에 숨겨 둔 속초 좌표."),
        openingPolice: "눈보라 속 흰색 트럭! 암전 후 눈을 떠 보니 트럭 기사와 유찬 아빠가 나란히 서 있다!",
        openingThief: "형사님, 저희 애 오늘 하교 좀 부탁드려요! ……두 분 다 잡아야 제가 시간이 돼요!",
        twistLine: "트럭은 진작 멈춰 있었다 — 밤샘 잠복을 마친 한태수가 서서 졸았을 뿐!",
        winLine: "주말 부부 검거 완료! 근데 유찬이랑 봄이 하교 픽업 시간이 15분 남았다!",
        loseLine: "주문진항 붉은 등대 너머로 흰색 트럭이 유유히 주말 데이트를 떠났다.",
        cookieLine: "테이프 라벨의 바닷가 이름: '속초 아바이마을 — 옥분 이모네 식당 집기 창고'."
    ),
    policeOpening: [
        beat("gw_gangneung_po1", .narrator, "눈보라 속에서 흰색 트럭이 갑자기 나타났다. 화면 암전. ……한태수가 눈을 뜬다.", .tense, img: "cutscene_gangwon_coast"),
        beat("gw_gangneung_po2", .narrator, "트럭 기사와 유찬 아빠가 나란히 서 있다. 두 사람은 주말에만 만난다는 부부였고, 트럭은 진작 멈춰 있었다. 태수가 서서 졸았다.", .twist, slash: true, img: "cutscene_gangwon_coast"),
        beat("gw_gangneung_po3", .pilgu, "형사님, 저희 애 오늘 하교 좀 부탁드려요.", .normal, img: "cutscene_gangwon_coast"),
        beat("gw_gangneung_po4", .taesu, "두 분을 다 잡아야 제가 시간이 돼요!!", .tense, img: "cutscene_gangwon_coast")
    ],
    thiefOpening: [
        beat("gw_gangneung_to1", .pilgu, "평일엔 각자 일하고 주말에만 트럭에서 만나는 애틋한 부부입니다! 딱 오늘만 픽업 뜁니다!", .tense, img: "cutscene_gangwon_coast"),
        beat("gw_gangneung_to2", .q, "동해안 해안도로와 강릉역 CCTV가 주기적으로 동선을 스캔합니다.", .normal, img: "cutscene_gangwon_coast")
    ],
    policeTwist: [
        beat("gw_gangneung_pt1", .haejin, "한태수 씨, 서서 졸다가 흰 트럭 앞범퍼에 코 박을 뻔했다면서요?", .twist, slash: true, img: "cutscene_gangwon_coast"),
        beat("gw_gangneung_pt2", .taesu, "잠복 수사였습니다! 일단 주말 부부 둘 다 확보하고 애들 하교부터 챙기자!", .tense, img: "cutscene_gangwon_coast")
    ],
    thiefTwist: [
        beat("gw_gangneung_tt1", .pilgu, "여보, 커피 한 잔 마시고 주문진항으로 밟아! 해무 낀 틈에 빠져나가자!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    policeWin: [
        beat("gw_gangneung_pw1", .pilgu, "형사님, 유찬이 태권도 학원은 5시 20분입니다. 도복 챙겨 주세요!", .warm),
        beat("gw_gangneung_pw2", .taesu, "저 지금 범죄자랑 학부모 상담하는 건가요…… 알았으니까 수갑 차고 타세요!", .normal)
    ],
    policeLose: [
        beat("gw_gangneung_pl1", .narrator, "주문진항 붉은 등대 너머로 흰색 트럭이 멀어졌다. 룸미러엔 '유찬이네 초보 강습 15년' 스티커가 반짝였다.", .tense)
    ],
    thiefWin: [
        beat("gw_gangneung_tw1", .pilgu, "형사님, 유찬이 하교 잘 부탁드려요! 초당순두부 기프티콘 보냈어요!", .warm)
    ],
    thiefLose: [
        beat("gw_gangneung_tl1", .taesu, "두 분 다 잡았으니까, 이제 제가 시간 맞춰서 하교시킬 수 있겠네요.", .warm)
    ],
    cookie: [
        beat("gw_gangneung_ck1", .narrator, "흰 트럭 짐칸에서 발견된 옥분 식당 집기 보관증 — 주소: '강원 속초 창고'.", .twist, img: "cutscene_gangwon_coast")
    ])

    public static let gwSokcho: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gw_sokcho",
        index: 56,
        code: "EP.14-3",
        districtName: "강원 속초시",
        districtTag: "속초",
        title: "설악 바람의 갯배 접선",
        subtitle: "줄을 당겨 건너는 아바이마을 갯배, 오징어순대 굽는 냄새 너머로 마지막 신호가 들린다",
        gimmick: .fountainShift,
        gimmickSummary: "속초항·관광시장 차단 주기에 따라 주요 탈출 출구가 전환됩니다!",
        timeOfDay: .day,
        biome: .harborCoast,
        layout: .market,
        stampId: "stamp_gw_sokcho_ojingeo",
        majorRelic: relicGangwonRadio,
        cutsceneImage: "cutscene_gangwon_coast",
        nodes: [
            NodeSpec("속초경찰서", .facility, facility: "경찰서"),
            NodeSpec("속초고속터미널", .station, metro: true),
            NodeSpec("아바이마을 갯배", .landmark),
            NodeSpec("속초 관광수산시장", .facility, facility: "전통시장"),
            NodeSpec("영금정", .landmark),
            NodeSpec("속초해수욕장", .gate, metro: true),
            NodeSpec("설악산 소공원", .gate, metro: true),
            NodeSpec("청초호 광장", .junction),
            NodeSpec("대포항", .facility, facility: "식당"),
            NodeSpec("속초IC", .gate),
            NodeSpec("미시령 관문", .gate, metro: true),
            NodeSpec("울산바위 전망 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.58, 0.34),
            (0.62, 0.60),
            (0.66, 0.46),
            (0.62, 0.40),
            (0.66, 0.28),
            (0.68, 0.56),
            (0.20, 0.56),
            (0.58, 0.50),
            (0.74, 0.72),
            (0.48, 0.66),
            (0.20, 0.28),
            (0.14, 0.44)
        ],
        transitKind: .brt,
        transitLineHex: "#10B981",
        metroLabel: "동해북부 셔틀선",
        mainRoadLabel: "동해대로·미시령로",
        relicSpot: (2, "갯배 로프 암호표", "손으로 끌어당기는 갯배 도르래 옆에 묶인 작은 쇠통."),
        spotA: (3, "오징어순대 전표", "시장 골목 끝에서 오간 속초·원주 직통 주파수 표."),
        spotB: (11, "울산바위 메모", "설악의 거친 바람을 타고 건네받은 대관령 녹음 좌표."),
        openingPolice: "흰 트럭 부부가 옥분 식당 집기를 보관해 둔 속초 창고! 박스마다 수상한 하트 쪽지가 붙었다!",
        openingThief: "창고 물건에 붙은 쪽지 — '학부모 장터로 보내 주세요♡' 구석의 작은 글씨: '예약 대기 3년.'",
        twistLine: "하트 이모티콘을 모든 문장에 붙이는 그 말투 — 다음 용의자는 경기 학부모회 총무!",
        winLine: "동해 최북단 속초에서 하트 쪽지가 붙은 낡은 캠코더 상자를 확보했다.",
        loseLine: "미시령 터널 어둠 속으로 하트 쪽지 붙은 상자가 통째로 사라졌다.",
        cookieLine: "쇠통 속 카세트 인덱스: '강원 원주 — 지워진 3분의 무전 테이프'."
    ),
    policeOpening: [
        beat("gw_sokcho_po1", .narrator, "속초 창고에 보관된 옥분 식당 집기들. 상자마다 똑같은 하트 쪽지가 붙어 있다.", .tense, img: "cutscene_gangwon_coast"),
        beat("gw_sokcho_po2", .taesu, "'학부모 장터로 보내 주세요♡' ……구석에 작은 글씨는 또 뭐야? '예약 대기 3년.'", .twist, slash: true, img: "cutscene_gangwon_coast"),
        beat("gw_sokcho_po3", .haejin, "한태수 씨, 그 하트 말투…… 왠지 불길한데, 당장 갯배부터 막으세요!", .tense, img: "cutscene_gangwon_coast")
    ],
    thiefOpening: [
        beat("gw_sokcho_to1", .pilgu, "여보가 옥분 아주머니 짐을 잘 보관해 줬어요. 이제 학부모 장터로 넘기기만 하면 끝!", .tense, img: "cutscene_gangwon_coast"),
        beat("gw_sokcho_to2", .q, "속초항·관광시장 차단 주기에 따라 주요 탈출 출구가 전환됩니다!", .normal, img: "cutscene_gangwon_coast")
    ],
    policeTwist: [
        beat("gw_sokcho_pt1", .q, "갯배 운항 통제와 함께 출구가 설악산 쪽으로 전환! 상자 하나에 비뚤어진 토끼 귀 스티커가 찍혔습니다!", .twist, slash: true, img: "cutscene_gangwon_coast"),
        beat("gw_sokcho_pt2", .taesu, "옥분 이모가 끄던 그 카메라?! 상자 통째로 압수한다!", .tense, img: "cutscene_gangwon_coast")
    ],
    thiefTwist: [
        beat("gw_sokcho_tt1", .pilgu, "하트 붙인 쪽지는 내가 붙인 게 아닌데! 미시령 터널로 일단 넘기자!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    policeWin: [
        beat("gw_sokcho_pw1", .taesu, "쪽지 확보! '학부모 장터로 보내 주세요♡' ……진짜 하트가 왜 여기 붙었냐고.", .warm),
        beat("gw_sokcho_pw2", .pilgu, "오해하지 마세요 형사님, 그 총무님 원래 모든 문장에 하트 붙이는 분이에요!", .normal)
    ],
    policeLose: [
        beat("gw_sokcho_pl1", .narrator, "미시령 터널 어둠 속으로 붉은 브레이크등과 하트 쪽지 붙은 상자가 사라졌다.", .tense)
    ],
    thiefWin: [
        beat("gw_sokcho_tw1", .pilgu, "상자는 안전하게 경기 장터로 출발했습니다♡ (아 내 말투 옮았네)", .warm)
    ],
    thiefLose: [
        beat("gw_sokcho_tl1", .taesu, "원주에서 무전 테이프만 회수하면, 이 모든 하트 쪽지의 주인도 알겠지.", .warm)
    ],
    cookie: [
        beat("gw_sokcho_ck1", .narrator, "창고 상자 밑바닥의 작은 각인 — '대관령 무전 테이프 원본 · 원주 치악산 중계국'.", .twist, img: "cutscene_gangwon_coast")
    ])

    public static let gwWonju: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gw_wonju",
        index: 57,
        code: "EP.14-FINAL",
        districtName: "강원 원주시",
        districtTag: "원주",
        title: "대관령 무전 테이프",
        subtitle: "강원 피날레 — 치악산 고갯길과 영동·중앙고속도로가 교차하는 밤, 지워진 3분의 육성이 울린다",
        gimmick: .finaleConvoy,
        gimmickSummary: "강원 피날레! 이중 수송차가 원주역과 치악산 관문으로 합류하는 205초 결전!",
        timeOfDay: .nightRain,
        biome: .ruralStation,
        layout: .finale,
        stampId: "stamp_gw_wonju_chueotang",
        majorRelic: relicGangwonRadio,
        cutsceneImage: "cutscene_gangwon_coast",
        nodes: [
            NodeSpec("원주경찰서", .facility, facility: "경찰서"),
            NodeSpec("원주역", .station, metro: true),
            NodeSpec("치악산 입구", .landmark),
            NodeSpec("소금산 그랜드밸리", .landmark),
            NodeSpec("원주 중앙시장", .facility, facility: "전통시장"),
            NodeSpec("미로예술시장", .facility, facility: "식당", metro: true),
            NodeSpec("원주 혁신도시", .gate, metro: true),
            NodeSpec("만종역", .junction),
            NodeSpec("원주IC", .junction),
            NodeSpec("문막IC", .gate),
            NodeSpec("남원주IC", .station, metro: true),
            NodeSpec("비로봉 능선 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.48, 0.48),
            (0.50, 0.58),
            (0.80, 0.40),
            (0.18, 0.44),
            (0.54, 0.42),
            (0.56, 0.46),
            (0.72, 0.56),
            (0.34, 0.48),
            (0.56, 0.32),
            (0.24, 0.52),
            (0.50, 0.70),
            (0.84, 0.28)
        ],
        transitKind: .rail,
        transitLineHex: "#2563EB",
        metroLabel: "경강·중앙선 급행",
        mainRoadLabel: "영동고속·중앙고속",
        relicSpot: (3, "대관령 무전 테이프", "출렁다리 아래 중계함 속에 보관된 90분짜리 원본 카세트."),
        spotA: (4, "추어탕집 영수증", "중앙시장 골목 계산대에 남겨 둔 Q의 육성 메모."),
        spotB: (11, "치악산 정상 쪽지", "수도권 성곽 도시 수원화성으로 향하는 최종 지령."),
        openingPolice: "춘천·강릉·속초를 지나 원주까지 왔다. 잡든 놓치든, 오늘 밤 애들 둘 하교는 내가 책임진다!",
        openingThief: "치악산 밤안개가 고속도로를 감쌌다. 무전 테이프의 지워진 3분, 이제 곧 들린다.",
        twistLine: "교문 앞에서 기다리던 해진 — '당신, 남의 애 데리러 오는 건 처음 보네. 우리 애도 좀 데리러 와.'",
        winLine: "체포 후 태수가 아이 둘을 데리러 갔다. 교문 앞 해진의 시선이 차갑고도 아팠다.",
        loseLine: "탈출을 놓치고도 태수는 아이 둘을 데리러 갔다. 해진의 말 한마디가 가슴에 꽂혔다.",
        cookieLine: "테이프 끝의 종소리와 함께 울린 문자 — '오늘도 그 방에서 만나요♡'."
    ),
    policeOpening: [
        beat("gw_wonju_po1", .narrator, "강원 최종 결전. 치악산 고갯길 위로 지워졌던 3분의 무전 테이프가 모습을 드러낸다.", .tense, img: "cutscene_gangwon_coast"),
        beat("gw_wonju_po2", .taesu, "유찬 아빠! 이 테이프 안에 Q가 남긴 육성이 있다고요. 오늘 꼭 듣고 끝내겠습니다!", .tense, img: "cutscene_gangwon_coast"),
        beat("gw_wonju_po3", .pilgu, "들어도 좋은데, 5시 20분 전에 교문은 꼭 가 주세요!", .normal, img: "cutscene_gangwon_coast")
    ],
    thiefOpening: [
        beat("gw_wonju_to1", .pilgu, "부부 합동 작전 최종장! 원주IC와 문막IC로 갈라지면 태수도 헷갈릴 겁니다.", .tense, img: "cutscene_gangwon_coast"),
        beat("gw_wonju_to2", .q, "강원 피날레! 이중 수송차가 합류하는 205초 결전입니다!", .normal, img: "cutscene_gangwon_coast")
    ],
    policeTwist: [
        beat("gw_wonju_pt1", .q, "원주IC와 문막IC에서 수송차 두 대가 동시에 경광등을 켰습니다! 테이프의 3분 구간이 재생됩니다.", .twist, slash: true, img: "cutscene_gangwon_coast"),
        beat("gw_wonju_pt2", .taesu, "잡든 놓치든, 오늘은 꼭 유찬이랑 봄이 둘 다 데리러 간다!", .tense, img: "cutscene_gangwon_coast")
    ],
    thiefTwist: [
        beat("gw_wonju_tt1", .pilgu, "스키 부츠 신겨 주던 그 따뜻한 손으로 애들 손도 꼭 잡아 줘요, 형사님!", .twist, slash: true, img: "cutscene_gangwon_coast")
    ],
    policeWin: [
        beat("gw_wonju_pw1", .narrator, "체포가 끝난 뒤 한태수는 유찬이와 봄이 두 아이를 데리러 교문 앞으로 뛰어갔다.", .warm),
        beat("gw_wonju_pw2", .haejin, "당신, 남의 애 데리러 오는 건 처음 보네. 우리 애도 좀 데리러 와.", .twist, slash: true)
    ],
    policeLose: [
        beat("gw_wonju_pl1", .narrator, "테이프를 놓친 밤에도 한태수는 아이 둘을 데리러 갔다. 교문 앞엔 해진이 조용히 서 있었다.", .tense),
        beat("gw_wonju_pl2", .haejin, "당신, 남의 애 데리러 오는 건 처음 보네. 우리 애도 좀 데리러 와.", .warm)
    ],
    thiefWin: [
        beat("gw_wonju_tw1", .pilgu, "테이프도 지키고, 아이들 하교도 형사님이 챙겨 주고! 감사합니다!", .warm)
    ],
    thiefLose: [
        beat("gw_wonju_tl1", .bomi, "아빠, 오늘 진짜 나 데리러 왔어? ……근데 왜 유찬이 손도 잡고 있어?", .warm)
    ],
    cookie: [
        beat("gw_wonju_ck1", .miran, "(태수의 휴대폰 알림) '오늘도 그 방에서 만나요♡' — 발신: 경기 학부모회 총무.", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ])

    public static let gangwonChapters: [ChapterDefinition] = [
        gwChuncheon,
        gwGangneung,
        gwSokcho,
        gwWonju
    ]

    // MARK: - 경기도 (5 Chapters, Indices 59–63)

    public static let ggSuwon: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gg_suwon",
        index: 58,
        code: "EP.15-1",
        districtName: "경기 수원시",
        districtTag: "수원",
        title: "화성 행궁의 성곽 배수로",
        subtitle: "장안문과 팔달문을 감싸는 황금빛 성곽 야경, 배수로 도면 한 장이 수도권 전체를 연다",
        gimmick: .hanokCrowd,
        gimmickSummary: "행궁동·통닭거리 야간 인파가 골목을 늦추고 목격 제보가 잦아집니다.",
        timeOfDay: .nightRain,
        biome: .historicMarket,
        layout: .market,
        stampId: "stamp_gg_suwon_galbi",
        majorRelic: relicGyeonggiGateMap,
        cutsceneImage: "cutscene_suwon_hwaseong",
        nodes: [
            NodeSpec("경기남부경찰청", .facility, facility: "경찰서"),
            NodeSpec("수원역", .station, metro: true),
            NodeSpec("수원화성 팔달문", .landmark),
            NodeSpec("화성행궁", .landmark),
            NodeSpec("수원 남문시장", .facility, facility: "전통시장"),
            NodeSpec("왕갈비 골목", .facility, facility: "식당", metro: true),
            NodeSpec("장안문", .gate, metro: true),
            NodeSpec("광교호수공원", .junction),
            NodeSpec("인계동 광장", .junction),
            NodeSpec("동수원IC", .gate),
            NodeSpec("수원터미널", .gate, metro: true),
            NodeSpec("방화수류정 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.48, 0.30),
            (0.34, 0.52),
            (0.46, 0.48),
            (0.44, 0.42),
            (0.48, 0.52),
            (0.54, 0.48),
            (0.44, 0.32),
            (0.76, 0.40),
            (0.56, 0.56),
            (0.68, 0.46),
            (0.44, 0.74),
            (0.52, 0.34)
        ],
        transitKind: .subway,
        transitLineHex: "#F5A200",
        metroLabel: "수인분당·1호선",
        mainRoadLabel: "정조로·경수대로",
        relicSpot: (3, "행궁 성곽 탁본", "화성행궁 후원 돌계단 아래 숨겨진 배수로 초기 스케치."),
        spotA: (5, "왕갈비집 영수증", "뜨거운 숯불 연기 사이에서 건네받은 성곽 열쇠."),
        spotB: (11, "방화수류정 달빛 메모", "용연 물빛 위에 반사된 성남 모란시장의 암호."),
        openingPolice: "봄이가 중학생이 된 해. 용의자는 밤마다 '오늘도 그 방에서 만나요♡' 문자 보내던 학부모 총무!",
        openingThief: "해진 씨가 오해하셨나 봐요♡ 그 방은 온라인 중고거래 채팅방이에요♡",
        twistLine: "모든 문장 끝에 하트를 붙이는 총무의 말버릇 — 해진은 이미 문자를 다 읽었다!",
        winLine: "성곽 아래에서 중고거래방 오해는 풀렸다. 그런데 해진의 표정은 더 차가웠다.",
        loseLine: "광교호수공원 어둠 속으로 하트 가득한 채팅 알림만 딩동 울렸다.",
        cookieLine: "익명의 협박문이 도착했다. 맨 끝 글자는 — '혼자 오세요♡'."
    ),
    policeOpening: [
        beat("gg_suwon_po1", .narrator, "봄이가 중학생이 된 해. 학부모 중고 장터에서 자선 바자회 판매금이 사라졌다.", .tense, img: "cutscene_suwon_hwaseong"),
        beat("gg_suwon_po2", .miran, "(밤마다 온 문자) '아버님, 오늘도 그 방에서 만나요♡'", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("gg_suwon_po3", .taesu, "아, 여보! 그 방은 온라인 중고거래 채팅방이야! 진짜로!", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefOpening: [
        beat("gg_suwon_to1", .miran, "저 모든 문장에 하트 붙이는 게 습관인걸요♡ 바자회 정산표는 팔달문 뒤쪽에 숨겼어요♡", .tense, img: "cutscene_suwon_hwaseong"),
        beat("gg_suwon_to2", .q, "행궁동·통닭거리 야간 인파가 골목을 늦추고 목격 제보가 잦아집니다.", .normal, img: "cutscene_suwon_hwaseong")
    ],
    policeTwist: [
        beat("gg_suwon_pt1", .haejin, "한태수 씨, 저 그 문자 이미 다 읽었어요. 중고거래방인 거 알아요.", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("gg_suwon_pt2", .taesu, "어? 그럼 다행이네! ……근데 왜 표정이 더 무서워?", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefTwist: [
        beat("gg_suwon_tt1", .miran, "행궁 야간 개장 인파가 몰린다♡ 장안문 쪽으로 톡 보내 놓고 빠져야지♡", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ],
    policeWin: [
        beat("gg_suwon_pw1", .taesu, "총무님, 오해 다 풀렸습니다! 다음부턴 하트 대신 마침표 써 주세요!", .warm),
        beat("gg_suwon_pw2", .miran, "네, 조심할게요♡ (또 붙였네♡)", .normal)
    ],
    policeLose: [
        beat("gg_suwon_pl1", .narrator, "광교호수공원 산책로 너머로 그림자가 사라지고, 단톡방엔 '내일도 화이팅해요♡' 알림만 떴다.", .tense)
    ],
    thiefWin: [
        beat("gg_suwon_tw1", .miran, "아버님, 부인님께 중고거래방 설명 잘 드리세요♡", .warm)
    ],
    thiefLose: [
        beat("gg_suwon_tl1", .haejin, "성남으로 가세요. 제가 거기서 드릴 서류가 있어요.", .tense)
    ],
    cookie: [
        beat("gg_suwon_ck1", .narrator, "새로 도착한 익명의 협박문. 맨 마지막에 선명하게 찍힌 다섯 글자 — '혼자 오세요♡'.", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ])

    public static let ggSeongnam: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gg_seongnam",
        index: 59,
        code: "EP.15-2",
        districtName: "경기 성남시",
        districtTag: "성남",
        title: "모란 오일장의 유리 탑",
        subtitle: "북적이는 전통시장 골목과 빛나는 판교 유리 빌딩 숲 사이, 두 세계를 가르는 데이터 추격전",
        gimmick: .dualWaybill,
        gimmickSummary: "모란시장 화물과 판교 서버실 반출표, 두 개의 운송장이 동시에 뜹니다!",
        timeOfDay: .day,
        biome: .metroDowntown,
        layout: .grid,
        stampId: "stamp_gg_seongnam_kalguksu",
        majorRelic: relicGyeonggiGateMap,
        cutsceneImage: "cutscene_suwon_hwaseong",
        nodes: [
            NodeSpec("성남수정경찰서", .facility, facility: "경찰서"),
            NodeSpec("모란역", .station, metro: true),
            NodeSpec("모란민속오일장", .facility, facility: "전통시장"),
            NodeSpec("판교테크노밸리", .landmark),
            NodeSpec("정자동 카페거리", .facility, facility: "식당"),
            NodeSpec("판교역", .station, metro: true),
            NodeSpec("탄천 자전거길", .gate, metro: true),
            NodeSpec("분당 중앙공원", .junction),
            NodeSpec("야탑 광장", .junction),
            NodeSpec("성남IC", .gate),
            NodeSpec("서현역", .gate, metro: true),
            NodeSpec("남한산성 성곽 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.24),
            (0.44, 0.34),
            (0.40, 0.36),
            (0.32, 0.56),
            (0.40, 0.76),
            (0.40, 0.60),
            (0.50, 0.54),
            (0.54, 0.66),
            (0.56, 0.46),
            (0.58, 0.38),
            (0.50, 0.60),
            (0.78, 0.20)
        ],
        transitKind: .subway,
        transitLineHex: "#D4003B",
        metroLabel: "신분당·수인분당선",
        mainRoadLabel: "분당내곡·성남대로",
        relicSpot: (3, "판교 서버 백업칩", "유리 빌딩 지하 3층 공조실에 붙어 있던 암호화 도면 사본."),
        spotA: (2, "모란 칼국수 전표", "시장 오일장 국숫집 그릇 밑에서 나온 이중 운송장."),
        spotB: (11, "남한산성 수어장대 메모", "수도권 남부를 내려다보며 남긴 고양 호수공원의 좌표."),
        openingPolice: "익명 협박문의 '혼자 오세요♡' 덕분에 범행 증거가 잡혔다! 웃으며 돌아온 태수 앞에 해진이 섰다.",
        openingThief: "유리 빌딩에 비친 내 그림자도 하트♡. 하지만 진짜 균열은 이 부부의 식탁 위에 있었다.",
        twistLine: "해진의 한마디 — '당신이 어디 있는지는 알아. 우리가 언제 못 만났는지 당신만 몰라.'",
        winLine: "사건은 해결돼 가는데, 두 사람 사이의 시간은 되돌릴 수 없었다.",
        loseLine: "신분당선 급행열차가 닫히며 해진의 손에서 얇은 서류 봉투가 스쳤다.",
        cookieLine: "고양시 식탁 위에 놓인 봉투 — 3년 치 결혼기념일 식당 예약권과 이혼 서류."
    ),
    policeOpening: [
        beat("gg_seongnam_po1", .taesu, "잡았다! 익명의 협박문 마지막에 '혼자 오세요♡' 찍혀 있었어! 말버릇 때문에 들킨 거지!", .warm, img: "cutscene_suwon_hwaseong"),
        beat("gg_seongnam_po2", .haejin, "……하하. 오해 풀려서 다행이네요, 한태수 씨.", .normal, img: "cutscene_suwon_hwaseong"),
        beat("gg_seongnam_po3", .narrator, "웃음이 멎었다. 해진의 눈빛은 판교의 유리 탑보다 차가웠다.", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefOpening: [
        beat("gg_seongnam_to1", .miran, "아차, 협박문에 습관처럼 하트를 붙여 버렸네요♡ 모란시장과 판교, 두 군데로 시선 분산해요♡", .tense, img: "cutscene_suwon_hwaseong"),
        beat("gg_seongnam_to2", .q, "모란시장 화물과 판교 서버실 반출표, 두 개의 운송장이 동시에 뜹니다.", .normal, img: "cutscene_suwon_hwaseong")
    ],
    policeTwist: [
        beat("gg_seongnam_pt1", .haejin, "당신이 어디 있는지는 알아. 우리가 언제 못 만났는지 당신만 몰라.", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("gg_seongnam_pt2", .taesu, "해진아…… 잠깐, 이 백업칩만 넘기고 바로 얘기하자.", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefTwist: [
        beat("gg_seongnam_tt1", .miran, "두 분 분위기 너무 살벌해서 저까지 조용히 도망칠게요…", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ],
    policeWin: [
        beat("gg_seongnam_pw1", .taesu, "해진아, 미안해. 진짜로 바빴어. 이번 주말엔 꼭 시간 낼게.", .tense),
        beat("gg_seongnam_pw2", .haejin, "그 말, 지난 3년 동안 몇 번 들었는지 세어 본 적 있어요?", .normal)
    ],
    policeLose: [
        beat("gg_seongnam_pl1", .narrator, "신분당선 문 닫힘 벨이 울렸다. 한태수는 잡은 것보다 놓친 게 더 많다는 걸 뒤늦게 알았다.", .tense)
    ],
    thiefWin: [
        beat("gg_seongnam_tw1", .miran, "백업칩은 무사합니다. 근데 두 분…… 제발 대화 좀 하세요.", .warm)
    ],
    thiefLose: [
        beat("gg_seongnam_tl1", .haejin, "집에 와요. 식탁 위에 꺼내 둔 게 있어요.", .tense)
    ],
    cookie: [
        beat("gg_seongnam_ck1", .narrator, "식탁 위엔 날짜만 세 번 고쳐 쓴 결혼기념일 식당 예약권과, 하얀 서류 봉투 하나가 놓여 있었다.", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ])

    public static let ggGoyang: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gg_goyang",
        index: 60,
        code: "EP.15-3",
        districtName: "경기 고양시",
        districtTag: "고양",
        title: "호수공원의 야간 페달",
        subtitle: "반짝이는 일산호수공원 수면과 킨텍스 대로, 시원한 열무국수 그릇 밑에 숨긴 북부 노선도",
        gimmick: .cctvSweep,
        gimmickSummary: "중앙로와 자유로 CCTV가 주기적으로 북부 도주로를 스캔합니다.",
        timeOfDay: .nightRain,
        biome: .metroDowntown,
        layout: .harbor,
        stampId: "stamp_gg_goyang_yeolmu",
        majorRelic: relicGyeonggiGateMap,
        cutsceneImage: "cutscene_suwon_hwaseong",
        nodes: [
            NodeSpec("경기북부경찰청", .facility, facility: "경찰서"),
            NodeSpec("대곡역", .station, metro: true),
            NodeSpec("일산호수공원", .landmark),
            NodeSpec("킨텍스", .landmark),
            NodeSpec("원당시장", .facility, facility: "전통시장"),
            NodeSpec("라페스타", .facility, facility: "식당", metro: true),
            NodeSpec("행주산성 입구", .gate, metro: true),
            NodeSpec("화정 광장", .junction),
            NodeSpec("정발산역", .junction),
            NodeSpec("자유로 진입", .gate),
            NodeSpec("일산IC", .gate, metro: true),
            NodeSpec("행주대교 전망 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.68, 0.46),
            (0.46, 0.54),
            (0.30, 0.44),
            (0.18, 0.42),
            (0.62, 0.36),
            (0.36, 0.42),
            (0.56, 0.78),
            (0.52, 0.44),
            (0.38, 0.38),
            (0.20, 0.62),
            (0.36, 0.58),
            (0.60, 0.84)
        ],
        transitKind: .subway,
        transitLineHex: "#EF7C1C",
        metroLabel: "GTX·3호선 급행",
        mainRoadLabel: "자유로·중앙로",
        relicSpot: (2, "호수공원 잠수함 표식", "달맞이섬 나무 다리 밑 방수 주머니 속의 북부 도로 지도."),
        spotA: (5, "열무국수집 전표", "라페스타 야간 골목 테이블 아래 붙어 있던 메모."),
        spotB: (11, "행주산성 강변 쪽지", "한강 건너 용인과 파주로 뻗어 나가는 마지막 연결선."),
        openingPolice: "3년 치 결혼기념일 예약권 옆에 놓인 이혼 서류. '나 바람 안 피웠다니까.'",
        openingThief: "'알아. 차라리 그랬으면 당신이 쉬는 날이 하루는 있었다는 거잖아.'",
        twistLine: "일산호수공원의 분수가 멈췄다. 세 번의 잠복과 세 번의 빈 식탁, 그게 이혼의 이유였다.",
        winLine: "북부 도로는 봉쇄했지만, 식탁 위의 이혼 서류는 접히지 않았다.",
        loseLine: "자유로 가로등 터널 너머로 모든 변명이 눈부시게 사라졌다.",
        cookieLine: "서류 옆에 꽂힌 중고거래 사진 한 장 — 손잡이에 토끼 귀가 붙은 캠코더."
    ),
    policeOpening: [
        beat("gg_goyang_po1", .narrator, "일산호수공원의 밤비. 3년 동안 날짜만 바꿔 쓴 결혼기념일 예약권과 이혼 서류가 나란히 놓였다.", .tense, img: "cutscene_suwon_hwaseong"),
        beat("gg_goyang_po2", .taesu, "나 바람 안 피웠다니까.", .tense, img: "cutscene_suwon_hwaseong"),
        beat("gg_goyang_po3", .haejin, "알아. 차라리 그랬으면 당신이 쉬는 날이 하루는 있었다는 거잖아.", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ],
    thiefOpening: [
        beat("gg_goyang_to1", .haejin, "당신한테 잡히든 놓치든 상관없어. 오늘은 그냥, 더는 안 기다릴 거야.", .tense, img: "cutscene_suwon_hwaseong"),
        beat("gg_goyang_to2", .q, "중앙로와 자유로 CCTV가 주기적으로 북부 도주로를 스캔합니다.", .normal, img: "cutscene_suwon_hwaseong")
    ],
    policeTwist: [
        beat("gg_goyang_pt1", .narrator, "일산호수공원 음악분수가 멎었다. 사방이 고요했다. 현악기가 세 번 울렸다.", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("gg_goyang_pt2", .taesu, "해진아…… 내가 잘못했어. 진짜로, 단 한 번만 더…", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefTwist: [
        beat("gg_goyang_tt1", .haejin, "3년 치 예약권, 매년 날짜만 고쳐 쓰다 지쳤어. 이제 자유로 끝까지 갈래.", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ],
    policeWin: [
        beat("gg_goyang_pw1", .haejin, "그래, 북부 지도는 찾았네. ……이혼 서류는 파주 끝나고 사인해요.", .normal),
        beat("gg_goyang_pw2", .taesu, "……알았어. 그날까지는 놓지 않을게.", .tense)
    ],
    policeLose: [
        beat("gg_goyang_pl1", .narrator, "자유로의 끝없는 가로등 터널 너머로 미등이 눈부시게 사라졌다. 손엔 빈 예약권 세 장만 남았다.", .tense)
    ],
    thiefWin: [
        beat("gg_goyang_tw1", .haejin, "잘 있어요, 한태수 씨. 나도 이제 쉬는 날 좀 가져야죠.", .warm)
    ],
    thiefLose: [
        beat("gg_goyang_tl1", .taesu, "미안해. 정말로…… 미안해.", .tense)
    ],
    cookie: [
        beat("gg_goyang_ck1", .narrator, "단톡방에 올라온 마지막 중고 판매 물건 — 낡은 캠코더. 손잡이에 비뚤어진 토끼 귀 스티커가 남아 있다.", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ])

    public static let ggYongin: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gg_yongin",
        index: 61,
        code: "EP.15-4",
        districtName: "경기 용인시",
        districtTag: "용인",
        title: "신갈 나들목의 비상등",
        subtitle: "야간 고속도로 분기점과 백암순대 골목, 정체된 트럭 행렬 사이에서 빈 차 한 대가 미끼로 뜬다",
        gimmick: .festivalJam,
        gimmickSummary: "신갈JC·영동선 정체로 도로 이동이 느려지고 빈 차량 미끼가 섞입니다.",
        timeOfDay: .nightRain,
        biome: .industrialHighway,
        layout: .grid,
        stampId: "stamp_gg_yongin_sundae",
        majorRelic: relicGyeonggiGateMap,
        cutsceneImage: "cutscene_suwon_hwaseong",
        nodes: [
            NodeSpec("용인동부경찰서", .facility, facility: "경찰서"),
            NodeSpec("기흥역", .station, metro: true),
            NodeSpec("에버랜드 입구", .landmark),
            NodeSpec("한국민속촌", .landmark),
            NodeSpec("용인중앙시장", .facility, facility: "전통시장"),
            NodeSpec("백암순대 거리", .facility, facility: "식당", metro: true),
            NodeSpec("신갈JC", .gate, metro: true),
            NodeSpec("수지구청 광장", .junction),
            NodeSpec("동백 호수공원", .junction),
            NodeSpec("용인IC", .gate),
            NodeSpec("죽전휴게소", .gate, metro: true),
            NodeSpec("석성산 정상 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.62, 0.52),
            (0.30, 0.42),
            (0.78, 0.46),
            (0.36, 0.62),
            (0.66, 0.56),
            (0.80, 0.78),
            (0.24, 0.50),
            (0.20, 0.22),
            (0.48, 0.46),
            (0.60, 0.46),
            (0.28, 0.32),
            (0.56, 0.42)
        ],
        transitKind: .subway,
        transitLineHex: "#509F22",
        metroLabel: "에버라인·분당선",
        mainRoadLabel: "경부·영동고속도로",
        relicSpot: (3, "민속촌 비밀 장부", "옛 관아 마루 밑에 숨겨 둔 수도권 종착지 파주 통행증."),
        spotA: (5, "백암순대 영수증", "뜨거운 국밥 김 사이로 전해진 나들목 우회 번호."),
        spotB: (11, "석성산 야경 쪽지", "수원·성남·고양을 한 줄로 잇는 최종 파주 좌표."),
        openingPolice: "총무가 마지막으로 판 물건 — 식당 집기에 섞여 있던 토끼 귀 캠코더! 구매자는 나미란이었다!",
        openingThief: "'산 분이 꼭 테이프까지 달래요♡' 채팅방 사진 속 토끼 귀 스티커가 번쩍였다!",
        twistLine: "이혼 서류를 건넨 해진이 몰래 자기 휴대폰으로 캠코더 사진 한 장만 저장했다!",
        winLine: "혼돈의 고속도로 나들목 용인에서 파주 통행증과 캠코더 거래 기록을 잡았다.",
        loseLine: "죽전휴게소 불빛 뒤로 캠코더 구매자의 차가 안개 속에 사라졌다.",
        cookieLine: "해진이 몰래 저장한 사진 — 토끼 귀 캠코더, 그리고 서울 방송국으로 가는 열쇠."
    ),
    policeOpening: [
        beat("gg_yongin_po1", .miran, "마지막으로 판 물건은 식당 집기에 섞여 있던 캠코더예요♡ 산 분이 꼭 테이프까지 달래요♡", .normal, img: "cutscene_suwon_hwaseong"),
        beat("gg_yongin_po2", .taesu, "확대해 봐! 손잡이에 붙은 비뚤어진 토끼 귀 스티커…… 옥분 이모가 끄던 그 카메라야!", .twist, slash: true, img: "cutscene_daegu_finale"),
        beat("gg_yongin_po3", .taesu, "신갈JC 정체 뚫고 파주 통행증부터 잡아! 구매자가 테이프 틀기 전에!", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefOpening: [
        beat("gg_yongin_to1", .miran, "빈 트럭 세 대에 비상등 켜 뒀어요. 나들목 미로에서 잠시만 숨 고르세요♡", .tense, img: "cutscene_suwon_hwaseong"),
        beat("gg_yongin_to2", .q, "신갈JC·영동선 정체로 도로 이동이 느려지고 빈 차량 미끼가 섞입니다.", .normal, img: "cutscene_suwon_hwaseong")
    ],
    policeTwist: [
        beat("gg_yongin_pt1", .narrator, "이혼 서류를 건넨 해진이 아무도 안 볼 때, 토끼 귀 캠코더 사진 한 장만 자기 휴대폰으로 몰래 보냈다.", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("gg_yongin_pt2", .haejin, "(작게) ……결혼식 날 그 계약서, 아직 버리지 말아야겠어.", .normal, img: "cutscene_suwon_hwaseong")
    ],
    thiefTwist: [
        beat("gg_yongin_tt1", .miran, "비상등 켜진 빈 차들 사이로 빠져나갑니다! 테이프 원본은 꼭 지킬 거예요!", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ],
    policeWin: [
        beat("gg_yongin_pw1", .taesu, "파주 통행증 확보! 나미란 씨, 그 테이프 안에 대체 뭐가 찍혀 있습니까?", .tense),
        beat("gg_yongin_pw2", .miran, "형사님 어린 시절이요. 그리고 두 분 결혼식에서 지워진 장면이요.", .warm)
    ],
    policeLose: [
        beat("gg_yongin_pl1", .narrator, "죽전휴게소 불빛 뒤로 돌아 들어간 검은 차량이 토끼 귀 캠코더를 싣고 안개 속에 사라졌다.", .tense)
    ],
    thiefWin: [
        beat("gg_yongin_tw1", .miran, "테이프 원본은 잘 챙겼어요♡ 파주 임진각에서 봐요!", .warm)
    ],
    thiefLose: [
        beat("gg_yongin_tl1", .taesu, "해진아, 이제 진짜 마지막 도시 파주야. 거기서 서명할게.", .tense)
    ],
    cookie: [
        beat("gg_yongin_ck1", .narrator, "해진의 휴대폰 갤러리에 조용히 저장된 한 장 — 비뚤어진 토끼 귀 스티커가 붙은 캠코더.", .twist, img: "cutscene_suwon_hwaseong")
    ])

    public static let ggPaju: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "gg_paju",
        index: 62,
        code: "EP.15-FINAL",
        districtName: "경기 파주시",
        districtTag: "파주",
        title: "임진각 안개의 비밀도면",
        subtitle: "경기 피날레 — 출판도시 서고와 임진각 자유의 다리 앞에서 수도권 비밀도면이 완성된다",
        gimmick: .finaleConvoy,
        gimmickSummary: "경기 피날레! 이중 수송차가 자유로와 임진각으로 합류하는 205초 결전!",
        timeOfDay: .dawn,
        biome: .ruralStation,
        layout: .finale,
        stampId: "stamp_gg_paju_dubu",
        majorRelic: relicGyeonggiGateMap,
        cutsceneImage: "cutscene_suwon_hwaseong",
        nodes: [
            NodeSpec("파주경찰서", .facility, facility: "경찰서"),
            NodeSpec("문산역", .station, metro: true),
            NodeSpec("임진각 평화누리", .landmark),
            NodeSpec("파주 출판도시", .landmark),
            NodeSpec("금촌 통일시장", .facility, facility: "전통시장"),
            NodeSpec("헤이리 예술마을", .facility, facility: "식당", metro: true),
            NodeSpec("자유의 다리", .gate, metro: true),
            NodeSpec("마장호수 출렁다리", .junction),
            NodeSpec("운정신도시 광장", .junction),
            NodeSpec("자유로 끝", .gate),
            NodeSpec("금촌역", .station, metro: true),
            NodeSpec("오두산 통일전망대 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.46, 0.48),
            (0.54, 0.28),
            (0.46, 0.16),
            (0.22, 0.68),
            (0.48, 0.52),
            (0.26, 0.46),
            (0.42, 0.20),
            (0.78, 0.52),
            (0.48, 0.72),
            (0.26, 0.78),
            (0.50, 0.56),
            (0.20, 0.58)
        ],
        transitKind: .subway,
        transitLineHex: "#77C4A3",
        metroLabel: "경의중앙·GTX선",
        mainRoadLabel: "자유로·통일로",
        relicSpot: (2, "수원화성 비밀도면", "임진각 바람개비 언덕 아래, 강철 통에 봉인된 수도권 최종 청사진."),
        spotA: (3, "출판도시 책갈피", "수만 권의 책 사이에 끼워 둔 제주행 항공권 사본."),
        spotB: (11, "오두산 전망대 메모", "최남단 섬, 현무암 나침반이 기다리는 마지막 바다의 이름."),
        openingPolice: "수원·성남·고양·용인을 뚫고 마침내 파주 임진각이다. 오늘 이 사건과 결혼, 둘 다 마침표를 찍는다.",
        openingThief: "바람개비가 미친 듯이 돈다. 잡히면 '잡혔어요♡', 도망치면 '먼저 갈게요♡'!",
        twistLine: "자유의 다리 앞에서 한태수가 결국 이혼 서류에 서명했다 — 그리고 두 사람의 휴대폰이 동시에 울렸다!",
        winLine: "'잡혔어요♡' — 수도권 비밀도면은 되찾았지만, 이혼 서류엔 서명이 남았다.",
        loseLine: "'먼저 갈게요♡' — 새벽 안개 속에서 태수가 조용히 이혼 서류에 도장을 찍었다.",
        cookieLine: "딸 봄이가 두 사람에게 각각 보낸 문자 — '제주행 예약 완료. 취소 수수료 100%.'"
    ),
    policeOpening: [
        beat("gg_paju_po1", .narrator, "경기 피날레. 임진각 평화누리의 바람개비가 새벽 안개를 가르며 돈다.", .tense, img: "cutscene_suwon_hwaseong"),
        beat("gg_paju_po2", .taesu, "수원화성 비밀도면, 오늘 여기서 마무리한다. 더 이상 올라갈 북쪽도 없어.", .tense, img: "cutscene_suwon_hwaseong"),
        beat("gg_paju_po3", .miran, "이중 수송차 출발합니다♡ 잡히면 '잡혔어요♡' 보내 드릴게요♡", .normal, img: "cutscene_suwon_hwaseong")
    ],
    thiefOpening: [
        beat("gg_paju_to1", .miran, "자유의 다리와 자유로 끝자락, 둘 중 한 곳만 뚫으면 성공이에요♡", .tense, img: "cutscene_suwon_hwaseong"),
        beat("gg_paju_to2", .q, "경기 피날레! 이중 수송차가 합류하는 205초 결전입니다!", .normal, img: "cutscene_suwon_hwaseong")
    ],
    policeTwist: [
        beat("gg_paju_pt1", .q, "자유의 다리와 자유로 끝에서 두 대의 수송차가 동시에 출발 경적을 울렸습니다!", .twist, slash: true, img: "cutscene_suwon_hwaseong"),
        beat("gg_paju_pt2", .taesu, "끝나고 나면…… 정말로 서명한다, 해진아.", .tense, img: "cutscene_suwon_hwaseong")
    ],
    thiefTwist: [
        beat("gg_paju_tt1", .miran, "두 분이 남남이 돼도 이 도면의 끝은 제주예요♡", .twist, slash: true, img: "cutscene_suwon_hwaseong")
    ],
    policeWin: [
        beat("gg_paju_pw1", .miran, "'잡혔어요♡' 수도권 비밀도면 잘 회수하세요.", .warm),
        beat("gg_paju_pw2", .narrator, "한태수는 떨리는 손으로 이혼 서류에 서명했다. 10초 뒤, 두 사람의 휴대폰이 동시에 울렸다.", .tense)
    ],
    policeLose: [
        beat("gg_paju_pl1", .miran, "'먼저 갈게요♡' 제주에서 봬요.", .warm),
        beat("gg_paju_pl2", .narrator, "새벽 안개가 자유로를 덮은 뒤, 태수는 말없이 이혼 서류에 도장을 찍었다.", .tense)
    ],
    thiefWin: [
        beat("gg_paju_tw1", .miran, "'먼저 갈게요♡' 항공권은 책갈피에 끼워 뒀어요.", .warm)
    ],
    thiefLose: [
        beat("gg_paju_tl1", .bomi, "(문자 도착) 아빠, 엄마. 내일 아침 비행기 표 예매했어.", .warm)
    ],
    cookie: [
        beat("gg_paju_ck1", .bomi, "[딸 한봄] 아빠, 엄마 각각 제주행 예약 완료! 취소 수수료 100%라 무조건 가야 돼.", .twist, slash: true, img: "cutscene_jeju_basalt")
    ])

    public static let gyeonggiChapters: [ChapterDefinition] = [
        ggSuwon,
        ggSeongnam,
        ggGoyang,
        ggYongin,
        ggPaju
    ]

    // MARK: - 제주특별자치도 (3 Chapters, Indices 64–66)

    public static let jjJejusi: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "jj_jejusi",
        index: 63,
        code: "EP.16-1",
        districtName: "제주 제주시",
        districtTag: "제주시",
        title: "용두암 검은 파도의 상륙",
        subtitle: "울릉도·독도와 서울을 앞둔 열여섯 번째 밤 — 공항 활주로와 동문시장 야시장 사이, 현무암의 섬에 첫 발이 닿는다",
        gimmick: .delayedFootage,
        gimmickSummary: "거센 제주 해풍과 야간 안개로 CCTV 제보가 3분 지연됩니다.",
        timeOfDay: .nightRain,
        biome: .harborCoast,
        layout: .harbor,
        stampId: "stamp_jj_heukdwaeji",
        majorRelic: relicJejuBasaltCompass,
        cutsceneImage: "cutscene_jeju_basalt",
        nodes: [
            NodeSpec("제주경찰청", .facility, facility: "경찰서"),
            NodeSpec("제주국제공항", .station, metro: true),
            NodeSpec("용두암", .landmark),
            NodeSpec("동문시장 야시장", .facility, facility: "전통시장"),
            NodeSpec("흑돼지 거리", .facility, facility: "식당"),
            NodeSpec("제주연안여객터미널", .gate, metro: true),
            NodeSpec("이호테우 해변", .gate, metro: true),
            NodeSpec("탑동 광장", .junction),
            NodeSpec("신제주 연동", .junction),
            NodeSpec("애월 해안도로", .gate),
            NodeSpec("함덕 서우봉", .gate, metro: true),
            NodeSpec("도두봉 전망대 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.42, 0.44),
            (0.36, 0.30),
            (0.42, 0.22),
            (0.56, 0.30),
            (0.56, 0.22),
            (0.62, 0.20),
            (0.22, 0.36),
            (0.50, 0.24),
            (0.38, 0.38),
            (0.14, 0.52),
            (0.82, 0.24),
            (0.28, 0.26)
        ],
        transitKind: .brt,
        transitLineHex: "#F59E0B",
        metroLabel: "제주 해안급행버스",
        mainRoadLabel: "일주서로·공항로",
        relicSpot: (2, "용두암 나침반 껍질", "검은 바위에 부서지는 파도 옆 돌틈에 끼운 자석 조각."),
        spotA: (3, "동문시장 야시장 표", "불꽃처럼 튀는 흑돼지 불판 옆에 숨긴 서귀포 지도."),
        spotB: (11, "도두봉 활주로 메모", "밤하늘을 가르는 착륙등 아래 적은 마지막 약속."),
        openingPolice: "[46세 · 이혼 직후 제주 화해 여행] 각자 혼자 온 제주 여행. 왕관 쓰고 도주한 여자는 윤해진이었다!",
        openingThief: "기억이…… 전혀 안 나요. 저기요 형사님, 우리 어디서 본 적 있나요?",
        twistLine: "'내가 양육비 이번 달 보냈던가?' — '지난달 것도 사흘 늦었어.' 기억상실 즉시 해제!",
        winLine: "우리가 어쩌다 이래 됐노? ……다 니가 한 짓이야.",
        loseLine: "애월 해안도로 너머로 왕관 쓴 전 부인이 콧노래를 부르며 멀어졌다.",
        cookieLine: "나침반 껍질 안쪽 글귀: '왕관 안쪽을 열어 봐 — 잃어버린 반지가 거기 있다'."
    ),
    policeOpening: [
        beat("jj_jejusi_po1", .narrator, "이혼 도장을 찍은 이듬해. 봄이가 예약해 준 각자의 여행에서 두 사람이 마주쳤다.", .tense, img: "cutscene_jeju_basalt"),
        beat("jj_jejusi_po2", .taesu, "숙소 기념 촬영용 왕관 훔쳐 달아난 범인이…… 윤해진?! 야, 왕관 쓰고 어디 가!", .twist, slash: true, img: "cutscene_jeju_basalt"),
        beat("jj_jejusi_po3", .haejin, "어머, 누구세요? 죄송한데 저 기억을 잃었어요.", .normal, img: "cutscene_jeju_basalt")
    ],
    thiefOpening: [
        beat("jj_jejusi_to1", .haejin, "기억상실 연기 완벽하지? 이 왕관 안쪽에 결혼식 때 잃어버린 내 반지가 박혀 있다고!", .tense, img: "cutscene_jeju_basalt"),
        beat("jj_jejusi_to2", .q, "거센 제주 해풍과 야간 안개로 CCTV 제보가 3분 지연됩니다.", .normal, img: "cutscene_jeju_basalt")
    ],
    policeTwist: [
        beat("jj_jejusi_pt1", .taesu, "(혼잣말) 하…… 내가 양육비 이번 달 보냈던가?", .normal, img: "cutscene_jeju_basalt"),
        beat("jj_jejusi_pt2", .haejin, "지난달 것도 사흘 늦었어.", .twist, slash: true, img: "cutscene_jeju_basalt"),
        beat("jj_jejusi_pt3", .taesu, "기억 다 돌아왔잖아!!", .tense, img: "cutscene_jeju_basalt")
    ],
    thiefTwist: [
        beat("jj_jejusi_tt1", .haejin, "아차, 양육비 얘기 나오면 반사적으로 반응해 버린다니까! 용두암 바닷길로 뛴다!", .twist, slash: true, img: "cutscene_jeju_basalt")
    ],
    policeWin: [
        beat("jj_jejusi_pw1", .taesu, "우리가 어쩌다 이래 됐노?", .warm),
        beat("jj_jejusi_pw2", .haejin, "결혼기념일 세 번 다 놓친 게 누구더라. 서귀포까지 잘 따라와 봐.", .warm)
    ],
    policeLose: [
        beat("jj_jejusi_pl1", .narrator, "애월 해안도로 검은 파도 너머로 왕관 쓴 전 부인이 콧노래를 부르며 멀어졌다. 양육비 독촉 문자만 한 통 도착했다.", .tense)
    ],
    thiefWin: [
        beat("jj_jejusi_tw1", .haejin, "지난달 양육비 사흘 늦은 거, 이자 포함해서 흑돼지 사세요.", .warm)
    ],
    thiefLose: [
        beat("jj_jejusi_tl1", .taesu, "왕관 당장 벗지 마라. 그 안쪽에 뭐 박혀 있는지 나도 봤으니까.", .warm)
    ],
    cookie: [
        beat("jj_jejusi_ck1", .narrator, "왕관 안쪽에서 반짝인 것은 결혼식 때 잃어버린 반지, 그리고 아주 작은 세공 각인 — '明'.", .twist, slash: true, img: "cutscene_jeju_basalt")
    ])

    public static let jjSeogwipo: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "jj_seogwipo",
        index: 64,
        code: "EP.16-2",
        districtName: "제주 서귀포시",
        districtTag: "서귀포",
        title: "천지연 밤폭포의 단서",
        subtitle: "한라봉 향기 번지는 돌담길과 올레시장, 붉은 폭포 소리 너머로 마지막 바늘이 움직인다",
        gimmick: .hanokCrowd,
        gimmickSummary: "올레시장과 이중섭거리 관광객 인파가 이동 속도를 늦추고 제보가 늘어난다.",
        timeOfDay: .dawn,
        biome: .historicMarket,
        layout: .market,
        stampId: "stamp_jj_hallabong",
        majorRelic: relicJejuBasaltCompass,
        cutsceneImage: "cutscene_jeju_basalt",
        nodes: [
            NodeSpec("서귀포경찰서", .facility, facility: "경찰서"),
            NodeSpec("서귀포버스터미널", .station, metro: true),
            NodeSpec("천지연폭포", .landmark),
            NodeSpec("서귀포 올레시장", .facility, facility: "전통시장"),
            NodeSpec("이중섭거리", .facility, facility: "식당"),
            NodeSpec("정방폭포", .landmark, metro: true),
            NodeSpec("중문관광단지", .gate, metro: true),
            NodeSpec("새연교", .junction),
            NodeSpec("쇠소깍", .junction),
            NodeSpec("서귀포항", .gate),
            NodeSpec("성산 진입로", .gate, metro: true),
            NodeSpec("송악산 둘레길 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.54, 0.48),
            (0.44, 0.52),
            (0.50, 0.60),
            (0.58, 0.56),
            (0.58, 0.62),
            (0.64, 0.64),
            (0.26, 0.62),
            (0.52, 0.68),
            (0.74, 0.56),
            (0.56, 0.72),
            (0.84, 0.44),
            (0.16, 0.78)
        ],
        transitKind: .brt,
        transitLineHex: "#F59E0B",
        metroLabel: "서귀포 올레급행",
        mainRoadLabel: "일주동로·중산간로",
        relicSpot: (2, "천지연 바늘 케이스", "물보라에 젖은 현무암 계단 뒤, 나침반의 진짜 자성 바늘."),
        spotA: (3, "한라봉 상자 쪽지", "올레시장 노란 귤 상자 밑에 감춰진 일출봉 시각표."),
        spotB: (11, "송악산 바람 메모", "마라도가 보이는 절벽 끝에서 적은 마지막 만남의 시간."),
        openingPolice: "왕관 안쪽의 결혼반지와 세공 각인 '明'! 해진의 엄마 명자가 만든 작품이었다!",
        openingThief: "'이혼해도 한 번은 같이 여행 가겠지.' 장모님과 손녀 봄이의 완벽한 공조였다!",
        twistLine: "해진이 왕관을 통째로 들고 나온 이유 — 그 반지, 아직도 못 잊었기 때문이다.",
        winLine: "천지연 물보라 속에서 두 사람은 잃어버린 결혼반지와 명자의 속내를 마주했다.",
        loseLine: "쇠소깍 에메랄드 물빛 너머로 해진의 발소리가 성산일출봉으로 향했다.",
        cookieLine: "명자의 음성 메시지: '봄이야, 둘이 같이 오긴 왔냐?'"
    ),
    policeOpening: [
        beat("jj_seogwipo_po1", .narrator, "서귀포 천지연폭포. 왕관 안쪽 결혼반지 옆에 새겨진 한 글자 — '明'.", .tense, img: "cutscene_jeju_basalt"),
        beat("jj_seogwipo_po2", .taesu, "明…… 장모님 명자 어머님 각인?! 분실된 결혼반지를 왕관에 끼워 두신 거야?", .twist, slash: true, img: "cutscene_jeju_basalt"),
        beat("jj_seogwipo_po3", .myeongja, "(음성 메모) 이혼해도 한 번은 같이 여행 가겠지. 애미가 머리 좀 썼다, 사위야.", .warm, img: "cutscene_gyeongju_hanok")
    ],
    thiefOpening: [
        beat("jj_seogwipo_to1", .haejin, "그냥 반지만 빼서 나올 생각이었어. 근데 이 왕관 쓰니까…… 왠지 옛날 생각 나더라.", .warm, img: "cutscene_jeju_basalt"),
        beat("jj_seogwipo_to2", .q, "올레시장과 이중섭거리 관광객 인파가 이동 속도를 늦추고 제보가 늘어납니다.", .normal, img: "cutscene_jeju_basalt")
    ],
    policeTwist: [
        beat("jj_seogwipo_pt1", .haejin, "한태수 씨, 그 반지…… 당신 때문에 잃어버린 게 아니야. 내가 너무 바빠서 빼 뒀다가 놓친 거야.", .twist, slash: true, img: "cutscene_jeju_basalt"),
        beat("jj_seogwipo_pt2", .taesu, "……그래도 성산일출봉까지는 같이 가자. 한 번만, 도둑이랑 형사 말고.", .warm, img: "cutscene_jeju_basalt")
    ],
    thiefTwist: [
        beat("jj_seogwipo_tt1", .haejin, "새연교 조명 깜빡인다! 성산일출봉 첫 해 뜨기 전에 도착해야 해!", .twist, slash: true, img: "cutscene_jeju_basalt")
    ],
    policeWin: [
        beat("jj_seogwipo_pw1", .taesu, "나침반 바늘이랑 반지, 둘 다 찾았다. ……장모님, 감사합니다.", .warm),
        beat("jj_seogwipo_pw2", .haejin, "한라봉 한 봉지 사 주세요. 그럼 성산까지 천천히 걸어갈게요.", .warm)
    ],
    policeLose: [
        beat("jj_seogwipo_pl1", .narrator, "쇠소깍 에메랄드 물빛 너머로 해진의 실루엣이 동쪽 성산으로 사라졌다. 돌담 위엔 한라봉 두 개가 놓여 있었다.", .warm)
    ],
    thiefWin: [
        beat("jj_seogwipo_tw1", .haejin, "반지는 챙겼어. 내일 새벽 05시 20분, 성산일출봉에서 봐.", .warm)
    ],
    thiefLose: [
        beat("jj_seogwipo_tl1", .myeongja, "사위야, 딸 손 놓지 말고 이번엔 앞머리만이라도 제때 알아봐라.", .warm)
    ],
    cookie: [
        beat("jj_seogwipo_ck1", .myeongja, "(통화 연결음) 봄이야, 그 둘이 제주에 같이 오긴 왔냐?", .twist, img: "cutscene_jeju_basalt")
    ])

    public static let jjFinale: ChapterDefinition = withCutscenes(MetroScenarios.makeChapter(
        id: "jj_finale",
        index: 65,
        code: "EP.16-FINAL",
        districtName: "제주 전역",
        districtTag: "제주",
        title: "성산일출봉의 마지막 새벽",
        subtitle: "이혼 직후 마흔여섯의 화해 여행 — 외할머니 명자의 '明' 반지 앞에서 두 사람이 서울의 마지막 밤을 향해 선다",
        gimmick: .finaleConvoy,
        gimmickSummary: "제주 피날레! 이중 수송차가 제주 해안을 도는 205초 결전 — 울릉도·독도 항로의 관문!",
        timeOfDay: .dawn,
        biome: .harborCoast,
        layout: .finale,
        stampId: "stamp_jj_olle_finale",
        majorRelic: relicJejuBasaltCompass,
        cutsceneImage: "cutscene_jeju_basalt",
        nodes: [
            NodeSpec("제주동부경찰서", .facility, facility: "경찰서"),
            NodeSpec("성산포항", .station, metro: true),
            NodeSpec("성산일출봉", .landmark),
            NodeSpec("섭지코지", .landmark),
            NodeSpec("우도 도항선", .gate),
            NodeSpec("제주국제공항", .gate, metro: true),
            NodeSpec("한라산 어리목", .landmark, metro: true),
            NodeSpec("비자림 숲길", .junction),
            NodeSpec("월정리 해변", .junction),
            NodeSpec("중문 해안선", .gate),
            NodeSpec("표선 해수욕장", .station, metro: true),
            NodeSpec("성산 분화구 끝", .landmark, deadEnd: true)
        ],
        customCoords: [
            (0.66, 0.48),
            (0.80, 0.46),
            (0.86, 0.48),
            (0.80, 0.62),
            (0.84, 0.32),
            (0.28, 0.28),
            (0.46, 0.48),
            (0.64, 0.34),
            (0.68, 0.20),
            (0.28, 0.72),
            (0.64, 0.72),
            (0.88, 0.54)
        ],
        transitKind: .ferry,
        transitLineHex: "#0EA5E9",
        metroLabel: "제주 올레 완주선",
        mainRoadLabel: "일주도로·평화로",
        relicSpot: (2, "성산일출봉 현무암 나침반", "첫 햇살이 닿는 분화구 전망대, 바늘이 다시 서울 남산 신호탑을 향해 떤다."),
        spotA: (3, "섭지코지 등대 봉투", "거친 바람을 견디며 지켜 낸 전국 유물 20/20의 마지막 기록."),
        spotB: (11, "서울 방송국 발송장", "반환 주소가 지워진 낡은 택배 전표 — 수신인: 한태수·윤해진."),
        openingPolice: "마흔여섯, 이혼 도장이 마르기도 전에 떠난 제주. 장모님 명자의 '明' 각인이 새겨진 반지를 찾기 위해 마지막 한 번 더 뛴다.",
        openingThief: "남남이 된 줄 알았는데 왜 또 같이 뛰고 있나. 이 왕관과 현무암 나침반을 내려놓으면, 이제 서울로 돌아갈 시간이다.",
        twistLine: "성산일출봉 첫 해가 '明' 각인을 비췄다 — 그리고 나침반 바늘이 북쪽 서울 방송국을 가리켰다!",
        winLine: "둘이 나란히 유실물 확인서를 썼다. 이혼한 두 손 위로 붉은 아침빛이 같은 반지를 비췄다.",
        loseLine: "해진이 왕관을 택배로 돌려보냈다. 폰엔 오래된 첫 데이트 문자와, 서울에서 온 부재중 전화 한 통이 떴다.",
        cookieLine: "봄이: 엄마, 아빠. 서울 방송국에서 온 택배 하나만 같이 열어 봐요."
    ),
    policeOpening: [
        beat("jj_finale_po1", .narrator, "마흔여섯의 새벽. 이혼 도장이 채 마르기도 전에 마주친 두 사람 앞에, 성산일출봉의 마지막 해무가 걷힌다.", .tense, img: "cutscene_jeju_basalt"),
        beat("jj_finale_po2", .taesu, "장모님이 남겨 두신 '明' 각인 반지…… 이번엔 정말 내가 놓치지 않을게, 해진아.", .tense, img: "cutscene_jeju_basalt"),
        beat("jj_finale_po3", .haejin, "마지막까지 경찰 노릇 하나는 끝내주네. 그래, 잡을 수 있으면 잡아 봐. 남남 되기 전 마지막이니까.", .warm, img: "cutscene_jeju_basalt")
    ],
    thiefOpening: [
        beat("jj_finale_to1", .haejin, "외할머니, 아니 엄마가 왕관 속에 숨겨 둔 '明' 반지. 여기까지 왔으면 이제 진짜 주인한테 돌려줘야지.", .warm, img: "cutscene_jeju_basalt"),
        beat("jj_finale_to2", .q, "제주 피날레! 이중 수송차가 해안을 도는 205초 결전입니다. 이 바다가 끝나면 서울입니다.", .normal, img: "cutscene_jeju_basalt")
    ],
    policeTwist: [
        beat("jj_finale_pt1", .narrator, "성산일출봉 너머 첫 해가 수평선을 갈랐다. 왕관 안쪽 '明' 각인이 붉게 빛나자, 현무암 나침반 바늘이 북쪽 — 서울 남산 신호탑을 가리킨다.", .twist, slash: true, img: "cutscene_jeju_basalt"),
        beat("jj_finale_pt2", .taesu, "끝난 게 아니었어…… 해진아, 아직 서울에서 부를 이름이 하나 더 남았어!", .tense, img: "cutscene_jeju_basalt")
    ],
    thiefTwist: [
        beat("jj_finale_tt1", .haejin, "우도 도항선과 제주 공항 양쪽에서 바람이 분다. ……이혼한 사람한테 자꾸 눈 마주치지 마요, 한태수 씨.", .twist, slash: true, img: "cutscene_jeju_basalt")
    ],
    policeWin: [
        beat("jj_finale_pw1", .narrator, "지구대 낡은 책상에 나란히 앉아 유실물 확인서를 썼다. 창밖 아침빛이 외할머니 명자의 '明' 반지와 두 사람의 손을 조용히 비췄다.", .warm, img: "cutscene_jeju_basalt"),
        beat("jj_finale_pw2", .taesu, "……이번 달 양육비, 방금 보냈다. 늦지 않았제?", .warm),
        beat("jj_finale_pw3", .haejin, "응. 이번엔 딱 맞췄네.", .warm)
    ],
    policeLose: [
        beat("jj_finale_pl1", .narrator, "해진이 왕관을 택배로 돌려보냈다. 반지만 낀 손으로 쥔 휴대폰에, 스물다섯 태수가 보냈던 첫 데이트 문자가 아주 오래된 알림처럼 떠올랐다.", .warm, img: "cutscene_jeju_basalt")
    ],
    thiefWin: [
        beat("jj_finale_tw1", .haejin, "왕관은 택배로 보냈어요. 엄마가 새겨 둔 '明' 반지는…… 서울 다녀올 때까지만 좀 더 끼고 있을게요.", .warm, img: "cutscene_jeju_basalt")
    ],
    thiefLose: [
        beat("jj_finale_tl1", .taesu, "나란히 쓴 유실물 확인서, 접지 말고 챙겨 둘게. 여기까지 같이 뛰어 줘서 고마웠어, 윤해진.", .warm)
    ],
    cookie: [
        beat("jj_finale_ck1", .bomi, "(외할머니 명자에게 전화) 둘이 같이 오긴 왔어요. ……지구대로.", .twist, slash: true, img: "cutscene_jeju_basalt"),
        beat("jj_finale_ck2", .narrator, "지구대 문을 나서던 두 사람 앞에 봄이가 낡은 상자 하나를 내려놓는다. 겉면에 선명한 직인 — '서울 방송국 발송'.", .tense, img: "cutscene_jeju_basalt"),
        beat("jj_finale_ck3", .bomi, "엄마, 아빠. 서울 방송국에서 온 택배 하나만 같이 열어 봐요.", .twist, slash: true, img: "cutscene_jeju_basalt")
    ])

    public static let jejuChapters: [ChapterDefinition] = [
        jjJejusi,
        jjSeogwipo,
        jjFinale
    ]

    // MARK: - Unified Export (33 New Chapters, Indices 34–66)

    public static let allNewChapters: [ChapterDefinition] =
        gyeongbukChapters
        + gyeongnamChapters
        + jeonnamChapters
        + jeonbukChapters
        + chungbukChapters
        + chungnamChapters
        + gangwonChapters
        + gyeonggiChapters
        + jejuChapters
}
