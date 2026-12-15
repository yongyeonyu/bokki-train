import Foundation
import BOKKICityData

/// Core immutable chase rule engine (`BOKKI Classic` + optional validated `EffectiveMutatedRules`).
/// Zero UI dependencies, deterministic, strict Global Ticket Conservation Law,
/// 2-step lookahead Express 2X validation, Patrol (2~3P) rules, SHA-256 seed commit-reveal,
/// unblocked-unit re-evaluation in flexible turn order, and single-pass stuck detection.
public enum Classic1983RuleSet {

    // MARK: - Setup (Unbiased Fisher-Yates Start Pool + Irreversible SHA-256 Seed Commitment)

    public static func newGame(graph: CityGraph, config: GameConfig) throws -> FullGameState {
        let totalUnits = config.detectiveCount + config.bobbyCount
        if config.terrain == nil && graph.pack.version.hasPrefix("terrain-") { throw RuleError.invalidPhase }
        let pool = graph.pack.startCardPool
        guard pool.count >= totalUnits + 1 else {
            throw RuleError.startPoolTooSmall
        }

        // Unbiased uniform Fisher-Yates shuffle (zero modulo bias, zero distance-maximization leakage)
        var rng = SeededGenerator(seed: config.seed)
        var shuffled = pool
        for i in stride(from: shuffled.count - 1, through: 1, by: -1) {
            let j = Int.random(in: 0...i, using: &rng)
            if i != j { shuffled.swapAt(i, j) }
        }

        let mutated = config.mutatedRules
        let maxSlots = mutated?.maxSlots ?? graph.pack.maxSlots
        let revealSlots = mutated?.revealSlots ?? graph.pack.revealSlots
        let variant = config.detectiveCount == 3 && config.bobbyCount == 2 ? config.patrolVariant : nil
        var rulesHash = mutated?.rulesHash ?? "classic-\(graph.pack.cityId)-m\(maxSlots)-r\(revealSlots.map(String.init).joined(separator: ","))"
        if let variant { rulesHash += "-2p-" + variant.rawValue }
        if let terrain = config.terrain {
            guard terrain.valid, graph.pack.version == terrain.key, mutated == nil else { throw RuleError.invalidPhase }
            rulesHash += "-" + terrain.key
        }
        let detWallet = TicketWallet(
            taxi: mutated?.detectiveTaxiStart ?? TicketWallet.classicDetective.taxi,
            bus: TicketWallet.classicDetective.bus,
            subway: mutated?.detectiveSubwayStart ?? TicketWallet.classicDetective.subway
        )

        var mrXWallet = TicketWallet.classicMrX(detectiveCount: config.detectiveCount)
        if variant?.grantsFivePasses == true { mrXWallet.black = 5 }
        if let m = mutated {
            mrXWallet.black = max(0, mrXWallet.black + m.fugitiveBlackDelta)
            if !m.doubleMoveEnabled { mrXWallet.doubleMove = 0 }
        }

        let mrXStart = shuffled[0]
        var units: [PoliceUnit] = []
        units.reserveCapacity(totalUnits)

        for idx in 0..<config.detectiveCount {
            units.append(PoliceUnit(
                id: "D\(idx + 1)",
                index: idx,
                role: .detective,
                node: shuffled[idx + 1],
                wallet: detWallet
            ))
        }
        for bIdx in 0..<config.bobbyCount {
            let unitIdx = config.detectiveCount + bIdx
            units.append(PoliceUnit(
                id: "P\(bIdx + 1)",
                index: unitIdx,
                role: .bobby,
                node: shuffled[unitIdx + 1],
                wallet: TicketWallet(taxi: 0, bus: 0, subway: 0)
            ))
        }

        // Irreversible SHA-256 commit-reveal using an independent 256-bit cryptographic nonce (`ISSUE-001`)!
        let nonceHex = config.commitmentNonceHex ?? SeedCommitmentVerifier.generateRandomNonceHex()
        let commitment = SeedCommitmentVerifier.commit(
            matchId: config.matchId,
            cityId: graph.pack.cityId,
            rulesHash: rulesHash,
            seed: config.seed,
            nonceHex: nonceHex
        )

        var pub = PublicGameState(
            matchId: config.matchId,
            cityId: graph.pack.cityId,
            rulesHash: rulesHash,
            mutatedRules: mutated,
            maxSlots: maxSlots,
            revealSlots: revealSlots,
            turnOrder: config.turnOrder,
            slot: 0,
            phase: .mrXTurn,
            policeUnits: units,
            mrXWallet: mrXWallet,
            burnedMrXTickets: TicketWallet(taxi: 0, bus: 0, subway: 0, black: 0, doubleMove: 0),
            burnedDetectiveTickets: TicketWallet(taxi: 0, bus: 0, subway: 0),
            remainingDetectiveCorridorUses: mutated?.detectiveCorridorUses ?? 0,
            travelLog: [],
            lastRevealedSlot: nil,
            lastRevealedNode: nil,
            policeVisitHistory: [units.map(\.node)],
            seedCommitment: commitment
        )
        pub.patrolVariant = variant
        pub.terrain = config.terrain
        var secret = SecretMrXState(
            currentNode: mrXStart,
            startNode: mrXStart,
            trajectory: [],
            seed: config.seed,
            commitmentNonceHex: nonceHex
        )
        if config.terrain != nil {
            pub.pendingEntries = [:]
            pub.policeMountainStay = [:]
            secret.mountainStay = 0
            secret.waypoint = [27,40,49,65,89,90,97,98][Int(rng.next() % 8)]
            secret.waypointCleared = false
        }
        var initial = FullGameState(pub: pub, secret: secret)
        if config.terrain != nil && legalMrXMoves(graph:graph,state:initial).isEmpty {
            initial.pub.phase = .finished(winner:.detectivesSurroundedMrX)
        }
        return initial
    }

    /// Post-game cryptographic proof that the revealed seed & nonce match the Turn-0 public `seedCommitment` (`ISSUE-001`).
    public static func verifySeedCommitment(state: FullGameState) -> Bool {
        SeedCommitmentVerifier.verify(
            commitment: state.pub.seedCommitment,
            matchId: state.pub.matchId,
            cityId: state.pub.cityId,
            rulesHash: state.pub.rulesHash,
            seed: state.secret.seed,
            nonceHex: state.secret.commitmentNonceHex
        )
    }

    // MARK: - Legal Move Generation (Honoring Active `EffectiveMutatedRules`!)

    /// Returns all legal single-step Phantom K moves from `node` given `wallet`, `occupiedPolice`, and optional disabled subway lines.
    public static func legalMrXSingleSteps(
        graph: CityGraph,
        from node: Int,
        wallet: TicketWallet,
        occupiedPolice: Set<Int>,
        disabledSubwayLines: Set<String> = []
    ) -> [MrXMoveCommand] {
        var moves: [MrXMoveCommand] = []
        for transport in TransportType.allCases {
            let neighbors = graph.neighbors(of: node, via: transport, excludingSubwayLines: disabledSubwayLines)
            for target in neighbors.sorted() where !occupiedPolice.contains(target) {
                switch transport {
                case .corridor:
                    if wallet.black > 0 {
                        moves.append(MrXMoveCommand(toNode: target, actualTransport: .corridor, useBlackTicket: true, activateDoubleMove: false))
                    }
                case .taxi, .bus, .subway:
                    let stdTicket = ticketType(for: transport)!
                    if wallet.count(for: stdTicket) > 0 {
                        moves.append(MrXMoveCommand(toNode: target, actualTransport: transport, useBlackTicket: false, activateDoubleMove: false))
                    }
                    if wallet.black > 0 {
                        moves.append(MrXMoveCommand(toNode: target, actualTransport: transport, useBlackTicket: true, activateDoubleMove: false))
                    }
                }
            }
        }
        return moves
    }

    /// Returns all legal Phantom K commands for the current phase, including atomic 2-step lookahead validation for Express 2X.
    public static func legalMrXMoves(graph: CityGraph, state: FullGameState) -> [MrXMoveCommand] {
        guard !state.pub.isFinished, state.encounter == nil else { return [] }
        let disabledLines = state.pub.mutatedRules?.disabledSubwayLines ?? []
        let doubleMoveAllowed = state.pub.mutatedRules?.doubleMoveEnabled ?? true
        let occupied = state.pub.occupiedPoliceNodes
        var singleSteps = legalMrXSingleSteps(
            graph: graph,
            from: state.secret.currentNode,
            wallet: state.pub.mrXWallet,
            occupiedPolice: occupied,
            disabledSubwayLines: disabledLines
        )

        if let terrain = state.pub.terrain {
            singleSteps = singleSteps.filter { terrain.open($0.toNode, slot: state.pub.slot + 1) }
            if (state.secret.mountainStay ?? 0) >= terrain.mountainLimit {
                singleSteps = singleSteps.filter { TerrainTrial.downhill(from: state.secret.currentNode, to: $0.toNode) }
            }
        }
        switch state.pub.phase {
        case .mrXDoubleMoveSecondStep:
            // Chaining Express 2X is strictly illegal.
            return singleSteps

        case .mrXTurn:
            var allMoves = singleSteps
            if doubleMoveAllowed && state.pub.mrXWallet.doubleMove > 0 && state.pub.slot <= state.pub.maxSlots - 2 {
                for step1 in singleSteps {
                    if state.pub.terrain != nil && (TerrainTrial.mountains.contains(step1.toNode) || TerrainTrial.mountains.contains(state.secret.currentNode)) { continue }
                    var nextWallet = state.pub.mrXWallet
                    let spent1: TicketType = step1.useBlackTicket ? .black : ticketType(for: step1.actualTransport)!
                    _ = nextWallet.spend(spent1)
                    nextWallet.doubleMove -= 1
                    let step2Candidates = legalMrXSingleSteps(
                        graph: graph,
                        from: step1.toNode,
                        wallet: nextWallet,
                        occupiedPolice: occupied,
                        disabledSubwayLines: disabledLines
                    )
                    if step2Candidates.contains(where: { state.pub.terrain?.open($0.toNode, slot: state.pub.slot + 2) ?? true }) {
                        allMoves.append(MrXMoveCommand(
                            toNode: step1.toNode,
                            actualTransport: step1.actualTransport,
                            useBlackTicket: step1.useBlackTicket,
                            activateDoubleMove: true
                        ))
                    }
                }
            }
            return allMoves

        default:
            return []
        }
    }

    /// Legal moves for a specific PoliceUnit (Detective or Patrol).
    /// Honors disabled subway lines and optional `.addDetectiveCorridorAccess` mutation (`ISSUE-018`).
    public static func legalPoliceMoves(graph: CityGraph, state: PublicGameState, unitIndex: Int) -> [PoliceMoveCommand] {
        guard unitIndex >= 0 && unitIndex < state.policeUnits.count else { return [] }
        let unit = state.policeUnits[unitIndex]
        let disabledLines = state.mutatedRules?.disabledSubwayLines ?? []
        let otherPoliceNodes = Set(state.policeUnits.enumerated().compactMap { $0.offset == unitIndex ? nil : $0.element.node })

        var moves: [PoliceMoveCommand] = []
        for transport in [TransportType.taxi, .bus, .subway] {
            let ticket = ticketType(for: transport)!
            if transport == .subway && !state.permitsSubway(for: unit) { continue }
            let canAfford = (unit.role == .bobby) || (unit.wallet.count(for: ticket) > 0)
            guard canAfford else { continue }
            for target in graph.neighbors(of: unit.node, via: transport, excludingSubwayLines: disabledLines).sorted()
                where !otherPoliceNodes.contains(target) {
                moves.append(PoliceMoveCommand(unitIndex: unitIndex, toNode: target, transport: transport))
            }
        }
        // Mutator-only: allow police to traverse secret corridor if shared uses remain (always 0 in Classic!)
        if state.remainingDetectiveCorridorUses > 0 {
            for target in graph.neighbors(of: unit.node, via: .corridor).sorted()
                where !otherPoliceNodes.contains(target) {
                moves.append(PoliceMoveCommand(unitIndex: unitIndex, toNode: target, transport: .corridor))
            }
        }
        if let terrain = state.terrain {
            moves = moves.filter { terrain.open($0.toNode, slot: state.slot) }
            if let pending = state.pendingEntries?[unitIndex], moves.contains(pending.move) { return [pending.move] }
            if (state.policeMountainStay?[unitIndex] ?? 0) >= terrain.mountainLimit {
                moves = moves.filter { TerrainTrial.downhill(from: unit.node, to: $0.toNode) }
            }
        }
        return moves
    }

    /// Returns currently movable police unit indices for the active phase (`ISSUE-002`).
    /// In `.policeFlexibleTurn`, filters the full unmoved set dynamically against current board occupancy!
    public static func movablePoliceUnitIndices(graph: CityGraph, state: PublicGameState) -> [Int] {
        switch state.phase {
        case .policeTurn(let idx):
            return legalPoliceMoves(graph: graph, state: state, unitIndex: idx).isEmpty ? [] : [idx]
        case .policeFlexibleTurn(let unmoved):
            return unmoved.filter { !legalPoliceMoves(graph: graph, state: state, unitIndex: $0).isEmpty }
        default:
            return []
        }
    }

    // MARK: - Public-Only Status Banner Contract (`ISSUE-003`)

    /// Strictly accepts `PublicGameState` (zero `SecretMrXState` access!) so Detective HUD / VoiceOver
    /// can NEVER leak Phantom K's hidden intermediate station during Express 2X!
    public static func publicTurnBanner(graph: CityGraph, publicState: PublicGameState, language: BOKKILanguage) -> String {
        let isEn = (language == .en)
        switch publicState.phase {
        case .finished:
            return isEn ? "Match Finished (Turn \(publicState.slot))" : "경기 종료 (\(publicState.slot)턴)"
        case .mrXDoubleMoveSecondStep:
            if let last = publicState.travelLog.last, last.isRevealSlot, let revNode = last.revealedNode {
                let nm = graph.nodesById[revNode]?.displayName(in: language) ?? "#\(revNode)"
                return isEn
                    ? "Express 2X Step 2! Spotted at #\(revNode) \(nm) — vanishing!"
                    : "급행 2연속 2스텝! #\(revNode) \(nm) 목격 직후 재은신 중!"
            }
            return isEn ? "Phantom K executing Express 2X..." : "괴도 K 급행 2연속 이동 중..."
        case .mrXTurn:
            return isEn ? "Phantom K moving..." : "괴도 K 이동 중..."
        case .policeTurn(let idx):
            let unit = publicState.policeUnits[idx]
            let nm = graph.nodesById[unit.node]?.displayName(in: language) ?? "#\(unit.node)"
            return isEn ? "\(unit.id) Turn (#\(unit.node) \(nm))" : "\(unit.id) 차례 (#\(unit.node) \(nm))"
        case .policeFlexibleTurn(let unmoved):
            let movableCount = movablePoliceUnitIndices(graph: graph, state: publicState).count
            return isEn
                ? "Squad Turn (\(movableCount) ready / \(unmoved.count) unmoved)"
                : "수사대 자유 차례 (이동 가능 \(movableCount)명 / 미이동 \(unmoved.count)명)"
        }
    }

    // MARK: - State Transitions

    public static func applyMrXMove(
        graph: CityGraph,
        state: FullGameState,
        command: MrXMoveCommand
    ) throws -> FullGameState {
        if state.encounter != nil { throw RuleError.invalidPhase }
        if state.pub.terrain != nil && !legalMrXMoves(graph: graph, state: state).contains(command) { throw RuleError.illegalDestination }
        guard !state.pub.isFinished else { throw RuleError.gameAlreadyFinished }
        guard state.pub.phase == .mrXTurn || state.pub.phase == .mrXDoubleMoveSecondStep else {
            throw RuleError.invalidPhase
        }

        let disabledLines = state.pub.mutatedRules?.disabledSubwayLines ?? []
        let doubleMoveAllowed = state.pub.mutatedRules?.doubleMoveEnabled ?? true
        let isSecondStep = (state.pub.phase == .mrXDoubleMoveSecondStep)
        if command.activateDoubleMove {
            if !doubleMoveAllowed || isSecondStep || state.pub.mrXWallet.doubleMove <= 0 || state.pub.slot > state.pub.maxSlots - 2 {
                throw RuleError.doubleMoveNotAllowed
            }
        }

        let occupied = state.pub.occupiedPoliceNodes
        if occupied.contains(command.toNode) {
            throw RuleError.destinationOccupiedByPolice
        }
        guard graph.neighbors(of: state.secret.currentNode, via: command.actualTransport, excludingSubwayLines: disabledLines).contains(command.toNode) else {
            throw RuleError.illegalDestination
        }
        if command.actualTransport == .corridor && !command.useBlackTicket {
            throw RuleError.corridorRequiresBlackTicket
        }

        let spentTicket: TicketType = command.useBlackTicket ? .black : ticketType(for: command.actualTransport)!
        guard state.pub.mrXWallet.count(for: spentTicket) > 0 else {
            throw RuleError.insufficientTicket(spentTicket)
        }

        var next = state

        // Atomic 2-step lookahead validation when activating Express 2X
        if command.activateDoubleMove {
            var testWallet = next.pub.mrXWallet
            _ = testWallet.spend(spentTicket)
            testWallet.doubleMove -= 1
            let step2 = legalMrXSingleSteps(
                graph: graph,
                from: command.toNode,
                wallet: testWallet,
                occupiedPolice: occupied,
                disabledSubwayLines: disabledLines
            )
            if step2.isEmpty {
                throw RuleError.doubleMoveNoValidSecondStep
            }
            next.pub.mrXWallet.doubleMove -= 1
            next.pub.burnedMrXTickets.doubleMove += 1
        }

        // Spend & burn Phantom K ticket (Global Conservation Law)
        _ = next.pub.mrXWallet.spend(spentTicket)
        next.pub.burnedMrXTickets.add(spentTicket, count: 1)

        // Advance Transit Log slot
        let fromNode = next.secret.currentNode
        next.pub.slot += 1
        next.secret.currentNode = command.toNode

        if let terrain = next.pub.terrain {
            if next.secret.waypoint == command.toNode { next.secret.waypointCleared = true }
            let stay = next.secret.mountainStay ?? 0
            next.secret.mountainStay = TerrainTrial.mountains.contains(command.toNode) ? stay + 1 : 0
            if let zone = TerrainTrial.zone(command.toNode), zone != next.lastEncounterZone,
               let officer = state.pub.policeUnits.firstIndex(where: { TerrainTrial.zone($0.node) == zone }) {
                next.lastEncounterZone = zone
                next.encounter = try makeEncounter(terrain, zone: zone, officer: officer, state: next)
            } else if TerrainTrial.zone(command.toNode) == nil { next.lastEncounterZone = nil }
        }
        let alarm = next.pub.investigation?.enter(command.toNode, slot: next.pub.slot) == true
        let escaped = next.pub.gatesOpen && next.pub.escapeGateNodes.contains(command.toNode)
            && !next.pub.occupiedPoliceNodes.contains(command.toNode)
        let isReveal = alarm || escaped || next.pub.revealSlots.contains(next.pub.slot)
            || next.pub.terrain?.reveals(command.toNode, express:command.activateDoubleMove) == true
        let doubleStepTag: Int? = command.activateDoubleMove ? 1 : (isSecondStep ? 2 : nil)
        let entry = TravelLogEntry(
            slot: next.pub.slot,
            publicTicket: spentTicket,
            isRevealSlot: isReveal,
            revealedNode: isReveal ? command.toNode : nil,
            isDoubleMoveStep: doubleStepTag
        )
        next.pub.travelLog.append(entry)
        if isReveal {
            next.pub.lastRevealedSlot = next.pub.slot
            next.pub.lastRevealedNode = command.toNode
        }

        next.secret.trajectory.append(MrXStepRecord(
            slot: next.pub.slot,
            fromNode: fromNode,
            toNode: command.toNode,
            actualTransport: command.actualTransport,
            ticketSpent: spentTicket,
            usedDoubleMove: command.activateDoubleMove || isSecondStep
        ))

        if escaped {
            next.pub.escapedAtGate = command.toNode
            next.pub.phase = .finished(winner: .mrXSurvived24Slots)
            return next
        }
        if next.lastEncounterZone != nil && next.lastEncounterZone != state.lastEncounterZone && next.encounter == nil {
            next.pub.phase = .finished(winner:.detectivesSurroundedMrX)
            return next
        }
        if command.activateDoubleMove {
            next.pub.phase = .mrXDoubleMoveSecondStep
            return next
        }

        if next.pub.turnOrder == .freeCooperative {
            let allIndices = Array(0..<next.pub.policeUnits.count)
            return advanceFlexiblePoliceRound(graph: graph, state: next, unmovedUnitIndices: allIndices, hadAnyMoveThisRound: false)
        }
        return advanceToNextPoliceOrEndRound(graph: graph, state: next, startingIndex: 0)
    }

    public static func applyPoliceMove(
        graph: CityGraph,
        state: FullGameState,
        command: PoliceMoveCommand
    ) throws -> FullGameState {
        if state.encounter != nil { throw RuleError.invalidPhase }
        if state.pub.terrain != nil && !legalPoliceMoves(graph: graph, state: state.pub, unitIndex: command.unitIndex).contains(command) { throw RuleError.illegalDestination }
        guard !state.pub.isFinished else { throw RuleError.gameAlreadyFinished }

        let activeIdx: Int
        let remainingAfterFlex: [Int]?
        switch state.pub.phase {
        case .policeTurn(let idx):
            guard command.unitIndex == idx else { throw RuleError.invalidUnitIndex }
            activeIdx = idx
            remainingAfterFlex = nil
        case .policeFlexibleTurn(let unmoved):
            guard unmoved.contains(command.unitIndex) else { throw RuleError.invalidUnitIndex }
            activeIdx = command.unitIndex
            remainingAfterFlex = unmoved.filter { $0 != activeIdx }
        default:
            throw RuleError.invalidPhase
        }

        let disabledLines = state.pub.mutatedRules?.disabledSubwayLines ?? []
        if command.transport == .corridor {
            guard state.pub.remainingDetectiveCorridorUses > 0 else {
                throw RuleError.policeCannotUseCorridor
            }
        }

        let unit = state.pub.policeUnits[activeIdx]
        if command.transport == .subway && unit.role == .bobby && !state.pub.permitsSubway(for: unit) {
            throw RuleError.illegalDestination
        }
        let otherPoliceNodes = Set(state.pub.policeUnits.enumerated().compactMap { $0.offset == activeIdx ? nil : $0.element.node })
        if otherPoliceNodes.contains(command.toNode) {
            throw RuleError.destinationOccupiedByPolice
        }
        guard graph.neighbors(of: unit.node, via: command.transport, excludingSubwayLines: disabledLines).contains(command.toNode) else {
            throw RuleError.illegalDestination
        }

        var next = state
        if let terrain = state.pub.terrain {
            let saved = state.pub.pendingEntries?[activeIdx]
            let delay = saved?.move == command ? (saved?.remaining ?? 0) : terrain.delay(command, from: unit.node)
            if delay > 0 {
                next.pub.pendingEntries?[activeIdx] = .init(move: command, remaining: delay - 1)
                if let remainingAfterFlex {
                    return advanceFlexiblePoliceRound(graph:graph,state:next,unmovedUnitIndices:remainingAfterFlex,hadAnyMoveThisRound:true)
                }
                return advanceToNextPoliceOrEndRound(graph:graph,state:next,startingIndex:activeIdx+1)
            }
            next.pub.pendingEntries?[activeIdx] = nil
            let old = state.pub.policeMountainStay?[activeIdx] ?? 0
            next.pub.policeMountainStay?[activeIdx] = TerrainTrial.mountains.contains(command.toNode) ? old + 1 : 0
        }
        if command.transport == .corridor {
            next.pub.remainingDetectiveCorridorUses -= 1
        } else {
            let ticket = ticketType(for: command.transport)!
            if unit.role == .detective {
                guard next.pub.policeUnits[activeIdx].wallet.spend(ticket) else {
                    throw RuleError.insufficientTicket(ticket)
                }
                let transferEnabled = next.pub.mutatedRules?.ticketTransferEnabled ?? true
                if transferEnabled {
                    // Classic Global Conservation Law: Detective's spent ticket transfers immediately to Phantom K!
                    next.pub.mrXWallet.add(ticket, count: 1)
                } else {
                    // Mutator `.removeTicketTransfer`: burn into dedicated audit ledger so conservation still holds!
                    next.pub.burnedDetectiveTickets.add(ticket, count: 1)
                }
            }
        }

        next.pub.policeUnits[activeIdx].node = command.toNode

        // Immediate arrest check (both Detectives and Patrol units capture Phantom K!)
        if command.toNode == next.secret.currentNode {
            next.pub.phase = .finished(winner: .detectivesCaptured)
            next.pub.policeVisitHistory.append(next.pub.policeUnits.map(\.node))
            return next
        }

        if let terrain = next.pub.terrain, let zone = TerrainTrial.zone(command.toNode),
           zone == TerrainTrial.zone(next.secret.currentNode), zone != next.lastEncounterZone {
            next.lastEncounterZone = zone
            next.encounter = try makeEncounter(terrain, zone:zone, officer:activeIdx, state:next)
            if next.encounter == nil {
                next.pub.phase = .finished(winner:.detectivesSurroundedMrX)
                return next
            }
        }
        if let remainingAfterFlex {
            return advanceFlexiblePoliceRound(graph: graph, state: next, unmovedUnitIndices: remainingAfterFlex, hadAnyMoveThisRound: true)
        }
        return advanceToNextPoliceOrEndRound(graph: graph, state: next, startingIndex: activeIdx + 1)
    }

    // MARK: - Single-Pass Police Turn Progression & Stuck/Endgame Detection (`ISSUE-002` Fixed!)

    /// Stores ALL unmoved units (`unmovedUnitIndices`) in `.policeFlexibleTurn` so a temporarily blocked unit
    /// regains its move automatically as soon as another detective vacates its exit (`A -> B -> C` chain)!
    static func advanceFlexiblePoliceRound(
        graph: CityGraph,
        state: FullGameState,
        unmovedUnitIndices: [Int],
        hadAnyMoveThisRound: Bool
    ) -> FullGameState {
        var next = state
        if next.encounter != nil {
            next.encounter?.resume = .flexible(unmovedUnitIndices,hadMove:hadAnyMoveThisRound)
            return next
        }
        let hasAnyMovable = unmovedUnitIndices.contains { !legalPoliceMoves(graph: graph, state: next.pub, unitIndex: $0).isEmpty }
        if hasAnyMovable {
            next.pub.phase = .policeFlexibleTurn(remainingUnitIndices: unmovedUnitIndices)
            return next
        }
        return finalizePoliceRound(graph: graph, state: next, allPoliceStuck: !hadAnyMoveThisRound)
    }

    static func advanceToNextPoliceOrEndRound(
        graph: CityGraph,
        state: FullGameState,
        startingIndex: Int
    ) -> FullGameState {
        var next = state
        if next.encounter != nil {
            next.encounter?.resume = .fixed(startingIndex)
            return next
        }
        let count = next.pub.policeUnits.count

        for idx in startingIndex..<count {
            if !legalPoliceMoves(graph: graph, state: next.pub, unitIndex: idx).isEmpty {
                next.pub.phase = .policeTurn(unitIndex: idx)
                return next
            }
        }
        return finalizePoliceRound(graph: graph, state: next, allPoliceStuck: startingIndex == 0)
    }

    private static func finalizePoliceRound(
        graph: CityGraph,
        state: FullGameState,
        allPoliceStuck: Bool
    ) -> FullGameState {
        var next = state
        next.pub.policeVisitHistory.append(next.pub.policeUnits.map(\.node))

        if allPoliceStuck {
            next.pub.phase = .finished(winner: .mrXAllPoliceStuck)
            return next
        }

        if next.pub.slot >= next.pub.maxSlots {
            next.pub.phase = .finished(winner: next.secret.waypointCleared == false ? .waypointMissed : .mrXSurvived24Slots)
            return next
        }

        next.pub.phase = .mrXTurn
        if next.encounter == nil && legalMrXMoves(graph: graph, state: next).isEmpty {
            next.pub.phase = .finished(winner: .detectivesSurroundedMrX)
        }
        return next
    }

    // MARK: - Post-Game Phantom K Full Secret Path Replay (Strictly Gated on `.finished`!)

    /// Throws `postGameReplayUnavailableBeforeFinish` if called before the match finishes (prevents accidental mid-match secret leaks!).
    public static func buildAuthoritativePostGameReplay(state: FullGameState) throws -> [FullPathReplayFrame] {
        guard state.pub.isFinished, state.encounter == nil else {
            throw RuleError.postGameReplayUnavailableBeforeFinish
        }
        return buildReplayFramesUnchecked(state: state)
    }

    /// Safe non-throwing post-game replay builder: returns `[]` if match is still in progress!
    public static func buildPostGameReplay(state: FullGameState) -> [FullPathReplayFrame] {
        guard state.pub.isFinished, state.encounter == nil else { return [] }
        return buildReplayFramesUnchecked(state: state)
    }

    private static func buildReplayFramesUnchecked(state: FullGameState) -> [FullPathReplayFrame] {
        var policeRoundIdx = 0
        return state.secret.trajectory.enumerated().map { idx, step in
            let logEntry = idx < state.pub.travelLog.count ? state.pub.travelLog[idx] : nil
            if logEntry?.isDoubleMoveStep != 1 {
                policeRoundIdx += 1
            }
            let safeIdx = min(policeRoundIdx, max(0, state.pub.policeVisitHistory.count - 1))
            return FullPathReplayFrame(
                slot: step.slot,
                mrXFromNode: step.fromNode,
                mrXToNode: step.toNode,
                actualTransport: step.actualTransport,
                publicTicket: step.ticketSpent,
                wasRevealed: logEntry?.isRevealSlot ?? false,
                usedDoubleMove: step.usedDoubleMove,
                policeNodesAfterSlot: state.pub.policeVisitHistory.isEmpty ? [] : state.pub.policeVisitHistory[safeIdx]
            )
        }
    }

    // MARK: - Into-the-Breach Style Squad Pre-Move Staging Validation & Execution (`ISSUE-002` Fixed!)

    /// Validates and commits a squad staging plan sequentially with topological baton-pass ordering and pure-cycle rejection!
    public static func validateAndCommitSquadPlan(
        graph: CityGraph,
        state: FullGameState,
        plan: SquadStagingPlan
    ) throws -> FullGameState {
        var current = state
        while true {
            switch current.pub.phase {
            case .policeTurn(let activeIdx):
                guard let cmd = plan.plannedMoves[activeIdx] else { return current }
                current = try applyPoliceMove(graph: graph, state: current, command: cmd)
            case .policeFlexibleTurn(let unmoved):
                let plannedUnmoved = unmoved.filter { plan.plannedMoves[$0] != nil }
                guard !plannedUnmoved.isEmpty else { return current }
                let occupied = current.pub.occupiedPoliceNodes
                // Pick any planned unit whose target node is currently UNOCCUPIED (resolves A->B->C chains of arbitrary length!)
                guard let chosenIdx = plannedUnmoved.first(where: { idx in
                    guard let c = plan.plannedMoves[idx] else { return false }
                    return !occupied.contains(c.toNode)
                }) else {
                    // Every remaining planned move targets an occupied station -> pure deadlock / swap cycle!
                    throw RuleError.cyclicSquadStagingPlan
                }
                let cmd = plan.plannedMoves[chosenIdx]!
                current = try applyPoliceMove(graph: graph, state: current, command: cmd)
            default:
                return current
            }
        }
    }

    // MARK: - Global Ticket Conservation Audit Helper

    public static func totalSystemTickets(state: PublicGameState, ticket: TicketType) -> Int {
        let detSum = state.policeUnits
            .filter { $0.role == .detective }
            .reduce(0) { $0 + $1.wallet.count(for: ticket) }
        return detSum
            + state.mrXWallet.count(for: ticket)
            + state.burnedMrXTickets.count(for: ticket)
            + state.burnedDetectiveTickets.count(for: ticket)
    }

    public static func totalSystemDoubleMoves(state: PublicGameState) -> Int {
        state.mrXWallet.doubleMove + state.burnedMrXTickets.doubleMove
    }

    private static func ticketType(for transport: TransportType) -> TicketType? {
        switch transport {
        case .taxi: return .taxi
        case .bus: return .bus
        case .subway: return .subway
        case .corridor: return nil
        }
    }
}
