import Foundation

public enum DaeguScenarios {
    // MARK: - 6 Major Treasure Relics (True Ending Unlock at 6/6)

    public static let allRelics: [TreasureRelic] = [
        TreasureRelic(
            id: "relic_silver_bird",
            order: 1,
            title: "은색 새 반쪽 목걸이",
            subtitle: "중구 교동 · 옥분이네 뒷문",
            chapterId: "ch01_junggu",
            imageAssetName: "relic_silver_bird",
            policeNote: "현장 감식에서 확보한 은색 목걸이 반쪽. 단면이 오래전 절단되어 있다.",
            thiefNote: "동구가 평생 지니고 다닌 짝 목걸이. 나머지 반쪽은 누구의 목에 있을까.",
            qClue: "첫 번째 조각이 맞물렸다. '교동 05:20' 각인이 원본 영상 시각을 가리킨다."
        ),
        TreasureRelic(
            id: "relic_waybill_71",
            order: 2,
            title: "71번 열차 수하물 운송장",
            subtitle: "동구 동대구역 · 방촌시장",
            chapterId: "ch02_donggu",
            imageAssetName: "relic_waybill_71",
            policeNote: "17번 시장 화물과 번호만 뒤바꾼 위조 수하물 전표. 수령인 서명이 지워졌다.",
            thiefNote: "진짜 화물은 시장이 아니라 열차 플랫폼으로 빠졌다. 누군가 동구를 미끼로 썼다.",
            qClue: "운송장 뒷면 연필 자국: '수성못 마지막 곡이 끝나기 3분 전'."
        ),
        TreasureRelic(
            id: "relic_suseong_key",
            order: 3,
            title: "수성못 보관함 열쇠",
            subtitle: "수성구 · 음악분수 남문",
            chapterId: "ch03_suseong",
            imageAssetName: "relic_suseong_key",
            policeNote: "물방울이 마르지 않은 사물함 열쇠. 번호표 대신 음표 스티커가 붙어 있다.",
            thiefNote: "분수가 멎을 때 열리는 건 남문만이 아니었다. 오래된 녹음 테이프 보관함이 있었다.",
            qClue: "보관함 영수증 발행지는 칠성시장 연탄골목 야간 관제소."
        ),
        TreasureRelic(
            id: "relic_vhs_tape",
            order: 4,
            title: "2초가 잘린 VHS 원본 테이프",
            subtitle: "북구 · 칠성시장 관제실",
            chapterId: "ch04_bukgu",
            imageAssetName: "relic_vhs_tape",
            policeNote: "편집본에 없던 2초. '지원 불러' 뒤에 잘린 진짜 문장이 고스란히 남아 있다.",
            thiefNote: "배후가 가장 두려워한 물건. 이 테이프면 한태수도, 백동구도 함정에서 벗어난다.",
            qClue: "테이프 말미에 찍힌 헤드라이트 번호판이 두류공원 축제 차량과 일치한다."
        ),
        TreasureRelic(
            id: "relic_car_key",
            order: 5,
            title: "빈 차량 스마트키",
            subtitle: "달서·달성 · 두류공원~화원",
            chapterId: "ch05_dalseo",
            imageAssetName: "relic_car_key",
            policeNote: "미끼로 세워 둔 빈 차량의 열쇠. 내비게이션 최근 목적지 9곳이 대구 전역을 잇는다.",
            thiefNote: "브로커의 목소리가 아니다. 운전석 밑에 숨겨진 비상 무전기가 울리고 있다.",
            qClue: "아홉 장의 제보가 모두 한 지점으로 모인다. 이제 마지막 밤을 연다."
        ),
        TreasureRelic(
            id: "relic_rabbit_camera",
            order: 6,
            title: "Q의 토끼 귀 스티커 카메라",
            subtitle: "대구 전역 · 아홉 장의 제보",
            chapterId: "ch06_finale",
            imageAssetName: "relic_rabbit_camera",
            policeNote: "교동 야간 거점 사물함에서 회수된 구형 카메라. 메모리 카드엔 04:40 수송차 사건 직전까지 찍힌 2초 공백의 원본이 들어 있다.",
            thiefNote: "편집으로 두 사람의 시간을 잘라 낸 손은, 늘 프레임 밖에 서 있던 세 번째 공범이었다.",
            qClue: "6/6 유물 회수 완료. 진실 엔딩 — '토끼 귀 스티커의 주인'이 열립니다."
        )
    ]

    public static let trueEndingCutscene: [CutsceneBeat] = [
        CutsceneBeat(
            id: "true_1",
            speaker: .narrator,
            text: "여섯 점의 증거물이 젖은 철제 탁자 위에 나란히 올랐다. 맨 끝엔 낡은 토끼 귀 스티커가 붙은 구형 카메라.",
            mood: .tense,
            cutsceneImageName: "cutscene_daegu_finale"
        ),
        CutsceneBeat(
            id: "true_2",
            speaker: .taesu,
            text: "《이 사진에 아이가 몇 명일까요?》 조회수 1회. 그 비공개 링크, 내한테만 보냈지?",
            mood: .tense,
            cutsceneImageName: "cutscene_daegu_finale"
        ),
        CutsceneBeat(
            id: "true_3",
            speaker: .q,
            text: "한 명 더 있어요. 셔터를 누르는 사람은 늘 프레임에 안 잡히거든요. 이름은 아직 봉인. 전국의 판을 다 걷어내고 남산에서 부르세요.",
            mood: .twist,
            triggerBlackAndWhiteSlash: true,
            cutsceneImageName: "cutscene_daegu_finale"
        ),
        CutsceneBeat(
            id: "true_4",
            speaker: .narrator,
            text: "잘려 나간 2초의 무전 원본이 잡음을 뚫고 흐른다 — \"지원 불러 놓고 혼자 왔다고 거짓말할 순 없잖아요.\"",
            mood: .twist,
            cutsceneImageName: "cutscene_treasure_found"
        ),
        CutsceneBeat(
            id: "true_5",
            speaker: .okbun,
            text: "저 카메라, 옛날부터 내 가게 금고에 있던 거다. 프레임 밖의 그 아이가… 그날 새벽 수송차 번호판까지 다 찍어 뒀어.",
            mood: .tense,
            cutsceneImageName: "cutscene_daegu_finale"
        ),
        CutsceneBeat(
            id: "true_6",
            speaker: .donggu,
            text: "태수야, 빚은 끝났다. 다음 판은 도망자가 아니라 같은 쪽에 서서 깐다.",
            mood: .tense,
            cutsceneImageName: "cutscene_daegu_finale"
        )
    ]

    // MARK: - 6 Daegu Chapters

    public static let allChapters: [ChapterDefinition] = [
        ch01Junggu,
        ch02Donggu,
        ch03Suseong,
        ch04Bukgu,
        ch05Dalseo,
        ch06Finale
    ].map(MapGeographyCatalog.calibrate)

    public static func chapter(id: String) -> ChapterDefinition {
        allChapters.first(where: { $0.id == id }) ?? ch01Junggu
    }

    // CH.01 중구 · 새벽의 한 프레임 (Exact normalized coordinates derived from FacilityMap.png 4800×3320)
    public static let ch01Junggu: ChapterDefinition = {
        let nodes: [MapNode] = [
            MapNode(id: 0,  name: "대구중부경찰서", x: 0.401, y: 0.397, kind: .facility, facilityKind: "경찰서", districtTag: "중구"),
            MapNode(id: 1,  name: "교동",           x: 0.345, y: 0.228, kind: .junction, districtTag: "중구"),
            MapNode(id: 2,  name: "대구역",         x: 0.260, y: 0.162, kind: .station, connectsToMetro: true, districtTag: "중구"),
            MapNode(id: 3,  name: "번개시장",       x: 0.566, y: 0.128, kind: .facility, facilityKind: "전통시장", districtTag: "중구"),
            MapNode(id: 4,  name: "동성로",         x: 0.282, y: 0.398, kind: .landmark, districtTag: "중구"),
            MapNode(id: 5,  name: "동인동",         x: 0.502, y: 0.372, kind: .facility, facilityKind: "편의점", districtTag: "중구"),
            MapNode(id: 6,  name: "2X모텔",         x: 0.766, y: 0.271, kind: .facility, facilityKind: "모텔", isDeadEnd: true, districtTag: "중구"),
            MapNode(id: 7,  name: "주유소",         x: 0.858, y: 0.295, kind: .gate, facilityKind: "주유소", districtTag: "중구"),
            MapNode(id: 8,  name: "카페거리",       x: 0.632, y: 0.513, kind: .facility, facilityKind: "카페", districtTag: "중구"),
            MapNode(id: 9,  name: "KB은행·PC방",    x: 0.415, y: 0.562, kind: .facility, facilityKind: "은행", districtTag: "중구"),
            MapNode(id: 10, name: "옥분이네",       x: 0.242, y: 0.608, kind: .facility, facilityKind: "식당", districtTag: "중구"),
            MapNode(id: 11, name: "더현대 대구",    x: 0.298, y: 0.688, kind: .station, facilityKind: "백화점", connectsToMetro: true, districtTag: "중구"),
            MapNode(id: 12, name: "반월당역",       x: 0.415, y: 0.768, kind: .station, facilityKind: "지하철역", connectsToMetro: true, districtTag: "중구"),
            MapNode(id: 13, name: "경북대병원",     x: 0.812, y: 0.722, kind: .gate, facilityKind: "병원", districtTag: "중구"),
            MapNode(id: 14, name: "그린빌찜질방",   x: 0.352, y: 0.885, kind: .facility, facilityKind: "찜질방", isDeadEnd: true, districtTag: "중구")
        ]

        let edges: [MapEdge] = [
            MapEdge(id: 0,  from: 0,  to: 1,  roadKind: .road,     baseSeconds: 6.5, hasCCTV: true,  label: "교동길"),
            MapEdge(id: 1,  from: 1,  to: 2,  roadKind: .arterial, baseSeconds: 5.5, hasCCTV: true,  label: "태평로"),
            MapEdge(id: 2,  from: 1,  to: 3,  roadKind: .alley,    baseSeconds: 8.5, hasCCTV: false, label: "시장 뒷길"),
            MapEdge(id: 3,  from: 0,  to: 4,  roadKind: .road,     baseSeconds: 5.0, hasCCTV: true,  label: "국채보상로"),
            MapEdge(id: 4,  from: 0,  to: 5,  roadKind: .arterial, baseSeconds: 5.0, hasCCTV: true,  label: "동인로"),
            MapEdge(id: 5,  from: 3,  to: 5,  roadKind: .road,     baseSeconds: 8.0, hasCCTV: false, label: "번개길"),
            MapEdge(id: 6,  from: 3,  to: 6,  roadKind: .road,     baseSeconds: 8.5, hasCCTV: false, label: "북동 골목"),
            MapEdge(id: 7,  from: 5,  to: 6,  roadKind: .road,     baseSeconds: 9.0, hasCCTV: true,  label: "동인현대길"),
            MapEdge(id: 8,  from: 5,  to: 7,  roadKind: .arterial, baseSeconds: 11.5, hasCCTV: true, label: "신천대로 진입"),
            MapEdge(id: 9,  from: 7,  to: 13, roadKind: .highway,  baseSeconds: 12.5, hasCCTV: true, label: "달구벌 동측"),
            MapEdge(id: 10, from: 5,  to: 8,  roadKind: .road,     baseSeconds: 7.0, hasCCTV: false, label: "공평로"),
            MapEdge(id: 11, from: 4,  to: 9,  roadKind: .road,     baseSeconds: 7.5, hasCCTV: true,  label: "중앙대로"),
            MapEdge(id: 12, from: 0,  to: 9,  roadKind: .road,     baseSeconds: 6.5, hasCCTV: false, label: "은행가"),
            MapEdge(id: 13, from: 8,  to: 9,  roadKind: .alley,    baseSeconds: 7.5, hasCCTV: false, label: "삼덕 골목"),
            MapEdge(id: 14, from: 4,  to: 10, roadKind: .alley,    baseSeconds: 7.0, hasCCTV: false, label: "약전골목"),
            MapEdge(id: 15, from: 10, to: 11, roadKind: .alley,    baseSeconds: 4.5, hasCCTV: false, label: "옥분이네 뒷문"),
            MapEdge(id: 16, from: 9,  to: 11, roadKind: .road,     baseSeconds: 6.5, hasCCTV: true,  label: "현대 앞길"),
            MapEdge(id: 17, from: 9,  to: 12, roadKind: .arterial, baseSeconds: 7.5, hasCCTV: true,  label: "반월당 북측"),
            MapEdge(id: 18, from: 11, to: 12, roadKind: .metro,    baseSeconds: 4.5, hasCCTV: true,  label: "지하 환승통로"),
            MapEdge(id: 19, from: 8,  to: 13, roadKind: .arterial, baseSeconds: 9.0, hasCCTV: true,  label: "달구벌대로"),
            MapEdge(id: 20, from: 12, to: 13, roadKind: .arterial, baseSeconds: 11.5, hasCCTV: true, label: "경대병원행"),
            MapEdge(id: 21, from: 12, to: 14, roadKind: .alley,    baseSeconds: 5.5, hasCCTV: false, label: "사우나 골목"),
            MapEdge(id: 22, from: 2,  to: 4,  roadKind: .arterial, baseSeconds: 7.5, hasCCTV: true,  label: "태평남로"),
            MapEdge(id: 23, from: 2,  to: 11, roadKind: .metro,    baseSeconds: 8.5, hasCCTV: true,  label: "1호선 급행")
        ]

        let relic = allRelics[0]
        return MapGeographyCatalog.calibrate(ChapterDefinition(
            id: "ch01_junggu",
            index: 0,
            code: "EP.01-1",
            districtName: "중구",
            title: "새벽 04:40 교동",
            subtitle: "현금 수송차가 증발했다. CCTV에 빈 2초 — 놈은 벌써 골목을 탔다",
            gimmick: .delayedFootage,
            gimmickSummary: "초반 3분 전 지연 영상 제보가 울립니다. 잔상이 아닌 '다음 길목'을 짚으세요.",
            timeOfDay: .dawn,
            mapBaseAsset: "map_ch01_junggu_base",
            mapGlowAsset: "",
            regionPackId: "ch01_junggu",
            biome: .metroDowntown,
            biomeTag: "metroDowntown",
            stampId: "stamp_junggu_gukbap",
            isFreeTrial: true,
            recommendedMinutes: 5,
            nodes: nodes,
            edges: edges,
            metroLoopNodeIds: [2, 11, 12],
            transitKind: .subway,
            transitLineHex: "#D93F5C",
            policeStartNode: 0,
            policeStartNodeSecondary: 9,
            thiefStartNode: 1,
            extractionNodeIds: [7, 13],
            alternateExtractionNodeIds: [10],
            treasureSpots: [
                TreasureSpot(
                    id: "ch01_spot_relic",
                    title: "은색 새 반쪽 목걸이",
                    riddle: "붉은 벽돌이 젖은 약전골목 막다른 뒷문. 수송차 기사들이 밤새 현금을 돌리던 야간 정산소.",
                    nodeId: 10,
                    isMajorRelic: true,
                    relicId: relic.id
                ),
                TreasureSpot(
                    id: "ch01_spot_a",
                    title: "교동 새벽 필름통",
                    riddle: "상인들이 불을 켜는 북동쪽 천막 끝, 맨 첫 줄 가판대 밑.",
                    nodeId: 3,
                    isMajorRelic: false
                ),
                TreasureSpot(
                    id: "ch01_spot_b",
                    title: "반월당 보관함 영수증",
                    riddle: "철길이 꺾이고 환승 바람이 부는 지하 계단 네 번째 기둥.",
                    nodeId: 12,
                    isMajorRelic: false
                )
            ],
            majorRelic: relic,
            policeOpeningCutscene: [
                CutsceneBeat(id: "c1po1", speaker: .narrator, text: "새벽 04:40 · 대구 교동. 현금 수송차 한 대가 흔적도 없이 증발했다.", mood: .tense, cutsceneImageName: "cutscene_ch1_reveal"),
                CutsceneBeat(id: "c1po2", speaker: .q, text: "CCTV가 딱 2초 비었습니다. 조회수 1회짜리 제보 영상, 잘린 문장 뒤에 진짜 출구가 있습니다.", mood: .tense, cutsceneImageName: "cutscene_ch1_reveal"),
                CutsceneBeat(id: "c1po3", speaker: .okbun, text: "수사관이라고 봐주는 거 없다. 이 골목에서 빚진 돈은 피로 정산하는 법이야.", mood: .tense),
                CutsceneBeat(id: "c1po4", speaker: .q, text: "형사님, 이 판엔 영원한 공범도 친구도 없습니다. 용의자와 아는 사이십니까?", mood: .tense),
                CutsceneBeat(id: "c1po5", speaker: .taesu, text: "아니요. 밑장 빼고 빗속으로 담 넘는 놈이요.", mood: .tense)
            ],
            thiefOpeningCutscene: [
                CutsceneBeat(id: "c1to1", speaker: .narrator, text: "04:40 · 교동 뒷골목. 수송차 시동이 꺼지고 2초 뒤, 도시 전체의 사이렌이 울렸다.", mood: .tense, cutsceneImageName: "cutscene_ch1_reveal"),
                CutsceneBeat(id: "c1to2", speaker: .donggu, text: "태수야, 약속대로 뒷문에 섰다. 판 뒤집기 전에 혼자 내려와.", mood: .tense),
                CutsceneBeat(id: "c1to3", speaker: .q, text: "멈춰. 방금 감청된 2초 무전 들어 — \"지원 불러.\" 넌 팔렸다.", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_ch1_reveal")
            ],
            policeTwistCutscene: [
                CutsceneBeat(id: "c1pt1", speaker: .narrator, text: "빗물이 고인 교동 골목 끝. 마지막 운반책이 복면을 벗었다.", mood: .twist),
                CutsceneBeat(id: "c1pt2", speaker: .taesu, text: "…백동구? 죽었다고 보고 올라온 놈이 여기서 현금 가방을 들고 있어?", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_ch1_reveal"),
                CutsceneBeat(id: "c1pt3", speaker: .donggu, text: "돈 냄새 맡고 살아 돌아왔다. 뒷문 봉쇄했으면, 이제 목숨 걸고 밟아 봐.", mood: .tense),
                CutsceneBeat(id: "c1pt4", speaker: .taesu, text: "지원 불러 놓고 혼자 왔다고 거짓말할 순 없잖아. 수갑은 내 손으로 채운다.", mood: .tense),
                CutsceneBeat(id: "c1pt5", speaker: .q, text: "알겠습니다. 이 교신 로그는 지웁니다.", mood: .tense)
            ],
            thiefTwistCutscene: [
                CutsceneBeat(id: "c1tt1", speaker: .narrator, text: "수화기 너머 철컥거리는 장전음. 잘려 온 2초 음성 — \"지원 불러.\"", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_ch1_reveal"),
                CutsceneBeat(id: "c1tt2", speaker: .donggu, text: "골목 양끝이 막혔다. 태수, 네가 진짜 내 등에 칼 꽂은 거냐.", mood: .tense)
            ],
            policeWinCutscene: [
                CutsceneBeat(id: "c1pw1", speaker: .taesu, text: "동구야… 가가 가가? 수송차 털고 내한테까지 밑장 뺀 거냐.", mood: .tense),
                CutsceneBeat(id: "c1pw2", speaker: .donggu, text: "수갑 꽉 조여라. 대신 내 주머니 속 찢긴 사진 조각, 검찰엔 넘기지 마라.", mood: .tense)
            ],
            policeLoseCutscene: [
                CutsceneBeat(id: "c1pl1", speaker: .q, text: "반월당에서 신호가 끊겼습니다. 블랙박스 3분 전 영상은 이미 빈 껍데기였습니다.", mood: .tense),
                CutsceneBeat(id: "c1pl2", speaker: .narrator, text: "그날 밤 대포통장에서 현금 다발 대신 쪽지 한 장이 도착했다 — '다음 판은 부산이다.'", mood: .tense)
            ],
            thiefWinCutscene: [
                CutsceneBeat(id: "c1tw1", speaker: .donggu, text: "뒷문 봉쇄는 뚫었다. 빚 계산은 끝났다, 태수야.", mood: .tense),
                CutsceneBeat(id: "c1tw2", speaker: .narrator, text: "현금 가방 안감에서 찢어진 사진 조각이 떨어졌다. 세 번째 손가락이 프레임 끝에 걸려 있었다.", mood: .twist)
            ],
            thiefLoseCutscene: [
                CutsceneBeat(id: "c1tl1", speaker: .taesu, text: "도망갈 골목은 끝났다, 동구야. 근데… 뒷문 앞 포위망, 진짜 내가 부른 거 맞냐?", mood: .tense)
            ],
            cookieCutscene: [
                CutsceneBeat(id: "c1ck1", speaker: .narrator, text: "형 태식이 보낸 철제 상자. 파란 끈을 왼쪽으로 두 번 감은 매듭 — '한 대리 퇴직금 정산 건'.", mood: .twist),
                CutsceneBeat(id: "c1ck2", speaker: .okbun, text: "가게 금고에 있던 구형 카메라 전원이 나갔다. 비뚤어진 토끼 귀 스티커 아래 붉은 불이 마지막으로 깜빡였다.", mood: .tense)
            ]
        ))
    }()

    // CH.02 동구 · 두 개의 운송장
    public static let ch02Donggu: ChapterDefinition = {
        let nodes: [MapNode] = [
            MapNode(id: 0,  name: "동부경찰서",   x: 0.24, y: 0.28, kind: .facility, facilityKind: "경찰서", districtTag: "동구"),
            MapNode(id: 1,  name: "동대구역",     x: 0.34, y: 0.56, kind: .station, connectsToMetro: true, districtTag: "동구"),
            MapNode(id: 2,  name: "복합환승센터", x: 0.48, y: 0.52, kind: .station, connectsToMetro: true, districtTag: "동구"),
            MapNode(id: 3,  name: "평화시장",     x: 0.22, y: 0.48, kind: .facility, facilityKind: "전통시장", districtTag: "동구"),
            MapNode(id: 4,  name: "신암네거리",   x: 0.16, y: 0.36, kind: .junction, districtTag: "동구"),
            MapNode(id: 5,  name: "금호강교",     x: 0.54, y: 0.30, kind: .junction, districtTag: "동구"),
            MapNode(id: 6,  name: "아양교역",     x: 0.62, y: 0.46, kind: .station, connectsToMetro: true, districtTag: "동구"),
            MapNode(id: 7,  name: "방촌시장",     x: 0.78, y: 0.58, kind: .facility, facilityKind: "전통시장", districtTag: "동구"),
            MapNode(id: 8,  name: "공항로",       x: 0.72, y: 0.24, kind: .gate, districtTag: "동구"),
            MapNode(id: 9,  name: "효목네거리",   x: 0.48, y: 0.74, kind: .junction, districtTag: "동구"),
            MapNode(id: 10, name: "화랑교",       x: 0.84, y: 0.74, kind: .gate, districtTag: "동구"),
            MapNode(id: 11, name: "화물창고",     x: 0.64, y: 0.82, kind: .facility, facilityKind: "은행", isDeadEnd: true, districtTag: "동구")
        ]
        let edges: [MapEdge] = [
            MapEdge(id: 0,  from: 0, to: 4, roadKind: .road,     baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 1,  from: 0, to: 3, roadKind: .road,     baseSeconds: 6.0, hasCCTV: false),
            MapEdge(id: 2,  from: 0, to: 5, roadKind: .arterial, baseSeconds: 9.0, hasCCTV: true),
            MapEdge(id: 3,  from: 4, to: 3, roadKind: .alley,    baseSeconds: 5.0, hasCCTV: false),
            MapEdge(id: 4,  from: 3, to: 1, roadKind: .road,     baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 5,  from: 1, to: 2, roadKind: .metro,    baseSeconds: 4.5, hasCCTV: true),
            MapEdge(id: 6,  from: 2, to: 6, roadKind: .metro,    baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 7,  from: 2, to: 5, roadKind: .arterial, baseSeconds: 7.5, hasCCTV: false),
            MapEdge(id: 8,  from: 5, to: 8, roadKind: .highway,  baseSeconds: 7.5, hasCCTV: true),
            MapEdge(id: 9,  from: 5, to: 6, roadKind: .road,     baseSeconds: 6.0, hasCCTV: false),
            MapEdge(id: 10, from: 6, to: 8, roadKind: .arterial, baseSeconds: 7.5, hasCCTV: true),
            MapEdge(id: 11, from: 6, to: 7, roadKind: .road,     baseSeconds: 7.0, hasCCTV: false),
            MapEdge(id: 12, from: 1, to: 9, roadKind: .arterial, baseSeconds: 7.0, hasCCTV: true),
            MapEdge(id: 13, from: 2, to: 9, roadKind: .road,     baseSeconds: 6.5, hasCCTV: false),
            MapEdge(id: 14, from: 9, to: 11, roadKind: .alley,   baseSeconds: 6.0, hasCCTV: false),
            MapEdge(id: 15, from: 7, to: 10, roadKind: .road,    baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 16, from: 9, to: 7, roadKind: .arterial, baseSeconds: 8.5, hasCCTV: false),
            MapEdge(id: 17, from: 11, to: 10, roadKind: .road,   baseSeconds: 7.5, hasCCTV: false),
            MapEdge(id: 18, from: 1, to: 6, roadKind: .metro,    baseSeconds: 7.0, hasCCTV: true)
        ]
        let relic = allRelics[1]
        return MapGeographyCatalog.calibrate(ChapterDefinition(
            id: "ch02_donggu",
            index: 1,
            code: "EP.01-2",
            districtName: "동구",
            title: "두 개의 운송장",
            subtitle: "17번 시장 화물과 71번 열차 수하물, 진짜는 한 장뿐이다",
            gimmick: .dualWaybill,
            gimmickSummary: "17번·71번 이중 운송장이 동시에 뜹니다. 이동 속도와 승차 대조로 진짜를 가려내세요.",
            timeOfDay: .nightRain,
            mapBaseAsset: "map_ch02_donggu_base",
            mapGlowAsset: "",
            regionPackId: "ch02_donggu",
            biome: .industrialHighway,
            biomeTag: "industrialHighway",
            stampId: "stamp_donggu_chicken",
            isFreeTrial: false,
            recommendedMinutes: 5,
            nodes: nodes,
            edges: edges,
            metroLoopNodeIds: [1, 2, 6],
            transitKind: .subway,
            transitLineHex: "#D93F5C",
            policeStartNode: 0,
            policeStartNodeSecondary: 1,
            thiefStartNode: 3,
            extractionNodeIds: [8, 10],
            alternateExtractionNodeIds: [7],
            treasureSpots: [
                TreasureSpot(
                    id: "ch02_spot_relic",
                    title: "71번 열차 수하물 운송장",
                    riddle: "시장 튀김 냄새가 아니라 기차 경적이 울리는 승강장 너머.",
                    nodeId: 2,
                    isMajorRelic: true,
                    relicId: relic.id
                ),
                TreasureSpot(
                    id: "ch02_spot_a",
                    title: "닭똥집 골목 메모지",
                    riddle: "평화로운 간판 아래 붉은 기름종이에 적힌 숫자 17.",
                    nodeId: 3
                ),
                TreasureSpot(
                    id: "ch02_spot_b",
                    title: "화물창고 적하목록",
                    riddle: "강을 등진 막다른 남쪽 철문, 봉인 테이프 안쪽.",
                    nodeId: 11
                )
            ],
            majorRelic: relic,
            policeOpeningCutscene: [
                CutsceneBeat(id: "c2po1", speaker: .q, text: "방촌시장과 평화시장에서 제보가 동시에 떴습니다. 17번과 71번, 하나는 오래된 목격이에요.", mood: .tense, cutsceneImageName: "cutscene_ch1_reveal"),
                CutsceneBeat(id: "c2po2", speaker: .taesu, text: "닭똥집 봉투가 아니라 열차 시각을 봐야지. 동대구역으로 바로 찢어진다.", mood: .normal)
            ],
            thiefOpeningCutscene: [
                CutsceneBeat(id: "c2to1", speaker: .donggu, text: "운송장 번호 두 개를 뒤바꿔 뒀다. 17번에 시선이 쏠릴 때 71번 열차 쪽으로 빠진다.", mood: .tense, cutsceneImageName: "cutscene_ch1_reveal")
            ],
            policeTwistCutscene: [
                CutsceneBeat(id: "c2pt1", speaker: .taesu, text: "17번 상자는 텅 비었다! 71번 운송장 귀퉁이에… 은색 새 문양이 찍혀 있어.", mood: .twist, triggerBlackAndWhiteSlash: true)
            ],
            thiefTwistCutscene: [
                CutsceneBeat(id: "c2tt1", speaker: .q, text: "동구야, 71번 발송인 필체가 네가 아니야. 파란 끈 두 번 감은 매듭… 낯설지 않아?", mood: .twist, triggerBlackAndWhiteSlash: true)
            ],
            policeWinCutscene: [
                CutsceneBeat(id: "c2pw1", speaker: .taesu, text: "운송장 확보. 누군가 우리 둘의 동선을 억지로 겹쳐 놓고 있다.", mood: .tense)
            ],
            policeLoseCutscene: [
                CutsceneBeat(id: "c2pl1", speaker: .q, text: "공항로로 빠졌습니다. 대신 71번 운송장 뒷면 연필 자국은 확보했어요.", mood: .tense)
            ],
            thiefWinCutscene: [
                CutsceneBeat(id: "c2tw1", speaker: .donggu, text: "기차는 놓쳤지만 전표는 내 손에 있다. 다음은 수성못, 분수가 멎는 순간이다.", mood: .warm)
            ],
            thiefLoseCutscene: [
                CutsceneBeat(id: "c2tl1", speaker: .taesu, text: "그 전표, 찢지 마라. 나도 그 은색 새가 어릴 적 열쇠고리랑 닮았다고 생각했거든.", mood: .tense)
            ],
            cookieCutscene: [
                CutsceneBeat(id: "c2ck1", speaker: .okbun, text: "차 온다, 얼른 먹어. 방금 누가 닭똥집 봉투에 젖은 음표 스티커를 붙여 두고 갔더라.", mood: .twist)
            ]
        ))
    }()

    // CH.03 수성구 · 분수가 멎는 순간
    public static let ch03Suseong: ChapterDefinition = {
        let nodes: [MapNode] = [
            MapNode(id: 0,  name: "수성경찰서",   x: 0.72, y: 0.24, kind: .facility, facilityKind: "경찰서", districtTag: "수성구"),
            MapNode(id: 1,  name: "범어네거리",   x: 0.34, y: 0.18, kind: .station, connectsToMetro: true, districtTag: "수성구"),
            MapNode(id: 2,  name: "수성구청역",   x: 0.56, y: 0.16, kind: .station, connectsToMetro: true, districtTag: "수성구"),
            MapNode(id: 3,  name: "들안길",       x: 0.38, y: 0.44, kind: .facility, facilityKind: "식당", districtTag: "수성구"),
            MapNode(id: 4,  name: "수성못 북문",  x: 0.44, y: 0.62, kind: .gate, districtTag: "수성구"),
            MapNode(id: 5,  name: "수성못 남문",  x: 0.56, y: 0.84, kind: .gate, districtTag: "수성구"),
            MapNode(id: 6,  name: "황금네거리",   x: 0.62, y: 0.42, kind: .station, connectsToMetro: true, districtTag: "수성구"),
            MapNode(id: 7,  name: "두산동",       x: 0.26, y: 0.66, kind: .facility, facilityKind: "카페", districtTag: "수성구"),
            MapNode(id: 8,  name: "지산동",       x: 0.76, y: 0.66, kind: .junction, districtTag: "수성구"),
            MapNode(id: 9,  name: "법원앞",       x: 0.18, y: 0.34, kind: .landmark, districtTag: "수성구"),
            MapNode(id: 10, name: "범물역",       x: 0.84, y: 0.82, kind: .station, connectsToMetro: true, districtTag: "수성구"),
            MapNode(id: 11, name: "못가 전망대",  x: 0.24, y: 0.84, kind: .landmark, isDeadEnd: true, districtTag: "수성구")
        ]
        let edges: [MapEdge] = [
            MapEdge(id: 0,  from: 0, to: 2, roadKind: .road,     baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 1,  from: 0, to: 6, roadKind: .arterial, baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 2,  from: 2, to: 1, roadKind: .metro,    baseSeconds: 5.0, hasCCTV: true),
            MapEdge(id: 3,  from: 1, to: 9, roadKind: .road,     baseSeconds: 5.5, hasCCTV: false),
            MapEdge(id: 4,  from: 1, to: 3, roadKind: .arterial, baseSeconds: 7.5, hasCCTV: true),
            MapEdge(id: 5,  from: 2, to: 6, roadKind: .metro,    baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 6,  from: 9, to: 3, roadKind: .road,     baseSeconds: 6.5, hasCCTV: false),
            MapEdge(id: 7,  from: 3, to: 6, roadKind: .road,     baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 8,  from: 3, to: 4, roadKind: .road,     baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 9,  from: 3, to: 7, roadKind: .alley,    baseSeconds: 7.0, hasCCTV: false),
            MapEdge(id: 10, from: 7, to: 4, roadKind: .road,     baseSeconds: 5.5, hasCCTV: false),
            MapEdge(id: 11, from: 7, to: 11, roadKind: .alley,   baseSeconds: 5.5, hasCCTV: false),
            MapEdge(id: 12, from: 4, to: 6, roadKind: .road,     baseSeconds: 7.0, hasCCTV: true),
            MapEdge(id: 13, from: 6, to: 8, roadKind: .arterial, baseSeconds: 6.5, hasCCTV: false),
            MapEdge(id: 14, from: 4, to: 5, roadKind: .alley,    baseSeconds: 8.5, hasCCTV: false, label: "수변 산책로"),
            MapEdge(id: 15, from: 8, to: 5, roadKind: .road,     baseSeconds: 7.0, hasCCTV: true),
            MapEdge(id: 16, from: 8, to: 10, roadKind: .metro,   baseSeconds: 5.0, hasCCTV: true),
            MapEdge(id: 17, from: 5, to: 10, roadKind: .arterial, baseSeconds: 7.5, hasCCTV: true),
            MapEdge(id: 18, from: 11, to: 5, roadKind: .alley,   baseSeconds: 8.5, hasCCTV: false),
            MapEdge(id: 19, from: 0, to: 8, roadKind: .arterial, baseSeconds: 7.0, hasCCTV: true, label: "수성로 우회"),
            MapEdge(id: 20, from: 1, to: 7, roadKind: .arterial, baseSeconds: 8.0, hasCCTV: true, label: "들안길 서측")
        ]
        let relic = allRelics[2]
        return MapGeographyCatalog.calibrate(ChapterDefinition(
            id: "ch03_suseong",
            index: 2,
            code: "EP.01-3",
            districtName: "수성구",
            title: "분수가 멎는 순간",
            subtitle: "물기둥이 꺼지면 북문은 잠기고 남문 브로커가 시동을 건다",
            gimmick: .fountainShift,
            gimmickSummary: "중반 분수 공연이 끝나면 탈출구가 수성못 북문→남문으로 즉시 전환됩니다.",
            timeOfDay: .nightRain,
            mapBaseAsset: "map_ch03_suseong_base",
            mapGlowAsset: "",
            regionPackId: "ch03_suseong",
            biome: .harborCoast,
            biomeTag: "harborCoast",
            stampId: "stamp_suseong_lake",
            isFreeTrial: false,
            recommendedMinutes: 6,
            nodes: nodes,
            edges: edges,
            metroLoopNodeIds: [1, 2, 6, 10],
            policeStartNode: 0,
            policeStartNodeSecondary: 1,
            thiefStartNode: 3,
            extractionNodeIds: [4],
            alternateExtractionNodeIds: [5],
            treasureSpots: [
                TreasureSpot(
                    id: "ch03_spot_relic",
                    title: "수성못 보관함 열쇠",
                    riddle: "마지막 물기둥이 남쪽으로 기울 때, 벤치 밑 젖은 열쇠.",
                    nodeId: 5,
                    isMajorRelic: true,
                    relicId: relic.id
                ),
                TreasureSpot(
                    id: "ch03_spot_a",
                    title: "들안길 영수증 봉투",
                    riddle: "비 젖은 네온사인 아래 심야까지 셔터를 내려 두지 않는 접선지 창가.",
                    nodeId: 3
                ),
                TreasureSpot(
                    id: "ch03_spot_b",
                    title: "전망대 녹음 메모",
                    riddle: "물소리가 가장 먼 서쪽 끝 난간, 테이프로 고정된 쪽지.",
                    nodeId: 11
                )
            ],
            majorRelic: relic,
            policeOpeningCutscene: [
                CutsceneBeat(id: "c3po1", speaker: .q, text: "음악분수가 멎기 60초 전입니다. 공연이 끝나면 인파 제보가 한꺼번에 쏟아지고 남문이 열려요.", mood: .tense, cutsceneImageName: "cutscene_ch1_reveal"),
                CutsceneBeat(id: "c3po2", speaker: .taesu, text: "북문만 보다가 뒷통수 맞기 싫다. 남문 벤치 아래까지 미리 밟아 둔다.", mood: .normal)
            ],
            thiefOpeningCutscene: [
                CutsceneBeat(id: "c3to1", speaker: .donggu, text: "휴대폰은 추적당한다. 분수 물소리 꺼지기 전에 공중전화로 픽업 시간을 맞춘다.", mood: .tense, cutsceneImageName: "cutscene_ch1_reveal")
            ],
            policeTwistCutscene: [
                CutsceneBeat(id: "c3pt1", speaker: .narrator, text: "물기둥이 멎었다. 가로등이 한 번 깜빡이고, 탈출구 신호가 북문에서 남문으로 옮겨 붙었다.", mood: .twist, triggerBlackAndWhiteSlash: true)
            ],
            thiefTwistCutscene: [
                CutsceneBeat(id: "c3tt1", speaker: .q, text: "남문 개방! 산책객 제보가 쏟아지기 전에 수성못 남쪽 도로로 뛰세요!", mood: .twist, triggerBlackAndWhiteSlash: true)
            ],
            policeWinCutscene: [
                CutsceneBeat(id: "c3pw1", speaker: .taesu, text: "물방울이 마르기도 전에 잡았다. 보관함 영수증 발행지가 칠성시장이군.", mood: .tense)
            ],
            policeLoseCutscene: [
                CutsceneBeat(id: "c3pl1", speaker: .q, text: "남문으로 빠져나갔습니다. 그런데 벤치 밑에 칠성시장 열쇠를 일부러 두고 갔네요.", mood: .tense)
            ],
            thiefWinCutscene: [
                CutsceneBeat(id: "c3tw1", speaker: .donggu, text: "열쇠 챙겼다. 다음은 북구 칠성시장 — 2초 잘린 원본 테이프를 찾을 차례다.", mood: .warm)
            ],
            thiefLoseCutscene: [
                CutsceneBeat(id: "c3tl1", speaker: .taesu, text: "도망칠 때마다 단서를 하나씩 떨구네. 이 열쇠, 같이 열러 간다.", mood: .tense)
            ],
            cookieCutscene: [
                CutsceneBeat(id: "c3ck1", speaker: .narrator, text: "비 젖은 영수증 뒷면 — 칠성시장 관제 요원 교대 시각 '02:25'에 붉은 동그라미.", mood: .twist)
            ]
        ))
    }()

    // CH.04 북구 · 칠성시장의 눈
    public static let ch04Bukgu: ChapterDefinition = {
        let nodes: [MapNode] = [
            MapNode(id: 0,  name: "북부경찰서",     x: 0.24, y: 0.34, kind: .facility, facilityKind: "경찰서", districtTag: "북구"),
            MapNode(id: 1,  name: "칠성시장",       x: 0.42, y: 0.68, kind: .facility, facilityKind: "전통시장", districtTag: "북구"),
            MapNode(id: 2,  name: "연탄불고기골목", x: 0.32, y: 0.82, kind: .facility, facilityKind: "식당", districtTag: "북구"),
            MapNode(id: 3,  name: "신천교",         x: 0.56, y: 0.72, kind: .gate, districtTag: "북구"),
            MapNode(id: 4,  name: "경북대 북문",    x: 0.54, y: 0.44, kind: .landmark, districtTag: "북구"),
            MapNode(id: 5,  name: "복현오거리",     x: 0.72, y: 0.38, kind: .junction, districtTag: "북구"),
            MapNode(id: 6,  name: "엑스코",         x: 0.84, y: 0.20, kind: .gate, districtTag: "북구"),
            MapNode(id: 7,  name: "침산네거리",     x: 0.26, y: 0.56, kind: .junction, districtTag: "북구"),
            MapNode(id: 8,  name: "칠성시장역",     x: 0.48, y: 0.84, kind: .station, connectsToMetro: true, districtTag: "북구"),
            MapNode(id: 9,  name: "산격동",         x: 0.62, y: 0.24, kind: .facility, facilityKind: "PC방", districtTag: "북구"),
            MapNode(id: 10, name: "오페라하우스",   x: 0.16, y: 0.68, kind: .landmark, districtTag: "북구"),
            MapNode(id: 11, name: "관제탑 창고",    x: 0.78, y: 0.58, kind: .facility, facilityKind: "모텔", isDeadEnd: true, districtTag: "북구")
        ]
        let edges: [MapEdge] = [
            MapEdge(id: 0,  from: 0, to: 7, roadKind: .road,     baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 1,  from: 0, to: 4, roadKind: .arterial, baseSeconds: 8.5, hasCCTV: true),
            MapEdge(id: 2,  from: 7, to: 10, roadKind: .road,    baseSeconds: 5.5, hasCCTV: false),
            MapEdge(id: 3,  from: 7, to: 1, roadKind: .road,     baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 4,  from: 10, to: 2, roadKind: .alley,   baseSeconds: 6.0, hasCCTV: false),
            MapEdge(id: 5,  from: 1, to: 2, roadKind: .alley,    baseSeconds: 5.0, hasCCTV: false),
            MapEdge(id: 6,  from: 1, to: 8, roadKind: .metro,    baseSeconds: 4.5, hasCCTV: true),
            MapEdge(id: 7,  from: 2, to: 8, roadKind: .road,     baseSeconds: 5.0, hasCCTV: false),
            MapEdge(id: 8,  from: 1, to: 3, roadKind: .arterial, baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 9,  from: 8, to: 3, roadKind: .road,     baseSeconds: 5.0, hasCCTV: true),
            MapEdge(id: 10, from: 1, to: 4, roadKind: .arterial, baseSeconds: 7.0, hasCCTV: true),
            MapEdge(id: 11, from: 4, to: 9, roadKind: .road,     baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 12, from: 4, to: 5, roadKind: .road,     baseSeconds: 6.0, hasCCTV: false),
            MapEdge(id: 13, from: 9, to: 5, roadKind: .road,     baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 14, from: 5, to: 6, roadKind: .highway,  baseSeconds: 7.0, hasCCTV: true),
            MapEdge(id: 15, from: 5, to: 11, roadKind: .alley,   baseSeconds: 6.5, hasCCTV: false),
            MapEdge(id: 16, from: 3, to: 11, roadKind: .road,    baseSeconds: 7.5, hasCCTV: true),
            MapEdge(id: 17, from: 9, to: 6, roadKind: .arterial, baseSeconds: 7.5, hasCCTV: true),
            MapEdge(id: 18, from: 8, to: 4, roadKind: .metro,    baseSeconds: 7.5, hasCCTV: true),
            MapEdge(id: 19, from: 0, to: 9, roadKind: .arterial, baseSeconds: 7.5, hasCCTV: true, label: "산격 직결로"),
            MapEdge(id: 20, from: 7, to: 4, roadKind: .road,     baseSeconds: 6.5, hasCCTV: true, label: "북구 관제대로")
        ]
        let relic = allRelics[3]
        return MapGeographyCatalog.calibrate(ChapterDefinition(
            id: "ch04_bukgu",
            index: 3,
            code: "EP.01-4",
            districtName: "북구",
            title: "칠성시장의 눈",
            subtitle: "25초마다 도시의 모든 CCTV가 켜진다. 변장은 그때를 비켜 가라",
            gimmick: .cctvSweep,
            gimmickSummary: "관제 CCTV가 주기적으로 도로 위 이동 흔적을 스캔합니다. 변장과 지하철로 회피하세요.",
            timeOfDay: .nightRain,
            mapBaseAsset: "map_ch04_bukgu_base",
            mapGlowAsset: "",
            regionPackId: "ch04_bukgu",
            biome: .historicMarket,
            biomeTag: "historicMarket",
            stampId: "stamp_bukgu_bulgogi",
            isFreeTrial: false,
            recommendedMinutes: 6,
            nodes: nodes,
            edges: edges,
            metroLoopNodeIds: [8, 4, 1],
            policeStartNode: 0,
            policeStartNodeSecondary: 5,
            thiefStartNode: 2,
            extractionNodeIds: [3, 6],
            alternateExtractionNodeIds: [11],
            treasureSpots: [
                TreasureSpot(
                    id: "ch04_spot_relic",
                    title: "2초가 잘린 VHS 원본 테이프",
                    riddle: "붉은 관제등이 깜빡이는 동쪽 창고 2층, 철제 캐비닛 맨 아래.",
                    nodeId: 11,
                    isMajorRelic: true,
                    relicId: relic.id
                ),
                TreasureSpot(
                    id: "ch04_spot_a",
                    title: "연탄 연기 속 메모",
                    riddle: "시장 끝 불판이 식지 않는 골목, 세 번째 기둥 뒤.",
                    nodeId: 2
                ),
                TreasureSpot(
                    id: "ch04_spot_b",
                    title: "산격동 PC방 백업 USB",
                    riddle: "밤새 꺼지지 않는 모니터 열두 대 중 맨 구석 좌석.",
                    nodeId: 9
                )
            ],
            majorRelic: relic,
            policeOpeningCutscene: [
                CutsceneBeat(id: "c4po1", speaker: .q, text: "칠성시장 관제 요원이 연탄골목에서 한 차례 도보 인물을 잡았습니다. 25초마다 CCTV가 회전해요.", mood: .tense, cutsceneImageName: "cutscene_treasure_found"),
                CutsceneBeat(id: "c4po2", speaker: .taesu, text: "변장해도 신발 흠집은 못 숨긴다. 스캔 터지는 순간 신천교와 엑스코를 동시에 막아.", mood: .normal)
            ],
            thiefOpeningCutscene: [
                CutsceneBeat(id: "c4to1", speaker: .donggu, text: "관제탑 창고에 그날 2초가 잘린 VHS 원본이 있다. CCTV가 한 번 훑고 지나간 틈을 탄다.", mood: .tense, cutsceneImageName: "cutscene_treasure_found")
            ],
            policeTwistCutscene: [
                CutsceneBeat(id: "c4pt1", speaker: .narrator, text: "원본 테이프 잡음 사이로 동전 떨어지는 소리가 두 번 겹친다. 가운데를 누가 잘랐다.", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_treasure_found"),
                CutsceneBeat(id: "c4pt2", speaker: .taesu, text: "잠깐… 내가 보낸 음성, 편집한 사람이 따로 있다고?", mood: .tense)
            ],
            thiefTwistCutscene: [
                CutsceneBeat(id: "c4tt1", speaker: .donggu, text: "역시 한태수였어… 동전 소리 뒤에 기침까지 똑같잖아. 누가 내랑 태수 사이를 갈랐다.", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_treasure_found")
            ],
            policeWinCutscene: [
                CutsceneBeat(id: "c4pw1", speaker: .taesu, text: "이 테이프, 감식반 말고 내 손으로 직접 봉인한다. Q… 이 대화, 진짜 저장 안 한 거 맞나?", mood: .tense)
            ],
            policeLoseCutscene: [
                CutsceneBeat(id: "c4pl1", speaker: .q, text: "신천교 너머로 사라졌습니다. 테이프 사본은 못 잡았지만, 저도 이 편집본은 처음 봐요.", mood: .tense)
            ],
            thiefWinCutscene: [
                CutsceneBeat(id: "c4tw1", speaker: .donggu, text: "원본은 내 손에 있다. 다음은 두류공원, 비상등 켜진 빈 차의 방향이다.", mood: .warm)
            ],
            thiefLoseCutscene: [
                CutsceneBeat(id: "c4tl1", speaker: .taesu, text: "테이프 같이 듣자. 내 목소리, 진짜 어디서 잘렸는지 끝까지 확인한다.", mood: .tense)
            ],
            cookieCutscene: [
                CutsceneBeat(id: "c4ck1", speaker: .culprit, text: "기침 소리 하나까지 짚어 냈네. 판이 재미있어지겠다, 한태수.", mood: .twist)
            ]
        ))
    }()

    // CH.05 달서·달성 · 축제의 마지막 곡
    public static let ch05Dalseo: ChapterDefinition = {
        let nodes: [MapNode] = [
            MapNode(id: 0,  name: "달서경찰서",   x: 0.30, y: 0.56, kind: .facility, facilityKind: "경찰서", districtTag: "달서"),
            MapNode(id: 1,  name: "두류공원",     x: 0.56, y: 0.24, kind: .landmark, districtTag: "달서"),
            MapNode(id: 2,  name: "야외음악당",   x: 0.68, y: 0.36, kind: .landmark, districtTag: "달서"),
            MapNode(id: 3,  name: "이월드",       x: 0.44, y: 0.16, kind: .landmark, districtTag: "달서"),
            MapNode(id: 4,  name: "죽전네거리",   x: 0.36, y: 0.36, kind: .station, connectsToMetro: true, districtTag: "달서"),
            MapNode(id: 5,  name: "성서공단",     x: 0.16, y: 0.44, kind: .station, connectsToMetro: true, districtTag: "달서"),
            MapNode(id: 6,  name: "본리네거리",   x: 0.50, y: 0.56, kind: .junction, districtTag: "달서"),
            MapNode(id: 7,  name: "월배역",       x: 0.48, y: 0.74, kind: .station, connectsToMetro: true, districtTag: "달서"),
            MapNode(id: 8,  name: "대곡역",       x: 0.68, y: 0.74, kind: .station, connectsToMetro: true, districtTag: "달서"),
            MapNode(id: 9,  name: "화원나들목",   x: 0.34, y: 0.88, kind: .gate, districtTag: "달성"),
            MapNode(id: 10, name: "현풍장터",     x: 0.80, y: 0.88, kind: .gate, districtTag: "달성"),
            MapNode(id: 11, name: "빈 차량 주차장", x: 0.84, y: 0.52, kind: .facility, facilityKind: "주유소", isDeadEnd: true, districtTag: "달성")
        ]
        let edges: [MapEdge] = [
            MapEdge(id: 0,  from: 0, to: 4, roadKind: .road,     baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 1,  from: 0, to: 5, roadKind: .arterial, baseSeconds: 6.5, hasCCTV: false),
            MapEdge(id: 2,  from: 0, to: 6, roadKind: .road,     baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 3,  from: 5, to: 4, roadKind: .metro,    baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 4,  from: 4, to: 3, roadKind: .road,     baseSeconds: 6.5, hasCCTV: false),
            MapEdge(id: 5,  from: 3, to: 1, roadKind: .alley,    baseSeconds: 5.5, hasCCTV: false),
            MapEdge(id: 6,  from: 4, to: 1, roadKind: .arterial, baseSeconds: 7.0, hasCCTV: true),
            MapEdge(id: 7,  from: 1, to: 2, roadKind: .alley,    baseSeconds: 5.5, hasCCTV: false, label: "축제 진입로"),
            MapEdge(id: 8,  from: 2, to: 6, roadKind: .arterial, baseSeconds: 7.5, hasCCTV: true, label: "축제 정체구간"),
            MapEdge(id: 9,  from: 2, to: 11, roadKind: .road,    baseSeconds: 6.5, hasCCTV: false),
            MapEdge(id: 10, from: 6, to: 11, roadKind: .road,    baseSeconds: 8.5, hasCCTV: true),
            MapEdge(id: 11, from: 6, to: 7, roadKind: .arterial, baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 12, from: 7, to: 8, roadKind: .metro,    baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 13, from: 7, to: 9, roadKind: .highway,  baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 14, from: 8, to: 10, roadKind: .highway, baseSeconds: 7.5, hasCCTV: true),
            MapEdge(id: 15, from: 8, to: 11, roadKind: .road,    baseSeconds: 7.5, hasCCTV: false),
            MapEdge(id: 16, from: 9, to: 10, roadKind: .arterial, baseSeconds: 11.0, hasCCTV: false),
            MapEdge(id: 17, from: 5, to: 7, roadKind: .road,     baseSeconds: 9.5, hasCCTV: false)
        ]
        let relic = allRelics[4]
        return MapGeographyCatalog.calibrate(ChapterDefinition(
            id: "ch05_dalseo",
            index: 4,
            code: "EP.01-6",
            districtName: "달서·달성",
            title: "축제의 마지막 곡",
            subtitle: "정체된 인파 사이, 비상등 켜진 빈 차량이 거짓 방향을 가리킨다",
            gimmick: .festivalJam,
            gimmickSummary: "축제 종료 후 간선도로가 정체되고 빈 차량 미끼 신호가 발생합니다. 지하철·자전거를 활용하세요.",
            timeOfDay: .nightRain,
            mapBaseAsset: "map_ch05_dalseo_base",
            mapGlowAsset: "",
            regionPackId: "ch05_dalseo",
            biome: .industrialHighway,
            biomeTag: "industrialHighway",
            stampId: "stamp_dalseo_eWorld",
            isFreeTrial: false,
            recommendedMinutes: 6,
            nodes: nodes,
            edges: edges,
            metroLoopNodeIds: [5, 4, 7, 8],
            policeStartNode: 0,
            policeStartNodeSecondary: 5,
            thiefStartNode: 2,
            extractionNodeIds: [9, 10],
            alternateExtractionNodeIds: [11],
            treasureSpots: [
                TreasureSpot(
                    id: "ch05_spot_relic",
                    title: "빈 차량 스마트키",
                    riddle: "비상등만 홀로 깜빡이는 동쪽 주차장, 운전석 발밑 매트 아래.",
                    nodeId: 11,
                    isMajorRelic: true,
                    relicId: relic.id
                ),
                TreasureSpot(
                    id: "ch05_spot_a",
                    title: "야외음악당 셋리스트",
                    riddle: "마지막 앙코르 가사가 끝나던 무대 뒤 앰프 케이스 안.",
                    nodeId: 2
                ),
                TreasureSpot(
                    id: "ch05_spot_b",
                    title: "현풍장터 영수증",
                    riddle: "남쪽 시외 정류장의 녹슨 시간표 뒷면. 붉은 펜으로 그어진 도주 루트.",
                    nodeId: 10
                )
            ],
            majorRelic: relic,
            policeOpeningCutscene: [
                CutsceneBeat(id: "c5po1", speaker: .q, text: "두류공원 축제 막바지, 도로가 꽉 막혔습니다. 지하철과 비상등 빈 차량 미끼를 구분하세요.", mood: .tense, cutsceneImageName: "cutscene_daegu_finale")
            ],
            thiefOpeningCutscene: [
                CutsceneBeat(id: "c5to1", speaker: .donggu, text: "정체 터지기 전에 지하철로 갈아탄다. 화원나들목 빈 차에 누가 비상등을 켜 뒀는지 확인해야 해.", mood: .tense, cutsceneImageName: "cutscene_daegu_finale")
            ],
            policeTwistCutscene: [
                CutsceneBeat(id: "c5pt1", speaker: .taesu, text: "차 안이 비어 있다! 운전석 밑 무전기에서 대구 아홉 곳의 좌표가 한꺼번에 쏟아진다.", mood: .twist, triggerBlackAndWhiteSlash: true)
            ],
            thiefTwistCutscene: [
                CutsceneBeat(id: "c5tt1", speaker: .q, text: "동구야! 비상등 켠 빈 차, 배후가 원격으로 시동 건 미끼야!", mood: .twist, triggerBlackAndWhiteSlash: true)
            ],
            policeWinCutscene: [
                CutsceneBeat(id: "c5pw1", speaker: .taesu, text: "내비게이션 최근 목적지 9곳 — 전부 우리 사건 현장이다. 은색 새가 한데 모이고 있어.", mood: .tense)
            ],
            policeLoseCutscene: [
                CutsceneBeat(id: "c5pl1", speaker: .q, text: "화원나들목을 넘었습니다. 이제 대구 전역, 아홉 장의 제보가 하나로 합쳐집니다.", mood: .tense)
            ],
            thiefWinCutscene: [
                CutsceneBeat(id: "c5tw1", speaker: .donggu, text: "스마트키 안에 아홉 장의 좌표가 다 있다. 이제 진짜 판이 열리는 옥분이네로 간다.", mood: .warm)
            ],
            thiefLoseCutscene: [
                CutsceneBeat(id: "c5tl1", speaker: .taesu, text: "이제 그만 피해라. 아홉 장 다 맞춰서 누가 이 판을 짰는지 똑바로 보자.", mood: .tense)
            ],
            cookieCutscene: [
                CutsceneBeat(id: "c5ck1", speaker: .narrator, text: "사건 수첩 아홉 장의 귀퉁이를 겹치니 은색 새가 완성됐다. 문방구 반쪽 열쇠고리와 똑같았다.", mood: .twist)
            ]
        ))
    }()

    // CH.06 대구 전역 · 아홉 장의 제보 (16 nodes!)
    public static let ch06Finale: ChapterDefinition = {
        let nodes: [MapNode] = [
            MapNode(id: 0,  name: "대구경찰청",   x: 0.44, y: 0.48, kind: .facility, facilityKind: "경찰서", districtTag: "수성"),
            MapNode(id: 1,  name: "중구 교동",    x: 0.40, y: 0.38, kind: .landmark, connectsToMetro: true, districtTag: "중구"),
            MapNode(id: 2,  name: "반월당 환승",  x: 0.38, y: 0.46, kind: .station, connectsToMetro: true, districtTag: "중구"),
            MapNode(id: 3,  name: "동대구역",     x: 0.56, y: 0.36, kind: .station, connectsToMetro: true, districtTag: "동구"),
            MapNode(id: 4,  name: "공항로",       x: 0.72, y: 0.24, kind: .gate, districtTag: "동구"),
            MapNode(id: 5,  name: "수성못",       x: 0.56, y: 0.66, kind: .landmark, districtTag: "수성"),
            MapNode(id: 6,  name: "범어네거리",   x: 0.52, y: 0.50, kind: .station, connectsToMetro: true, districtTag: "수성"),
            MapNode(id: 7,  name: "칠성시장",     x: 0.42, y: 0.24, kind: .facility, facilityKind: "전통시장", districtTag: "북구"),
            MapNode(id: 8,  name: "엑스코",       x: 0.56, y: 0.14, kind: .gate, districtTag: "북구"),
            MapNode(id: 9,  name: "팔공산IC",     x: 0.80, y: 0.14, kind: .gate, districtTag: "동구"),
            MapNode(id: 10, name: "서대구역",     x: 0.18, y: 0.34, kind: .station, connectsToMetro: true, districtTag: "서구"),
            MapNode(id: 11, name: "두류공원",     x: 0.24, y: 0.56, kind: .landmark, districtTag: "달서"),
            MapNode(id: 12, name: "성서공단",     x: 0.12, y: 0.66, kind: .station, connectsToMetro: true, districtTag: "달서"),
            MapNode(id: 13, name: "앞산전망대",   x: 0.38, y: 0.72, kind: .landmark, isDeadEnd: true, districtTag: "남구"),
            MapNode(id: 14, name: "화원유원지",   x: 0.22, y: 0.86, kind: .gate, districtTag: "달성"),
            MapNode(id: 15, name: "옥분이네 본점", x: 0.46, y: 0.32, kind: .facility, facilityKind: "식당", districtTag: "중구")
        ]
        let edges: [MapEdge] = [
            MapEdge(id: 0,  from: 0,  to: 6,  roadKind: .road,     baseSeconds: 5.0, hasCCTV: true),
            MapEdge(id: 1,  from: 0,  to: 2,  roadKind: .arterial, baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 2,  from: 0,  to: 5,  roadKind: .arterial, baseSeconds: 7.0, hasCCTV: true),
            MapEdge(id: 3,  from: 2,  to: 1,  roadKind: .metro,    baseSeconds: 4.5, hasCCTV: true),
            MapEdge(id: 4,  from: 1,  to: 15, roadKind: .alley,    baseSeconds: 4.5, hasCCTV: false),
            MapEdge(id: 5,  from: 15, to: 7,  roadKind: .road,     baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 6,  from: 15, to: 3,  roadKind: .road,     baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 7,  from: 1,  to: 7,  roadKind: .road,     baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 8,  from: 7,  to: 8,  roadKind: .arterial, baseSeconds: 7.0, hasCCTV: true),
            MapEdge(id: 9,  from: 8,  to: 9,  roadKind: .highway,  baseSeconds: 8.5, hasCCTV: true),
            MapEdge(id: 10, from: 8,  to: 4,  roadKind: .highway,  baseSeconds: 7.0, hasCCTV: true),
            MapEdge(id: 11, from: 3,  to: 4,  roadKind: .arterial, baseSeconds: 6.5, hasCCTV: true),
            MapEdge(id: 12, from: 4,  to: 9,  roadKind: .highway,  baseSeconds: 6.0, hasCCTV: false),
            MapEdge(id: 13, from: 3,  to: 6,  roadKind: .metro,    baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 14, from: 6,  to: 2,  roadKind: .metro,    baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 15, from: 6,  to: 5,  roadKind: .arterial, baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 16, from: 5,  to: 13, roadKind: .road,     baseSeconds: 7.5, hasCCTV: false),
            MapEdge(id: 17, from: 2,  to: 13, roadKind: .road,     baseSeconds: 7.5, hasCCTV: false),
            MapEdge(id: 18, from: 2,  to: 11, roadKind: .metro,    baseSeconds: 6.0, hasCCTV: true),
            MapEdge(id: 19, from: 1,  to: 10, roadKind: .arterial, baseSeconds: 7.5, hasCCTV: true),
            MapEdge(id: 20, from: 7,  to: 10, roadKind: .road,     baseSeconds: 8.0, hasCCTV: false),
            MapEdge(id: 21, from: 10, to: 11, roadKind: .road,     baseSeconds: 7.0, hasCCTV: true),
            MapEdge(id: 22, from: 11, to: 12, roadKind: .metro,    baseSeconds: 5.5, hasCCTV: true),
            MapEdge(id: 23, from: 11, to: 14, roadKind: .highway,  baseSeconds: 9.0, hasCCTV: true),
            MapEdge(id: 24, from: 12, to: 14, roadKind: .arterial, baseSeconds: 7.5, hasCCTV: false),
            MapEdge(id: 25, from: 13, to: 14, roadKind: .alley,    baseSeconds: 8.5, hasCCTV: false),
            MapEdge(id: 26, from: 3,  to: 5,  roadKind: .highway,  baseSeconds: 8.5, hasCCTV: false)
        ]
        let relic = allRelics[5]
        return MapGeographyCatalog.calibrate(ChapterDefinition(
            id: "ch06_finale",
            index: 5,
            code: "EP.01-FINAL",
            districtName: "대구 전역",
            title: "아홉 장의 제보",
            subtitle: "1호·2호 수송차가 동시에 흩어진다. 토끼 귀 카메라가 진실을 찍을 밤",
            gimmick: .finaleConvoy,
            gimmickSummary: "1호·2호 수송차 분산 합류! 윤해진의 지원과 함께 마지막 탈출로를 봉쇄하거나 돌파하세요.",
            timeOfDay: .nightRain,
            mapBaseAsset: "map_ch06_finale_base",
            mapGlowAsset: "",
            regionPackId: "ch06_finale",
            biome: .metroDowntown,
            biomeTag: "metroDowntown",
            stampId: "stamp_daegu_nine",
            isFreeTrial: false,
            recommendedMinutes: 7,
            nodes: nodes,
            edges: edges,
            metroLoopNodeIds: [2, 6, 3, 1, 11, 12],
            policeStartNode: 0,
            policeStartNodeSecondary: 6,
            thiefStartNode: 15,
            extractionNodeIds: [4, 9, 14],
            alternateExtractionNodeIds: [8],
            treasureSpots: [
                TreasureSpot(
                    id: "ch06_spot_relic",
                    title: "Q의 토끼 귀 스티커 카메라",
                    riddle: "모든 판이 시작된 야간 정산소, 두꺼운 철제 카운터 아래.",
                    nodeId: 15,
                    isMajorRelic: true,
                    relicId: relic.id
                ),
                TreasureSpot(
                    id: "ch06_spot_a",
                    title: "앞산 전망대 봉인 서류",
                    riddle: "대구 야경이 한눈에 펼쳐지는 남쪽 막다른 난간.",
                    nodeId: 13
                ),
                TreasureSpot(
                    id: "ch06_spot_b",
                    title: "팔공산IC 수송차 일지",
                    riddle: "북동쪽 고속도로 마지막 톨게이트 정산소.",
                    nodeId: 9
                )
            ],
            majorRelic: relic,
            policeOpeningCutscene: [
                CutsceneBeat(id: "c6po1", speaker: .q, text: "1호·2호 수송차가 공항로와 팔공산IC로 분산 이동합니다. 이번엔 아무도 시각을 설명해 주지 않아요.", mood: .tense, cutsceneImageName: "cutscene_daegu_finale"),
                CutsceneBeat(id: "c6po2", speaker: .taesu, text: "아홉 장의 은색 새가 가리키는 마지막 한 곳 — 옥분이네 카운터로 간다.", mood: .twist, cutsceneImageName: "cutscene_daegu_finale")
            ],
            thiefOpeningCutscene: [
                CutsceneBeat(id: "c6to1", speaker: .donggu, text: "토끼 귀 스티커 카메라가 아직 옥분이네에 있다. 그 메모리 카드면 모든 편집이 들통난다.", mood: .tense, cutsceneImageName: "cutscene_daegu_finale")
            ],
            policeTwistCutscene: [
                CutsceneBeat(id: "c6pt1", speaker: .culprit, text: "니 성격에 추리 문제 틀리고 그냥 자겠나? …이제 마지막 회 제목도 정해 뒀다.", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_daegu_finale")
            ],
            thiefTwistCutscene: [
                CutsceneBeat(id: "c6tt1", speaker: .q, text: "동구야, 그 카메라… 밥이 식을 때까지 너희 둘 찍어 주던 세 번째 아이 거야. 이름은 아직 비밀.", mood: .twist, triggerBlackAndWhiteSlash: true, cutsceneImageName: "cutscene_daegu_finale")
            ],
            policeWinCutscene: [
                CutsceneBeat(id: "c6pw1", speaker: .taesu, text: "대구 판, 오늘로 봉인한다. 이제 부산 영도 — 형 태식이 보낸 파란 끈의 출처를 친다.", mood: .tense),
                CutsceneBeat(id: "c6pw2", speaker: .donggu, text: "빚은 반드시 돌려준다. 옥분 이모, 장부 찢지 말고 금고에 넣어 둬.", mood: .tense)
            ],
            policeLoseCutscene: [
                CutsceneBeat(id: "c6pl1", speaker: .q, text: "수송차가 경계를 넘었습니다. 토끼 귀 카메라의 발신 로그가 전국으로 번지기 시작했어요.", mood: .tense)
            ],
            thiefWinCutscene: [
                CutsceneBeat(id: "c6tw1", speaker: .donggu, text: "포위망 돌파! 잘린 2초의 진실은 이제 부산에서 서울까지 이어진다.", mood: .warm)
            ],
            thiefLoseCutscene: [
                CutsceneBeat(id: "c6tl1", speaker: .taesu, text: "동구야, 카메라 이리 줘 봐. 다음엔 내가 먼저 웃으면서 찍어 줄게.", mood: .warm)
            ],
            cookieCutscene: [
                CutsceneBeat(id: "c6ck1", speaker: .okbun, text: "파란 끈 두 번 감은 철제 상자 또 들어왔다. 송장 끝 주소는… 부산 영도구.", mood: .twist),
                CutsceneBeat(id: "c6ck2", speaker: .okbun, text: "차 온다. 이번엔 살아서 돌아와라, 둘 다.", mood: .tense)
            ]
        ))
    }()
}
