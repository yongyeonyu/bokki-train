import Foundation

// MARK: - Core Enums

public enum GameRole: String, Codable, Sendable, CaseIterable, Equatable, Hashable {
    case police
    case thief

    public var displayName: String {
        switch self {
        case .police: return "경찰"
        case .thief: return "도둑"
        }
    }

    public var opposite: GameRole {
        self == .police ? .thief : .police
    }
}

public enum Difficulty: String, Codable, Sendable, CaseIterable, Equatable, Hashable {
    case story
    case standard
    case extreme

    public var displayName: String {
        switch self {
        case .story: return "이야기"
        case .standard: return "표준"
        case .extreme: return "극한"
        }
    }

    public var description: String {
        switch self {
        case .story: return "느긋한 추리 · 단서 강조 · 숨은 승률 보정 없음"
        case .standard: return "균형 잡힌 공방 · 역할 분담 AI · 투명한 규칙"
        case .extreme: return "선제 포위·검문·우회 · 숨은 보정 없음"
        }
    }
}

public enum ThiefAllyTier: String, Codable, Sendable, Equatable {
    case none
    case localAlly
    case syndicate

    public var displayName: String {
        switch self {
        case .none: return "조력자 없음"
        case .localAlly: return "옥분 이모"
        case .syndicate: return "옥분 + 암시장 조력망"
        }
    }

    public var radioTitle: String {
        switch self {
        case .none: return "단독 수신기"
        case .localAlly: return "옥분 이모 · 조력자"
        case .syndicate: return "옥분 · 암시장 조력망"
        }
    }

    public var summary: String {
        switch self {
        case .none: return "단독 잠입 · 변장 0회"
        case .localAlly: return "기본 조력 · 변장 1회"
        case .syndicate: return "강력 조력 · 변장 2회 · 비상금 지원"
        }
    }
}

public struct DifficultyProfile: Codable, Sendable, Equatable {
    public let policeCount: Int
    public let thiefStartCash: Int
    public let policeStartCash: Int
    public let allyTier: ThiefAllyTier
    public let initialDisguiseCharges: Int
    public let allyStipendAmount: Int
    public let brokerArrivalDelta: Double

    public var summaryText: String {
        if policeCount == 1 {
            return "경찰 1명(고속기동) · 도둑 자금 \(thiefStartCash)만 · \(allyTier.displayName)"
        }
        return "경찰 \(policeCount)명 · 도둑 자금 \(thiefStartCash)만 · \(allyTier.displayName)"
    }

    public static func resolve(playerRole: GameRole, difficulty: Difficulty, mode: GameMode) -> DifficultyProfile {
        if playerRole == .thief || mode == .treasureRaid {
            switch difficulty {
            case .story:
                return DifficultyProfile(
                    policeCount: 1,
                    thiefStartCash: 340,
                    policeStartCash: 240,
                    allyTier: .syndicate,
                    initialDisguiseCharges: 2,
                    allyStipendAmount: 20,
                    brokerArrivalDelta: 12
                )
            case .standard:
                return DifficultyProfile(
                    policeCount: 2,
                    thiefStartCash: 260,
                    policeStartCash: 280,
                    allyTier: .localAlly,
                    initialDisguiseCharges: 1,
                    allyStipendAmount: 0,
                    brokerArrivalDelta: 0
                )
            case .extreme:
                return DifficultyProfile(
                    policeCount: 3,
                    thiefStartCash: 180,
                    policeStartCash: 320,
                    allyTier: .none,
                    initialDisguiseCharges: 0,
                    allyStipendAmount: 0,
                    brokerArrivalDelta: -18
                )
            }
        } else {
            switch difficulty {
            case .story:
                return DifficultyProfile(
                    policeCount: 3,
                    thiefStartCash: 180,
                    policeStartCash: 320,
                    allyTier: .none,
                    initialDisguiseCharges: 0,
                    allyStipendAmount: 0,
                    brokerArrivalDelta: -18
                )
            case .standard:
                return DifficultyProfile(
                    policeCount: 2,
                    thiefStartCash: 260,
                    policeStartCash: 280,
                    allyTier: .localAlly,
                    initialDisguiseCharges: 1,
                    allyStipendAmount: 0,
                    brokerArrivalDelta: 0
                )
            case .extreme:
                return DifficultyProfile(
                    policeCount: 1,
                    thiefStartCash: 340,
                    policeStartCash: 240,
                    allyTier: .syndicate,
                    initialDisguiseCharges: 2,
                    allyStipendAmount: 20,
                    brokerArrivalDelta: 12
                )
            }
        }
    }
}

public enum MediatorQDeal: String, Codable, Sendable, CaseIterable, Equatable {
    case intelScan
    case supplyDrop
    case brokerShift

    public var cost: Int {
        switch self {
        case .intelScan: return 40
        case .supplyDrop: return 35
        case .brokerShift: return 50
        }
    }

    public var sfSymbol: String {
        switch self {
        case .intelScan: return "eye.trianglebadge.exclamationmark"
        case .supplyDrop: return "shippingbox.fill"
        case .brokerShift: return "clock.arrow.2.circlepath"
        }
    }

    public func title(for role: GameRole) -> String {
        switch self {
        case .intelScan:
            return role == .police ? "익명 위치 제보 매입" : "추적망 교란 매입"
        case .supplyDrop:
            return "중립 현장 보급 투하"
        case .brokerShift:
            return role == .police ? "탈출 차량 15초 지연" : "탈출 차량 15초 단축"
        }
    }

    public func shortLabel(for role: GameRole) -> String {
        switch self {
        case .intelScan: return role == .police ? "제보 매입" : "추적 교란"
        case .supplyDrop: return "보급 투하"
        case .brokerShift: return role == .police ? "도착 지연" : "도착 단축"
        }
    }
}

public enum GameMode: String, Codable, Sendable, CaseIterable, Equatable {
    case campaign
    case treasureRaid
    case sandbox

    public var displayName: String {
        switch self {
        case .campaign: return "스토리 사건"
        case .treasureRaid: return "3분 보물 레이드"
        case .sandbox: return "자유 대결"
        }
    }
}

public enum StoryAct: String, Codable, Sendable, CaseIterable, Equatable, Identifiable {
    case act1
    case act2
    case act3
    case act4

    public var id: String { rawValue }

    public var shortTitle: String {
        switch self {
        case .act1: return "1막 · 발단"
        case .act2: return "2막 · 확대"
        case .act3: return "3막 · 균열"
        case .act4: return "4막 · 종결"
        }
    }

    public var compactLabel: String {
        switch self {
        case .act1: return "1막 발단"
        case .act2: return "2막 확대"
        case .act3: return "3막 균열"
        case .act4: return "4막 종결"
        }
    }

    public var episodeRangeLabel: String {
        switch self {
        case .act1: return "EP.01–06"
        case .act2: return "EP.07–12"
        case .act3: return "EP.13–17"
        case .act4: return "EP.18"
        }
    }

    public var subtitle: String {
        switch self {
        case .act1: return "증발한 수송차와 가족·옛 인연"
        case .act2: return "전국 비자금 세탁망과 배후의 꼬리"
        case .act3: return "단골집 뒷문과 마지막 바닷길"
        case .act4: return "서울 남산 생방송 · 3단 대반전"
        }
    }

    public var colorHex: String {
        switch self {
        case .act1: return "#38BDF8"
        case .act2: return "#F59E0B"
        case .act3: return "#EF4444"
        case .act4: return "#FACC15"
        }
    }

    public var provinceIds: [String] {
        switch self {
        case .act1: return ["daegu", "busan", "ulsan", "daejeon", "gwangju", "incheon"]
        case .act2: return ["gyeongbuk", "gyeongnam", "jeonbuk", "jeonnam", "sejong", "chungbuk"]
        case .act3: return ["chungnam", "gangwon", "gyeonggi", "jeju", "ulleungdo"]
        case .act4: return ["seoul"]
        }
    }
}

public enum TimeOfDay: String, Codable, Sendable, Equatable {
    case dawn
    case day
    case nightRain

    public var displayName: String {
        switch self {
        case .dawn: return "새벽 안개"
        case .day: return "한낮"
        case .nightRain: return "빗속의 밤"
        }
    }
}

public enum TransitKind: String, Codable, Sendable, CaseIterable, Equatable {
    case subway
    case rail
    case ferry
    case brt

    public var displayName: String {
        switch self {
        case .subway: return "지하철"
        case .rail: return "KTX 철도"
        case .ferry: return "여객선 항로"
        case .brt: return "급행 BRT"
        }
    }

    public var badgeText: String {
        switch self {
        case .subway: return "M"
        case .rail: return "R"
        case .ferry: return "항"
        case .brt: return "B"
        }
    }
}

public enum TransportMode: String, Codable, Sendable, CaseIterable, Equatable {
    case walk
    case bike
    case bus
    case metro
    case moto
    case taxi
    case car
    case allyCar

    public static let policeSelectable: [TransportMode] = [.car, .moto, .metro, .walk]
    public static let thiefSelectable: [TransportMode] = [.walk, .taxi, .metro, .allyCar]

    public var label: String {
        switch self {
        case .walk: return "도보"
        case .bike: return "자전거"
        case .bus: return "버스"
        case .metro: return "지하철"
        case .moto: return "오토바이"
        case .taxi: return "택시"
        case .car: return "경찰차"
        case .allyCar: return "동료 자동차"
        }
    }

    public var shortDockLabel: String {
        switch self {
        case .walk: return "도보"
        case .bike: return "자전거"
        case .bus: return "버스"
        case .metro: return "지하철"
        case .moto: return "오토바이"
        case .taxi: return "택시"
        case .car: return "경찰차"
        case .allyCar: return "동료차"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .walk: return "figure.walk"
        case .bike: return "bicycle"
        case .bus: return "bus.fill"
        case .metro: return "tram.fill"
        case .moto: return "scooter"
        case .taxi: return "car.side.fill"
        case .car: return "car.fill"
        case .allyCar: return "car.2.fill"
        }
    }

    /// Cost in 만 원 (10,000 KRW units) per order/boarding for thief.
    public var cost: Int {
        switch self {
        case .walk: return 0
        case .bike: return 5
        case .bus: return 10
        case .metro: return 15
        case .moto: return 0
        case .taxi: return 35
        case .car: return 0
        case .allyCar: return 45
        }
    }

    /// Speed multiplier applied to edge traversal speed (higher = faster).
    public var speedMultiplier: Double {
        switch self {
        case .walk: return 1.00
        case .bike: return 1.38
        case .bus: return 1.55
        case .car: return 1.78
        case .moto: return 1.98
        case .taxi: return 2.05
        case .metro: return 2.20
        case .allyCar: return 2.28
        }
    }

    /// Whether using this transport temporarily reduces street-level sighting exposure.
    public var hidesSight: Bool {
        switch self {
        case .metro, .taxi, .allyCar: return true
        default: return false
        }
    }

    /// Whether this mode is a road vehicle requiring a U-Turn ticket for mid-road reversals.
    public var isRoadVehicle: Bool {
        switch self {
        case .car, .moto, .taxi, .allyCar: return true
        default: return false
        }
    }
}

public enum BiomeKind: String, Codable, Sendable, CaseIterable, Equatable, Hashable {
    case metroDowntown
    case harborCoast
    case historicMarket
    case industrialHighway
    case ruralStation

    public var displayName: String {
        switch self {
        case .metroDowntown: return "도심 번화가"
        case .harborCoast: return "항구 해안"
        case .historicMarket: return "전통·한옥 시장"
        case .industrialHighway: return "공단 고속도로"
        case .ruralStation: return "근교 간이역"
        }
    }
}

public enum MatchRank: String, Codable, Sendable, CaseIterable, Equatable, Comparable {
    case c
    case b
    case a
    case s

    public var shortLabel: String { rawValue.uppercased() }

    public var koreanLabel: String {
        switch self {
        case .s: return "S등급 · 전설"
        case .a: return "A등급 · 수훈"
        case .b: return "B등급 · 통과"
        case .c: return "C등급 · 미흡"
        }
    }

    public var colorHex: String {
        switch self {
        case .s: return "#F59E0B"
        case .a: return "#10B981"
        case .b: return "#3B82F6"
        case .c: return "#64748B"
        }
    }

    public var scoreOrder: Int {
        switch self {
        case .c: return 1
        case .b: return 2
        case .a: return 3
        case .s: return 4
        }
    }

    public static func < (lhs: MatchRank, rhs: MatchRank) -> Bool {
        lhs.scoreOrder < rhs.scoreOrder
    }
}

public struct RegionalStamp: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let chapterId: String
    public let title: String
    public let districtName: String
    public let iconSymbol: String
    public let flavorText: String

    public init(
        id: String,
        chapterId: String,
        title: String,
        districtName: String,
        iconSymbol: String,
        flavorText: String
    ) {
        self.id = id
        self.chapterId = chapterId
        self.title = title
        self.districtName = districtName
        self.iconSymbol = iconSymbol
        self.flavorText = flavorText
    }
}

public struct MedalDef: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let conditionText: String
    public let iconSymbol: String
    public let colorHex: String

    public init(
        id: String,
        title: String,
        conditionText: String,
        iconSymbol: String,
        colorHex: String
    ) {
        self.id = id
        self.title = title
        self.conditionText = conditionText
        self.iconSymbol = iconSymbol
        self.colorHex = colorHex
    }
}

public struct ProvinceGroup: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let chapters: [ChapterDefinition]

    public init(id: String, name: String, chapters: [ChapterDefinition]) {
        self.id = id
        self.name = name
        self.chapters = chapters
    }
}

public enum EquipmentKind: String, Codable, Sendable, CaseIterable, Equatable {
    // Thief (6)
    case waitTaxi
    case decoyBag
    case stationBike
    case treasureBait
    case metroExpress
    case cctvLoop
    // Police (6)
    case verifyBoarding
    case roadblock
    case silentSiren
    case droneRecon
    case undercoverTaxi
    case citywideAlert

    public var ownerRole: GameRole {
        switch self {
        case .waitTaxi, .decoyBag, .stationBike, .treasureBait, .metroExpress, .cctvLoop:
            return .thief
        case .verifyBoarding, .roadblock, .silentSiren, .droneRecon, .undercoverTaxi, .citywideAlert:
            return .police
        }
    }

    public static var policeLoadoutOptions: [EquipmentKind] {
        [.roadblock, .verifyBoarding, .silentSiren, .droneRecon, .undercoverTaxi, .citywideAlert]
    }

    public static var thiefLoadoutOptions: [EquipmentKind] {
        [.waitTaxi, .decoyBag, .stationBike, .treasureBait, .metroExpress, .cctvLoop]
    }

    public var displayName: String {
        switch self {
        case .waitTaxi: return "대기 택시 예약"
        case .decoyBag: return "가짜 가방 전달"
        case .stationBike: return "환승 보관함 자전거"
        case .treasureBait: return "보물 미끼"
        case .metroExpress: return "지하철 급행패스"
        case .cctvLoop: return "CCTV 루프"
        case .verifyBoarding: return "승차 대조"
        case .roadblock: return "이동 검문"
        case .silentSiren: return "무전 침묵"
        case .droneRecon: return "드론 정찰"
        case .undercoverTaxi: return "위장 잠복택시"
        case .citywideAlert: return "광역 수배령"
        }
    }

    public var shortLabel: String {
        switch self {
        case .waitTaxi: return "택시예약"
        case .decoyBag: return "가짜가방"
        case .stationBike: return "보관자전거"
        case .treasureBait: return "보물미끼"
        case .metroExpress: return "급행패스"
        case .cctvLoop: return "CCTV루프"
        case .verifyBoarding: return "승차대조"
        case .roadblock: return "이동검문"
        case .silentSiren: return "무전침묵"
        case .droneRecon: return "드론정찰"
        case .undercoverTaxi: return "잠복택시"
        case .citywideAlert: return "광역수배"
        }
    }

    /// Cost in 만 원. For `waitTaxi`, 30 is deposit (70 remainder locked). `metroExpress` is free.
    public var cost: Int {
        switch self {
        case .waitTaxi: return 30
        case .decoyBag: return 15
        case .stationBike: return 10
        case .treasureBait: return 15
        case .metroExpress: return 0
        case .cctvLoop: return 15
        case .verifyBoarding: return 10
        case .roadblock: return 15
        case .silentSiren: return 15
        case .droneRecon: return 15
        case .undercoverTaxi: return 15
        case .citywideAlert: return 15
        }
    }

    public var effectDescription: String {
        switch self {
        case .waitTaxi: return "계약금 30만·잔금 70만 보류, 허위 배차로 경찰 유인"
        case .decoyBag: return "현재 위치에 수상한 가방 목격 잔상 살포"
        case .stationBike: return "12초간 자전거 탑승 가속"
        case .treasureBait: return "현재 지점에 가짜 보물 레이더 파장 발신"
        case .metroExpress: return "무료 즉시 2배 지하철 급행 가속 (8초)"
        case .cctvLoop: return "10초간 모든 CCTV 포착 신호 교란·기존 핑 삭제"
        case .verifyBoarding: return "2초간 배차 지점의 실제 탑승 여부 대조"
        case .roadblock: return "2초 예고 후 14초간 도로 이동 검문 차단"
        case .silentSiren: return "14초간 도둑에게 경찰 위치 은폐"
        case .droneRecon: return "6초간 광역 정찰 — 도둑 근접 시 위치 포착"
        case .undercoverTaxi: return "다음 택시 배차 즉시 자동 대조"
        case .citywideAlert: return "10초간 시민 제보 빈도 대폭 가속"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .waitTaxi: return "car.side.front.open.fill"
        case .decoyBag: return "briefcase.fill"
        case .stationBike: return "bicycle.circle.fill"
        case .treasureBait: return "sparkles"
        case .metroExpress: return "tram.circle.fill"
        case .cctvLoop: return "video.slash.fill"
        case .verifyBoarding: return "magnifyingglass.circle.fill"
        case .roadblock: return "exclamationmark.triangle.fill"
        case .silentSiren: return "bell.slash.fill"
        case .droneRecon: return "dot.radiowaves.left.and.right"
        case .undercoverTaxi: return "car.badge.gearshape.fill"
        case .citywideAlert: return "megaphone.fill"
        }
    }
}

public enum NodeKind: String, Codable, Sendable, Equatable {
    case junction
    case station
    case facility
    case gate
    case landmark
}

public enum RoadKind: String, Codable, Sendable, Equatable {
    case alley
    case road
    case arterial
    case highway
    case metro
}

public enum GimmickKind: String, Codable, Sendable, Equatable {
    case delayedFootage   // CH.01 중구: 3분 전 영상 지연 제보
    case dualWaybill      // CH.02 동구: 17번 vs 71번 운송장
    case fountainShift    // CH.03 수성구: 분수 공연 종료 시 북문→남문 전환
    case cctvSweep        // CH.04 북구: 주기적 관제 CCTV 스캔
    case festivalJam      // CH.05 달서·달성: 축제 정체 + 빈 차량 미끼
    case finaleConvoy     // CH.06 대구 전역: 1호·2호 수송차 분산 합류
    case bridgeLift       // EP.02-1 부산 영도: 영도대교 주기적 개폐
    case hanokCrowd       // EP.02-2 경주 황리단길: 관광객 인파 감속·제보 증가

    public var displayName: String {
        switch self {
        case .delayedFootage: return "지연 영상 제보"
        case .dualWaybill: return "이중 운송장"
        case .fountainShift: return "분수 종료 · 출구 전환"
        case .cctvSweep: return "관제 CCTV 순차 스캔"
        case .festivalJam: return "축제 정체 · 빈 차량 미끼"
        case .finaleConvoy: return "이중 수송차 합류"
        case .bridgeLift: return "영도대교 개폐"
        case .hanokCrowd: return "황리단길 인파"
        }
    }
}

// MARK: - Map & Scenario Types

public struct MapNode: Codable, Sendable, Equatable, Identifiable, Hashable {
    public let id: Int
    public let name: String
    /// Normalized horizontal coordinate (0...1), aligned to diorama map image.
    public let x: Double
    /// Normalized vertical coordinate (0...1), aligned to diorama map image.
    public let y: Double
    public let kind: NodeKind
    public let facilityKind: String?
    public let isDeadEnd: Bool
    public let connectsToMetro: Bool
    public let districtTag: String

    public init(
        id: Int,
        name: String,
        x: Double,
        y: Double,
        kind: NodeKind,
        facilityKind: String? = nil,
        isDeadEnd: Bool = false,
        connectsToMetro: Bool = false,
        districtTag: String = "대구"
    ) {
        self.id = id
        self.name = name
        self.x = x
        self.y = y
        self.kind = kind
        self.facilityKind = facilityKind
        self.isDeadEnd = isDeadEnd
        self.connectsToMetro = connectsToMetro
        self.districtTag = districtTag
    }
}

public struct EdgeSplineSample: Sendable, Equatable {
    public let point: NormPoint
    public let tangentX: Double
    public let tangentY: Double
    public let isBridgeOrOverwater: Bool

    public init(point: NormPoint, tangentX: Double, tangentY: Double, isBridgeOrOverwater: Bool = false) {
        self.point = point
        self.tangentX = tangentX
        self.tangentY = tangentY
        self.isBridgeOrOverwater = isBridgeOrOverwater
    }
}

public struct MapEdge: Codable, Sendable, Equatable, Identifiable, Hashable {
    public let id: Int
    public let from: Int
    public let to: Int
    public let roadKind: RoadKind
    /// Base traversal duration in seconds at 1.0x walk speed (scaled for crisp 4–7 min matches).
    public let baseSeconds: Double
    public let hasCCTV: Bool
    public let label: String?
    /// Intermediate normalized `(0...1, 0...1)` points aligning the road/bridge/rail spline to the 2.5D map plate.
    public let waypoints: [NormPoint]
    /// True when this edge routes over a painted river/sea bridge deck.
    public let isBridgeOrOverwater: Bool

    public init(
        id: Int,
        from: Int,
        to: Int,
        roadKind: RoadKind,
        baseSeconds: Double,
        hasCCTV: Bool = false,
        label: String? = nil,
        waypoints: [NormPoint] = [],
        isBridgeOrOverwater: Bool = false
    ) {
        self.id = id
        self.from = from
        self.to = to
        self.roadKind = roadKind
        self.baseSeconds = baseSeconds
        self.hasCCTV = hasCCTV
        self.label = label
        self.waypoints = waypoints
        self.isBridgeOrOverwater = isBridgeOrOverwater
    }

    enum CodingKeys: String, CodingKey {
        case id, from, to, roadKind, baseSeconds, hasCCTV, label, waypoints, isBridgeOrOverwater
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(Int.self, forKey: .id)
        self.from = try c.decode(Int.self, forKey: .from)
        self.to = try c.decode(Int.self, forKey: .to)
        self.roadKind = try c.decode(RoadKind.self, forKey: .roadKind)
        self.baseSeconds = try c.decode(Double.self, forKey: .baseSeconds)
        self.hasCCTV = try c.decodeIfPresent(Bool.self, forKey: .hasCCTV) ?? false
        self.label = try c.decodeIfPresent(String.self, forKey: .label)
        self.waypoints = try c.decodeIfPresent([NormPoint].self, forKey: .waypoints) ?? []
        self.isBridgeOrOverwater = try c.decodeIfPresent(Bool.self, forKey: .isBridgeOrOverwater) ?? false
    }

    public func connects(_ a: Int, _ b: Int) -> Bool {
        (from == a && to == b) || (from == b && to == a)
    }

    public func otherNode(from nodeId: Int) -> Int? {
        if from == nodeId { return to }
        if to == nodeId { return from }
        return nil
    }
}

public struct TreasureRelic: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let order: Int
    public let title: String
    public let subtitle: String
    public let chapterId: String
    public let imageAssetName: String
    public let policeNote: String
    public let thiefNote: String
    public let qClue: String

    public init(
        id: String,
        order: Int,
        title: String,
        subtitle: String,
        chapterId: String,
        imageAssetName: String,
        policeNote: String,
        thiefNote: String,
        qClue: String
    ) {
        self.id = id
        self.order = order
        self.title = title
        self.subtitle = subtitle
        self.chapterId = chapterId
        self.imageAssetName = imageAssetName
        self.policeNote = policeNote
        self.thiefNote = thiefNote
        self.qClue = qClue
    }
}

public struct TreasureSpot: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let riddle: String
    public let nodeId: Int
    public let isMajorRelic: Bool
    public let relicId: String?
    public var claimedBy: GameRole?
    public var searchProgress: Double
    public var revealedPulseTimer: Double

    public init(
        id: String,
        title: String,
        riddle: String,
        nodeId: Int,
        isMajorRelic: Bool = false,
        relicId: String? = nil,
        claimedBy: GameRole? = nil,
        searchProgress: Double = 0,
        revealedPulseTimer: Double = 0
    ) {
        self.id = id
        self.title = title
        self.riddle = riddle
        self.nodeId = nodeId
        self.isMajorRelic = isMajorRelic
        self.relicId = relicId
        self.claimedBy = claimedBy
        self.searchProgress = searchProgress
        self.revealedPulseTimer = revealedPulseTimer
    }
}

public enum CharacterSpeaker: String, Codable, Sendable, Equatable, CaseIterable {
    case taesu
    case donggu
    case okbun
    case q
    case haejin
    case taesik
    case myeongja
    case culprit
    case narrator
    case sora
    case professor
    case taeo
    case pilgu
    case mincheol
    case chaDaeri
    case miran
    case bomi
    case baeChairman
    case chobora

    public var displayName: String {
        switch self {
        case .taesu: return "한태수"
        case .donggu: return "백동구"
        case .okbun: return "옥분 이모"
        case .q: return "Q"
        case .haejin: return "윤해진"
        case .taesik: return "한태식"
        case .myeongja: return "명자"
        case .culprit: return "배후"
        case .narrator: return "내레이션"
        case .sora: return "소라"
        case .professor: return "은사 교수"
        case .taeo: return "한태오"
        case .pilgu: return "강필구"
        case .mincheol: return "오민철"
        case .chaDaeri: return "차 대리"
        case .miran: return "나미란"
        case .bomi: return "한봄"
        case .baeChairman: return "배 회장"
        case .chobora: return "초보라살살"
        }
    }

    public var portraitAssetName: String {
        switch self {
        case .taesu: return "portrait_taesu"
        case .donggu: return "portrait_donggu"
        case .okbun: return "portrait_okbun"
        case .q: return "portrait_q"
        case .haejin: return "portrait_haejin"
        case .taesik: return "portrait_taesik"
        case .myeongja: return "portrait_myeongja"
        case .culprit: return "portrait_culprit"
        case .narrator: return "portrait_q"
        case .sora: return "portrait_sora"
        case .professor: return "portrait_professor"
        case .taeo: return "portrait_taesu"
        case .pilgu: return "portrait_pilgu"
        case .mincheol: return "portrait_mincheol"
        case .chaDaeri: return "portrait_cha_daeri"
        case .miran: return "portrait_miran"
        case .bomi: return "portrait_bomi"
        case .baeChairman: return "portrait_bae_chairman"
        case .chobora: return "portrait_chobora"
        }
    }

    /// Returns a higher-intensity expressive portrait variant for dramatic cutscenes/cut-ins when available.
    public func portraitAssetName(for mood: CutsceneMood) -> String {
        switch (self, mood) {
        case (.taesu, .tense), (.taesu, .twist),
             (.taeo, .tense), (.taeo, .twist):
            return "portrait_taesu_intense"
        case (.donggu, .tense), (.donggu, .twist):
            return "portrait_donggu_smirk"
        default:
            return portraitAssetName
        }
    }

    public var badgeColorHex: String {
        switch self {
        case .taesu: return "#2B6CB0"
        case .donggu: return "#D97706"
        case .okbun: return "#B45309"
        case .q: return "#0D9488"
        case .haejin: return "#7C3AED"
        case .taesik: return "#0284C7"
        case .myeongja: return "#BE185D"
        case .culprit: return "#B91C1C"
        case .narrator: return "#475569"
        case .sora: return "#EC4899"
        case .professor: return "#6366F1"
        case .taeo: return "#0EA5E9"
        case .pilgu: return "#10B981"
        case .mincheol: return "#F97316"
        case .chaDaeri: return "#8B5CF6"
        case .miran: return "#14B8A6"
        case .bomi: return "#FBBF24"
        case .baeChairman: return "#DC2626"
        case .chobora: return "#F43F5E"
        }
    }
}

// MARK: - Career & Dual-Perspective Story Frameworks

public enum PoliceCareerRank: String, Codable, Sendable, CaseIterable, Equatable, Comparable {
    case sunGyeong
    case gyeongJang
    case gyeongSa
    case gyeongWi
    case gyeongGam
    case gyeongJeong
    case chongGyeong
    case gyeongMuGwan
    case chiAnGam
    case chiAnJeongGam
    case chiAnChongGam

    public var koreanLabel: String {
        switch self {
        case .sunGyeong: return "순경"
        case .gyeongJang: return "경장"
        case .gyeongSa: return "경사"
        case .gyeongWi: return "경위"
        case .gyeongGam: return "경감"
        case .gyeongJeong: return "경정"
        case .chongGyeong: return "총경"
        case .gyeongMuGwan: return "경무관"
        case .chiAnGam: return "치안감"
        case .chiAnJeongGam: return "치안정감"
        case .chiAnChongGam: return "치안총감"
        }
    }

    public var badgeSubtitle: String {
        switch self {
        case .sunGyeong: return "첫 출근 · 대구중부서"
        case .gyeongJang: return "초동 검거 유공자"
        case .gyeongSa: return "골목 추격 베테랑"
        case .gyeongWi: return "지구대·광역수사 팀장"
        case .gyeongGam: return "전국 수사망 연결"
        case .gyeongJeong: return "특수본 수사 과장"
        case .chongGyeong: return "경찰서장 · 광역 지휘"
        case .gyeongMuGwan: return "지방청 수사부장"
        case .chiAnGam: return "지방경찰청장"
        case .chiAnJeongGam: return "최종 결전 직전 · 차기 총장 후보"
        case .chiAnChongGam: return "경찰청장 취임 · 전국 완주"
        }
    }

    public var minClears: Int {
        switch self {
        case .sunGyeong: return 0
        case .gyeongJang: return 1
        case .gyeongSa: return 4
        case .gyeongWi: return 8
        case .gyeongGam: return 13
        case .gyeongJeong: return 19
        case .chongGyeong: return 26
        case .gyeongMuGwan: return 34
        case .chiAnGam: return 43
        case .chiAnJeongGam: return 53
        case .chiAnChongGam: return 62
        }
    }

    public var colorHex: String {
        switch self {
        case .sunGyeong: return "#64748B"
        case .gyeongJang: return "#3B82F6"
        case .gyeongSa: return "#2563EB"
        case .gyeongWi: return "#0EA5E9"
        case .gyeongGam: return "#0D9488"
        case .gyeongJeong: return "#10B981"
        case .chongGyeong: return "#6366F1"
        case .gyeongMuGwan: return "#8B5CF6"
        case .chiAnGam: return "#D97706"
        case .chiAnJeongGam: return "#EA580C"
        case .chiAnChongGam: return "#F59E0B"
        }
    }

    public static func rank(forClearedCount count: Int) -> PoliceCareerRank {
        let clamped = max(0, count)
        var resolved: PoliceCareerRank = .sunGyeong
        for rank in allCases where clamped >= rank.minClears {
            resolved = rank
        }
        return resolved
    }

    public static func < (lhs: PoliceCareerRank, rhs: PoliceCareerRank) -> Bool {
        lhs.minClears < rhs.minClears
    }
}

public enum ThiefBountyTier: String, Codable, Sendable, CaseIterable, Equatable, Comparable {
    case rookie
    case firstWanted
    case cityPhantom
    case interprovincial
    case nationalNotorious
    case legendaryGhost
    case mostWanted
    case vanishedLegend

    public var koreanLabel: String {
        switch self {
        case .rookie: return "미등록 신참"
        case .firstWanted: return "초범 수배"
        case .cityPhantom: return "도심의 그림자"
        case .interprovincial: return "광역 지명수배"
        case .nationalNotorious: return "전국 악명 수배"
        case .legendaryGhost: return "전설의 유령"
        case .mostWanted: return "최우선 수배범"
        case .vanishedLegend: return "사라진 전설"
        }
    }

    public var bountyText: String {
        switch self {
        case .rookie: return "0원"
        case .firstWanted: return "100만 원"
        case .cityPhantom: return "1,000만 원"
        case .interprovincial: return "5,000만 원"
        case .nationalNotorious: return "1억 원"
        case .legendaryGhost: return "5억 원"
        case .mostWanted: return "10억 원"
        case .vanishedLegend: return "최고 현상금"
        }
    }

    public var tagline: String {
        switch self {
        case .rookie: return "이름도 사진도 없는 빈 수배서"
        case .firstWanted: return "교동 새벽 은장식 탈출 직후 첫 인쇄"
        case .cityPhantom: return "대구 전역이 한 사람의 그림자를 쫓는다"
        case .interprovincial: return "권역 간 고속도로와 철길을 넘나든다"
        case .nationalNotorious: return "은색 새 문양이 전국 뉴스에 올랐다"
        case .legendaryGhost: return "CCTV가 돌아가도 3분 늦게 찍힌다"
        case .mostWanted: return "전국 합동수사본부가 마지막 다리를 봉쇄한다"
        case .vanishedLegend: return "이후 확인된 목격 기록 없음"
        }
    }

    public var minClears: Int {
        switch self {
        case .rookie: return 0
        case .firstWanted: return 1
        case .cityPhantom: return 5
        case .interprovincial: return 12
        case .nationalNotorious: return 22
        case .legendaryGhost: return 35
        case .mostWanted: return 50
        case .vanishedLegend: return 62
        }
    }

    public var colorHex: String {
        switch self {
        case .rookie: return "#64748B"
        case .firstWanted: return "#F59E0B"
        case .cityPhantom: return "#D97706"
        case .interprovincial: return "#EA580C"
        case .nationalNotorious: return "#DC2626"
        case .legendaryGhost: return "#B91C1C"
        case .mostWanted: return "#9333EA"
        case .vanishedLegend: return "#18181B"
        }
    }

    public static func tier(forClearedCount count: Int) -> ThiefBountyTier {
        let clamped = max(0, count)
        var resolved: ThiefBountyTier = .rookie
        for tier in allCases where clamped >= tier.minClears {
            resolved = tier
        }
        return resolved
    }

    public static func < (lhs: ThiefBountyTier, rhs: ThiefBountyTier) -> Bool {
        lhs.minClears < rhs.minClears
    }
}

public struct StoryEpisodeDossier: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let provinceId: String
    public let episodeCode: String
    public let title: String
    public let tagline: String
    public let suspectName: String
    public let suspectSpeaker: CharacterSpeaker
    public let policePerspectiveSummary: String
    public let thiefPerspectiveSummary: String
    public let twistSummary: String
    public let keyQuote: String
    public let lifeStageNote: String

    public init(
        id: String,
        provinceId: String,
        episodeCode: String,
        title: String,
        tagline: String,
        suspectName: String,
        suspectSpeaker: CharacterSpeaker,
        policePerspectiveSummary: String,
        thiefPerspectiveSummary: String,
        twistSummary: String,
        keyQuote: String,
        lifeStageNote: String
    ) {
        self.id = id
        self.provinceId = provinceId
        self.episodeCode = episodeCode
        self.title = title
        self.tagline = tagline
        self.suspectName = suspectName
        self.suspectSpeaker = suspectSpeaker
        self.policePerspectiveSummary = policePerspectiveSummary
        self.thiefPerspectiveSummary = thiefPerspectiveSummary
        self.twistSummary = twistSummary
        self.keyQuote = keyQuote
        self.lifeStageNote = lifeStageNote
    }
}

public struct ForeshadowThread: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let fromProvinceId: String
    public let toProvinceId: String
    public let clueTitle: String
    public let setupDetail: String
    public let payoffDetail: String

    public init(
        id: String,
        fromProvinceId: String,
        toProvinceId: String,
        clueTitle: String,
        setupDetail: String,
        payoffDetail: String
    ) {
        self.id = id
        self.fromProvinceId = fromProvinceId
        self.toProvinceId = toProvinceId
        self.clueTitle = clueTitle
        self.setupDetail = setupDetail
        self.payoffDetail = payoffDetail
    }
}

public enum CutsceneMood: String, Codable, Sendable, Equatable {
    case normal
    case tense
    case twist
    case warm
}

public struct CutsceneBeat: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let speaker: CharacterSpeaker
    public let text: String
    public let mood: CutsceneMood
    public let triggerBlackAndWhiteSlash: Bool
    public let cutsceneImageName: String?
    public let portraitOverride: String?

    public init(
        id: String,
        speaker: CharacterSpeaker,
        text: String,
        mood: CutsceneMood = .normal,
        triggerBlackAndWhiteSlash: Bool = false,
        cutsceneImageName: String? = nil,
        portraitOverride: String? = nil
    ) {
        self.id = id
        self.speaker = speaker
        self.text = text
        self.mood = mood
        self.triggerBlackAndWhiteSlash = triggerBlackAndWhiteSlash
        self.cutsceneImageName = cutsceneImageName
        self.portraitOverride = portraitOverride
    }
}

public struct ChapterDefinition: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let index: Int
    public let code: String
    public let districtName: String
    public let title: String
    public let subtitle: String
    public let gimmick: GimmickKind
    public let gimmickSummary: String
    public let timeOfDay: TimeOfDay
    public let mapBaseAsset: String
    public let mapGlowAsset: String
    public let regionPackId: String
    public let biome: BiomeKind
    public let biomeTag: String
    public let stampId: String?
    public let isFreeTrial: Bool
    public let recommendedMinutes: Int
    public let nodes: [MapNode]
    public let edges: [MapEdge]
    public let metroLoopNodeIds: [Int]
    public let transitKind: TransitKind
    public let transitLineHex: String
    public let policeStartNode: Int
    public let policeStartNodeSecondary: Int
    public let thiefStartNode: Int
    public let extractionNodeIds: [Int]
    public let alternateExtractionNodeIds: [Int]
    public let treasureSpots: [TreasureSpot]
    public let majorRelic: TreasureRelic
    public let policeOpeningCutscene: [CutsceneBeat]
    public let thiefOpeningCutscene: [CutsceneBeat]
    public let policeTwistCutscene: [CutsceneBeat]
    public let thiefTwistCutscene: [CutsceneBeat]
    public let policeWinCutscene: [CutsceneBeat]
    public let policeLoseCutscene: [CutsceneBeat]
    public let thiefWinCutscene: [CutsceneBeat]
    public let thiefLoseCutscene: [CutsceneBeat]
    public let cookieCutscene: [CutsceneBeat]

    public init(
        id: String,
        index: Int,
        code: String,
        districtName: String,
        title: String,
        subtitle: String,
        gimmick: GimmickKind,
        gimmickSummary: String,
        timeOfDay: TimeOfDay,
        mapBaseAsset: String,
        mapGlowAsset: String,
        regionPackId: String? = nil,
        biome: BiomeKind = .metroDowntown,
        biomeTag: String? = nil,
        stampId: String? = nil,
        isFreeTrial: Bool,
        recommendedMinutes: Int,
        nodes: [MapNode],
        edges: [MapEdge],
        metroLoopNodeIds: [Int],
        transitKind: TransitKind = .subway,
        transitLineHex: String = "#8B5CF6",
        policeStartNode: Int,
        policeStartNodeSecondary: Int,
        thiefStartNode: Int,
        extractionNodeIds: [Int],
        alternateExtractionNodeIds: [Int],
        treasureSpots: [TreasureSpot],
        majorRelic: TreasureRelic,
        policeOpeningCutscene: [CutsceneBeat],
        thiefOpeningCutscene: [CutsceneBeat],
        policeTwistCutscene: [CutsceneBeat],
        thiefTwistCutscene: [CutsceneBeat],
        policeWinCutscene: [CutsceneBeat],
        policeLoseCutscene: [CutsceneBeat],
        thiefWinCutscene: [CutsceneBeat],
        thiefLoseCutscene: [CutsceneBeat],
        cookieCutscene: [CutsceneBeat]
    ) {
        self.id = id
        self.index = index
        self.code = code
        self.districtName = districtName
        self.title = title
        self.subtitle = subtitle
        self.gimmick = gimmick
        self.gimmickSummary = gimmickSummary
        self.timeOfDay = timeOfDay
        self.mapBaseAsset = mapBaseAsset
        self.mapGlowAsset = mapGlowAsset
        self.regionPackId = regionPackId ?? id
        self.biome = biome
        self.biomeTag = biomeTag ?? biome.rawValue
        self.stampId = stampId
        self.isFreeTrial = isFreeTrial
        self.recommendedMinutes = recommendedMinutes
        self.nodes = nodes
        self.edges = edges
        self.metroLoopNodeIds = metroLoopNodeIds
        self.transitKind = transitKind
        self.transitLineHex = transitLineHex
        self.policeStartNode = policeStartNode
        self.policeStartNodeSecondary = policeStartNodeSecondary
        self.thiefStartNode = thiefStartNode
        self.extractionNodeIds = extractionNodeIds
        self.alternateExtractionNodeIds = alternateExtractionNodeIds
        self.treasureSpots = treasureSpots
        self.majorRelic = majorRelic
        self.policeOpeningCutscene = policeOpeningCutscene
        self.thiefOpeningCutscene = thiefOpeningCutscene
        self.policeTwistCutscene = policeTwistCutscene
        self.thiefTwistCutscene = thiefTwistCutscene
        self.policeWinCutscene = policeWinCutscene
        self.policeLoseCutscene = policeLoseCutscene
        self.thiefWinCutscene = thiefWinCutscene
        self.thiefLoseCutscene = thiefLoseCutscene
        self.cookieCutscene = cookieCutscene
    }

    public func openingCutscene(role: GameRole) -> [CutsceneBeat] {
        role == .police ? policeOpeningCutscene : thiefOpeningCutscene
    }

    public func twistCutscene(role: GameRole) -> [CutsceneBeat] {
        role == .police ? policeTwistCutscene : thiefTwistCutscene
    }

    public func endingCutscene(role: GameRole, won: Bool) -> [CutsceneBeat] {
        switch (role, won) {
        case (.police, true): return policeWinCutscene
        case (.police, false): return policeLoseCutscene
        case (.thief, true): return thiefWinCutscene
        case (.thief, false): return thiefLoseCutscene
        }
    }

    public func node(id: Int) -> MapNode? {
        nodes.first(where: { $0.id == id })
    }

    public func edge(id: Int) -> MapEdge? {
        edges.first(where: { $0.id == id })
    }

    public func edge(between a: Int, and b: Int) -> MapEdge? {
        edges.first(where: { $0.connects(a, b) })
    }

    public func adjacentEdges(from nodeId: Int) -> [MapEdge] {
        edges.filter { $0.from == nodeId || $0.to == nodeId }
    }

    // MARK: - 2.5D Curved Edge Splines (Catmull-Rom, Arc-Length Parameterized)

    /// Returns ordered normalized control points `[from, ...waypoints, to]`.
    public func controlPoints(for edge: MapEdge, fromNodeId: Int, toNodeId: Int) -> [NormPoint] {
        guard let a = node(id: fromNodeId), let b = node(id: toNodeId) else { return [] }
        let pStart = NormPoint(x: a.x, y: a.y)
        let pEnd = NormPoint(x: b.x, y: b.y)
        if edge.waypoints.isEmpty {
            return [pStart, pEnd]
        }
        let orderedWaypoints: [NormPoint] = (edge.from == fromNodeId && edge.to == toNodeId)
            ? edge.waypoints
            : Array(edge.waypoints.reversed())
        return [pStart] + orderedWaypoints + [pEnd]
    }

    /// Evaluates a smooth, overshoot-free cubic Hermite spline polyline (clamped chord-length tangents)
    /// through an edge's control points so roads and bridges hug painted corridors with zero S-loops.
    public func edgePolyline(for edge: MapEdge, fromNodeId: Int, toNodeId: Int, subdivisionsPerSpan: Int = 14) -> [NormPoint] {
        let ctrl = controlPoints(for: edge, fromNodeId: fromNodeId, toNodeId: toNodeId)
        guard ctrl.count >= 2 else { return ctrl }
        if ctrl.count == 2 {
            return ctrl
        }
        let n = ctrl.count
        var segLen = [Double](repeating: 0.0, count: n - 1)
        for i in 0..<(n - 1) {
            segLen[i] = max(hypot(ctrl[i + 1].x - ctrl[i].x, ctrl[i + 1].y - ctrl[i].y), 0.0001)
        }
        // Compute clamped Hermite tangents per control point (prevents overshoot when span lengths differ sharply).
        var tangents = [NormPoint](repeating: NormPoint(x: 0, y: 0), count: n)
        for i in 0..<n {
            if i == 0 {
                tangents[i] = NormPoint(
                    x: (ctrl[1].x - ctrl[0].x) * 0.85,
                    y: (ctrl[1].y - ctrl[0].y) * 0.85
                )
            } else if i == n - 1 {
                tangents[i] = NormPoint(
                    x: (ctrl[n - 1].x - ctrl[n - 2].x) * 0.85,
                    y: (ctrl[n - 1].y - ctrl[n - 2].y) * 0.85
                )
            } else {
                let dPrev = segLen[i - 1]
                let dNext = segLen[i]
                let vx = (ctrl[i + 1].x - ctrl[i - 1].x)
                let vy = (ctrl[i + 1].y - ctrl[i - 1].y)
                let vLen = max(hypot(vx, vy), 0.0001)
                // Unit bisector direction scaled gently by shortest adjacent span (max 0.85x span length)
                let targetScale = min(dPrev, dNext) * 0.72
                tangents[i] = NormPoint(x: (vx / vLen) * targetScale, y: (vy / vLen) * targetScale)
            }
        }
        let steps = max(4, subdivisionsPerSpan)
        var out: [NormPoint] = []
        out.reserveCapacity((n - 1) * steps + 1)
        for i in 0..<(n - 1) {
            let p0 = ctrl[i]
            let p1 = ctrl[i + 1]
            // Clamp per-span tangent magnitude to the span's own length to guarantee monotonicity & zero loops.
            let spanMax = segLen[i] * 0.90
            let m0Raw = hypot(tangents[i].x, tangents[i].y)
            let m1Raw = hypot(tangents[i + 1].x, tangents[i + 1].y)
            let m0Scale = m0Raw > spanMax ? (spanMax / m0Raw) : 1.0
            let m1Scale = m1Raw > spanMax ? (spanMax / m1Raw) : 1.0
            let m0x = tangents[i].x * m0Scale, m0y = tangents[i].y * m0Scale
            let m1x = tangents[i + 1].x * m1Scale, m1y = tangents[i + 1].y * m1Scale

            let count = (i == n - 2) ? steps : (steps - 1)
            for s in 0...count {
                let t = Double(s) / Double(steps)
                let t2 = t * t
                let t3 = t2 * t
                let h00 = 2.0 * t3 - 3.0 * t2 + 1.0
                let h10 = t3 - 2.0 * t2 + t
                let h01 = -2.0 * t3 + 3.0 * t2
                let h11 = t3 - t2
                let x = h00 * p0.x + h10 * m0x + h01 * p1.x + h11 * m1x
                let y = h00 * p0.y + h10 * m0y + h01 * p1.y + h11 * m1y
                out.append(NormPoint(
                    x: max(0.02, min(0.98, x)),
                    y: max(0.02, min(0.98, y))
                ))
            }
        }
        return out
    }

    /// Samples position + unit tangent along an edge's curved spline at arc-length fraction `progress` (`0...1`).
    public func sampleEdge(edge: MapEdge, fromNodeId: Int, toNodeId: Int, progress: Double) -> EdgeSplineSample {
        let poly = edgePolyline(for: edge, fromNodeId: fromNodeId, toNodeId: toNodeId, subdivisionsPerSpan: 12)
        return Self.samplePolyline(poly, progress: progress, isBridge: edge.isBridgeOrOverwater)
    }

    /// Samples position + unit tangent between any two node IDs (prefers matching edge spline if connected).
    public func sampleNodePair(fromNodeId: Int, toNodeId: Int, roadKind: RoadKind = .road, progress: Double) -> EdgeSplineSample {
        if let e = edges.first(where: { $0.connects(fromNodeId, toNodeId) && $0.roadKind == roadKind })
            ?? edge(between: fromNodeId, and: toNodeId) {
            return sampleEdge(edge: e, fromNodeId: fromNodeId, toNodeId: toNodeId, progress: progress)
        }
        guard let a = node(id: fromNodeId), let b = node(id: toNodeId) else {
            return EdgeSplineSample(point: NormPoint(x: 0.5, y: 0.5), tangentX: 1.0, tangentY: 0.0, isBridgeOrOverwater: false)
        }
        let dx = b.x - a.x
        let dy = b.y - a.y
        let len = max(hypot(dx, dy), 0.0001)
        let t = max(0.0, min(1.0, progress))
        return EdgeSplineSample(
            point: NormPoint(x: a.x + dx * t, y: a.y + dy * t),
            tangentX: dx / len,
            tangentY: dy / len,
            isBridgeOrOverwater: false
        )
    }

    /// Approximate arc length of an edge spline in normalized map coordinates.
    public func edgeArcLength(edge: MapEdge) -> Double {
        let poly = edgePolyline(for: edge, fromNodeId: edge.from, toNodeId: edge.to, subdivisionsPerSpan: 10)
        guard poly.count >= 2 else { return 0.0001 }
        var total = 0.0
        for i in 0..<(poly.count - 1) {
            total += hypot(poly[i + 1].x - poly[i].x, poly[i + 1].y - poly[i].y)
        }
        return max(total, 0.0001)
    }

    public static func samplePolyline(_ poly: [NormPoint], progress: Double, isBridge: Bool = false) -> EdgeSplineSample {
        guard poly.count >= 2 else {
            let p = poly.first ?? NormPoint(x: 0.5, y: 0.5)
            return EdgeSplineSample(point: p, tangentX: 1.0, tangentY: 0.0, isBridgeOrOverwater: isBridge)
        }
        var cum: [Double] = [0.0]
        cum.reserveCapacity(poly.count)
        for i in 0..<(poly.count - 1) {
            let d = hypot(poly[i + 1].x - poly[i].x, poly[i + 1].y - poly[i].y)
            cum.append(cum[i] + d)
        }
        let total = cum[cum.count - 1]
        guard total > 0.0001 else {
            return EdgeSplineSample(point: poly[0], tangentX: 1.0, tangentY: 0.0, isBridgeOrOverwater: isBridge)
        }
        let targetDist = max(0.0, min(1.0, progress)) * total
        var segIdx = 0
        while segIdx < poly.count - 2 && cum[segIdx + 1] < targetDist {
            segIdx += 1
        }
        let segLen = max(cum[segIdx + 1] - cum[segIdx], 0.0001)
        let localT = max(0.0, min(1.0, (targetDist - cum[segIdx]) / segLen))
        let a = poly[segIdx]
        let b = poly[segIdx + 1]
        let dx = b.x - a.x
        let dy = b.y - a.y
        let rawLen = max(hypot(dx, dy), 0.0001)
        return EdgeSplineSample(
            point: NormPoint(x: a.x + dx * localT, y: a.y + dy * localT),
            tangentX: dx / rawLen,
            tangentY: dy / rawLen,
            isBridgeOrOverwater: isBridge
        )
    }
}

// MARK: - Live Simulation State Types

public struct UnitState: Codable, Sendable, Equatable, Identifiable {
    public let id: Int
    public let role: GameRole
    public var label: String
    public var speaker: CharacterSpeaker
    public var currentNodeId: Int
    public var edgeId: Int?
    public var toNodeId: Int?
    public var progress: Double
    public var transport: TransportMode
    public var speedBoostTimer: Double
    public var targetQueue: [Int]
    public var blockingEdgeId: Int?
    public var blockingPrepTimer: Double
    public var blockingActiveTimer: Double
    public var blockCooldown: Double
    public var silentSirenTimer: Double
    public var verifyingTimer: Double
    public var verifyingNodeId: Int?
    public var disguiseTimer: Double
    public var disguiseCharges: Int
    public var decoyBagNodeId: Int?
    public var decoyBagTimer: Double
    public var stamina: Double
    public var portraitOverride: String?
    public var pendingMetroUTurn: Bool
    public var metroReturnNodeId: Int?

    public var resolvedPortraitAssetName: String {
        portraitOverride ?? speaker.portraitAssetName
    }

    public init(
        id: Int,
        role: GameRole,
        label: String,
        speaker: CharacterSpeaker,
        currentNodeId: Int,
        transport: TransportMode = .walk,
        disguiseCharges: Int = 1,
        portraitOverride: String? = nil,
        pendingMetroUTurn: Bool = false,
        metroReturnNodeId: Int? = nil
    ) {
        self.id = id
        self.role = role
        self.label = label
        self.speaker = speaker
        self.currentNodeId = currentNodeId
        self.edgeId = nil
        self.toNodeId = nil
        self.progress = 0
        self.transport = transport
        self.speedBoostTimer = 0
        self.targetQueue = []
        self.blockingEdgeId = nil
        self.blockingPrepTimer = 0
        self.blockingActiveTimer = 0
        self.blockCooldown = 0
        self.silentSirenTimer = 0
        self.verifyingTimer = 0
        self.verifyingNodeId = nil
        self.disguiseTimer = 0
        self.disguiseCharges = disguiseCharges
        self.decoyBagNodeId = nil
        self.decoyBagTimer = 0
        self.stamina = 1.0
        self.portraitOverride = portraitOverride
        self.pendingMetroUTurn = pendingMetroUTurn
        self.metroReturnNodeId = metroReturnNodeId
    }

    public var isMoving: Bool { edgeId != nil && toNodeId != nil }
    public var isBlocking: Bool { blockingEdgeId != nil && (blockingPrepTimer > 0 || blockingActiveTimer > 0) }
    public var isBlockActive: Bool { blockingEdgeId != nil && blockingPrepTimer <= 0 && blockingActiveTimer > 0 }
}

public struct TaxiBooking: Codable, Sendable, Equatable {
    public let fromNodeId: Int
    public let toNodeId: Int
    public let depositPaid: Int
    public let lockedRemainder: Int
    public var dispatchSentToPolice: Bool
    public var dispatchDelayRemaining: Double
    public var timeRemaining: Double
    public var cancelled: Bool

    public init(
        fromNodeId: Int,
        toNodeId: Int,
        depositPaid: Int = 30,
        lockedRemainder: Int = 70,
        dispatchSentToPolice: Bool = false,
        dispatchDelayRemaining: Double = 1.0,
        timeRemaining: Double = 22.0,
        cancelled: Bool = false
    ) {
        self.fromNodeId = fromNodeId
        self.toNodeId = toNodeId
        self.depositPaid = depositPaid
        self.lockedRemainder = lockedRemainder
        self.dispatchSentToPolice = dispatchSentToPolice
        self.dispatchDelayRemaining = dispatchDelayRemaining
        self.timeRemaining = timeRemaining
        self.cancelled = cancelled
    }
}

public struct Ledger: Codable, Sendable, Equatable {
    public var startCash: Int
    public var addedIncome: Int
    public var confirmedSpent: Int
    public var lockedBalance: Int

    public init(startCash: Int, addedIncome: Int = 0, confirmedSpent: Int = 0, lockedBalance: Int = 0) {
        self.startCash = startCash
        self.addedIncome = addedIncome
        self.confirmedSpent = confirmedSpent
        self.lockedBalance = lockedBalance
    }

    public var balance: Int { startCash + addedIncome - confirmedSpent }
    public var available: Int { balance - lockedBalance }

    /// Strict accounting invariant: never negative, never double-charged, locked never exceeds balance.
    public var isValid: Bool {
        startCash >= 0 &&
        addedIncome >= 0 &&
        confirmedSpent >= 0 &&
        lockedBalance >= 0 &&
        balance >= 0 &&
        lockedBalance <= balance &&
        available >= 0
    }

    public mutating func spend(_ amount: Int) -> Bool {
        guard amount >= 0, available >= amount else { return false }
        confirmedSpent += amount
        return true
    }

    public mutating func earn(_ amount: Int) {
        guard amount >= 0 else { return }
        addedIncome += amount
    }

    public mutating func lock(_ amount: Int) -> Bool {
        guard amount >= 0, available >= amount else { return false }
        lockedBalance += amount
        return true
    }

    public mutating func unlock(_ amount: Int) {
        lockedBalance = max(0, lockedBalance - max(0, amount))
    }
}

public enum EvidencePingKind: String, Codable, Sendable, Equatable {
    case sighting
    case dispatch
    case cctv
    case treasurePulse
    case delayedFootage
    case waybill
}

public struct EvidencePing: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let nodeId: Int
    public let label: String
    public let kind: EvidencePingKind
    public let timestamp: Double
    public let ageLimit: Double
    public let isExact: Bool

    public init(
        id: String,
        nodeId: Int,
        label: String,
        kind: EvidencePingKind,
        timestamp: Double,
        ageLimit: Double = 18.0,
        isExact: Bool = false
    ) {
        self.id = id
        self.nodeId = nodeId
        self.label = label
        self.kind = kind
        self.timestamp = timestamp
        self.ageLimit = ageLimit
        self.isExact = isExact
    }

    public func isExpired(at currentTime: Double) -> Bool {
        currentTime - timestamp >= ageLimit
    }
}

public enum HighlightKind: String, Codable, Sendable, Equatable {
    case bluffSuccess
    case bluffCaught
    case pinchArrest
    case treasureClaimed
    case nearMiss
    case disguiseEscape
    case brokerEscape
    case gimmickShift
    case criticalDig
    case mindGameWin
    case clutchEscape
    case clutchArrest
}

public struct HighlightEvent: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let timestamp: Double
    public let kind: HighlightKind
    public let title: String
    public let detail: String
    public let nodeId: Int?

    public init(
        id: String,
        timestamp: Double,
        kind: HighlightKind,
        title: String,
        detail: String,
        nodeId: Int? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.kind = kind
        self.title = title
        self.detail = detail
        self.nodeId = nodeId
    }
}

public struct NormPoint: Codable, Sendable, Equatable, Hashable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public enum FieldItemKind: String, Codable, Sendable, CaseIterable, Equatable {
    // Police (3)
    case empPulse
    case chopperBeam
    case flashRoadblock
    // Thief (3)
    case smokeBomb
    case phantomSiren
    case nitroBoost

    public var ownerRole: GameRole {
        switch self {
        case .empPulse, .chopperBeam, .flashRoadblock: return .police
        case .smokeBomb, .phantomSiren, .nitroBoost: return .thief
        }
    }

    public static var policeItems: [FieldItemKind] { [.empPulse, .chopperBeam, .flashRoadblock] }
    public static var thiefItems: [FieldItemKind] { [.smokeBomb, .phantomSiren, .nitroBoost] }

    public var displayName: String {
        switch self {
        case .empPulse: return "EMP 재머"
        case .chopperBeam: return "헬기 서치라이트"
        case .flashRoadblock: return "긴급 바리케이드"
        case .smokeBomb: return "연막탄 투척"
        case .phantomSiren: return "위조 신호기"
        case .nitroBoost: return "니트로 이탈"
        }
    }

    public var shortLabel: String {
        switch self {
        case .empPulse: return "EMP"
        case .chopperBeam: return "헬기"
        case .flashRoadblock: return "급검문"
        case .smokeBomb: return "연막탄"
        case .phantomSiren: return "위조신호"
        case .nitroBoost: return "니트로"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .empPulse: return "bolt.horizontal.circle.fill"
        case .chopperBeam: return "flashlight.on.fill"
        case .flashRoadblock: return "shield.lefthalf.filled"
        case .smokeBomb: return "smoke.fill"
        case .phantomSiren: return "antenna.radiowaves.left.and.right"
        case .nitroBoost: return "flame.circle.fill"
        }
    }

    public var effectSummary: String {
        switch self {
        case .empPulse: return "4.5초간 도둑 둔화 · 변장/은신 강제 해제 · 정밀 포착"
        case .chopperBeam: return "7초간 헬기 조명으로 도둑 위치 실시간 노출"
        case .flashRoadblock: return "도둑 인근 도로 즉시 0.3초 바리케이드 봉쇄"
        case .smokeBomb: return "주변 경찰 1.6초 경직 · 2.2초 은신 · 열흔적 제거"
        case .phantomSiren: return "먼 지점에 가짜 목격·CCTV 신호 동시 살포"
        case .nitroBoost: return "4.5초 폭발 가속 · 포위율 30% 즉시 감소"
        }
    }
}

public struct FieldItemDrop: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let nodeId: Int
    public let spawnTime: Double

    public init(id: String, nodeId: Int, spawnTime: Double) {
        self.id = id
        self.nodeId = nodeId
        self.spawnTime = spawnTime
    }
}

public struct HeatTrailPoint: Codable, Sendable, Equatable {
    public let x: Double
    public let y: Double
    public var intensity: Double

    public init(x: Double, y: Double, intensity: Double = 1.0) {
        self.x = x
        self.y = y
        self.intensity = intensity
    }
}

public struct ReplaySnapshot: Codable, Sendable, Equatable {
    public let time: Double
    public let policePositions: [Int: NormPoint]
    public let thiefPosition: NormPoint
    public let thiefVisibleToPolice: Bool
    public let surroundPercent: Double
    public let activeDispatchNodeId: Int?
    public let blockedEdgeIds: [Int]
    public let treasureClaimedIds: [String]

    public init(
        time: Double,
        policePositions: [Int: NormPoint],
        thiefPosition: NormPoint,
        thiefVisibleToPolice: Bool,
        surroundPercent: Double,
        activeDispatchNodeId: Int?,
        blockedEdgeIds: [Int],
        treasureClaimedIds: [String]
    ) {
        self.time = time
        self.policePositions = policePositions
        self.thiefPosition = thiefPosition
        self.thiefVisibleToPolice = thiefVisibleToPolice
        self.surroundPercent = surroundPercent
        self.activeDispatchNodeId = activeDispatchNodeId
        self.blockedEdgeIds = blockedEdgeIds
        self.treasureClaimedIds = treasureClaimedIds
    }
}

public struct MatchOutcome: Codable, Sendable, Equatable {
    public let won: Bool
    public let winner: GameRole
    public let reason: String
    public let elapsedSeconds: Double
    public let scoreCash: Int
    public let treasuresFound: Int
    public let bluffsSucceeded: Int
    public let raidMedal: String?
    public let timestamp: Date

    public init(
        won: Bool,
        winner: GameRole,
        reason: String,
        elapsedSeconds: Double,
        scoreCash: Int,
        treasuresFound: Int,
        bluffsSucceeded: Int,
        raidMedal: String? = nil,
        timestamp: Date = Date()
    ) {
        self.won = won
        self.winner = winner
        self.reason = reason
        self.elapsedSeconds = elapsedSeconds
        self.scoreCash = scoreCash
        self.treasuresFound = treasuresFound
        self.bluffsSucceeded = bluffsSucceeded
        self.raidMedal = raidMedal
        self.timestamp = timestamp
    }
}

// MARK: - Fog-of-War Compliant Observation & Advisory

public struct DispatchAlert: Codable, Sendable, Equatable {
    public let fromNodeId: Int
    public let toNodeId: Int
    public let verifiedReal: Bool?

    public init(fromNodeId: Int, toNodeId: Int, verifiedReal: Bool? = nil) {
        self.fromNodeId = fromNodeId
        self.toNodeId = toNodeId
        self.verifiedReal = verifiedReal
    }
}

/// Strictly fog-of-war compliant public state view passed to TacticalAI and LocalQAdvisor.
/// NEVER includes the thief's hidden destination queue, unbooked routes, or unrevealed coordinates.
public struct PublicObservation: Codable, Sendable, Equatable {
    public let elapsedTime: Double
    public let role: GameRole
    public let difficulty: Difficulty
    public let mode: GameMode
    public let visiblePoliceNodes: [Int: Int]
    public let knownThiefNodeId: Int?
    public let knownThiefAge: Double?
    public let activeDispatch: DispatchAlert?
    public let blockedEdgeIds: [Int]
    public let cctvPings: [EvidencePing]
    public let treasurePulseNodes: [Int]
    public let availableCash: Int
    public let surroundPercent: Double
    public let gimmickActiveFlag: Bool
    public let extractionNodeIds: [Int]
    public let unclaimedTreasureHintNodeIds: [Int]
    public let brokerArrived: Bool
    public let remainingRaidSeconds: Double?
    public let fieldDropNodeIds: [Int]

    public init(
        elapsedTime: Double,
        role: GameRole,
        difficulty: Difficulty,
        mode: GameMode,
        visiblePoliceNodes: [Int: Int],
        knownThiefNodeId: Int?,
        knownThiefAge: Double?,
        activeDispatch: DispatchAlert?,
        blockedEdgeIds: [Int],
        cctvPings: [EvidencePing],
        treasurePulseNodes: [Int],
        availableCash: Int,
        surroundPercent: Double,
        gimmickActiveFlag: Bool,
        extractionNodeIds: [Int],
        unclaimedTreasureHintNodeIds: [Int],
        brokerArrived: Bool,
        remainingRaidSeconds: Double?,
        fieldDropNodeIds: [Int] = []
    ) {
        self.elapsedTime = elapsedTime
        self.role = role
        self.difficulty = difficulty
        self.mode = mode
        self.visiblePoliceNodes = visiblePoliceNodes
        self.knownThiefNodeId = knownThiefNodeId
        self.knownThiefAge = knownThiefAge
        self.activeDispatch = activeDispatch
        self.blockedEdgeIds = blockedEdgeIds
        self.cctvPings = cctvPings
        self.treasurePulseNodes = treasurePulseNodes
        self.availableCash = availableCash
        self.surroundPercent = surroundPercent
        self.gimmickActiveFlag = gimmickActiveFlag
        self.extractionNodeIds = extractionNodeIds
        self.unclaimedTreasureHintNodeIds = unclaimedTreasureHintNodeIds
        self.brokerArrived = brokerArrived
        self.remainingRaidSeconds = remainingRaidSeconds
        self.fieldDropNodeIds = fieldDropNodeIds
    }
}

public enum QAdviceUrgency: String, Codable, Sendable, Equatable {
    case info
    case warn
    case critical
}

public struct QAdvice: Codable, Sendable, Equatable {
    public let message: String
    public let highlightedNodeId: Int?
    public let highlightedEdgeId: Int?
    public let urgency: QAdviceUrgency

    public init(
        message: String,
        highlightedNodeId: Int? = nil,
        highlightedEdgeId: Int? = nil,
        urgency: QAdviceUrgency = .info
    ) {
        self.message = message
        self.highlightedNodeId = highlightedNodeId
        self.highlightedEdgeId = highlightedEdgeId
        self.urgency = urgency
    }
}

public enum RadarTier: String, Codable, Sendable, Equatable {
    case cold
    case warm
    case hot
    case onSpot

    public var label: String {
        switch self {
        case .cold: return "미약"
        case .warm: return "근접"
        case .hot: return "유력"
        case .onSpot: return "발견"
        }
    }
}

public struct RadarReading: Codable, Sendable, Equatable {
    public let heat: Double
    public let tier: RadarTier
    public let distanceMeters: Int
    public let compassHint: String
    public let nearestSpotId: String?
    public let nearestRiddle: String?

    public init(
        heat: Double,
        tier: RadarTier,
        distanceMeters: Int,
        compassHint: String,
        nearestSpotId: String?,
        nearestRiddle: String?
    ) {
        self.heat = heat
        self.tier = tier
        self.distanceMeters = distanceMeters
        self.compassHint = compassHint
        self.nearestSpotId = nearestSpotId
        self.nearestRiddle = nearestRiddle
    }
}

// MARK: - Lightweight Events for UI/Audio/Cutscenes

// MARK: - Live Dynamic City Events & 3-Star Tactical Missions

public enum DynamicCityEventKind: String, Codable, Sendable, CaseIterable, Equatable {
    case downpourSurge
    case rushHourGridlock
    case citizenTipBlitz
    case blackMarketDrop
    case cityBlackout
    case doubleBounty

    public var title: String {
        switch self {
        case .downpourSurge: return "폭우 경보"
        case .rushHourGridlock: return "도심 러시아워"
        case .citizenTipBlitz: return "시민 제보 쇄도"
        case .blackMarketDrop: return "암시장 보급 투하"
        case .cityBlackout: return "도심 정전 · CCTV 마비"
        case .doubleBounty: return "긴급 현상금 2배"
        }
    }

    public var detail: String {
        switch self {
        case .downpourSurge: return "차량 감속 · 지하철·비밀통로 유리"
        case .rushHourGridlock: return "간선 정체 · 오토바이·지하철 우회"
        case .citizenTipBlitz: return "목격 급증 · 생존 시 유턴권 +1"
        case .blackMarketDrop: return "긴급 보급 상자 출현 · 유턴권 +1"
        case .cityBlackout: return "CCTV 차단 · 헤드라이트 추적"
        case .doubleBounty: return "보상 2배 · 골드 피버"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .downpourSurge: return "cloud.heavyrain.fill"
        case .rushHourGridlock: return "car.2.fill"
        case .citizenTipBlitz: return "megaphone.fill"
        case .blackMarketDrop: return "shippingbox.fill"
        case .cityBlackout: return "bolt.slash.fill"
        case .doubleBounty: return "banknote.fill"
        }
    }

    public var colorHex: String {
        switch self {
        case .downpourSurge: return "#38BDF8"
        case .rushHourGridlock: return "#F59E0B"
        case .citizenTipBlitz: return "#EF4444"
        case .blackMarketDrop: return "#A855F7"
        case .cityBlackout: return "#6366F1"
        case .doubleBounty: return "#FACC15"
        }
    }

    public var durationSeconds: Double {
        switch self {
        case .downpourSurge: return 14.0
        case .rushHourGridlock: return 14.0
        case .citizenTipBlitz: return 10.0
        case .blackMarketDrop: return 16.0
        case .cityBlackout: return 9.0
        case .doubleBounty: return 15.0
        }
    }
}

public struct ActiveCityEvent: Codable, Sendable, Equatable {
    public let kind: DynamicCityEventKind
    public var remainingSeconds: Double
    public let totalDuration: Double

    public init(kind: DynamicCityEventKind, remainingSeconds: Double? = nil) {
        self.kind = kind
        let dur = remainingSeconds ?? kind.durationSeconds
        self.remainingSeconds = dur
        self.totalDuration = kind.durationSeconds
    }
}

public struct MatchMissionStatus: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let completed: Bool

    public init(id: String, title: String, completed: Bool) {
        self.id = id
        self.title = title
        self.completed = completed
    }
}

public enum EngineEvent: Codable, Sendable, Equatable {
    case toast(String)
    case sfx(String)
    case triggerTwistCutscene
    case blackAndWhiteSlash(title: String)
    case treasureClaimed(spotTitle: String, by: GameRole, relicId: String?)
    case dispatchAlert(fromNodeId: Int, toNodeId: Int)
    case bluffResult(success: Bool, detail: String)
    case gimmickShift(message: String)
    case brokerArrived(nodeId: Int)
    case nearMiss(deltaSeconds: Double, nodeId: Int)
    case clutchHitStop(title: String)
    case mindGameCutIn(speaker: CharacterSpeaker, headline: String, detail: String, isPlayerWin: Bool)
    case comboChanged(multiplier: Double)
    case actChanged(act: Int, label: String)
    case feverActivated
    case thiefVanished(point: NormPoint, reason: String)
    case radioClash(speaker: CharacterSpeaker, line: String, isTaunt: Bool)
    case sprintActivated(unitId: Int, label: String)
    case fieldItemSpawned(nodeId: Int)
    case fieldItemPickedUp(role: GameRole, item: FieldItemKind, nodeId: Int)
    case fieldItemActivated(role: GameRole, item: FieldItemKind, point: NormPoint)
    case hotPursuitStarted(officerId: Int, nodeId: Int)
    case hotPursuitEnded(escaped: Bool)
    case disguiseSlipPast(officerId: Int, nodeId: Int)
    case mediatorQBroadcast(headline: String, detail: String)
    case clutchSurgeTriggered(role: GameRole, headline: String, detail: String, point: NormPoint)
    case uTurnExecuted(unitId: Int, role: GameRole, isMetro: Bool, point: NormPoint, remainingTickets: Int)
    case metroUTurnQueued(unitId: Int, nextStationName: String)
    case cityEventStarted(kind: DynamicCityEventKind, duration: Double)
    case cityEventEnded(kind: DynamicCityEventKind)
    case matchEnded(MatchOutcome)
}
