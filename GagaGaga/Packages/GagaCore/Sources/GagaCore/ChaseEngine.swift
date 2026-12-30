import Foundation

// MARK: - Deterministic Seeded RNG

public struct SplitMix64: Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    public mutating func nextDouble() -> Double {
        Double(next() >> 11) * (1.0 / 9007199254740992.0)
    }

    public mutating func nextInt(in range: Range<Int>) -> Int {
        guard !range.isEmpty else { return range.lowerBound }
        let span = UInt64(range.count)
        return range.lowerBound + Int(next() % span)
    }
}

// MARK: - ChaseEngine

public final class ChaseEngine: @unchecked Sendable {
    // Constants tuned for thrilling 2.5–4.5 minute 3-act matches
    public static let maxStepDelta: Double = 0.1
    public static let blockPrepDuration: Double = 2.0
    public static let blockActiveDuration: Double = 14.0
    public static let blockCooldownDuration: Double = 3.0
    public static let taxiDepositCost: Int = 30
    public static let taxiReserveRemainder: Int = 70
    public static let taxiDispatchDelay: Double = 1.0
    public static let taxiWaitDuration: Double = 22.0
    public static let taxiCancelCooldown: Double = 15.0
    public static let verifyDuration: Double = 2.0
    public static let equipmentSharedCooldown: Double = 2.0
    public static let treasureSearchDuration: Double = 2.5
    public static let treasurePulseDuration: Double = 1.2
    public static let surroundContactFloor: Double = 18.0
    public static let surroundSingleRate: Double = 14.5
    public static let surroundPinchRate: Double = 26.5
    public static let surroundSingleCap: Double = 80.0
    public static let surroundDecayAboveCap: Double = 12.0
    public static let surroundDecayLostContact: Double = 14.0
    public static let surroundGraceSeconds: Double = 1.5
    public static let brokerBoardDuration: Double = 2.6
    public static let raidTotalSeconds: Double = 180.0
    public static let campaignMaxSeconds: Double = 420.0
    public static let sightRadiusNorm: Double = 0.145
    public static let citizenReportInterval: Double = 7.5
    public static let sprintCooldownDuration: Double = 8.5
    public static let thiefSprintCooldownDuration: Double = 11.0
    public static let sprintBoostDuration: Double = 2.8
    public static let thiefSprintBoostDuration: Double = 2.4
    public static let fieldDropSpawnInterval: Double = 20.0
    public static let maxActiveFieldDrops: Int = 3
    public static let hotPursuitDuration: Double = 3.2
    public static let hotPursuitEncounterRadius: Double = 0.085
    public static let hotPursuitCooldownDuration: Double = 7.5
    public static let mediatorQCooldownDuration: Double = 18.0
    public static let allyStipendInterval: Double = 25.0
    public static let clutchWindowDuration: Double = 2.4
    public static let clutchCooldownDuration: Double = 16.0
    public static let initialUTurnTickets: Int = 3
    public static let maxUTurnTickets: Int = 5
    public static let comboSteps: [Double] = [1.0, 1.5, 2.0, 2.5, 3.0]
    public static let act2StartSeconds: Double = 75.0
    public static let act3StartSeconds: Double = 165.0

    // Immutable scenario config
    public let chapter: ChapterDefinition
    public let playerRole: GameRole
    public let difficulty: Difficulty
    public let mode: GameMode
    public let seed: UInt64
    public let activeLoadout: [EquipmentKind]
    public let difficultyProfile: DifficultyProfile

    // Core simulation state
    public private(set) var rng: SplitMix64
    public private(set) var mediatorQCooldown: Double = 0
    public private(set) var mediatorQBrokerShiftUsedBy: Set<GameRole> = []
    private var allyStipendTimer: Double = ChaseEngine.allyStipendInterval
    public private(set) var elapsedTime: Double = 0
    public var timeScale: Double = 1.0
    private var lastNonSlowTimeScale: Double = 1.0
    public private(set) var isSlowMoActive: Bool = false

    public private(set) var units: [UnitState] = []
    public private(set) var policeLedger: Ledger
    public private(set) var thiefLedger: Ledger
    public private(set) var treasureSpots: [TreasureSpot]
    public private(set) var activeTaxiBooking: TaxiBooking?
    public private(set) var taxiBookingVerifiedReal: Bool?
    public private(set) var taxiCancelCooldown: Double = 0
    public private(set) var policeEquipmentCooldown: Double = 0
    public private(set) var thiefEquipmentCooldown: Double = 0

    public private(set) var pings: [EvidencePing] = []
    private var pingCounter: Int = 0
    public private(set) var surroundPercent: Double = 0
    private var surroundGraceTimer: Double = 0
    private var surroundGraceConsumed: Bool = false
    public private(set) var exposureBonusTimer: Double = 0
    public private(set) var policeSightRevealTimer: Double = 0

    // Moving metro loop (station-to-station braking, dwell & smooth door-open stops)
    public private(set) var metroSegmentIndex: Int = 0
    public private(set) var metroSegmentProgress: Double = 0
    public private(set) var metroDwellTimer: Double = 0
    public var isMetroAtStation: Bool { metroDwellTimer > 0 }
    public private(set) var metroSpeedFactor: Double = 1.0

    // Gimmicks & Extraction
    public private(set) var gimmickTriggered: Bool = false
    public private(set) var twistTriggered: Bool = false
    public private(set) var activeExtractionNodeIds: [Int]
    public private(set) var brokerArrivalTime: Double = 115.0
    public private(set) var brokerArrived: Bool = false
    public private(set) var brokerNodeId: Int?
    public private(set) var brokerBoardingProgress: Double = 0
    public private(set) var cctvSweepTimer: Double = 25.0
    private var citizenReportTimer: Double = ChaseEngine.citizenReportInterval
    public private(set) var raidRemainingSeconds: Double?

    // Chase Tension, Sprint, Hot Pursuit & Heat Trail
    public private(set) var sprintCooldowns: [Int: Double] = [:]
    public private(set) var heatTrail: [HeatTrailPoint] = []
    private var heatTrailDropTimer: Double = 0
    private var radioClashCooldown: Double = 0
    private var highSurroundRadioFired: Bool = false
    public private(set) var isHotPursuitActive: Bool = false
    public private(set) var hotPursuitTimer: Double = 0
    public private(set) var hotPursuitOfficerIds: Set<Int> = []
    private var hotPursuitCooldown: Double = 0
    public private(set) var clutchWindowRemaining: Double = 0
    public private(set) var clutchCooldown: Double = 0
    public private(set) var policeUTurnTickets: Int = ChaseEngine.initialUTurnTickets
    public private(set) var thiefUTurnTickets: Int = ChaseEngine.initialUTurnTickets
    public private(set) var activeCityEvent: ActiveCityEvent?
    private var nextCityEventTime: Double = 38.0
    private var triggeredCityEventsCount: Int = 0
    private var tipBlitzPingTimer: Double = 0
    public private(set) var playerTacticalActionsCount: Int = 0

    public var isCityBlackoutActive: Bool { activeCityEvent?.kind == .cityBlackout }
    public var bountyMultiplier: Int { activeCityEvent?.kind == .doubleBounty ? 2 : 1 }

    public var missionStatuses: [MatchMissionStatus] {
        let won = outcome?.won == true
        let tacticDone = playerTacticalActionsCount >= 1 || (playerRole == .thief && bluffsSucceeded >= 1)
        let masterDone = treasureSpots.contains(where: { $0.claimedBy == playerRole }) || comboPeak >= 1.5
        return [
            MatchMissionStatus(
                id: "win",
                title: playerRole == .police ? "용의자 검거 완료" : "포위망 돌파 탈출",
                completed: won
            ),
            MatchMissionStatus(
                id: "tactic",
                title: playerRole == .police ? "유턴 · 검문 · 결정타 전술 성공" : "블러핑 · 유턴 · 돌파 전술 성공",
                completed: tacticDone
            ),
            MatchMissionStatus(
                id: "master",
                title: "보물 확보 또는 콤보 ×1.5 달성",
                completed: masterDone
            )
        ]
    }

    public var earnedStars: Int {
        missionStatuses.filter(\.completed).count
    }

    public func triggerCityEventForTesting(_ kind: DynamicCityEventKind) {
        startCityEvent(kind)
    }

    private func startCityEvent(_ kind: DynamicCityEventKind) {
        activeCityEvent = ActiveCityEvent(kind: kind)
        tipBlitzPingTimer = 2.0
        if kind == .blackMarketDrop {
            _ = spawnFieldDropIfPossible()
            replenishUTurnTicket(for: playerRole)
        } else if kind == .cityBlackout {
            pings.removeAll { $0.kind == .cctv }
        }
        emit(.cityEventStarted(kind: kind, duration: kind.durationSeconds))
        emit(.toast("돌발 이벤트: \(kind.title) — \(kind.detail)"))
    }

    private func updateCityEvents(dt: Double) {
        if var ev = activeCityEvent {
            ev.remainingSeconds = max(0, ev.remainingSeconds - dt)
            if ev.kind == .citizenTipBlitz {
                tipBlitzPingTimer -= dt
                if tipBlitzPingTimer <= 0 {
                    tipBlitzPingTimer = 3.2
                    if thiefUnit.disguiseTimer <= 0 && thiefUnit.transport != .metro {
                        addPing(nodeId: thiefUnit.currentNodeId, label: "시민 제보 쇄도!", kind: .sighting, ageLimit: 8.0, isExact: false)
                    }
                }
            }
            if ev.remainingSeconds <= 0 {
                let ended = ev.kind
                activeCityEvent = nil
                if ended == .citizenTipBlitz && !isFinished {
                    replenishUTurnTicket(for: .thief)
                    thiefLedger.earn(40)
                }
                emit(.cityEventEnded(kind: ended))
            } else {
                activeCityEvent = ev
            }
            return
        }

        if mode == .campaign && !isFinished && triggeredCityEventsCount < 2 && elapsedTime >= nextCityEventTime {
            let pool = DynamicCityEventKind.allCases
            let picked = pool[rng.nextInt(in: 0..<pool.count)]
            triggeredCityEventsCount += 1
            nextCityEventTime = elapsedTime + 44.0
            startCityEvent(picked)
        }
    }

    public var isClutchWindowOpen: Bool { clutchWindowRemaining > 0 && !isFinished }

    public func uTurnTickets(for role: GameRole) -> Int {
        role == .police ? policeUTurnTickets : thiefUTurnTickets
    }

    public func transportCost(for mode: TransportMode, role: GameRole) -> Int {
        if role == .police { return 0 }
        if mode == .allyCar && difficultyProfile.allyTier == .syndicate { return 25 }
        return mode.cost
    }

    public func canExecuteUTurn(unitId: Int) -> Bool {
        guard !isFinished, let u = unit(id: unitId), u.edgeId != nil, u.toNodeId != nil else { return false }
        if u.transport == .metro { return !u.pendingMetroUTurn }
        if u.transport.isRoadVehicle { return uTurnTickets(for: u.role) > 0 }
        return true
    }

    private func replenishUTurnTicket(for role: GameRole) {
        if role == .police {
            policeUTurnTickets = min(Self.maxUTurnTickets, policeUTurnTickets + 1)
        } else {
            thiefUTurnTickets = min(Self.maxUTurnTickets, thiefUTurnTickets + 1)
        }
    }
    private var manualOverrideTimers: [Int: Double] = [:]
    private var pursuitRetargetTimer: Double = 0
    private var disguiseSlipCooldown: Double = 0

    public var secondsUntilBroker: Double {
        if brokerArrived { return 0 }
        return max(0, brokerArrivalTime - elapsedTime)
    }

    public var isPincerLocked: Bool {
        guard surroundPercent >= 32 else { return false }
        let thiefPos = unitPosition(thiefUnit)
        let closeCount = policeUnits.filter { p in
            hypot(unitPosition(p).x - thiefPos.x, unitPosition(p).y - thiefPos.y) <= 0.22
        }.count
        let adjEdges = Set((adjacency[thiefUnit.currentNodeId] ?? []).map(\.id))
        let hasAdjBlock = policeUnits.contains { p in
            guard p.isBlockActive, let bEdge = p.blockingEdgeId else { return false }
            return adjEdges.contains(bEdge)
        }
        return closeCount >= 2 || hasAdjBlock || surroundPercent >= 65
    }

    public var chaseTension: Double {
        let thiefPos = unitPosition(thiefUnit)
        let minDist = policeUnits.map { p in
            let pp = unitPosition(p)
            return hypot(pp.x - thiefPos.x, pp.y - thiefPos.y)
        }.min() ?? 1.0
        let distTension = max(0.0, min(1.0, 1.0 - (minDist / 0.42)))
        let surroundTension = max(0.0, min(1.0, surroundPercent / 100.0))
        let base = max(distTension * 0.85, surroundTension)
        if brokerArrived {
            return max(base, 0.85)
        }
        if isHotPursuitActive {
            return max(base, 0.78)
        }
        return max(0.0, min(1.0, base))
    }

    public func sprintCooldown(for unitId: Int) -> Double {
        sprintCooldowns[unitId] ?? 0
    }

    // Phase C: 7 Dopamine Mechanics State
    public private(set) var currentAct: Int = 1
    public var currentActLabel: String {
        switch currentAct {
        case 1: return "1막 · 탐색"
        case 2: return "2막 · 반전과 공방"
        default: return "3막 · 최후의 결전"
        }
    }
    public private(set) var comboMultiplier: Double = 1.0
    public private(set) var comboPeak: Double = 1.0
    private var comboIndex: Int = 0
    private var comboDecayTimer: Double = 0

    public private(set) var nearMissCount: Int = 0
    public private(set) var criticalDigCount: Int = 0
    public private(set) var stunnedUnitTimers: [Int: Double] = [:]
    public private(set) var instinctTargetNodeId: Int?
    public private(set) var instinctTimer: Double = 0
    public private(set) var adrenalineTimer: Double = 0
    public private(set) var bridgeOpen: Bool = true
    private var bridgeCycleTimer: Double = 16.0

    // New equipment & symmetrical field tactical item states
    public private(set) var droneReconTimer: Double = 0
    public private(set) var droneReconUnitId: Int?
    private var dronePingCooldown: Double = 0
    public private(set) var undercoverTaxiArmed: Bool = false
    public private(set) var citywideAlertTimer: Double = 0
    private var citywidePingTimer: Double = 0
    public private(set) var cctvJamTimer: Double = 0
    private var roadblockSnagCooldown: Double = 0
    public private(set) var fieldItemDrops: [FieldItemDrop] = []
    public private(set) var heldPoliceFieldItem: FieldItemKind?
    public private(set) var heldThiefFieldItem: FieldItemKind?
    public private(set) var empSlowTimer: Double = 0
    public private(set) var chopperSpotTimer: Double = 0
    private var chopperPingCooldown: Double = 0
    private var fieldDropSpawnTimer: Double = 18.0
    private var fieldDropCounter: Int = 0

    public func heldFieldItem(for role: GameRole) -> FieldItemKind? {
        role == .police ? heldPoliceFieldItem : heldThiefFieldItem
    }

    public private(set) var feverAnnounced: Bool = false
    private var wasHighSurround: Bool = false
    private var clutchEscapeTriggered: Bool = false
    private var clutchArrestTriggered: Bool = false

    public var wantedStars: Int {
        guard mode == .treasureRaid else { return 1 }
        if thiefTreasuresClaimed >= 2 { return 3 }
        if thiefTreasuresClaimed == 1 { return 2 }
        return 1
    }

    public var isFeverTime: Bool {
        guard mode == .treasureRaid else { return false }
        if let rem = raidRemainingSeconds, rem <= 45.0 { return true }
        return treasureSpots.allSatisfy { $0.claimedBy == .thief }
    }

    public private(set) var lastRank: MatchRank?
    public private(set) var lastEarnedMedalIds: [String] = []
    public private(set) var lastEarnedStampId: String?

    // Searching treasures (unitId -> spotId)
    public private(set) var activeSearches: [Int: String] = [:]
    public private(set) var claimedRelicIds: [String] = []
    public private(set) var policeTreasuresClaimed: Int = 0
    public private(set) var thiefTreasuresClaimed: Int = 0
    public private(set) var bluffsSucceeded: Int = 0
    private var policeMovedTowardDispatch: Bool = false
    private var alertedOfficerIds: Set<Int> = []
    private var lastContactState: Bool = false
    private var nextNearMissAllowedTime: Double = 0

    // Replay & outcome
    public let replayRecorder = ReplayRecorder()
    public private(set) var outcome: MatchOutcome?
    private var events: [EngineEvent] = []
    private var decoyPingNodeId: Int?
    private var decoyPingTimer: Double = 0
    private var officerAlertedForTaxi: Set<Int> = []

    // Graph lookup cache
    private let adjacency: [Int: [MapEdge]]
    private let nodeMap: [Int: MapNode]
    private let edgeMap: [Int: MapEdge]
    public let thiefOnlySecretEdgeIds: Set<Int>
    public private(set) var thiefStealthVanishTimer: Double = 0

    public var isThiefInSecretPassage: Bool {
        guard let eid = thiefUnit.edgeId, let edge = edgeMap[eid] else { return false }
        return edge.roadKind == .alley
    }

    public var isThiefVanished: Bool {
        thiefStealthVanishTimer > 0 || isThiefInSecretPassage
    }

    public var isFinished: Bool { outcome != nil }

    // MARK: - Init

    public init(
        chapter: ChapterDefinition,
        playerRole: GameRole,
        difficulty: Difficulty = .standard,
        mode: GameMode = .campaign,
        seed: UInt64 = 20261227,
        loadout: [EquipmentKind]? = nil
    ) {
        self.chapter = chapter
        self.playerRole = playerRole
        self.difficulty = difficulty
        self.mode = mode
        self.seed = seed
        if let loadout, !loadout.isEmpty {
            let filtered = loadout.filter { $0.ownerRole == playerRole }
            self.activeLoadout = filtered.isEmpty
                ? (playerRole == .police ? [.roadblock, .droneRecon, .verifyBoarding] : [.waitTaxi, .decoyBag, .cctvLoop])
                : Array(filtered.prefix(3))
        } else {
            self.activeLoadout = playerRole == .police ? [.roadblock, .droneRecon, .verifyBoarding] : [.waitTaxi, .decoyBag, .cctvLoop]
        }
        self.rng = SplitMix64(seed: seed)
        let profile = DifficultyProfile.resolve(playerRole: playerRole, difficulty: difficulty, mode: mode)
        self.difficultyProfile = profile

        // Role-aware transparent starting funds (zero hidden win-rate rigging!)
        self.policeLedger = Ledger(startCash: profile.policeStartCash)
        self.thiefLedger = Ledger(startCash: profile.thiefStartCash)
        self.treasureSpots = chapter.treasureSpots
        self.activeExtractionNodeIds = chapter.extractionNodeIds
        self.raidRemainingSeconds = mode == .treasureRaid ? Self.raidTotalSeconds : nil

        // Precompute adjacency and lookup tables
        var adj: [Int: [MapEdge]] = [:]
        var eMap: [Int: MapEdge] = [:]
        var nMap: [Int: MapNode] = [:]
        for n in chapter.nodes {
            nMap[n.id] = n
            adj[n.id] = []
        }
        for e in chapter.edges {
            eMap[e.id] = e
            adj[e.from, default: []].append(e)
            adj[e.to, default: []].append(e)
        }
        self.nodeMap = nMap
        self.edgeMap = eMap
        self.adjacency = adj

        // Compute bridge-free thief-only secret passage edges (.alley) so police never enter them
        // and no node ever becomes isolated for police patrol routing.
        var secretIds = Set<Int>()
        for e in chapter.edges where e.roadKind == .alley {
            var candidate = secretIds
            candidate.insert(e.id)
            var visited = Set<Int>([chapter.policeStartNode])
            var queue = [chapter.policeStartNode]
            while !queue.isEmpty {
                let cur = queue.removeFirst()
                for edge in adj[cur] ?? [] where !candidate.contains(edge.id) {
                    if let next = edge.otherNode(from: cur), !visited.contains(next) {
                        visited.insert(next)
                        queue.append(next)
                    }
                }
            }
            if visited.count == chapter.nodes.count {
                secretIds = candidate
            }
        }
        self.thiefOnlySecretEdgeIds = secretIds

        setupInitialUnits()
        setupInitialGimmickPings()
        spawnInitialFieldDrops()
        recordCurrentSnapshot(force: true)
    }

    private func setupInitialUnits() {
        var spawned: [UnitState] = []

        // Police 1 (id: 0) — 한태수
        let off1 = UnitState(
            id: 0,
            role: .police,
            label: "한태수",
            speaker: .taesu,
            currentNodeId: chapter.policeStartNode,
            transport: .car
        )
        spawned.append(off1)

        // Police 2 (id: 1) — real uniformed officer portrait (NEVER narrator/Q!)
        if difficultyProfile.policeCount >= 2 {
            let isHaejin = chapter.index >= 3
            let off2 = UnitState(
                id: 1,
                role: .police,
                label: isHaejin ? "윤해진" : "박순경",
                speaker: .haejin,
                currentNodeId: chapter.policeStartNodeSecondary,
                transport: .car,
                portraitOverride: isHaejin ? nil : "portrait_officer_park"
            )
            spawned.append(off2)
        }

        // Thief (always id: 2 for backward compatibility with existing unit references)
        let suspect = StoryCatalog.thiefIdentity(for: chapter.id)
        let thief = UnitState(
            id: 2,
            role: .thief,
            label: suspect.label,
            speaker: suspect.speaker,
            currentNodeId: chapter.thiefStartNode,
            transport: .walk,
            disguiseCharges: difficultyProfile.initialDisguiseCharges
        )
        spawned.append(thief)

        // Police 3 (id: 3) — 기동3팀 (spawned on Police Story / Thief Extreme)
        if difficultyProfile.policeCount >= 3 {
            let reserved = Set([chapter.policeStartNode, chapter.policeStartNodeSecondary, chapter.thiefStartNode])
            let thiefNode = nodeMap[chapter.thiefStartNode]
            let thirdStartNode = chapter.nodes
                .filter { !reserved.contains($0.id) && !$0.isDeadEnd }
                .max { a, b in
                    let da = hypot(a.x - (thiefNode?.x ?? 0.5), a.y - (thiefNode?.y ?? 0.5))
                    let db = hypot(b.x - (thiefNode?.x ?? 0.5), b.y - (thiefNode?.y ?? 0.5))
                    return da < db
                }?.id ?? chapter.policeStartNodeSecondary
            let off3 = UnitState(
                id: 3,
                role: .police,
                label: "기동3팀",
                speaker: .taesik,
                currentNodeId: thirdStartNode,
                transport: .car
            )
            spawned.append(off3)
        }

        self.units = spawned
    }

    private func setupInitialGimmickPings() {
        if chapter.gimmick == .delayedFootage {
            addPing(
                nodeId: chapter.thiefStartNode,
                label: "3분 전 영상 지연 제보",
                kind: .delayedFootage,
                ageLimit: 24.0,
                isExact: false
            )
        } else if chapter.gimmick == .dualWaybill {
            addPing(nodeId: chapter.thiefStartNode, label: "17번 시장 화물", kind: .waybill, ageLimit: 28.0, isExact: false)
            if let relicSpot = treasureSpots.first(where: { $0.isMajorRelic }) {
                addPing(nodeId: relicSpot.nodeId, label: "71번 열차 수하물", kind: .waybill, ageLimit: 28.0, isExact: false)
            }
        } else if mode == .campaign {
            addPing(
                nodeId: chapter.thiefStartNode,
                label: "초동 목격 제보",
                kind: .sighting,
                ageLimit: 18.0,
                isExact: false
            )
        }

        // Balanced high-tension pacing: 98s standard broker arrival (118s finale), adjusted by role-aware DifficultyProfile
        let baseBroker = chapter.gimmick == .finaleConvoy ? 118.0 : 98.0
        brokerArrivalTime = max(75.0, baseBroker + difficultyProfile.brokerArrivalDelta)
        if mode == .treasureRaid {
            brokerArrivalTime = 0
            brokerArrived = false // Unlocks after treasures claimed (or always accessible once 3/3)
            brokerNodeId = activeExtractionNodeIds.first
        }
    }

    // MARK: - Event Queue

    public func consumeEvents() -> [EngineEvent] {
        let out = events
        events.removeAll(keepingCapacity: true)
        return out
    }

    private func emit(_ event: EngineEvent) {
        events.append(event)
    }

    private func emitRadioClash(speaker: CharacterSpeaker, line: String, isTaunt: Bool, force: Bool = false) {
        guard force || radioClashCooldown <= 0 else { return }
        radioClashCooldown = 8.0
        emit(.radioClash(speaker: speaker, line: line, isTaunt: isTaunt))
    }

    @discardableResult
    public func triggerUrgentSprint(unitId: Int) -> Bool {
        guard !isFinished, let idx = unitIndex(id: unitId) else { return false }
        guard sprintCooldown(for: unitId) <= 0 else {
            emit(.toast("질주 재충전 중 (\(Int(ceil(sprintCooldown(for: unitId))))초)"))
            return false
        }
        let role = units[idx].role
        let cooldown = role == .police ? Self.sprintCooldownDuration : Self.thiefSprintCooldownDuration
        let boost = role == .police ? Self.sprintBoostDuration : Self.thiefSprintBoostDuration
        sprintCooldowns[unitId] = cooldown
        units[idx].speedBoostTimer = max(units[idx].speedBoostTimer, boost)
        let label = role == .police ? "긴급 폭주!" : "전력 질주!"
        if role == .thief {
            thiefStealthVanishTimer = max(thiefStealthVanishTimer, 0.6)
            emit(.thiefVanished(point: unitPosition(units[idx]), reason: "질주 이탈 · 슉!"))
            emitRadioClash(
                speaker: units[idx].speaker,
                line: "사이렌 소리 가깝네. 먼저 밟는다.",
                isTaunt: true
            )
        } else {
            emitRadioClash(
                speaker: units[idx].speaker,
                line: "전 차량 전속 추격! 놓치지 마라!",
                isTaunt: false
            )
        }
        emit(.sprintActivated(unitId: unitId, label: label))
        emit(.sfx(role == .police ? "siren_blip" : "metro_boost"))
        emit(.toast(role == .police ? "긴급 폭주 발동! (2.8초)" : "전력 질주 발동! 0.6초 은신·가속"))
        return true
    }

    // MARK: - Symmetrical Tactical Field Item System

    private func spawnInitialFieldDrops() {
        spawnFieldDropIfPossible()
        spawnFieldDropIfPossible()
    }

    @discardableResult
    private func spawnFieldDropIfPossible() -> Bool {
        guard fieldItemDrops.count < Self.maxActiveFieldDrops else { return false }
        let excluded = Set([
            chapter.policeStartNode,
            chapter.policeStartNodeSecondary,
            chapter.thiefStartNode
        ] + fieldItemDrops.map(\.nodeId))
        let candidates = chapter.nodes.filter { !excluded.contains($0.id) && !$0.isDeadEnd }
        guard !candidates.isEmpty else { return false }
        let picked = candidates[rng.nextInt(in: 0..<candidates.count)]
        fieldDropCounter += 1
        let drop = FieldItemDrop(id: "drop_\(fieldDropCounter)", nodeId: picked.id, spawnTime: elapsedTime)
        fieldItemDrops.append(drop)
        emit(.fieldItemSpawned(nodeId: picked.id))
        return true
    }

    private func assignFieldItem(for role: GameRole, nodeId: Int) {
        let pool = role == .police ? FieldItemKind.policeItems : FieldItemKind.thiefItems
        let item = pool[rng.nextInt(in: 0..<pool.count)]
        if role == .police {
            heldPoliceFieldItem = item
            policeLedger.earn(35 * bountyMultiplier)
        } else {
            heldThiefFieldItem = item
            thiefLedger.earn(35 * bountyMultiplier)
        }
        if role == playerRole { playerTacticalActionsCount += 1 }
        replenishUTurnTicket(for: role)
        emit(.fieldItemPickedUp(role: role, item: item, nodeId: nodeId))
        emit(.sfx("treasure_claim"))
        emit(.toast("\(role.displayName) 현장 아이템 획득: \(item.displayName) (+35만)"))
    }

    @discardableResult
    public func useFieldItem(role: GameRole, unitId: Int? = nil) -> Bool {
        guard !isFinished, let item = heldFieldItem(for: role) else { return false }
        if role == .police {
            heldPoliceFieldItem = nil
        } else {
            heldThiefFieldItem = nil
        }

        let thiefPos = unitPosition(thiefUnit)
        switch item {
        case .empPulse:
            empSlowTimer = 4.5
            if let tIdx = unitIndex(id: thiefUnit.id) {
                units[tIdx].disguiseTimer = 0
            }
            thiefStealthVanishTimer = 0
            addPing(nodeId: thiefUnit.currentNodeId, label: "EMP 정밀 포착!", kind: .sighting, ageLimit: 8.0, isExact: true)
            emit(.fieldItemActivated(role: .police, item: item, point: thiefPos))
            emitRadioClash(speaker: .taesu, line: "EMP 발사! 놈 장비 전부 먹통 만들었다!", isTaunt: false, force: true)
            emit(.toast("EMP 재머 발동! 도둑 둔화·은신 강제 해제"))

        case .chopperBeam:
            chopperSpotTimer = 7.0
            chopperPingCooldown = 0
            addPing(nodeId: thiefUnit.currentNodeId, label: "헬기 서치라이트 포착!", kind: .sighting, ageLimit: 8.0, isExact: true)
            emit(.fieldItemActivated(role: .police, item: item, point: thiefPos))
            emitRadioClash(speaker: .taesu, line: "하늘에서 조명이 꽂혔다. 숨을 곳 없다!", isTaunt: false)
            emit(.toast("헬기 서치라이트 가동! 7초간 실시간 추적"))

        case .flashRoadblock:
            let officerId = unitId ?? policeUnits.first?.id ?? 0
            if let oIdx = unitIndex(id: officerId) {
                let adjToThief = adjacency[thiefUnit.currentNodeId] ?? []
                let targetEdge = adjToThief.first(where: { !isEdgeBlocked($0.id) })
                    ?? adjacency[units[oIdx].currentNodeId]?.first
                if let edge = targetEdge {
                    units[oIdx].blockingEdgeId = edge.id
                    units[oIdx].blockingPrepTimer = 0.3
                    units[oIdx].blockingActiveTimer = Self.blockActiveDuration
                    emit(.fieldItemActivated(role: .police, item: item, point: thiefPos))
                    emit(.toast("긴급 바리케이드 투하! 0.3초 즉시 봉쇄!"))
                }
            }

        case .smokeBomb:
            for p in policeUnits {
                let pp = unitPosition(p)
                if hypot(pp.x - thiefPos.x, pp.y - thiefPos.y) <= 0.26 {
                    stunnedUnitTimers[p.id] = max(stunnedUnitTimers[p.id] ?? 0, 1.6)
                }
            }
            heatTrail.removeAll()
            surroundPercent = max(0, surroundPercent - 15.0)
            triggerThiefVanish(duration: 2.2, reason: "연막탄 · 슉!", clearSightings: true)
            emit(.fieldItemActivated(role: .thief, item: item, point: thiefPos))
            emitRadioClash(speaker: thiefUnit.speaker, line: "연기 속에서 잘 찾아봐. 난 반대편으로 빠진다.", isTaunt: true, force: true)
            emit(.toast("연막탄 투척! 인근 경찰 1.6초 경직·흔적 제거"))

        case .phantomSiren:
            let farNode = chapter.nodes.max { a, b in
                hypot(a.x - thiefPos.x, a.y - thiefPos.y) < hypot(b.x - thiefPos.x, b.y - thiefPos.y)
            }
            if let target = farNode {
                addPing(nodeId: target.id, label: "위조 목격 신호", kind: .sighting, ageLimit: 12.0, isExact: false)
                addPing(nodeId: target.id, label: "위조 CCTV 신호", kind: .cctv, ageLimit: 12.0, isExact: true)
                emit(.fieldItemActivated(role: .thief, item: item, point: NormPoint(x: target.x, y: target.y)))
                emitRadioClash(speaker: thiefUnit.speaker, line: "가짜 무전에 온 동네 순찰차 다 쏠리네.", isTaunt: true)
                emit(.toast("위조 신호기 발동! 먼 구역에 가짜 포착 살포"))
            }

        case .nitroBoost:
            if let tIdx = unitIndex(id: thiefUnit.id) {
                units[tIdx].speedBoostTimer = max(units[tIdx].speedBoostTimer, 4.5)
            }
            surroundPercent = max(0, surroundPercent - 30.0)
            emit(.fieldItemActivated(role: .thief, item: item, point: thiefPos))
            emitRadioClash(speaker: thiefUnit.speaker, line: "니트로 켰다! 백미러에서 사라져 주지!", isTaunt: true)
            emit(.toast("니트로 이탈! 4.5초 가속 · 포위율 -30%"))
        }
        emit(.sfx("metro_boost"))
        return true
    }

    public func _testGrantFieldItem(role: GameRole, item: FieldItemKind) {
        if role == .police {
            heldPoliceFieldItem = item
        } else {
            heldThiefFieldItem = item
        }
    }

    // MARK: - Neutral Mediator Q Channel (Serves Neither Police Nor Thief Exclusively)

    @discardableResult
    public func executeMediatorQDeal(_ deal: MediatorQDeal, role: GameRole) -> Bool {
        guard !isFinished else { return false }
        guard mediatorQCooldown <= 0 else {
            emit(.toast("중재자 Q 채널 대기 중 (\(Int(ceil(mediatorQCooldown)))초)"))
            return false
        }
        if deal == .brokerShift {
            guard !brokerArrived && !mediatorQBrokerShiftUsedBy.contains(role) else {
                emit(.toast("중재자 Q: 차량 시간 조정은 1회만 가능합니다."))
                return false
            }
        }
        let spent: Bool
        if role == .police {
            spent = policeLedger.spend(deal.cost)
        } else {
            spent = thiefLedger.spend(deal.cost)
        }
        guard spent else {
            emit(.toast("자금 부족 (중재자 Q \(deal.shortLabel(for: role)) \(deal.cost)만 필요)"))
            return false
        }

        mediatorQCooldown = Self.mediatorQCooldownDuration
        let headline: String
        let detail: String

        switch deal {
        case .intelScan:
            if role == .police {
                addPing(nodeId: thiefUnit.currentNodeId, label: "중재자 Q 익명 제보", kind: .sighting, ageLimit: 8.0, isExact: false)
                headline = "중재자 Q · 익명 거래 성사"
                detail = "익명 제보 수신 — 도둑 최근 목격 반경 갱신"
            } else {
                pings.removeAll { $0.kind == .sighting || $0.kind == .delayedFootage || $0.kind == .waybill }
                let tPos = unitPosition(thiefUnit)
                if let farNode = chapter.nodes.max(by: {
                    hypot($0.x - tPos.x, $0.y - tPos.y) < hypot($1.x - tPos.x, $1.y - tPos.y)
                }) {
                    addPing(nodeId: farNode.id, label: "중재자 Q 교란 신호", kind: .sighting, ageLimit: 10.0, isExact: false)
                }
                headline = "중재자 Q · 교란 신호 살포"
                detail = "일반 목격 잔상 소거 · 반대 구역 가짜 신호 송출"
            }
        case .supplyDrop:
            if fieldItemDrops.count >= Self.maxActiveFieldDrops {
                fieldItemDrops.removeFirst()
            }
            spawnFieldDropIfPossible()
            headline = "중재자 Q · 중립 보급 투하"
            detail = "양측 모두 선점 가능한 전술 보급 상자 투입"
        case .brokerShift:
            mediatorQBrokerShiftUsedBy.insert(role)
            if role == .police {
                brokerArrivalTime += 15.0
                headline = "중재자 Q · 탈출 차량 지연"
                detail = "탈출 차량 도착이 15초 늦춰졌습니다"
            } else {
                brokerArrivalTime = max(elapsedTime + 12.0, brokerArrivalTime - 15.0)
                headline = "중재자 Q · 탈출 차량 가속"
                detail = "탈출 차량 도착이 15초 앞당겨졌습니다"
            }
        }

        emit(.mediatorQBroadcast(headline: headline, detail: detail))
        emit(.sfx("confirm"))
        emit(.toast("\(headline): \(detail)"))
        return true
    }

    // MARK: - Time Control

    public func setTacticalSlowMo(_ active: Bool) {
        if active {
            if !isSlowMoActive {
                if timeScale > 0.2 {
                    lastNonSlowTimeScale = timeScale
                }
                timeScale = 0.15
                isSlowMoActive = true
            }
        } else {
            if isSlowMoActive {
                timeScale = lastNonSlowTimeScale
                isSlowMoActive = false
            }
        }
    }

    public func setSpeed(_ scale: Double) {
        isSlowMoActive = false
        let clamped = max(0, min(4.0, scale))
        timeScale = clamped
        if clamped > 0.2 {
            lastNonSlowTimeScale = clamped
        }
    }

    // MARK: - Accessors

    public func unit(id: Int) -> UnitState? {
        units.first(where: { $0.id == id })
    }

    private func unitIndex(id: Int) -> Int? {
        units.firstIndex(where: { $0.id == id })
    }

    public var thiefUnit: UnitState {
        units.first(where: { $0.role == .thief })!
    }

    public var policeUnits: [UnitState] {
        units.filter { $0.role == .police }
    }

    public func ledger(for role: GameRole) -> Ledger {
        role == .police ? policeLedger : thiefLedger
    }

    public func equipmentCooldown(for role: GameRole) -> Double {
        role == .police ? policeEquipmentCooldown : thiefEquipmentCooldown
    }

    public func unitPosition(_ unit: UnitState) -> NormPoint {
        guard let toId = unit.toNodeId else {
            let n = nodeMap[unit.currentNodeId]
            return NormPoint(x: n?.x ?? 0.5, y: n?.y ?? 0.5)
        }
        let roadKind: RoadKind = unit.edgeId.flatMap { eid in chapter.edge(id: eid)?.roadKind } ?? .road
        return chapter.sampleNodePair(fromNodeId: unit.currentNodeId, toNodeId: toId, roadKind: roadKind, progress: unit.progress).point
    }

    public func unitHeading(for unit: UnitState) -> NormPoint? {
        guard let toId = unit.toNodeId else {
            return nil
        }
        let roadKind: RoadKind = unit.edgeId.flatMap { eid in chapter.edge(id: eid)?.roadKind } ?? .road
        let sample = chapter.sampleNodePair(fromNodeId: unit.currentNodeId, toNodeId: toId, roadKind: roadKind, progress: unit.progress)
        return NormPoint(x: sample.tangentX, y: sample.tangentY)
    }

    public struct MetroCarSample: Sendable {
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

    public var metroTrainPosition: NormPoint? {
        let loop = chapter.metroLoopNodeIds
        guard loop.count >= 2 else { return nil }
        let fromId = loop[metroSegmentIndex % loop.count]
        let toId = loop[(metroSegmentIndex + 1) % loop.count]
        return chapter.sampleNodePair(fromNodeId: fromId, toNodeId: toId, roadKind: .metro, progress: metroSegmentProgress).point
    }

    public func metroCarSamples(carCount: Int = 3, spacingNorm: Double = 0.030) -> [MetroCarSample] {
        let loop = chapter.metroLoopNodeIds
        let n = loop.count
        guard n >= 2, carCount > 0 else { return [] }

        // Pre-sample each loop segment's curved .metro spline polyline and arc lengths
        var segPolys: [[NormPoint]] = []
        var segLengths: [Double] = []
        var segIsBridge: [Bool] = []
        segPolys.reserveCapacity(n)
        segLengths.reserveCapacity(n)
        segIsBridge.reserveCapacity(n)

        for i in 0..<n {
            let fromId = loop[i]
            let toId = loop[(i + 1) % n]
            let edge = chapter.edges.first(where: { $0.connects(fromId, toId) && $0.roadKind == .metro })
                ?? chapter.edge(between: fromId, and: toId)
            let poly: [NormPoint]
            if let edge {
                poly = chapter.edgePolyline(for: edge, fromNodeId: fromId, toNodeId: toId, subdivisionsPerSpan: 12)
                segIsBridge.append(edge.isBridgeOrOverwater)
            } else if let a = nodeMap[fromId], let b = nodeMap[toId] {
                poly = [NormPoint(x: a.x, y: a.y), NormPoint(x: b.x, y: b.y)]
                segIsBridge.append(false)
            } else {
                poly = [NormPoint(x: 0.5, y: 0.5), NormPoint(x: 0.5, y: 0.5)]
                segIsBridge.append(false)
            }
            var total = 0.0
            if poly.count >= 2 {
                for j in 0..<(poly.count - 1) {
                    total += hypot(poly[j + 1].x - poly[j].x, poly[j + 1].y - poly[j].y)
                }
            }
            segPolys.append(poly)
            segLengths.append(max(total, 0.0001))
        }

        let startSeg = ((metroSegmentIndex % n) + n) % n
        let startProg = max(0, min(1, metroSegmentProgress))
        var samples: [MetroCarSample] = []
        samples.reserveCapacity(carCount)

        for k in 0..<carCount {
            var segIdx = startSeg
            var distOnSeg = startProg * segLengths[segIdx] - Double(k) * spacingNorm
            var guardSteps = 0
            while distOnSeg < 0 && guardSteps < n * 2 {
                let prevIdx = (segIdx - 1 + n) % n
                let curFrom = loop[segIdx]
                let curTo = loop[(segIdx + 1) % n]
                let prevFrom = loop[prevIdx]
                let prevTo = loop[(prevIdx + 1) % n]
                if prevFrom == curTo && prevTo == curFrom {
                    // Terminal shuttle reversal: smoothly trail remaining cars along the incoming track direction
                    // so the 3-car consist never collapses to 0 length at a station stop.
                    let overflow = -distOnSeg
                    let prevLen = max(segLengths[prevIdx], 0.0001)
                    let revT = max(0.0, min(1.0, overflow / prevLen))
                    let sample = ChapterDefinition.samplePolyline(segPolys[prevIdx], progress: 1.0 - revT, isBridge: segIsBridge[prevIdx])
                    samples.append(MetroCarSample(
                        point: sample.point,
                        tangentX: -sample.tangentX,
                        tangentY: -sample.tangentY,
                        isBridgeOrOverwater: sample.isBridgeOrOverwater
                    ))
                    distOnSeg = -999
                    break
                }
                segIdx = prevIdx
                distOnSeg += segLengths[segIdx]
                guardSteps += 1
            }
            if distOnSeg == -999 { continue }
            let len = segLengths[segIdx]
            let localT = max(0, min(1, distOnSeg / len))
            let sample = ChapterDefinition.samplePolyline(segPolys[segIdx], progress: localT, isBridge: segIsBridge[segIdx])
            samples.append(MetroCarSample(
                point: sample.point,
                tangentX: sample.tangentX,
                tangentY: sample.tangentY,
                isBridgeOrOverwater: sample.isBridgeOrOverwater
            ))
        }
        return samples
    }

    public var activeBlockedEdgeIds: [Int] {
        units.compactMap { u in
            u.isBlockActive ? u.blockingEdgeId : nil
        }
    }

    public var preparingBlockedEdgeIds: [Int] {
        units.compactMap { u in
            (u.blockingEdgeId != nil && u.blockingPrepTimer > 0) ? u.blockingEdgeId : nil
        }
    }

    public func isEdgeBlocked(_ edgeId: Int) -> Bool {
        units.contains(where: { $0.isBlockActive && $0.blockingEdgeId == edgeId })
    }

    public func isEdgePreparingBlock(_ edgeId: Int) -> Bool {
        units.contains(where: { $0.blockingEdgeId == edgeId && $0.blockingPrepTimer > 0 })
    }

    // MARK: - Graph Pathfinding (Dijkstra)

    public func effectiveEdgeCost(edge: MapEdge, for role: GameRole, transport: TransportMode) -> Double {
        var cost = edge.baseSeconds / max(0.5, transport.speedMultiplier)
        // Metro edges are faster on metro, slower on surface links
        if edge.roadKind == .metro {
            cost = transport == .metro ? edge.baseSeconds * 0.65 : edge.baseSeconds * 1.45
        } else if transport == .metro {
            cost *= 1.25
        } else if transport == .moto {
            if edge.roadKind == .road || edge.roadKind == .arterial {
                cost *= 0.90
            } else if edge.roadKind == .highway {
                cost *= 1.08
            }
        } else if transport == .car || transport == .allyCar {
            if edge.roadKind == .highway {
                cost *= 0.88
            } else if edge.roadKind == .arterial {
                cost *= 0.94
            }
        }
        // Live dynamic city event road modifiers
        if let evKind = activeCityEvent?.kind {
            if evKind == .downpourSurge {
                if transport.isRoadVehicle {
                    cost *= 1.18
                } else if transport == .metro || edge.roadKind == .alley {
                    cost *= 0.86
                }
            } else if evKind == .rushHourGridlock {
                if (transport == .car || transport == .taxi || transport == .allyCar) && (edge.roadKind == .arterial || edge.roadKind == .highway) {
                    cost *= 1.30
                } else if transport == .moto || transport == .metro {
                    cost *= 0.88
                }
            }
        }
        // Festival jam gimmick slows arterial/highway edges, while metro/alley bypasses cleanly!
        if chapter.gimmick == .festivalJam {
            if edge.roadKind == .arterial || edge.roadKind == .highway {
                cost *= (transport == .metro || transport == .bike) ? 0.88 : (role == .police ? 1.65 : 1.28)
            } else if role == .thief && (edge.roadKind == .alley || edge.roadKind == .metro) {
                cost *= 0.78
            }
        }
        // Busan Yeongdo drawbridge gimmick: lifted bridge heavily penalizes/reroutes crossing
        if chapter.gimmick == .bridgeLift && !bridgeOpen {
            if edge.label?.contains("영도대교") == true {
                cost *= 6.0
            }
        }
        // Gyeongju Hwangridan tourist crowd slightly slows alleys and surface roads
        if chapter.gimmick == .hanokCrowd && (edge.roadKind == .road || edge.roadKind == .alley) {
            cost *= 1.15
        }
        // Active roadblock heavily penalizes thief routing (or blocks it during chase)
        if role == .thief && isEdgeBlocked(edge.id) {
            cost *= 4.5
        }
        // Subtle thief agility advantage inside narrow secret passages
        if role == .thief && edge.roadKind == .alley {
            cost *= 0.85
        }
        return max(1.0, cost)
    }

    public func shortestPath(from start: Int, to goal: Int, for role: GameRole, transport: TransportMode = .walk) -> [Int] {
        if start == goal { return [] }
        guard nodeMap[start] != nil, nodeMap[goal] != nil else { return [] }

        var dist: [Int: Double] = [start: 0]
        var prev: [Int: Int] = [:]
        var unvisited = Set(nodeMap.keys)

        while !unvisited.isEmpty {
            guard let current = unvisited.min(by: { (dist[$0] ?? .infinity) < (dist[$1] ?? .infinity) }) else {
                break
            }
            let currentDist = dist[current] ?? .infinity
            if currentDist == .infinity || current == goal {
                break
            }
            unvisited.remove(current)

            for edge in adjacency[current] ?? [] {
                if role == .police && thiefOnlySecretEdgeIds.contains(edge.id) {
                    continue
                }
                guard let next = edge.otherNode(from: current), unvisited.contains(next) else { continue }
                let alt = currentDist + effectiveEdgeCost(edge: edge, for: role, transport: transport)
                if alt < (dist[next] ?? .infinity) {
                    dist[next] = alt
                    prev[next] = current
                }
            }
        }

        guard prev[goal] != nil else { return [] }
        var path: [Int] = []
        var cursor = goal
        while cursor != start {
            path.append(cursor)
            guard let p = prev[cursor] else { break }
            cursor = p
        }
        return path.reversed()
    }

    public func isGraphFullyConnected(from start: Int) -> Bool {
        var visited = Set<Int>([start])
        var queue = [start]
        while !queue.isEmpty {
            let cur = queue.removeFirst()
            for edge in adjacency[cur] ?? [] {
                if let next = edge.otherNode(from: cur), !visited.contains(next) {
                    visited.insert(next)
                    queue.append(next)
                }
            }
        }
        return visited.count == chapter.nodes.count
    }

    // MARK: - Commands

    /// Executes a mid-road vehicle U-turn (costs 1 U-turn ticket), queues a subway next-station U-turn (0 tickets),
    /// or performs a free instant reversal on foot/bike.
    @discardableResult
    public func executeUTurn(unitId: Int, rerouteTo: Int? = nil) -> Bool {
        guard !isFinished,
              let idx = unitIndex(id: unitId),
              units[idx].edgeId != nil,
              let oldTo = units[idx].toNodeId else {
            return false
        }
        let oldFrom = units[idx].currentNodeId
        let mode = units[idx].transport

        if mode == .metro {
            units[idx].pendingMetroUTurn = true
            units[idx].metroReturnNodeId = oldFrom
            units[idx].targetQueue = []
            let nextName = nodeMap[oldTo]?.name ?? "다음 역"
            emit(.metroUTurnQueued(unitId: unitId, nextStationName: nextName))
            emit(.toast("지하철 '\(nextName)' 도착 시 자동 유턴 예약!"))
            return true
        }

        if mode.isRoadVehicle {
            let role = units[idx].role
            guard uTurnTickets(for: role) > 0 else {
                emit(.toast("유턴권이 없습니다! 다음 교차로에서 회전하세요"))
                return false
            }
            if role == .police {
                policeUTurnTickets -= 1
            } else {
                thiefUTurnTickets -= 1
            }
            units[idx].currentNodeId = oldTo
            units[idx].toNodeId = oldFrom
            units[idx].progress = max(0.02, min(0.98, 1.0 - units[idx].progress))
            units[idx].pendingMetroUTurn = false
            units[idx].metroReturnNodeId = nil
            if let dest = rerouteTo, dest != oldFrom {
                units[idx].targetQueue = shortestPath(from: oldFrom, to: dest, for: role, transport: mode)
            } else {
                units[idx].targetQueue = []
            }
            let rem = uTurnTickets(for: role)
            if role == playerRole { playerTacticalActionsCount += 1 }
            emit(.uTurnExecuted(unitId: unitId, role: role, isMetro: false, point: unitPosition(units[idx]), remainingTickets: rem))
            emit(.toast("유턴권 사용! 급유턴! (남은 유턴권 \(rem)장)"))
            return true
        }

        // Walk / Bike free instant turnaround
        units[idx].currentNodeId = oldTo
        units[idx].toNodeId = oldFrom
        units[idx].progress = max(0.02, min(0.98, 1.0 - units[idx].progress))
        units[idx].pendingMetroUTurn = false
        units[idx].metroReturnNodeId = nil
        if let dest = rerouteTo, dest != oldFrom {
            units[idx].targetQueue = shortestPath(from: oldFrom, to: dest, for: units[idx].role, transport: mode)
        } else {
            units[idx].targetQueue = []
        }
        emit(.toast("방향 전환!"))
        return true
    }

    @discardableResult
    public func orderUnit(unitId: Int, to targetNodeId: Int, transport: TransportMode? = nil, isManual: Bool = false) -> Bool {
        guard !isFinished, let idx = unitIndex(id: unitId), nodeMap[targetNodeId] != nil else {
            return false
        }
        if isManual {
            manualOverrideTimers[unitId] = 2.5
        }
        let unit = units[idx]

        // Smart manual reversal: tapping back toward the origin node mid-edge triggers U-turn logic!
        if isManual && unit.isMoving && targetNodeId == unit.currentNodeId {
            return executeUTurn(unitId: unitId)
        }

        let chosenTransport: TransportMode
        if let transport {
            chosenTransport = transport
        } else {
            chosenTransport = unit.role == .police ? .car : .walk
        }

        // Charge fare for thief only when switching into a paid mode or starting a paid trip while stopped
        let fare = transportCost(for: chosenTransport, role: unit.role)
        let needsCharge = (unit.role == .thief && fare > 0 && (unit.transport != chosenTransport || !unit.isMoving))
        if needsCharge {
            if !thiefLedger.spend(fare) {
                emit(.toast("잔액이 부족해 도보로 이동합니다."))
                units[idx].transport = .walk
            } else {
                units[idx].transport = chosenTransport
            }
        } else {
            units[idx].transport = chosenTransport
        }
        units[idx].pendingMetroUTurn = false
        units[idx].metroReturnNodeId = nil

        if unit.role == .thief && units[idx].transport == .metro && isHotPursuitActive {
            endHotPursuit(escaped: true)
        }

        // Track if police moved toward an active dispatch (for bluff scoring & stun target!)
        if unit.role == .police,
           let booking = activeTaxiBooking,
           booking.dispatchSentToPolice,
           !booking.cancelled,
           targetNodeId == booking.toNodeId {
            policeMovedTowardDispatch = true
            alertedOfficerIds.insert(unitId)
        }

        // Cancel active search if leaving the node
        activeSearches.removeValue(forKey: unitId)

        // If moving, compute path from upcoming node (smooth retargeting)
        let originNode = unit.isMoving ? (unit.toNodeId ?? unit.currentNodeId) : unit.currentNodeId
        if originNode == targetNodeId {
            units[idx].targetQueue = []
            return true
        }
        let path = shortestPath(from: originNode, to: targetNodeId, for: unit.role, transport: units[idx].transport)
        guard !path.isEmpty else { return false }
        units[idx].targetQueue = path

        // Clear verifying state on movement order
        units[idx].verifyingTimer = 0
        units[idx].verifyingNodeId = nil
        emit(.sfx("tap_command"))
        return true
    }

    @discardableResult
    public func orderBlock(officerId: Int, edgeId: Int) -> Bool {
        guard !isFinished,
              let idx = unitIndex(id: officerId),
              units[idx].role == .police,
              edgeMap[edgeId] != nil else {
            return false
        }
        if units[idx].blockCooldown > 0 {
            emit(.toast("검문 재정비 중입니다 (\(Int(ceil(units[idx].blockCooldown)))초)"))
            return false
        }
        // Changing existing block cancels old block + applies cooldown (rapid-response for solo officer!)
        let isSoloOfficer = policeUnits.count == 1
        let prepSec = isSoloOfficer ? Self.blockPrepDuration * 0.4 : Self.blockPrepDuration
        let activeSec = isSoloOfficer ? 18.0 : Self.blockActiveDuration
        let cooldownSec = isSoloOfficer ? 1.2 : Self.blockCooldownDuration
        if let oldEdge = units[idx].blockingEdgeId, oldEdge != edgeId {
            units[idx].blockingEdgeId = nil
            units[idx].blockingPrepTimer = 0
            units[idx].blockingActiveTimer = 0
            units[idx].blockCooldown = cooldownSec
            emit(.toast("기존 검문 해제 · 재설치 대기 \(isSoloOfficer ? "1.2" : "3")초"))
            return false
        }
        units[idx].blockingEdgeId = edgeId
        units[idx].blockingPrepTimer = prepSec
        units[idx].blockingActiveTimer = activeSec
        emit(.sfx("siren_blip"))
        emit(.toast("이동 검문 배치 중 — \(isSoloOfficer ? "0.8" : "2")초 후 차단 활성"))
        return true
    }

    @discardableResult
    public func cancelBlock(officerId: Int) -> Bool {
        guard let idx = unitIndex(id: officerId), units[idx].role == .police else { return false }
        guard units[idx].blockingEdgeId != nil else { return false }
        let isSoloOfficer = policeUnits.count == 1
        units[idx].blockingEdgeId = nil
        units[idx].blockingPrepTimer = 0
        units[idx].blockingActiveTimer = 0
        units[idx].blockCooldown = isSoloOfficer ? 1.2 : Self.blockCooldownDuration
        return true
    }

    // MARK: - Taxi Bluff System

    @discardableResult
    public func bookTaxi(to targetNodeId: Int) -> Bool {
        guard !isFinished, nodeMap[targetNodeId] != nil else { return false }
        guard activeTaxiBooking == nil else {
            emit(.toast("이미 예약된 택시가 있습니다."))
            return false
        }
        guard taxiCancelCooldown <= 0 else {
            emit(.toast("택시 재예약 대기 중 (\(Int(ceil(taxiCancelCooldown)))초)"))
            return false
        }
        let totalNeeded = Self.taxiDepositCost + Self.taxiReserveRemainder
        guard thiefLedger.available >= totalNeeded else {
            emit(.toast("택시 예약에는 가용 자금 \(totalNeeded)만 원이 필요합니다."))
            return false
        }
        guard thiefLedger.spend(Self.taxiDepositCost) else { return false }
        guard thiefLedger.lock(Self.taxiReserveRemainder) else {
            // Rollback deposit if locking fails (defensive)
            thiefLedger.confirmedSpent -= Self.taxiDepositCost
            return false
        }

        let thiefNode = thiefUnit.currentNodeId
        activeTaxiBooking = TaxiBooking(
            fromNodeId: thiefNode,
            toNodeId: targetNodeId,
            depositPaid: Self.taxiDepositCost,
            lockedRemainder: Self.taxiReserveRemainder,
            dispatchSentToPolice: false,
            dispatchDelayRemaining: Self.taxiDispatchDelay,
            timeRemaining: Self.taxiWaitDuration,
            cancelled: false
        )
        taxiBookingVerifiedReal = nil
        policeMovedTowardDispatch = false
        alertedOfficerIds.removeAll()
        officerAlertedForTaxi.removeAll()
        emit(.sfx("taxi_book"))
        emit(.toast("택시 예약 완료 · 계약금 30만 / 잔금 70만 보류"))
        return true
    }

    @discardableResult
    public func cancelTaxiAndDetour(to detourNodeId: Int?) -> Bool {
        guard !isFinished, let booking = activeTaxiBooking, !booking.cancelled else { return false }

        // Forfeit deposit (already in confirmedSpent), release locked remainder (70만).
        // Never double-charge!
        thiefLedger.unlock(booking.lockedRemainder)
        var cancelled = booking
        cancelled.cancelled = true
        activeTaxiBooking = nil
        taxiCancelCooldown = Self.taxiCancelCooldown
        taxiBookingVerifiedReal = nil

        if policeMovedTowardDispatch {
            bluffsSucceeded += 1
            // Mind-Game Counter reward: +150만, 0.9s stun on baited officer(s), combo escalation & cut-in!
            thiefLedger.earn(150)
            for oid in alertedOfficerIds {
                stunnedUnitTimers[oid] = 0.9
            }
            if alertedOfficerIds.isEmpty, let firstPolice = policeUnits.first {
                stunnedUnitTimers[firstPolice.id] = 0.9
            }
            bumpCombo()
            replayRecorder.recordHighlight(
                timestamp: elapsedTime,
                kind: .bluffSuccess,
                title: "택시 허위 배차 성공!",
                detail: "경찰을 유인해 0.9초 혼란을 주고 +150만 원 보너스를 획득했습니다!",
                nodeId: detourNodeId ?? thiefUnit.currentNodeId
            )
            emit(.mindGameCutIn(
                speaker: .donggu,
                headline: "허위 배차 완승!",
                detail: "+150만 원 · 경찰 0.9초 경직 · \(String(format: "%.1fx", comboMultiplier)) 콤보",
                isPlayerWin: playerRole == .thief
            ))
            emit(.bluffResult(success: true, detail: "경찰이 유인됐습니다! 예약 취소·우회 성공 (+150만)"))
            emit(.sfx("bluff_hit"))
            emitRadioClash(
                speaker: .donggu,
                line: "빈 택시나 끌어안고 서 있어. 판은 벌써 넘어갔다.",
                isTaunt: true,
                force: true
            )
            triggerThiefVanish(duration: 1.5, reason: "허위 배차 · 슉!", clearSightings: true)
        } else {
            emit(.toast("택시 예약 취소 · 잔금 70만 반환 · 재예약 15초 대기"))
            emit(.sfx("taxi_cancel"))
        }
        alertedOfficerIds.removeAll()
        policeMovedTowardDispatch = false

        if let detourNodeId {
            orderUnit(unitId: thiefUnit.id, to: detourNodeId, transport: .walk)
        }
        return true
    }

    @discardableResult
    public func startVerifyBoarding(officerId: Int) -> Bool {
        guard !isFinished,
              let idx = unitIndex(id: officerId),
              units[idx].role == .police else { return false }
        guard policeEquipmentCooldown <= 0 else { return false }
        guard policeLedger.spend(EquipmentKind.verifyBoarding.cost) else {
            emit(.toast("수사비 부족 (승차 대조 15만 필요)"))
            return false
        }
        policeEquipmentCooldown = Self.equipmentSharedCooldown
        units[idx].verifyingTimer = Self.verifyDuration
        units[idx].verifyingNodeId = units[idx].currentNodeId
        emit(.sfx("radio_check"))
        emit(.toast("승차 대조 시작 (2초)"))
        return true
    }

    // MARK: - Equipment & Disguise

    @discardableResult
    public func useEquipment(
        _ kind: EquipmentKind,
        unitId: Int,
        targetNodeId: Int? = nil,
        targetEdgeId: Int? = nil
    ) -> Bool {
        guard !isFinished, let idx = unitIndex(id: unitId) else { return false }
        let unit = units[idx]
        guard unit.role == kind.ownerRole else { return false }

        if equipmentCooldown(for: unit.role) > 0 {
            emit(.toast("장비 공용 쿨타임 대기 중"))
            return false
        }

        switch kind {
        case .waitTaxi:
            guard let target = targetNodeId ?? activeExtractionNodeIds.first else { return false }
            let ok = bookTaxi(to: target)
            if ok { thiefEquipmentCooldown = Self.equipmentSharedCooldown }
            return ok

        case .decoyBag:
            guard thiefLedger.spend(kind.cost) else {
                emit(.toast("자금 부족 (가짜 가방 25만 필요)"))
                return false
            }
            thiefEquipmentCooldown = Self.equipmentSharedCooldown
            let node = targetNodeId ?? unit.currentNodeId
            units[idx].decoyBagNodeId = node
            units[idx].decoyBagTimer = 18.0
            decoyPingNodeId = node
            decoyPingTimer = 18.0
            addPing(nodeId: node, label: "수상한 가방 목격", kind: .sighting, ageLimit: 18.0, isExact: false)
            emit(.sfx("decoy_drop"))
            emit(.toast("가짜 가방 전달 완료 — 경찰 시선을 분산시킵니다"))
            triggerThiefVanish(duration: 2.5, reason: "가짜 가방 · 슉!", clearSightings: true)
            return true

        case .stationBike:
            guard thiefLedger.spend(kind.cost) else {
                emit(.toast("자금 부족 (보관함 자전거 15만 필요)"))
                return false
            }
            thiefEquipmentCooldown = Self.equipmentSharedCooldown
            units[idx].transport = .bike
            units[idx].speedBoostTimer = 12.0
            emit(.sfx("bike_bell"))
            emit(.toast("환승 보관함 자전거 탑승 · 12초 가속"))
            return true

        case .treasureBait:
            guard thiefLedger.spend(kind.cost) else {
                emit(.toast("자금 부족 (보물 미끼 20만 필요)"))
                return false
            }
            thiefEquipmentCooldown = Self.equipmentSharedCooldown
            let node = targetNodeId ?? unit.currentNodeId
            addPing(nodeId: node, label: "보물 파장(미끼)", kind: .treasurePulse, ageLimit: 10.0, isExact: true)
            emit(.sfx("radar_lock"))
            emit(.toast("보물 미끼 발신! 가짜 레이더 파장으로 경찰을 유인합니다."))
            triggerThiefVanish(duration: 2.2, reason: "보물 미끼 · 슉!", clearSightings: true)
            return true

        case .metroExpress:
            // Free instant 2x metro boost!
            thiefEquipmentCooldown = Self.equipmentSharedCooldown
            if nodeMap[unit.currentNodeId]?.connectsToMetro == true {
                units[idx].transport = .metro
            }
            units[idx].speedBoostTimer = max(units[idx].speedBoostTimer, 8.0)
            emit(.sfx("metro_boost"))
            emit(.toast("지하철 급행패스 발동! 8초간 무료 2배 가속"))
            triggerThiefVanish(duration: 2.0, reason: "급행 이탈 · 슉!", clearSightings: true)
            return true

        case .cctvLoop:
            guard thiefLedger.spend(kind.cost) else {
                emit(.toast("자금 부족 (CCTV 루프 \(kind.cost)만 필요)"))
                return false
            }
            thiefEquipmentCooldown = Self.equipmentSharedCooldown
            cctvJamTimer = 10.0
            pings.removeAll { $0.kind == .cctv }
            emit(.sfx("cctv_jam"))
            emit(.toast("CCTV 루프 가동 — 10초간 감지 무력화 & 기존 핑 제거!"))
            triggerThiefVanish(duration: 2.5, reason: "CCTV 교란 · 슉!", clearSightings: true)
            return true

        case .verifyBoarding:
            return startVerifyBoarding(officerId: unitId)

        case .roadblock:
            guard let eId = targetEdgeId ?? adjacency[unit.currentNodeId]?.first?.id else { return false }
            guard policeLedger.spend(kind.cost) else {
                emit(.toast("수사비 부족 (이동 검문 20만 필요)"))
                return false
            }
            policeEquipmentCooldown = Self.equipmentSharedCooldown
            let ok = orderBlock(officerId: unitId, edgeId: eId)
            if !ok {
                // Refund if block couldn't be placed
                policeLedger.confirmedSpent -= kind.cost
            }
            return ok

        case .silentSiren:
            guard policeLedger.spend(kind.cost) else {
                emit(.toast("수사비 부족 (무전 침묵 25만 필요)"))
                return false
            }
            policeEquipmentCooldown = Self.equipmentSharedCooldown
            units[idx].silentSirenTimer = 14.0
            emit(.sfx("radio_silence"))
            emit(.toast("무전 침묵 발동 — 14초간 도둑에게 위치 은폐"))
            return true

        case .droneRecon:
            guard policeLedger.spend(kind.cost) else {
                emit(.toast("수사비 부족 (드론 정찰 \(kind.cost)만 필요)"))
                return false
            }
            policeEquipmentCooldown = Self.equipmentSharedCooldown
            droneReconTimer = 6.0
            droneReconUnitId = unitId
            dronePingCooldown = 0
            emit(.sfx("drone_scan"))
            emit(.toast("드론 정찰 개시 — 6초간 광역 도둑 탐색!"))
            return true

        case .undercoverTaxi:
            guard policeLedger.spend(kind.cost) else {
                emit(.toast("수사비 부족 (위장 잠복택시 \(kind.cost)만 필요)"))
                return false
            }
            policeEquipmentCooldown = Self.equipmentSharedCooldown
            undercoverTaxiArmed = true
            emit(.sfx("radio_check"))
            if let booking = activeTaxiBooking, booking.dispatchSentToPolice, !booking.cancelled {
                undercoverTaxiArmed = false
                completeVerification(officerId: unitId)
            } else {
                emit(.toast("위장 잠복택시 대기 — 다음 배차 즉시 자동 대조!"))
            }
            return true

        case .citywideAlert:
            guard policeLedger.spend(kind.cost) else {
                emit(.toast("수사비 부족 (광역 수배령 \(kind.cost)만 필요)"))
                return false
            }
            policeEquipmentCooldown = Self.equipmentSharedCooldown
            citywideAlertTimer = 10.0
            citywidePingTimer = 0.5
            emit(.sfx("siren_blip"))
            emit(.toast("광역 수배령 발령 — 10초간 시민 제보 폭주!"))
            return true
        }
    }

    @discardableResult
    public func triggerDisguise() -> Bool {
        guard !isFinished, let idx = unitIndex(id: thiefUnit.id) else { return false }
        guard units[idx].disguiseCharges > 0 else {
            emit(.toast("사용 가능한 변장 횟수가 없습니다."))
            return false
        }
        units[idx].disguiseCharges -= 1
        units[idx].disguiseTimer = 15.0
        // Clears trail/sighting/delayedFootage pings, KEEPS CCTV / treasurePulse / dispatch pings intact!
        pings.removeAll { $0.kind == .sighting || $0.kind == .delayedFootage || $0.kind == .waybill }
        heatTrail.removeAll()
        surroundPercent = max(0, surroundPercent - 20)
        if wasHighSurround && !clutchEscapeTriggered {
            clutchEscapeTriggered = true
            wasHighSurround = false
            replayRecorder.recordHighlight(
                timestamp: elapsedTime,
                kind: .clutchEscape,
                title: "극한의 탈출!",
                detail: "포위율 90% 위기에서 변장으로 빠져나갔습니다!",
                nodeId: units[idx].currentNodeId
            )
            emit(.clutchHitStop(title: "극한의 탈출!"))
        }
        replayRecorder.recordHighlight(
            timestamp: elapsedTime,
            kind: .disguiseEscape,
            title: "변장으로 추적 교란",
            detail: "목격 잔상을 지우고 군중 속으로 스며들었습니다. (CCTV·보물 파장은 유지)",
            nodeId: units[idx].currentNodeId
        )
        emit(.sfx("disguise_swap"))
        emit(.toast("변장 발동! 목격·잔상 제거 (CCTV·보물 펄스는 유지)"))
        endHotPursuit(escaped: true)
        triggerThiefVanish(duration: 3.5, reason: "변장 은신 · 슉!", clearSightings: false)
        return true
    }

    private func triggerThiefVanish(duration: Double, reason: String, clearSightings: Bool) {
        thiefStealthVanishTimer = max(thiefStealthVanishTimer, duration)
        if clearSightings {
            pings.removeAll { $0.kind == .sighting || $0.kind == .delayedFootage }
        }
        endHotPursuit(escaped: true)
        emit(.thiefVanished(point: unitPosition(thiefUnit), reason: reason))
    }

    private func endHotPursuit(escaped: Bool) {
        guard isHotPursuitActive else { return }
        isHotPursuitActive = false
        hotPursuitTimer = 0
        hotPursuitOfficerIds.removeAll()
        pursuitRetargetTimer = 0
        if escaped {
            hotPursuitCooldown = Self.hotPursuitCooldownDuration
        }
        emit(.hotPursuitEnded(escaped: escaped))
        if escaped {
            emit(.toast("시야에서 벗어났다! 추격전 종료"))
        }
    }

    // MARK: - Treasure Hunt & Radar

    public func radarReading(for role: GameRole, unitId: Int? = nil) -> RadarReading {
        let referenceUnit: UnitState
        if let unitId, let u = unit(id: unitId) {
            referenceUnit = u
        } else if role == .thief {
            referenceUnit = thiefUnit
        } else {
            referenceUnit = policeUnits[0]
        }
        let pos = unitPosition(referenceUnit)
        let unclaimed = treasureSpots.filter { $0.claimedBy == nil }
        guard !unclaimed.isEmpty else {
            return RadarReading(
                heat: 0,
                tier: .cold,
                distanceMeters: 0,
                compassHint: "모든 보물 확보 완료",
                nearestSpotId: nil,
                nearestRiddle: nil
            )
        }

        var bestSpot = unclaimed[0]
        var bestDist = Double.infinity
        for spot in unclaimed {
            guard let n = nodeMap[spot.nodeId] else { continue }
            let dx = n.x - pos.x
            let dy = n.y - pos.y
            let d = hypot(dx, dy)
            if d < bestDist {
                bestDist = d
                bestSpot = spot
            }
        }

        let targetNode = nodeMap[bestSpot.nodeId]
        let dx = (targetNode?.x ?? pos.x) - pos.x
        let dy = (targetNode?.y ?? pos.y) - pos.y
        // Approximate meters on a ~1800m district diorama
        let meters = Int((bestDist * 1800.0).rounded())
        let onNode = (!referenceUnit.isMoving && referenceUnit.currentNodeId == bestSpot.nodeId) || bestDist < 0.025
        let heat = onNode ? 1.0 : max(0.0, min(0.99, 1.0 - bestDist / 0.85))
        let tier: RadarTier
        if onNode {
            tier = .onSpot
        } else if heat >= 0.72 {
            tier = .hot
        } else if heat >= 0.40 {
            tier = .warm
        } else {
            tier = .cold
        }
        let compass = onNode ? "바로 이곳!" : "\(Self.compassDirection(dx: dx, dy: dy)) 약 \(meters)m"

        return RadarReading(
            heat: heat,
            tier: tier,
            distanceMeters: meters,
            compassHint: compass,
            nearestSpotId: bestSpot.id,
            nearestRiddle: bestSpot.riddle
        )
    }

    private static func compassDirection(dx: Double, dy: Double) -> String {
        // Screen/map y increases downward (south)
        let ns = dy < -0.04 ? "북" : (dy > 0.04 ? "남" : "")
        let ew = dx > 0.04 ? "동" : (dx < -0.04 ? "서" : "")
        let dir = ew + ns
        return dir.isEmpty ? "근처" : "\(dir)쪽"
    }

    @discardableResult
    public func beginSearchTreasure(unitId: Int) -> Bool {
        guard !isFinished, let u = unit(id: unitId), !u.isMoving else { return false }
        guard let spot = treasureSpots.first(where: { $0.nodeId == u.currentNodeId && $0.claimedBy == nil }) else {
            return false
        }
        activeSearches[unitId] = spot.id
        emit(.sfx("radar_lock"))
        emit(.toast("'\(spot.title)' 수색 시작 (2.5초)"))
        return true
    }

    // MARK: - Critical Dig Timing Window

    public func isCriticalDigWindowOpen(unitId: Int) -> Bool {
        guard let spotId = activeSearches[unitId],
              let spot = treasureSpots.first(where: { $0.id == spotId }),
              spot.claimedBy == nil else {
            return false
        }
        return (0.62...0.92).contains(spot.searchProgress)
    }

    @discardableResult
    public func triggerCriticalDig(unitId: Int) -> Bool {
        guard !isFinished,
              isCriticalDigWindowOpen(unitId: unitId),
              let u = unit(id: unitId),
              let spotId = activeSearches[unitId],
              let sIdx = treasureSpots.firstIndex(where: { $0.id == spotId }) else {
            return false
        }
        completeTreasureClaim(unit: u, spotIndex: sIdx, isCriticalDig: true)
        activeSearches.removeValue(forKey: unitId)
        return true
    }

    private func completeTreasureClaim(unit u: UnitState, spotIndex sIdx: Int, isCriticalDig: Bool) {
        treasureSpots[sIdx].searchProgress = 1.0
        treasureSpots[sIdx].claimedBy = u.role
        treasureSpots[sIdx].revealedPulseTimer = isCriticalDig ? 0 : Self.treasurePulseDuration
        let spot = treasureSpots[sIdx]

        // Critical dig completes in STEALTH with ZERO public flash ping!
        if !isCriticalDig {
            addPing(
                nodeId: spot.nodeId,
                label: "보물 파장: \(spot.title)",
                kind: .treasurePulse,
                ageLimit: 12.0,
                isExact: true
            )
        }

        let critBonus = isCriticalDig ? 100 : 0
        if u.role == .police {
            policeLedger.earn(200 + critBonus)
            policeTreasuresClaimed += 1
            exposureBonusTimer = 20.0
            policeSightRevealTimer = 20.0
            if !isCriticalDig {
                addPing(nodeId: thiefUnit.currentNodeId, label: "수색 노출 보너스!", kind: .sighting, ageLimit: 12.0, isExact: false)
            }
            emit(.toast(isCriticalDig ? "크리티컬 발굴! 무음 확보 +300만 원" : "보물 확보! +200만 원 & 도둑 노출 보너스"))
        } else {
            thiefLedger.earn(500 + critBonus)
            thiefTreasuresClaimed += 1
            if let tIdx = unitIndex(id: u.id) {
                units[tIdx].disguiseCharges += 1
            }
            if mode == .campaign && !brokerArrived {
                brokerArrivalTime = max(elapsedTime + 18.0, brokerArrivalTime - 10.0)
            }
            emit(.toast(isCriticalDig ? "크리티컬 발굴! 무음 확보 +600만 원 & 변장 +1" : "보물 확보! +500만 원 & 변장 +1"))
        }

        if isCriticalDig {
            criticalDigCount += 1
            bumpCombo()
            replayRecorder.recordHighlight(
                timestamp: elapsedTime,
                kind: .criticalDig,
                title: "크리티컬 무음 발굴!",
                detail: "\(spot.title) — 흔적 없이 +100만 추가 보너스!",
                nodeId: spot.nodeId
            )
            emit(.sfx("crit_dig"))
        } else {
            replayRecorder.recordHighlight(
                timestamp: elapsedTime,
                kind: .treasureClaimed,
                title: "\(u.role.displayName) · \(spot.title)",
                detail: u.role == .police ? "수사비 +200만 원 및 추적 단서 확보" : "도주 자금 +500만 원 및 변장 +1",
                nodeId: spot.nodeId
            )
            emit(.sfx("treasure_claim"))
        }

        if let relicId = spot.relicId, !claimedRelicIds.contains(relicId) {
            claimedRelicIds.append(relicId)
        }
        replenishUTurnTicket(for: u.role)
        emit(.treasureClaimed(spotTitle: spot.title, by: u.role, relicId: spot.relicId))
    }

    /// Executes the real-time Clutch Surge action while its timing window is open.
    @discardableResult
    public func triggerClutchSurge() -> Bool {
        guard isClutchWindowOpen else { return false }
        clutchWindowRemaining = 0
        clutchCooldown = Self.clutchCooldownDuration
        playerTacticalActionsCount += 1
        bumpCombo()
        let pt = unitPosition(thiefUnit)
        if playerRole == .police {
            if isPincerLocked {
                surroundPercent = min(99.0, surroundPercent + 18.0)
            } else {
                surroundPercent = min(Self.surroundSingleCap, max(surroundPercent, surroundPercent + 18.0))
            }
            empSlowTimer = max(empSlowTimer, 0.9)
            emit(.clutchSurgeTriggered(
                role: .police,
                headline: "⚡ 결정타! 포위 급가속!",
                detail: "+18% 포위 압박 · 콤보 UP",
                point: pt
            ))
            emit(.clutchHitStop(title: "결정타! 포위 급가속!"))
        } else {
            surroundPercent = max(0, surroundPercent - 22.0)
            if let tIdx = unitIndex(id: thiefUnit.id) {
                units[tIdx].speedBoostTimer = max(units[tIdx].speedBoostTimer, 1.8)
            }
            emit(.clutchSurgeTriggered(
                role: .thief,
                headline: "⚡ 역전 돌파!",
                detail: "포위 -22% · 1.8초 질주 · 콤보 UP",
                point: pt
            ))
            emit(.clutchHitStop(title: "역전 돌파! 포위망 균열!"))
        }
        return true
    }

    /// Forces the Clutch Surge timing window open for deterministic testing / QA captures.
    public func openClutchWindowForTesting() {
        guard !isFinished else { return }
        clutchCooldown = 0
        clutchWindowRemaining = Self.clutchWindowDuration
    }

    private func bumpCombo() {
        if comboIndex < Self.comboSteps.count - 1 {
            comboIndex += 1
        }
        comboMultiplier = Self.comboSteps[comboIndex]
        comboPeak = max(comboPeak, comboMultiplier)
        comboDecayTimer = 25.0
        emit(.comboChanged(multiplier: comboMultiplier))
    }

    // MARK: - Simulation Step

    public func step(rawDelta: Double) {
        guard !isFinished else { return }
        let clampedRaw = max(0, min(Self.maxStepDelta, rawDelta))
        let dt = clampedRaw * timeScale
        guard dt > 0 else { return }

        elapsedTime += dt

        // 3-Act Escalation transitions
        let targetAct: Int
        if elapsedTime >= Self.act3StartSeconds {
            targetAct = 3
        } else if elapsedTime >= Self.act2StartSeconds {
            targetAct = 2
        } else {
            targetAct = 1
        }
        if targetAct != currentAct {
            currentAct = targetAct
            emit(.actChanged(act: currentAct, label: currentActLabel))
            emit(.toast("\(currentActLabel)"))
        }

        // Cooldowns & timers
        taxiCancelCooldown = max(0, taxiCancelCooldown - dt)
        policeEquipmentCooldown = max(0, policeEquipmentCooldown - dt)
        thiefEquipmentCooldown = max(0, thiefEquipmentCooldown - dt)
        exposureBonusTimer = max(0, exposureBonusTimer - dt)
        policeSightRevealTimer = max(0, policeSightRevealTimer - dt)
        instinctTimer = max(0, instinctTimer - dt)
        if instinctTimer == 0 { instinctTargetNodeId = nil }
        adrenalineTimer = max(0, adrenalineTimer - dt)
        cctvJamTimer = max(0, cctvJamTimer - dt)
        roadblockSnagCooldown = max(0, roadblockSnagCooldown - dt)
        thiefStealthVanishTimer = max(0, thiefStealthVanishTimer - dt)
        radioClashCooldown = max(0, radioClashCooldown - dt)
        empSlowTimer = max(0, empSlowTimer - dt)
        hotPursuitCooldown = max(0, hotPursuitCooldown - dt)
        mediatorQCooldown = max(0, mediatorQCooldown - dt)
        disguiseSlipCooldown = max(0, disguiseSlipCooldown - dt)
        clutchCooldown = max(0, clutchCooldown - dt)
        clutchWindowRemaining = max(0, clutchWindowRemaining - dt)

        // Open real-time Clutch Surge timing window during heated chases!
        if !isFinished && clutchWindowRemaining <= 0 && clutchCooldown <= 0 {
            let shouldOpen: Bool = {
                if playerRole == .police {
                    return surroundPercent >= 45 || (isHotPursuitActive && surroundPercent >= 25)
                } else {
                    return surroundPercent >= 45 || isHotPursuitActive
                }
            }()
            if shouldOpen {
                clutchWindowRemaining = Self.clutchWindowDuration
            }
        }

        // Thief ally stipend (syndicate tier supports thief every 22s!)
        if difficultyProfile.allyStipendAmount > 0 {
            allyStipendTimer -= dt
            if allyStipendTimer <= 0 {
                allyStipendTimer = Self.allyStipendInterval
                thiefLedger.earn(difficultyProfile.allyStipendAmount)
                if playerRole == .thief {
                    emit(.toast("조력자 비상금 +\(difficultyProfile.allyStipendAmount)만 원 지원!"))
                }
            }
        }
        pursuitRetargetTimer = max(0, pursuitRetargetTimer - dt)
        for (uid, t) in Array(manualOverrideTimers) {
            let next = t - dt
            if next <= 0 {
                manualOverrideTimers.removeValue(forKey: uid)
            } else {
                manualOverrideTimers[uid] = next
            }
        }

        // Field item drop periodic spawn
        fieldDropSpawnTimer -= dt
        if fieldDropSpawnTimer <= 0 {
            fieldDropSpawnTimer = Self.fieldDropSpawnInterval
            spawnFieldDropIfPossible()
        }

        // Chopper spotlight continuous tracking
        if chopperSpotTimer > 0 {
            chopperSpotTimer = max(0, chopperSpotTimer - dt)
            chopperPingCooldown = max(0, chopperPingCooldown - dt)
            if chopperPingCooldown <= 0 {
                chopperPingCooldown = 1.2
                addPing(nodeId: thiefUnit.currentNodeId, label: "헬기 조명 포착!", kind: .sighting, ageLimit: 6.0, isExact: true)
            }
        }

        // Sprint cooldown decay
        for (uid, cd) in Array(sprintCooldowns) {
            let next = cd - dt
            if next <= 0 {
                sprintCooldowns.removeValue(forKey: uid)
            } else {
                sprintCooldowns[uid] = next
            }
        }

        // Heat trail decay & footprint drops while thief moves unvanished/undisguised/off-metro
        for i in heatTrail.indices {
            heatTrail[i].intensity -= dt / 10.0
        }
        heatTrail.removeAll { $0.intensity <= 0.02 }
        heatTrailDropTimer -= dt
        if thiefUnit.isMoving && !isThiefVanished && thiefUnit.disguiseTimer <= 0 && thiefUnit.transport != .metro {
            if heatTrailDropTimer <= 0 {
                heatTrailDropTimer = 0.9
                let pos = unitPosition(thiefUnit)
                heatTrail.append(HeatTrailPoint(x: pos.x, y: pos.y, intensity: 1.0))
                if heatTrail.count > 14 {
                    heatTrail.removeFirst(heatTrail.count - 14)
                }
            }
        }

        // Combo decay if idle too long
        if comboIndex > 0 {
            comboDecayTimer = max(0, comboDecayTimer - dt)
            if comboDecayTimer == 0 {
                comboIndex = 0
                comboMultiplier = 1.0
                emit(.comboChanged(multiplier: comboMultiplier))
            }
        }

        // Stun timers
        for (uid, t) in Array(stunnedUnitTimers) {
            let next = t - dt
            if next <= 0 {
                stunnedUnitTimers.removeValue(forKey: uid)
            } else {
                stunnedUnitTimers[uid] = next
            }
        }

        if decoyPingTimer > 0 {
            decoyPingTimer = max(0, decoyPingTimer - dt)
            if decoyPingTimer == 0 { decoyPingNodeId = nil }
        }

        // Drone Recon active scan
        if droneReconTimer > 0 {
            droneReconTimer = max(0, droneReconTimer - dt)
            dronePingCooldown = max(0, dronePingCooldown - dt)
            if let uid = droneReconUnitId, let droneUnit = unit(id: uid), dronePingCooldown <= 0 {
                let dp = unitPosition(droneUnit)
                let tp = unitPosition(thiefUnit)
                if hypot(dp.x - tp.x, dp.y - tp.y) <= 0.30 {
                    addPing(nodeId: thiefUnit.currentNodeId, label: "드론 정찰 포착!", kind: .sighting, ageLimit: 10.0, isExact: true)
                    emit(.toast("드론 정찰 성공! 도둑 위치 포착!"))
                    dronePingCooldown = 1.2
                }
            }
            if droneReconTimer == 0 { droneReconUnitId = nil }
        }

        // Citywide Alert faster citizen reports
        if citywideAlertTimer > 0 {
            citywideAlertTimer = max(0, citywideAlertTimer - dt)
            citywidePingTimer -= dt
            if citywidePingTimer <= 0 {
                citywidePingTimer = 1.8
                if thiefUnit.disguiseTimer <= 0 && thiefUnit.transport != .metro {
                    addPing(nodeId: thiefUnit.currentNodeId, label: "광역 수배 제보", kind: .sighting, ageLimit: 8.0, isExact: false)
                }
            }
        }

        // Fever Time trigger in Raid
        if isFeverTime && !feverAnnounced {
            feverAnnounced = true
            emit(.feverActivated)
            emit(.toast("피버 타임! 탈출구까지 전력 질주!"))
        }

        updateMetroLoop(dt: dt)
        updateCityEvents(dt: dt)
        updateUnits(dt: dt)
        updateTaxiBooking(dt: dt)
        updateTreasureSearches(dt: dt)
        updateGimmicks(dt: dt)
        updateSightAndCCTV(dt: dt)
        updateSurroundCapture(dt: dt)
        updateExtractionAndTimers(dt: dt)
        pruneExpiredPings()
        recordCurrentSnapshot(force: false)
    }

    private func updateMetroLoop(dt: Double) {
        let loop = chapter.metroLoopNodeIds
        guard loop.count >= 2 else { return }
        if metroDwellTimer > 0 {
            metroDwellTimer = max(0.0, metroDwellTimer - dt)
            metroSpeedFactor = 0.0
            return
        }
        // Smooth station-to-station trapezoidal/sine velocity curve:
        // accelerates cleanly out of platform, cruises mid-line, brakes smoothly into next station.
        let p = max(0.0, min(1.0, metroSegmentProgress))
        let speedCurve = 0.42 + 0.88 * sin(.pi * p)
        metroSpeedFactor = speedCurve
        metroSegmentProgress += dt * 0.185 * speedCurve
        if metroSegmentProgress >= 1.0 {
            metroSegmentProgress = 0.0
            metroSegmentIndex = (metroSegmentIndex + 1) % loop.count
            metroDwellTimer = 0.85
            metroSpeedFactor = 0.0
        }
    }

    private func updateUnits(dt: Double) {
        for idx in units.indices {
            // Timers
            if units[idx].speedBoostTimer > 0 {
                units[idx].speedBoostTimer = max(0, units[idx].speedBoostTimer - dt)
                if units[idx].speedBoostTimer == 0 && units[idx].transport == .bike {
                    units[idx].transport = .walk
                }
            }
            if units[idx].blockCooldown > 0 {
                units[idx].blockCooldown = max(0, units[idx].blockCooldown - dt)
            }
            if units[idx].blockingPrepTimer > 0 {
                units[idx].blockingPrepTimer = max(0, units[idx].blockingPrepTimer - dt)
                if units[idx].blockingPrepTimer == 0 && units[idx].blockingEdgeId != nil {
                    emit(.toast("이동 검문 활성화!"))
                    emit(.sfx("block_lock"))
                }
            } else if units[idx].blockingActiveTimer > 0 {
                units[idx].blockingActiveTimer = max(0, units[idx].blockingActiveTimer - dt)
                if units[idx].blockingActiveTimer == 0 {
                    units[idx].blockingEdgeId = nil
                }
            }
            if units[idx].silentSirenTimer > 0 {
                units[idx].silentSirenTimer = max(0, units[idx].silentSirenTimer - dt)
            }
            if units[idx].disguiseTimer > 0 {
                units[idx].disguiseTimer = max(0, units[idx].disguiseTimer - dt)
            }
            if units[idx].decoyBagTimer > 0 {
                units[idx].decoyBagTimer = max(0, units[idx].decoyBagTimer - dt)
                if units[idx].decoyBagTimer == 0 { units[idx].decoyBagNodeId = nil }
            }

            // Stunned by mind-game bluff? Freeze movement briefly!
            if (stunnedUnitTimers[units[idx].id] ?? 0) > 0 {
                continue
            }

            // Boarding verification timer
            if units[idx].verifyingTimer > 0 {
                units[idx].verifyingTimer = max(0, units[idx].verifyingTimer - dt)
                if units[idx].verifyingTimer == 0 {
                    completeVerification(officerId: units[idx].id)
                }
                continue
            }

            // Movement along graph edges
            if let edgeId = units[idx].edgeId, let toId = units[idx].toNodeId, let edge = edgeMap[edgeId] {
                var duration = effectiveEdgeCost(edge: edge, for: units[idx].role, transport: units[idx].transport)
                // Balanced high-tension chase pacing
                duration *= 0.78
                if units[idx].speedBoostTimer > 0 { duration *= 0.50 }
                if units[idx].role == .thief && empSlowTimer > 0 {
                    duration *= 1.55
                }
                if units[idx].role == .thief && adrenalineTimer > 0 {
                    // +15% adrenaline speed reward from Near-Miss!
                    duration /= 1.15
                }
                if units[idx].role == .police {
                    // Wanted Stars speed up patrolling police in Treasure Raid (1.0 / 1.07 / 1.14)
                    let starMult: Double = wantedStars == 3 ? 1.14 : (wantedStars == 2 ? 1.07 : 1.0)
                    duration *= 0.88 / starMult
                    if policeUnits.count == 1 {
                        // Solo rapid-response speed boost so 1-officer Police Extreme / Thief Story stays tense!
                        duration /= 1.24
                    } else if policeUnits.count >= 3 {
                        // 3-unit patrol coordination / traffic spacing prevents instant 33s lockouts
                        duration *= 1.24
                    }
                }
                if isHotPursuitActive {
                    if units[idx].role == .thief {
                        duration /= 1.34
                    } else if hotPursuitOfficerIds.contains(units[idx].id) {
                        duration /= 1.05
                    }
                }
                units[idx].progress += dt / max(0.8, duration)

                // Check roadblock snag for mind-game counter cut-in
                if units[idx].role == .thief && isEdgeBlocked(edgeId) && units[idx].progress >= 0.45 && roadblockSnagCooldown <= 0 {
                    roadblockSnagCooldown = 14.0
                    policeLedger.earn(20)
                    policeSightRevealTimer = 4.0
                    bumpCombo()
                    addPing(nodeId: units[idx].currentNodeId, label: "검문 차단 포착!", kind: .sighting, ageLimit: 6.0, isExact: true)
                    emit(.mindGameCutIn(
                        speaker: .taesu,
                        headline: "이동 검문 적중!",
                        detail: "4초 노출 · +20만 원 보너스 · \(String(format: "%.1fx", comboMultiplier)) 콤보",
                        isPlayerWin: playerRole == .police
                    ))
                    emitRadioClash(
                        speaker: .taesu,
                        line: "바리케이드 걸렸다. 숨을 골목 끝났다.",
                        isTaunt: false
                    )
                }

                if units[idx].progress >= 1.0 {
                    let arrivedFrom = units[idx].currentNodeId
                    units[idx].currentNodeId = toId
                    units[idx].edgeId = nil
                    units[idx].toNodeId = nil
                    units[idx].progress = 0

                    // Execute queued subway next-station U-turn automatically on arrival!
                    if units[idx].pendingMetroUTurn {
                        let returnTarget = units[idx].metroReturnNodeId ?? arrivedFrom
                        units[idx].pendingMetroUTurn = false
                        units[idx].metroReturnNodeId = nil
                        if returnTarget != toId {
                            units[idx].targetQueue = [returnTarget]
                        }
                        emit(.uTurnExecuted(unitId: units[idx].id, role: units[idx].role, isMetro: true, point: unitPosition(units[idx]), remainingTickets: uTurnTickets(for: units[idx].role)))
                        emit(.toast("지하철 다음 역 유턴 완료!"))
                    }

                    // Check Field Tactical Item pickup
                    if let dIdx = fieldItemDrops.firstIndex(where: { $0.nodeId == toId }) {
                        fieldItemDrops.remove(at: dIdx)
                        assignFieldItem(for: units[idx].role, nodeId: toId)
                    }

                    // If edge has CCTV and thief is not disguised/metro/cctv-jammed, emit CCTV ping
                    if units[idx].role == .thief && edge.hasCCTV && units[idx].transport != .metro && units[idx].disguiseTimer <= 0 && cctvJamTimer <= 0 && !isCityBlackoutActive {
                        addPing(
                            nodeId: toId,
                            label: "CCTV 포착",
                            kind: .cctv,
                            ageLimit: 14.0,
                            isExact: true
                        )
                    }

                    // Auto-start search if arriving on unclaimed treasure spot
                    if let spot = treasureSpots.first(where: { $0.nodeId == toId && $0.claimedBy == nil }),
                       units[idx].targetQueue.isEmpty {
                        activeSearches[units[idx].id] = spot.id
                    }
                }
            } else if !units[idx].targetQueue.isEmpty {
                let nextNode = units[idx].targetQueue[0]
                if let edge = chapter.edge(between: units[idx].currentNodeId, and: nextNode) {
                    units[idx].edgeId = edge.id
                    units[idx].toNodeId = nextNode
                    units[idx].progress = 0
                    units[idx].targetQueue.removeFirst()
                    if units[idx].role == .thief && edge.roadKind == .alley {
                        // Narrow secret passage: leave car/taxi behind & slip in with vanish!
                        if units[idx].transport == .taxi || units[idx].transport == .allyCar {
                            units[idx].transport = .walk
                        }
                        triggerThiefVanish(duration: 2.8, reason: "비밀 통로 · 슉!", clearSightings: true)
                    }
                } else {
                    units[idx].targetQueue.removeAll()
                }
            }
        }
    }

    private func completeVerification(officerId: Int) {
        guard let booking = activeTaxiBooking else {
            emit(.toast("승차 대조 완료 — 현재 활성 배차가 없습니다."))
            return
        }
        let thiefPos = thiefUnit.currentNodeId
        let isNearBooking = (thiefPos == booking.fromNodeId || thiefPos == booking.toNodeId)
        taxiBookingVerifiedReal = isNearBooking
        if isNearBooking {
            addPing(nodeId: thiefPos, label: "승차 대조 확인!", kind: .sighting, ageLimit: 16.0, isExact: true)
            emit(.toast("승차 대조 완료: 실제 탑승 흔적 확인!"))
        } else {
            // Fake taxi exposed reward: refund verification cost + 4s sight reveal + combo up + cut-in!
            policeLedger.earn(EquipmentKind.verifyBoarding.cost)
            policeSightRevealTimer = 4.0
            addPing(nodeId: thiefPos, label: "가짜 배차 추적 노출!", kind: .sighting, ageLimit: 6.0, isExact: false)
            bumpCombo()
            replayRecorder.recordHighlight(
                timestamp: elapsedTime,
                kind: .bluffCaught,
                title: "허위 배차 간파!",
                detail: "승차 대조로 빈 택시를 밝혀내 수사비 환급 & 4초 노출!",
                nodeId: booking.toNodeId
            )
            emit(.mindGameCutIn(
                speaker: .taesu,
                headline: "가짜 배차 간파!",
                detail: "비용 환급 · 4초 시야 노출 · \(String(format: "%.1fx", comboMultiplier)) 콤보",
                isPlayerWin: playerRole == .police
            ))
            emit(.toast("승차 대조 완료: 가짜 배차 간파! 비용 환급·4초 노출"))
            emitRadioClash(
                speaker: .taesu,
                line: "수작은 끝났다. 빈 택시 뒤에 숨은 네놈 번호 땄어.",
                isTaunt: false
            )
        }
        emit(.sfx("verify_done"))
    }

    private func updateTaxiBooking(dt: Double) {
        guard var booking = activeTaxiBooking else { return }
        if !booking.dispatchSentToPolice {
            booking.dispatchDelayRemaining -= dt
            if booking.dispatchDelayRemaining <= 0 {
                booking.dispatchSentToPolice = true
                booking.dispatchDelayRemaining = 0
                addPing(
                    nodeId: booking.toNodeId,
                    label: "택시 배차 제보",
                    kind: .dispatch,
                    ageLimit: Self.taxiWaitDuration,
                    isExact: false
                )
                emit(.dispatchAlert(fromNodeId: booking.fromNodeId, toNodeId: booking.toNodeId))
                emit(.toast("경찰 무전에 택시 배차 제보 전송!"))
                activeTaxiBooking = booking
                if undercoverTaxiArmed {
                    undercoverTaxiArmed = false
                    completeVerification(officerId: policeUnits.first?.id ?? 0)
                }
                return
            }
        }
        booking.timeRemaining -= dt
        if booking.timeRemaining <= 0 {
            // Expired unused -> unlock remainder, deposit already spent
            thiefLedger.unlock(booking.lockedRemainder)
            activeTaxiBooking = nil
            taxiBookingVerifiedReal = nil
            return
        }
        activeTaxiBooking = booking
    }

    private func updateTreasureSearches(dt: Double) {
        // Decay public reveal pulse timers
        for i in treasureSpots.indices {
            if treasureSpots[i].revealedPulseTimer > 0 {
                treasureSpots[i].revealedPulseTimer = max(0, treasureSpots[i].revealedPulseTimer - dt)
            }
        }

        // Advance active searches
        var completedUnitIds: [Int] = []
        for (unitId, spotId) in activeSearches {
            guard let u = unit(id: unitId), !u.isMoving,
                  let sIdx = treasureSpots.firstIndex(where: { $0.id == spotId }),
                  treasureSpots[sIdx].claimedBy == nil,
                  treasureSpots[sIdx].nodeId == u.currentNodeId else {
                completedUnitIds.append(unitId)
                continue
            }
            treasureSpots[sIdx].searchProgress += dt / Self.treasureSearchDuration
            if treasureSpots[sIdx].searchProgress >= 1.0 {
                completeTreasureClaim(unit: u, spotIndex: sIdx, isCriticalDig: false)
                completedUnitIds.append(unitId)
            }
        }
        for uid in completedUnitIds {
            activeSearches.removeValue(forKey: uid)
        }
    }

    private func updateGimmicks(dt: Double) {
        // Trigger mid-match story twist once
        if mode == .campaign && !twistTriggered && elapsedTime >= 35.0 {
            twistTriggered = true
            emit(.triggerTwistCutscene)
            emit(.blackAndWhiteSlash(title: chapter.index == 0 ? "백동구" : chapter.gimmick.displayName))
        }

        switch chapter.gimmick {
        case .fountainShift:
            if !gimmickTriggered && elapsedTime >= 50.0 {
                gimmickTriggered = true
                activeExtractionNodeIds = chapter.alternateExtractionNodeIds
                if brokerArrived {
                    brokerNodeId = activeExtractionNodeIds.first
                }
                replayRecorder.recordHighlight(
                    timestamp: elapsedTime,
                    kind: .gimmickShift,
                    title: "분수 공연 종료 · 출구 전환",
                    detail: "북문이 잠기고 수성못 남문 탈출구가 열렸습니다.",
                    nodeId: activeExtractionNodeIds.first
                )
                emit(.gimmickShift(message: "분수가 멎었습니다! 탈출구가 수성못 남문으로 전환됩니다."))
            }

        case .cctvSweep:
            cctvSweepTimer -= dt
            if cctvSweepTimer <= 0 {
                cctvSweepTimer = 18.0
                if thiefUnit.disguiseTimer <= 0 && thiefUnit.transport != .metro && cctvJamTimer <= 0 && !isCityBlackoutActive {
                    addPing(
                        nodeId: thiefUnit.currentNodeId,
                        label: "관제 CCTV 스캔 포착",
                        kind: .cctv,
                        ageLimit: 12.0,
                        isExact: true
                    )
                    emit(.gimmickShift(message: "관제 CCTV 스캔 완료 — 도로 위 흔적이 포착되었습니다!"))
                } else {
                    emit(.gimmickShift(message: "관제 CCTV 스캔 통과 — 은폐/교란 중"))
                }
            }

        case .festivalJam:
            if !gimmickTriggered && elapsedTime >= 30.0 {
                gimmickTriggered = true
                if let bait = chapter.alternateExtractionNodeIds.first {
                    addPing(nodeId: bait, label: "비상등 빈 차량 신호", kind: .sighting, ageLimit: 20.0, isExact: false)
                }
                emit(.gimmickShift(message: "축제 종료 정체 시작 · 빈 차량 미끼 주의!"))
            }

        case .finaleConvoy:
            if !gimmickTriggered && elapsedTime >= 55.0 {
                gimmickTriggered = true
                emit(.gimmickShift(message: "1호·2호 수송차 분산 합류 개시!"))
            }

        case .bridgeLift:
            bridgeCycleTimer -= dt
            if bridgeCycleTimer <= 0 {
                bridgeOpen.toggle()
                bridgeCycleTimer = bridgeOpen ? 16.0 : 6.0
                let msg = bridgeOpen
                    ? "영도대교 하강 완료 — 통행 재개!"
                    : "영도대교 개폐 시작 — 부산대교·부두로 우회하세요!"
                replayRecorder.recordHighlight(
                    timestamp: elapsedTime,
                    kind: .gimmickShift,
                    title: bridgeOpen ? "영도대교 통행 재개" : "영도대교 도개!",
                    detail: msg,
                    nodeId: 3
                )
                emit(.gimmickShift(message: msg))
            }

        case .hanokCrowd:
            if !gimmickTriggered && elapsedTime >= 35.0 {
                gimmickTriggered = true
                emit(.gimmickShift(message: "황리단길 관광객 인파 급증 · 목격 제보가 잦아집니다!"))
            }

        case .delayedFootage, .dualWaybill:
            break
        }
    }

    private func updateSightAndCCTV(dt: Double) {
        let thiefPos = unitPosition(thiefUnit)
        let sightBoost = exposureBonusTimer > 0 ? 1.35 : 1.0
        let disguisedFactor = thiefUnit.disguiseTimer > 0 ? 0.55 : 1.0
        let radius = Self.sightRadiusNorm * sightBoost * disguisedFactor

        let inDirectSight = policeUnits.contains { p in
            if p.currentNodeId == thiefUnit.currentNodeId && !p.isMoving && !thiefUnit.isMoving {
                return true
            }
            if let pe = p.edgeId, pe == thiefUnit.edgeId {
                return true
            }
            let pp = unitPosition(p)
            return hypot(pp.x - thiefPos.x, pp.y - thiefPos.y) <= radius
        }

        let encounterOfficers = policeUnits.filter { p in
            if p.currentNodeId == thiefUnit.currentNodeId && !p.isMoving && !thiefUnit.isMoving {
                return true
            }
            if let pe = p.edgeId, pe == thiefUnit.edgeId {
                return true
            }
            let pp = unitPosition(p)
            return hypot(pp.x - thiefPos.x, pp.y - thiefPos.y) <= Self.hotPursuitEncounterRadius
        }

        let sameEdgeAsPolice = policeUnits.contains { p in
            p.edgeId != nil && p.edgeId == thiefUnit.edgeId
        }
        let suppressedByStealth = isThiefVanished && surroundPercent < 25 && !sameEdgeAsPolice

        if thiefUnit.disguiseTimer > 0 {
            if isHotPursuitActive {
                endHotPursuit(escaped: true)
            }
            if let slipOfficer = encounterOfficers.first, disguiseSlipCooldown <= 0 {
                disguiseSlipCooldown = 6.0
                emit(.disguiseSlipPast(officerId: slipOfficer.id, nodeId: thiefUnit.currentNodeId))
                emit(.toast("변장 통과! 경찰이 정체를 알아보지 못했다!"))
            }
        } else if !encounterOfficers.isEmpty && !suppressedByStealth && thiefUnit.transport != .metro && (isHotPursuitActive || hotPursuitCooldown <= 0) {
            let wasActive = isHotPursuitActive
            let chaseNode = thiefUnit.toNodeId ?? thiefUnit.currentNodeId
            // Initial-lock-only: each spotting officer executes 180° U-turn / lock once on encounter
            // so manual steering and thief jukes remain meaningful (no endless 30Hz mirroring).
            for officer in encounterOfficers where !wasActive || !hotPursuitOfficerIds.contains(officer.id) {
                hotPursuitOfficerIds.insert(officer.id)
                if (manualOverrideTimers[officer.id] ?? 0) <= 0 {
                    if let oIdx = unitIndex(id: officer.id),
                       let oEdge = units[oIdx].edgeId,
                       oEdge == thiefUnit.edgeId,
                       units[oIdx].toNodeId == thiefUnit.currentNodeId {
                        // 180° U-turn on same edge when passing head-on!
                        let prevFrom = units[oIdx].currentNodeId
                        units[oIdx].currentNodeId = units[oIdx].toNodeId ?? prevFrom
                        units[oIdx].toNodeId = prevFrom
                        units[oIdx].progress = max(0, min(1, 1.0 - units[oIdx].progress))
                        units[oIdx].targetQueue = []
                    } else if officer.toNodeId != chaseNode && officer.currentNodeId != chaseNode {
                        let pursuitTransport: TransportMode = officer.transport == .walk ? .walk : .car
                        orderUnit(unitId: officer.id, to: chaseNode, transport: pursuitTransport, isManual: false)
                    }
                }
            }
            if !wasActive {
                isHotPursuitActive = true
                hotPursuitTimer = Self.hotPursuitDuration
                let lead = encounterOfficers[0]
                emit(.hotPursuitStarted(officerId: lead.id, nodeId: thiefUnit.currentNodeId))
                emit(.sfx("siren"))
                emitRadioClash(
                    speaker: lead.speaker,
                    line: "발견했다! 변장 안 했어 — 즉시 추격 돌입!",
                    isTaunt: false,
                    force: true
                )
            } else {
                hotPursuitTimer -= dt
                if hotPursuitTimer <= 0 {
                    endHotPursuit(escaped: true)
                }
            }
        } else if isHotPursuitActive {
            if thiefUnit.transport == .metro || suppressedByStealth {
                endHotPursuit(escaped: true)
            } else {
                hotPursuitTimer -= dt
                if hotPursuitTimer <= 0 {
                    endHotPursuit(escaped: true)
                }
            }
        }

        if inDirectSight && !suppressedByStealth {
            addPing(
                nodeId: thiefUnit.currentNodeId,
                label: "직접 목격",
                kind: .sighting,
                ageLimit: 10.0,
                isExact: true
            )
            // Near miss trigger: close pass or tense encounter breaks cleanly!
            if !lastContactState && elapsedTime >= nextNearMissAllowedTime {
                let minDist = policeUnits.map { p -> Double in
                    let pp = unitPosition(p)
                    return hypot(pp.x - thiefPos.x, pp.y - thiefPos.y)
                }.min() ?? 1.0
                if surroundPercent >= 32 || minDist <= 0.14 {
                    nextNearMissAllowedTime = elapsedTime + 12.0
                    nearMissCount += 1
                    adrenalineTimer = 4.0
                    instinctTargetNodeId = thiefUnit.currentNodeId
                    instinctTimer = 5.0
                    let deltaSec = max(0.3, min(1.5, minDist * 10.0))
                    replayRecorder.recordHighlight(
                        timestamp: elapsedTime,
                        kind: .nearMiss,
                        title: "아슬아슬 니어미스!",
                        detail: String(format: "%.1f초 차이로 스쳐 지나갔습니다!", deltaSec),
                        nodeId: thiefUnit.currentNodeId
                    )
                    emit(.nearMiss(deltaSeconds: deltaSec, nodeId: thiefUnit.currentNodeId))
                    emitRadioClash(
                        speaker: thiefUnit.speaker,
                        line: "아슬아슬했네. 손끝 하나 닿기 전에 사라져 주지.",
                        isTaunt: true
                    )
                }
            }
        }
        lastContactState = inDirectSight

        // Periodic anonymous citizen sighting (more frequent in Gyeongju .hanokCrowd!)
        let baseInterval = chapter.gimmick == .hanokCrowd
            ? Self.citizenReportInterval * 0.72
            : Self.citizenReportInterval
        citizenReportTimer -= dt
        if citizenReportTimer <= 0 {
            citizenReportTimer = baseInterval
            if !inDirectSight && thiefUnit.disguiseTimer <= 0 && thiefUnit.transport != .metro {
                addPing(
                    nodeId: thiefUnit.currentNodeId,
                    label: "시민 목격 제보",
                    kind: .sighting,
                    ageLimit: 12.0,
                    isExact: false
                )
            }
        }
    }

    private func updateSurroundCapture(dt: Double) {
        let thief = thiefUnit
        let thiefPos = unitPosition(thief)
        let contactRadius = 0.115

        var closePolice: [UnitState] = []
        for p in policeUnits {
            let pp = unitPosition(p)
            let sameNode = p.currentNodeId == thief.currentNodeId && !p.isMoving && !thief.isMoving
            let sameEdge = p.edgeId != nil && p.edgeId == thief.edgeId
            let dist = hypot(pp.x - thiefPos.x, pp.y - thiefPos.y)
            if sameNode || sameEdge || dist <= contactRadius {
                closePolice.append(p)
            }
        }

        let inContact = !closePolice.isEmpty
        if !inContact {
            // Clutch escape when breaking out from >= 90% surround!
            if wasHighSurround && surroundPercent >= 90.0 && !clutchEscapeTriggered {
                clutchEscapeTriggered = true
                replayRecorder.recordHighlight(
                    timestamp: elapsedTime,
                    kind: .clutchEscape,
                    title: "극한의 탈출!",
                    detail: "포위율 90% 이상에서 기적적으로 빠져나갔습니다!",
                    nodeId: thief.currentNodeId
                )
                emit(.clutchHitStop(title: "극한의 탈출!"))
            }
            if surroundPercent < 80 { wasHighSurround = false }
            surroundPercent = max(0, surroundPercent - Self.surroundDecayLostContact * dt)
            if surroundPercent < 50 { surroundGraceTimer = 0 }
            return
        }

        // Contact floor
        if surroundPercent < Self.surroundContactFloor {
            surroundPercent = Self.surroundContactFloor
        }

        // Determine directional pinch coverage:
        // True pinch requires EITHER:
        //   (a) 2 police units approaching from different directions / covering distinct adjacent exits, OR
        //   (b) 1 close police unit + an active roadblock (on an adjacent edge, or deployed anywhere for solo rapid-response cordon).
        let thiefNode = nodeMap[thief.currentNodeId]
        let isDeadEnd = thiefNode?.isDeadEnd ?? false
        let isBroke = thiefLedger.available < 15

        let twoOfficersPinch: Bool
        if closePolice.count >= 2 {
            let a = closePolice[0]
            let b = closePolice[1]
            let pa = unitPosition(a)
            let pb = unitPosition(b)
            let separated = hypot(pa.x - pb.x, pa.y - pb.y) > 0.03 || a.currentNodeId != b.currentNodeId
            // Also allow pinch if both police officers have converged at the exact same node while thief is cornered
            twoOfficersPinch = separated || (a.currentNodeId == thief.currentNodeId && b.currentNodeId == thief.currentNodeId)
        } else {
            twoOfficersPinch = false
        }

        let adjacentEdgeIds = Set((adjacency[thief.currentNodeId] ?? []).map(\.id))
        let hasAdjacentActiveBlock = policeUnits.contains { p in
            guard p.isBlockActive, let bEdge = p.blockingEdgeId else { return false }
            return adjacentEdgeIds.contains(bEdge)
        }
        let hasSoloCordonBlock = policeUnits.count == 1 && policeUnits.contains { $0.isBlockActive }

        let canPinchTo100 = twoOfficersPinch || hasAdjacentActiveBlock || hasSoloCordonBlock || isDeadEnd || isBroke

        let squadCount = policeUnits.count
        let pinchRateMult: Double = squadCount == 1 ? 0.72 : (squadCount >= 3 ? 0.56 : 0.82)
        let singleRateMult: Double = squadCount == 1 ? 1.0 : (squadCount >= 3 ? 0.72 : 1.0)

        if canPinchTo100 {
            let nextVal = surroundPercent + (Self.surroundPinchRate * pinchRateMult) * dt
            if nextVal >= 99.0 && !surroundGraceConsumed {
                surroundPercent = 99.0
                surroundGraceTimer += dt
                if surroundGraceTimer >= Self.surroundGraceSeconds {
                    surroundGraceConsumed = true
                    surroundPercent = 100.0
                }
            } else {
                surroundPercent = min(100.0, nextVal)
            }
        } else {
            // Single direction chase caps at 80% — decays if previously above 80%
            if surroundPercent > Self.surroundSingleCap {
                surroundPercent = max(Self.surroundSingleCap, surroundPercent - Self.surroundDecayAboveCap * dt)
            } else {
                surroundPercent = min(Self.surroundSingleCap, surroundPercent + (Self.surroundSingleRate * singleRateMult) * dt)
            }
        }

        if surroundPercent >= 65.0 && !highSurroundRadioFired {
            highSurroundRadioFired = true
            emitRadioClash(
                speaker: .taesu,
                line: "포위망 조여든다! 전 병력 출구 봉쇄해!",
                isTaunt: false
            )
        } else if surroundPercent < 40.0 {
            highSurroundRadioFired = false
        }

        if surroundPercent >= 90.0 {
            wasHighSurround = true
        }

        if surroundPercent >= 100.0 {
            if brokerBoardingProgress >= 0.75 && !clutchArrestTriggered {
                clutchArrestTriggered = true
                replayRecorder.recordHighlight(
                    timestamp: elapsedTime,
                    kind: .clutchArrest,
                    title: "극적인 막판 검거!",
                    detail: "브로커 탑승 75% 돌파 직전에 극적으로 체포했습니다!",
                    nodeId: thief.currentNodeId
                )
                emit(.clutchHitStop(title: "극적인 막판 검거!"))
            }
            replayRecorder.recordHighlight(
                timestamp: elapsedTime,
                kind: .pinchArrest,
                title: isDeadEnd ? "막다른 골목 검거!" : (isBroke ? "자금 고갈 검거!" : "양방향 포위 검거!"),
                detail: "포위율 100% 돌파 — \(thief.label) 확보 완료.",
                nodeId: thief.currentNodeId
            )
            finishMatch(winner: .police, reason: isDeadEnd ? "막다른 길 단속 검거" : (isBroke ? "도주 자금 고갈 검거" : "양방향 포위 검거 (100%)"))
        }
    }

    private func updateExtractionAndTimers(dt: Double) {
        if mode == .treasureRaid {
            if let rem = raidRemainingSeconds {
                let nextRem = max(0, rem - dt)
                raidRemainingSeconds = nextRem
                if nextRem <= 45.0 && !feverAnnounced {
                    feverAnnounced = true
                    emit(.feverActivated)
                    emit(.toast("피버 타임! 탈출구까지 전력 질주!"))
                }
                if nextRem <= 0 {
                    finishMatch(winner: .police, reason: "제한 시간(3분) 종료")
                    return
                }
            }
            let allClaimed = treasureSpots.allSatisfy { $0.claimedBy == .thief }
            if allClaimed && !brokerArrived {
                brokerArrived = true
                brokerNodeId = activeExtractionNodeIds.first
                if let bn = brokerNodeId {
                    emit(.brokerArrived(nodeId: bn))
                    emit(.toast("보물 3/3 회수! 황금 탈출구로 이동하세요!"))
                }
            }
            if brokerArrived, let bn = brokerNodeId, !thiefUnit.isMoving, thiefUnit.currentNodeId == bn {
                let medal: String
                if elapsedTime <= 110.0 {
                    medal = "금메달"
                } else if elapsedTime <= 150.0 {
                    medal = "은메달"
                } else {
                    medal = "동메달"
                }
                finishMatch(winner: .thief, reason: "보물 레이드 탈출 성공 (\(medal))", raidMedal: medal)
            }
            return
        }

        // Campaign & Sandbox broker extraction
        if !brokerArrived && elapsedTime >= brokerArrivalTime {
            brokerArrived = true
            let pick = activeExtractionNodeIds[rng.nextInt(in: 0..<activeExtractionNodeIds.count)]
            brokerNodeId = pick
            emit(.brokerArrived(nodeId: pick))
            emit(.sfx("broker_horn"))
            let nName = nodeMap[pick]?.name ?? "탈출구"
            emit(.toast("브로커 차량 도착! → \(nName)"))
            emitRadioClash(
                speaker: thiefUnit.speaker,
                line: "\(nName)에 차 섰다. 10초 안에 이 판 털고 나간다.",
                isTaunt: true,
                force: true
            )
        }

        if brokerArrived, let bn = brokerNodeId {
            // If fountainShift moved the extraction gate, keep broker at the active gate
            if !activeExtractionNodeIds.contains(bn), let newGate = activeExtractionNodeIds.first {
                brokerNodeId = newGate
            }
            let gateId = brokerNodeId ?? bn
            if !thiefUnit.isMoving && thiefUnit.currentNodeId == gateId {
                brokerBoardingProgress += dt / Self.brokerBoardDuration
                if brokerBoardingProgress >= 1.0 {
                    replayRecorder.recordHighlight(
                        timestamp: elapsedTime,
                        kind: .brokerEscape,
                        title: "브로커 차량 탈출!",
                        detail: "\(nodeMap[gateId]?.name ?? "외곽")에서 포위망을 뚫고 빠져나갔습니다.",
                        nodeId: gateId
                    )
                    finishMatch(winner: .thief, reason: "브로커 차량 탑승 탈출")
                    return
                }
            } else {
                brokerBoardingProgress = max(0, brokerBoardingProgress - dt * 0.5)
            }
        }

        if elapsedTime >= Self.campaignMaxSeconds {
            // Clean timeout resolution favoring whoever controlled the endgame
            let winner: GameRole = surroundPercent >= 60 ? .police : .thief
            let reason = winner == .police ? "포위 압박 판정 승" : "추격 시간 만료 · 도주 성공"
            finishMatch(winner: winner, reason: reason)
        }
    }

    private func finishMatch(winner: GameRole, reason: String, raidMedal: String? = nil) {
        guard outcome == nil else { return }
        let won = winner == playerRole
        let cashScore = playerRole == .police ? policeLedger.balance : thiefLedger.balance
        let found = playerRole == .police ? policeTreasuresClaimed : thiefTreasuresClaimed
        let result = MatchOutcome(
            won: won,
            winner: winner,
            reason: reason,
            elapsedSeconds: elapsedTime,
            scoreCash: cashScore + (won ? 150 : 0) + found * 100,
            treasuresFound: found,
            bluffsSucceeded: bluffsSucceeded,
            raidMedal: raidMedal
        )

        // Evaluate Match Rank (S / A / B / C)
        var score = 0
        if won { score += 50 }
        score += min(30, found * 15)
        score += min(20, bluffsSucceeded * 10)
        score += min(15, nearMissCount * 5)
        score += min(15, criticalDigCount * 15)
        if comboPeak >= 2.0 { score += 15 }
        if clutchEscapeTriggered || clutchArrestTriggered { score += 15 }
        let rank: MatchRank
        if won && score >= 85 {
            rank = .s
        } else if won && score >= 65 {
            rank = .a
        } else if score >= 35 || won {
            rank = .b
        } else {
            rank = .c
        }

        // Evaluate earned medals (from NationalScenarios.allMedals)
        var medals: [String] = []
        if won { medals.append("medal_first_win") }
        if rank == .s { medals.append("medal_s_rank") }
        if bluffsSucceeded >= 2 { medals.append("medal_bluff_master") }
        if nearMissCount >= 2 { medals.append("medal_near_miss_ace") }
        if criticalDigCount >= 1 { medals.append("medal_critical_dig") }
        if comboPeak >= 2.0 { medals.append("medal_combo_max") }
        if found >= 2 { medals.append("medal_treasure_sweep") }
        if clutchEscapeTriggered || clutchArrestTriggered { medals.append("medal_clutch_hero") }
        if won && playerRole == .police && elapsedTime <= 120.0 { medals.append("medal_clean_sweep") }
        if won && playerRole == .thief && bluffsSucceeded >= 1 { medals.append("medal_ghost_escape") }
        if won && chapter.id.hasPrefix("busan_") { medals.append("medal_busan_clear") }
        if won && chapter.id.hasPrefix("daejeon_") { medals.append("medal_daejeon_clear") }
        if won && chapter.id.hasPrefix("gwangju_") { medals.append("medal_gwangju_clear") }
        if won && chapter.id.hasPrefix("incheon_") { medals.append("medal_incheon_clear") }
        if won && chapter.id.hasPrefix("seoul_") { medals.append("medal_seoul_clear") }
        if won && (chapter.id.hasPrefix("gb_") || chapter.id == "gyeongju_hwangridan") { medals.append("medal_gyeongju_clear") }
        if won && chapter.id.hasPrefix("gn_") { medals.append("medal_gyeongnam_clear") }
        if won && chapter.id.hasPrefix("jn_") { medals.append("medal_jeonnam_clear") }
        if won && chapter.id.hasPrefix("jb_") { medals.append("medal_jeonbuk_clear") }
        if won && chapter.id.hasPrefix("cb_") { medals.append("medal_chungbuk_clear") }
        if won && chapter.id.hasPrefix("cn_") { medals.append("medal_chungnam_clear") }
        if won && chapter.id.hasPrefix("gw_") { medals.append("medal_gangwon_clear") }
        if won && chapter.id.hasPrefix("gg_") { medals.append("medal_gyeonggi_clear") }
        if won && chapter.id.hasPrefix("jj_") { medals.append("medal_jeju_clear") }
        if won && chapter.id.hasPrefix("ulsan_") { medals.append("medal_ulsan_clear") }
        if won && chapter.id.hasPrefix("sejong_") { medals.append("medal_sejong_clear") }
        if won && chapter.id.hasPrefix("ulleung_") { medals.append("medal_ulleung_clear") }

        let stampId: String? = won ? (chapter.stampId ?? NationalScenarios.stamp(for: chapter.id)?.id) : nil

        lastRank = rank
        lastEarnedMedalIds = medals
        lastEarnedStampId = stampId
        replayRecorder.configureMatchMetrics(
            rank: rank,
            earnedMedalIds: medals,
            earnedStampId: stampId,
            comboPeak: comboPeak,
            nearMissCount: nearMissCount,
            criticalDigCount: criticalDigCount,
            earnedStars: earnedStars,
            missions: missionStatuses
        )

        outcome = result
        if isHotPursuitActive {
            endHotPursuit(escaped: winner != .police)
        }
        recordCurrentSnapshot(force: true)
        emit(.matchEnded(result))
    }

    // MARK: - Evidence Pings

    private func addPing(nodeId: Int, label: String, kind: EvidencePingKind, ageLimit: Double, isExact: Bool) {
        pingCounter += 1
        // Refresh identical recent node ping instead of spamming
        if let existing = pings.firstIndex(where: { $0.nodeId == nodeId && $0.kind == kind && elapsedTime - $0.timestamp < 3.0 }) {
            pings[existing] = EvidencePing(
                id: pings[existing].id,
                nodeId: nodeId,
                label: label,
                kind: kind,
                timestamp: elapsedTime,
                ageLimit: ageLimit,
                isExact: isExact
            )
            return
        }
        pings.append(
            EvidencePing(
                id: "ping_\(pingCounter)",
                nodeId: nodeId,
                label: label,
                kind: kind,
                timestamp: elapsedTime,
                ageLimit: ageLimit,
                isExact: isExact
            )
        )
    }

    private func pruneExpiredPings() {
        pings.removeAll { $0.isExpired(at: elapsedTime) }
    }

    private func recordCurrentSnapshot(force: Bool) {
        var polPos: [Int: NormPoint] = [:]
        for p in policeUnits {
            polPos[p.id] = unitPosition(p)
        }
        let thiefObs = makeObservation(for: .police)
        let snap = ReplaySnapshot(
            time: elapsedTime,
            policePositions: polPos,
            thiefPosition: unitPosition(thiefUnit),
            thiefVisibleToPolice: thiefObs.knownThiefNodeId != nil,
            surroundPercent: surroundPercent,
            activeDispatchNodeId: activeTaxiBooking?.dispatchSentToPolice == true ? activeTaxiBooking?.toNodeId : nil,
            blockedEdgeIds: activeBlockedEdgeIds,
            treasureClaimedIds: treasureSpots.filter { $0.claimedBy != nil }.map(\.id)
        )
        if force {
            replayRecorder.forceSnapshot(snap)
        } else {
            replayRecorder.recordSnapshotIfNeeded(snap)
        }
    }

    // MARK: - Strict Fog-of-War Public Observation

    /// Builds a STRICTLY fog-of-war compliant observation for `role`.
    /// Changing the thief's hidden destination queue or unbooked plan produces an IDENTICAL
    /// police `PublicObservation` until a public ping/dispatch alert actually fires!
    public func makeObservation(for role: GameRole) -> PublicObservation {
        let silentPolice = policeUnits.contains { $0.silentSirenTimer > 0 }
        var visPolice: [Int: Int] = [:]
        for p in policeUnits {
            if role == .police || !silentPolice {
                visPolice[p.id] = p.currentNodeId
            }
        }

        // For Police: thief position ONLY comes from valid unexpired public pings!
        // For Thief: thief knows own exact nodeId.
        let knownThiefNode: Int?
        let knownThiefAge: Double?
        if role == .thief {
            knownThiefNode = thiefUnit.currentNodeId
            knownThiefAge = 0
        } else {
            let validPings = pings.filter { !$0.isExpired(at: elapsedTime) }
            if let newest = validPings.max(by: { $0.timestamp < $1.timestamp }) {
                knownThiefNode = newest.nodeId
                knownThiefAge = max(0, elapsedTime - newest.timestamp)
            } else {
                knownThiefNode = nil
                knownThiefAge = nil
            }
        }

        // Dispatch alert is strictly nil until delayed dispatch alert fires!
        let dispatch: DispatchAlert?
        if let booking = activeTaxiBooking, booking.dispatchSentToPolice, !booking.cancelled {
            dispatch = DispatchAlert(
                fromNodeId: booking.fromNodeId,
                toNodeId: booking.toNodeId,
                verifiedReal: role == .police ? taxiBookingVerifiedReal : nil
            )
        } else {
            dispatch = nil
        }

        let cctvOnly = pings.filter { !$0.isExpired(at: elapsedTime) && $0.kind == .cctv }
        let pulseNodes = pings.filter { !$0.isExpired(at: elapsedTime) && $0.kind == .treasurePulse }.map(\.nodeId)
        let unclaimedHintNodes: [Int]
        if role == .thief {
            unclaimedHintNodes = treasureSpots.filter { $0.claimedBy == nil }.map(\.nodeId)
        } else {
            // Police only see treasure nodes once pulsed or directly adjacent
            unclaimedHintNodes = pulseNodes
        }

        let activeExits = (brokerArrived && brokerNodeId != nil) ? [brokerNodeId!] : activeExtractionNodeIds

        return PublicObservation(
            elapsedTime: elapsedTime,
            role: role,
            difficulty: difficulty,
            mode: mode,
            visiblePoliceNodes: visPolice,
            knownThiefNodeId: knownThiefNode,
            knownThiefAge: knownThiefAge,
            activeDispatch: dispatch,
            blockedEdgeIds: activeBlockedEdgeIds,
            cctvPings: cctvOnly,
            treasurePulseNodes: pulseNodes,
            availableCash: ledger(for: role).available,
            surroundPercent: surroundPercent,
            gimmickActiveFlag: gimmickTriggered,
            extractionNodeIds: activeExits,
            unclaimedTreasureHintNodeIds: unclaimedHintNodes,
            brokerArrived: brokerArrived,
            remainingRaidSeconds: raidRemainingSeconds,
            fieldDropNodeIds: fieldItemDrops.map(\.nodeId)
        )
    }

    // MARK: - Testing & Debugging Helpers (Explicitly namespaced)

    public func _testForceElapsed(_ time: Double) {
        self.elapsedTime = time
    }

    public func _testSetThiefCash(_ cash: Int) {
        self.thiefLedger = Ledger(startCash: cash)
    }
}
