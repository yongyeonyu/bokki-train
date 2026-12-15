import Foundation
import BOKKICityData

/// Guided coaching prompt rendered in Inspector Kim's tutorial HUD banner.
public struct TutorialCoachPrompt: Sendable, Equatable {
    public let stepNumber: Int           // 1, 2, or 3
    public let totalSteps: Int           // 3
    public let badgeKo: String           // Localized badge (KO or EN)
    public let headlineKo: String        // Localized short coaching line (max 1-2 sentences)
    public let recommendedUnitIndex: Int?
    public let recommendedTargetNode: Int?
    public let recommendedTransport: TransportType?

    public init(
        stepNumber: Int,
        totalSteps: Int = 3,
        badgeKo: String,
        headlineKo: String,
        recommendedUnitIndex: Int?,
        recommendedTargetNode: Int?,
        recommendedTransport: TransportType?
    ) {
        self.stepNumber = stepNumber
        self.totalSteps = totalSteps
        self.badgeKo = badgeKo
        self.headlineKo = headlineKo
        self.recommendedUnitIndex = recommendedUnitIndex
        self.recommendedTargetNode = recommendedTargetNode
        self.recommendedTransport = recommendedTransport
    }
}

/// First-Time Onboarding Tutorial Game: "Case 0 — 반월당 3턴 첫 추격"
///
/// Teaches all core chase mechanics in ~60 seconds on an uncluttered 12-station
/// Central Daegu mini-map with 2 detectives vs 1 Phantom K — running 100% on the real
/// `Classic1983RuleSet` and `DeductionEngine` with ZERO secret reads in coaching UI (`ISSUE-010`, `ISSUE-035`).
public enum Case0TutorialScenario {
    public static let mrXStartNode = 5    // 반월당 (Crime Scene)
    public static let d1StartNode = 11    // 두류공원 (김 반장)
    public static let d2StartNode = 12    // 영대병원 (박 형사)

    /// Builds the verified 12-station Central Daegu Banwoldang mini-board.
    public static func makeCityPack() -> CityPack {
        let edges: [TransitEdge] = [
            // Subway L1 (Red vertical spine: 대구역 - 동성로 - 반월당 - 명덕)
            TransitEdge(from: 1, to: 3, transport: .subway, line: "L1"),
            TransitEdge(from: 3, to: 5, transport: .subway, line: "L1"),
            TransitEdge(from: 5, to: 9, transport: .subway, line: "L1"),
            // Subway L2 (Green horizontal spine: 청라언덕 - 반월당 - 경대병원)
            TransitEdge(from: 6, to: 5, transport: .subway, line: "L2"),
            TransitEdge(from: 5, to: 7, transport: .subway, line: "L2"),

            // Bus (Teal outer loop + downtown 1-3 bus used by Phantom K on Reveal Turn 3!)
            TransitEdge(from: 1, to: 3, transport: .bus),
            TransitEdge(from: 1, to: 4, transport: .bus),
            TransitEdge(from: 4, to: 7, transport: .bus),
            TransitEdge(from: 7, to: 10, transport: .bus),
            TransitEdge(from: 10, to: 12, transport: .bus),
            TransitEdge(from: 12, to: 11, transport: .bus),
            TransitEdge(from: 11, to: 2, transport: .bus),
            TransitEdge(from: 2, to: 1, transport: .bus),

            // Taxi (Warm gold local street grid — every node deg 2..4, 1-tap guided clicks!)
            TransitEdge(from: 1, to: 2, transport: .taxi),
            TransitEdge(from: 1, to: 4, transport: .taxi),
            TransitEdge(from: 2, to: 3, transport: .taxi),
            TransitEdge(from: 2, to: 6, transport: .taxi),
            TransitEdge(from: 3, to: 4, transport: .taxi),
            TransitEdge(from: 3, to: 5, transport: .taxi),
            TransitEdge(from: 4, to: 7, transport: .taxi),
            TransitEdge(from: 5, to: 8, transport: .taxi),
            TransitEdge(from: 5, to: 10, transport: .taxi),
            TransitEdge(from: 6, to: 8, transport: .taxi),
            TransitEdge(from: 6, to: 11, transport: .taxi),
            TransitEdge(from: 7, to: 10, transport: .taxi),
            TransitEdge(from: 8, to: 9, transport: .taxi),
            TransitEdge(from: 8, to: 11, transport: .taxi),
            TransitEdge(from: 9, to: 10, transport: .taxi),
            TransitEdge(from: 9, to: 12, transport: .taxi),
            TransitEdge(from: 10, to: 12, transport: .taxi),
            TransitEdge(from: 11, to: 12, transport: .taxi),
        ]

        // Derive availableTransports strictly from edges (zero drift).
        var transportMap: [Int: Set<TransportType>] = [:]
        for e in edges {
            transportMap[e.from, default: []].insert(e.transport)
            transportMap[e.to, default: []].insert(e.transport)
        }
        let orderedTransports: (Int) -> [TransportType] = { id in
            let s = transportMap[id] ?? []
            return [TransportType.taxi, .bus, .subway, .corridor].filter { s.contains($0) }
        }

        let nodes: [StationNode] = [
            StationNode(id: 1, nameKo: "대구역", nameEn: "Daegu Stn", x: 512, y: 210, zone: "중구", metroLines: ["L1"], availableTransports: orderedTransports(1)),
            StationNode(id: 2, nameKo: "서문시장", nameEn: "Seomun Mkt", x: 255, y: 340, zone: "중구", metroLines: [], availableTransports: orderedTransports(2)),
            StationNode(id: 3, nameKo: "동성로", nameEn: "Dongseongno", x: 512, y: 345, zone: "중구", metroLines: ["L1"], availableTransports: orderedTransports(3)),
            StationNode(id: 4, nameKo: "동인동", nameEn: "Dongin-dong", x: 765, y: 340, zone: "중구", metroLines: [], availableTransports: orderedTransports(4)),
            StationNode(id: 5, nameKo: "반월당", nameEn: "Banwoldang", x: 512, y: 505, zone: "중구", metroLines: ["L1", "L2"], availableTransports: orderedTransports(5), landmarkId: "banwoldang"),
            StationNode(id: 6, nameKo: "청라언덕", nameEn: "Cheongna Hill", x: 255, y: 505, zone: "중구", metroLines: ["L2"], availableTransports: orderedTransports(6)),
            StationNode(id: 7, nameKo: "경대병원", nameEn: "KNU Hosp", x: 765, y: 505, zone: "중구", metroLines: ["L2"], availableTransports: orderedTransports(7)),
            StationNode(id: 8, nameKo: "계산성당", nameEn: "Gyesan Cath.", x: 375, y: 635, zone: "중구", metroLines: [], availableTransports: orderedTransports(8)),
            StationNode(id: 9, nameKo: "명덕", nameEn: "Myeongdeok", x: 512, y: 665, zone: "남구", metroLines: ["L1"], availableTransports: orderedTransports(9)),
            StationNode(id: 10, nameKo: "수성교", nameEn: "Suseong Br.", x: 655, y: 635, zone: "수성구", metroLines: [], availableTransports: orderedTransports(10)),
            StationNode(id: 11, nameKo: "두류공원", nameEn: "Duryu Park", x: 255, y: 785, zone: "달서구", metroLines: [], availableTransports: orderedTransports(11)),
            StationNode(id: 12, nameKo: "영대병원", nameEn: "YU Hosp", x: 512, y: 805, zone: "남구", metroLines: [], availableTransports: orderedTransports(12)),
        ]

        return CityPack(
            cityId: "kr-daegu-tutorial",
            version: "1.0.0",
            nameKo: "사건 0호 · 반월당 튜토리얼",
            nameEn: "Case 0: Banwoldang Mini Tutorial",
            canvasWidth: 1024,
            canvasHeight: 1024,
            revealSlots: [3, 6],
            maxSlots: 6,
            corridorNameKo: "신천대로",
            corridorNameEn: "Sincheon Corridor",
            startCardPool: [mrXStartNode, d1StartNode, d2StartNode],
            nodes: nodes,
            edges: edges
        )
    }

    public static func makeGraph() -> CityGraph {
        CityGraph(pack: makeCityPack())
    }

    /// Creates a fresh deterministic Case 0 game state at Slot 0 (ready for Phantom K's opening move).
    public static func makeInitialState(graph: CityGraph = makeGraph()) -> FullGameState {
        let units = [
            PoliceUnit(id: "D1", index: 0, role: .detective, node: d1StartNode, wallet: TicketWallet(taxi: 6, bus: 4, subway: 3)),
            PoliceUnit(id: "D2", index: 1, role: .detective, node: d2StartNode, wallet: TicketWallet(taxi: 6, bus: 4, subway: 3)),
        ]
        let pub = PublicGameState(
            matchId: "tutorial-case0",
            cityId: graph.pack.cityId,
            rulesHash: "tutorial-case0-v1",
            maxSlots: graph.pack.maxSlots,
            revealSlots: graph.pack.revealSlots,
            turnOrder: .fixed1983,
            slot: 0,
            phase: .mrXTurn,
            policeUnits: units,
            mrXWallet: TicketWallet(taxi: 4, bus: 3, subway: 3, black: 0, doubleMove: 0),
            burnedMrXTickets: TicketWallet(taxi: 0, bus: 0, subway: 0, black: 0, doubleMove: 0),
            travelLog: [],
            lastRevealedSlot: 0,
            lastRevealedNode: mrXStartNode,
            policeVisitHistory: [[d1StartNode, d2StartNode]],
            seedCommitment: "tutorial_case0_banwoldang"
        )
        let secret = SecretMrXState(
            currentNode: mrXStartNode,
            startNode: mrXStartNode,
            trajectory: [],
            seed: 0,
            commitmentNonceHex: "tutorial"
        )
        return FullGameState(pub: pub, secret: secret)
    }

    /// Adaptive Tutorial Director for Phantom K:
    /// Plays the golden 3-turn script (`#5 --🚕--> #3`, `#3 --🚇--> #1`, `#1 --🚌--> #3 📍목격!`) when legal,
    /// and seamlessly falls back to a beginner-friendly legal move near the detectives if the player went off-script!
    public static func nextMrXCommand(graph: CityGraph, state: FullGameState) -> MrXMoveCommand? {
        let legal = Classic1983RuleSet.legalMrXMoves(graph: graph, state: state).filter { !$0.activateDoubleMove && !$0.useBlackTicket }
        guard !legal.isEmpty else {
            return Classic1983RuleSet.legalMrXMoves(graph: graph, state: state).first
        }

        let nextSlot = state.pub.slot + 1
        let preferred: (Int, TransportType)? = switch nextSlot {
        case 1: (3, .taxi)    // #5 반월당 -> #3 동성로 (creates clean 3-node taxi belief {3, 8, 10})
        case 2: (1, .subway)  // #3 동성로 -> #1 대구역 (collapses belief to 2 subway nodes {1, 5}!)
        case 3: (3, .bus)     // #1 대구역 -> #3 동성로 (Slot 3 REVEAL! Catchable in 1 click by D1 or D2!)
        default: nil
        }

        if let (target, transport) = preferred,
           let match = legal.first(where: { $0.toNode == target && $0.actualTransport == transport }) {
            return match
        }

        // Off-script safety fallback: pick a legal move closest to detectives (preferring 1-hop catchable on reveal turns!)
        let policeNodes = state.pub.policeUnits.map(\.node)
        return legal.min { a, b in
            let da = policeNodes.compactMap { graph.shortestHopDistance(from: a.toNode, to: $0) }.min() ?? 99
            let db = policeNodes.compactMap { graph.shortestHopDistance(from: b.toNode, to: $0) }.min() ?? 99
            if da != db { return da < db }
            return a.toNode < b.toNode
        }
    }

    /// STRICTLY Public-State-Only coaching generator (`ISSUE-010`, `ISSUE-035`)!
    /// Never receives `SecretMrXState` — compile-time proof of zero hidden coordinate leakage,
    /// 100% IP-clean terminology (`Phantom K` / `괴도 K`), and dynamic text matching actual `recommendedTargetNode` on off-script branches!
    public static func coachPrompt(
        graph: CityGraph,
        publicState: PublicGameState,
        language: BOKKILanguage = .ko
    ) -> TutorialCoachPrompt {
        let isEn = (language == .en)
        guard case .policeTurn(let uIdx) = publicState.phase else {
            if case .finished(let winner) = publicState.phase {
                let detWon = (winner == .detectivesCaptured || winner == .detectivesSurroundedMrX)
                return TutorialCoachPrompt(
                    stepNumber: 3,
                    badgeKo: detWon
                        ? (isEn ? "🎓 TRAINING COMPLETE!" : "🎓 수습 훈련 완료!")
                        : (isEn ? "🔄 RETRY CASE 0" : "🔄 사건 0호 재도전"),
                    headlineKo: detWon
                        ? (isEn ? "Nailed it! First arrest complete — you're ready for the full 100-station Daegu map."
                                : "완벽합니다! 첫 검거 성공 — 이제 100개 역 실전 대구로 출동할 준비가 끝났습니다.")
                        : (isEn ? "Phantom K slipped away! Tap Retry and follow the glowing stations to trap him in 3 turns."
                                : "괴도 K가 빠져나갔습니다! 다시 하기를 눌러 빛나는 추천 역을 따라 3턴 만에 잡아보세요."),
                    recommendedUnitIndex: nil,
                    recommendedTargetNode: nil,
                    recommendedTransport: nil
                )
            }
            return TutorialCoachPrompt(
                stepNumber: max(1, min(3, publicState.slot + 1)),
                badgeKo: isEn ? "🎩 PHANTOM K ESCAPING..." : "🎩 괴도 K 도주 중...",
                headlineKo: isEn
                    ? "Phantom K is slipping away to the next station."
                    : "괴도 K가 다음 역으로 숨어들고 있습니다.",
                recommendedUnitIndex: nil,
                recommendedTargetNode: nil,
                recommendedTransport: nil
            )
        }

        let legal = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: publicState, unitIndex: uIdx)
        let formatStation: (Int) -> String = { id in
            let nm = graph.nodesById[id]?.displayName(in: language) ?? "#\(id)"
            return isEn ? "\(nm) (#\(id))" : "\(nm)(#\(id))"
        }

        // Always prioritize immediate capture ONLY using PUBLIC sighting (`lastRevealedSlot == slot`)!
        if publicState.lastRevealedSlot == publicState.slot,
           let revealed = publicState.lastRevealedNode,
           let kill = legal.first(where: { $0.toNode == revealed }) {
            let stLabel = formatStation(kill.toNode)
            return TutorialCoachPrompt(
                stepNumber: 3,
                badgeKo: isEn ? "STEP 3/3 · TURN-\(publicState.slot) SIGHTING & ARREST!" : "STEP 3/3 · \(publicState.slot)턴 목격 & 현장 검거!",
                headlineKo: isEn
                    ? "Phantom K is spotted on Turn \(publicState.slot)! Tap \(stLabel) right now to arrest him!"
                    : "\(publicState.slot)턴 목격 발동! 지금 빨갛게 뜬 \(stLabel)을(를) 눌러 괴도 K를 체포하세요!",
                recommendedUnitIndex: uIdx,
                recommendedTargetNode: kill.toNode,
                recommendedTransport: kill.transport
            )
        }

        let publicAnchor = publicState.lastRevealedNode ?? mrXStartNode
        let bestPublicFallback: () -> PoliceMoveCommand? = {
            legal.min { a, b in
                let da = graph.shortestHopDistance(from: a.toNode, to: publicAnchor) ?? 99
                let db = graph.shortestHopDistance(from: b.toNode, to: publicAnchor) ?? 99
                if da != db { return da < db }
                return a.toNode < b.toNode
            }
        }

        // A legal recommendation alone does not prove that the scripted clues still apply.
        let tickets = publicState.travelLog.map(\.publicTicket)
        let subwayClue = tickets == [.taxi, .subway] && publicState.policeVisitHistory.last == [6, 9]
        switch (publicState.slot, uIdx) {
        case (1, 0) where tickets == [.taxi]:
            if let rec = legal.first(where: { $0.toNode == 6 }) {
                return TutorialCoachPrompt(
                    stepNumber: 1,
                    badgeKo: isEn ? "STEP 1/3 · ROUTES & FIRST MOVE" : "STEP 1/3 · 노선 & 첫 이동",
                    headlineKo: isEn
                        ? "Phantom K took a 🚕 taxi (thin yellow line) from \(formatStation(5)) to \(formatStation(3)), \(formatStation(8)), or \(formatStation(10)). Tap glowing \(formatStation(6)) to move D1!"
                        : "괴도 K가 \(formatStation(5))에서 🚕택시(노란 실선)를 타고 \(formatStation(3))·\(formatStation(8))·\(formatStation(10)) 중 한 곳으로 숨었어요! 빛나는 \(formatStation(6))을 탭해 D1을 옮겨 보세요.",
                    recommendedUnitIndex: 0,
                    recommendedTargetNode: rec.toNode,
                    recommendedTransport: rec.transport
                )
            }
        case (1, 1):
            if let rec = legal.first(where: { $0.toNode == 9 }) {
                return TutorialCoachPrompt(
                    stepNumber: 1,
                    badgeKo: isEn ? "STEP 1/3 · SECOND DETECTIVE" : "STEP 1/3 · D2 형사 협동 이동",
                    headlineKo: isEn
                        ? "Nice! Now it's D2's turn (tickets you use go to K). Tap glowing \(formatStation(9)) to guard Line 1."
                        : "잘했어요! 이제 D2 차례입니다(형사가 쓴 티켓은 괴도 K에게 넘어가요). 빛나는 \(formatStation(9))을 탭해 1호선 길목을 막으세요!",
                    recommendedUnitIndex: 1,
                    recommendedTargetNode: rec.toNode,
                    recommendedTransport: rec.transport
                )
            }
        case (2, 0) where subwayClue:
            // Only speak the golden script line if #2 is ACTUALLY legal from D1's current position (`ISSUE-035`)!
            if let rec = legal.first(where: { $0.toNode == 2 }) {
                return TutorialCoachPrompt(
                    stepNumber: 2,
                    badgeKo: isEn ? "STEP 2/3 · SUBWAY DEDUCTION!" : "STEP 2/3 · 🚇 지하철 단서 추리!",
                    headlineKo: isEn
                        ? "K took a 🚇 subway (thick red line)! \(formatStation(8)) & \(formatStation(10)) have no subway, so K left \(formatStation(3)) and is now at \(formatStation(1)) or \(formatStation(5)). Tap \(formatStation(2)) for D1!"
                        : "괴도 K가 🚇지하철(굵은 빨간 선)을 탔어요! 지하철이 없는 \(formatStation(8))·\(formatStation(10))은 탈락 → \(formatStation(3))에서 출발해 지금 \(formatStation(1))·\(formatStation(5)) 둘 중 한 곳입니다! D1을 \(formatStation(2))으로 탭하세요.",
                    recommendedUnitIndex: 0,
                    recommendedTargetNode: rec.toNode,
                    recommendedTransport: rec.transport
                )
            }
        case (2, 1) where subwayClue && publicState.policeUnits.first?.node == 2:
            if let rec = legal.first(where: { $0.toNode == 5 && $0.transport == .subway }) ?? legal.first(where: { $0.toNode == 5 }) {
                return TutorialCoachPrompt(
                    stepNumber: 2,
                    badgeKo: isEn ? "STEP 2/3 · CHECK & ELIMINATE!" : "STEP 2/3 · 후보 직접 확인!",
                    headlineKo: isEn
                        ? "Tap \(formatStation(5)) with D2 to check it! If K isn't there, K must be hiding at \(formatStation(1))."
                        : "D2로 \(formatStation(5))을 탭해 수색하세요! 거기 없으면 괴도 K는 100% \(formatStation(1))에 숨어 있는 겁니다!",
                    recommendedUnitIndex: 1,
                    recommendedTargetNode: rec.toNode,
                    recommendedTransport: rec.transport
                )
            }
        default:
            break
        }

        // Dynamic off-script guidance: headline & pulsing beacon are ALWAYS generated from the SAME public-only recommendation!
        let best = bestPublicFallback()
        let targetLabel = best.map { formatStation($0.toNode) } ?? (isEn ? "a nearby station" : "가까운 역")
        let stepNum = max(1, min(3, publicState.slot))
        return TutorialCoachPrompt(
            stepNumber: stepNum,
            badgeKo: isEn ? "STEP \(stepNum)/3 · ADAPTIVE CHASE!" : "STEP \(stepNum)/3 · 현장 포위 추적!",
            headlineKo: isEn
                ? "Great detour! Advance D\(uIdx + 1) toward \(targetLabel) to tighten the net around Phantom K."
                : "좋은 우회 작전입니다! D\(uIdx + 1)을(를) \(targetLabel) 방향으로 전진시켜 괴도 K 포위망을 좁히세요.",
            recommendedUnitIndex: uIdx,
            recommendedTargetNode: best?.toNode,
            recommendedTransport: best?.transport
        )
    }

    /// Backwards-compatible wrapper that forwards ONLY `state.pub` (never reads `state.secret`!).
    public static func coachPrompt(
        graph: CityGraph,
        state: FullGameState,
        language: BOKKILanguage = .ko
    ) -> TutorialCoachPrompt {
        coachPrompt(graph: graph, publicState: state.pub, language: language)
    }
}
