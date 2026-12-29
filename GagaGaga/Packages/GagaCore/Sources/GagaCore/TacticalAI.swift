import Foundation

// MARK: - Fog-of-War Compliant Tactical AI

public final class TacticalAI {
    private var decisionTimers: [GameRole: Double] = [.police: 0, .thief: 0]
    private var storyBluffAttempted: Bool = false
    private var rng: SplitMix64

    public init(seed: UInt64 = 1337) {
        self.rng = SplitMix64(seed: seed)
    }

    public func reset(seed: UInt64 = 1337) {
        decisionTimers = [.police: 0, .thief: 0]
        storyBluffAttempted = false
        rng = SplitMix64(seed: seed)
    }

    /// Fixed-skill HumanBaseline player profile used by GagaArenaCLI so only the opponent's
    /// Difficulty varies (eliminates artificial difficulty inversion).
    public func stepHumanBaseline(engine: ChaseEngine, role: GameRole, dt: Double) {
        guard !engine.isFinished else { return }
        decisionTimers[role, default: 0] -= dt
        guard decisionTimers[role, default: 0] <= 0 else { return }
        decisionTimers[role] = 1.20
        let obs = engine.makeObservation(for: role)
        if role == .police {
            stepPolice(engine: engine, obs: obs, difficulty: .standard, isHumanBaseline: true)
        } else {
            stepThief(engine: engine, obs: obs, difficulty: .standard, isHumanBaseline: true)
        }
    }

    /// Executes tactical decisions using ONLY `engine.makeObservation(for: role)`.
    /// Zero access to hidden opponent queues, unbooked routes, or unrevealed coordinates!
    public func step(engine: ChaseEngine, role: GameRole, difficulty: Difficulty, dt: Double) {
        guard !engine.isFinished else { return }
        let interval: Double
        switch difficulty {
        case .story: interval = role == .thief ? 2.1 : 2.0
        case .standard: interval = role == .thief ? 1.30 : 1.20
        case .extreme: interval = role == .thief ? 0.90 : 0.88
        }
        decisionTimers[role, default: 0] -= dt
        guard decisionTimers[role, default: 0] <= 0 else { return }
        decisionTimers[role] = interval

        let obs = engine.makeObservation(for: role)
        if role == .police {
            stepPolice(engine: engine, obs: obs, difficulty: difficulty, isHumanBaseline: false)
        } else {
            stepThief(engine: engine, obs: obs, difficulty: difficulty, isHumanBaseline: false)
        }
    }

    private func stepPolice(engine: ChaseEngine, obs: PublicObservation, difficulty: Difficulty, isHumanBaseline: Bool) {
        let officers = engine.policeUnits
        guard let off1 = officers.first else { return }

        // Decide primary chase target purely from public observation
        let targetNode: Int
        if let dispatch = obs.activeDispatch, dispatch.verifiedReal != false {
            targetNode = dispatch.toNodeId
            // Extreme & Standard occasionally verify boarding when nearby
            if difficulty != .story && off1.currentNodeId == dispatch.fromNodeId && obs.availableCash >= 30 && engine.equipmentCooldown(for: .police) <= 0 {
                engine.startVerifyBoarding(officerId: off1.id)
                return
            }
        } else if let known = obs.knownThiefNodeId {
            targetNode = known
        } else if let pulse = obs.treasurePulseNodes.first {
            targetNode = pulse
        } else if let exit = obs.extractionNodeIds.first {
            targetNode = exit
        } else {
            targetNode = engine.chapter.nodes[rng.nextInt(in: 0..<engine.chapter.nodes.count)].id
        }

        // Police symmetrical item warfare: use held field item & core loadout
        if difficulty != .story && engine.heldPoliceFieldItem != nil && (obs.knownThiefNodeId != nil || obs.surroundPercent >= 18 || obs.brokerArrived) {
            engine.useFieldItem(role: .police, unitId: off1.id)
        }
        if difficulty != .story && engine.equipmentCooldown(for: .police) <= 0 {
            if obs.knownThiefNodeId == nil && obs.availableCash >= 15 && engine.droneReconTimer <= 0 && (difficulty == .extreme || rng.nextDouble() < 0.45) {
                engine.useEquipment(.droneRecon, unitId: off1.id)
            } else if obs.elapsedTime > 25 && obs.availableCash >= 15 && engine.citywideAlertTimer <= 0 && (difficulty == .extreme || rng.nextDouble() < 0.35) {
                engine.useEquipment(.citywideAlert, unitId: off1.id)
            }
        }

        // Urgent sprint when closing in on a known sighting or broker exit
        let off1Dist = distance(from: off1.currentNodeId, to: targetNode, engine: engine)
        if difficulty != .story && (obs.knownThiefNodeId != nil || obs.brokerArrived) {
            if off1Dist < 0.36 && engine.sprintCooldown(for: off1.id) <= 0 {
                engine.triggerUrgentSprint(unitId: off1.id)
            }
        }

        // Story police stays slightly looser & doesn't retarget mid-edge aggressively, but still drives patrol car
        let off1NeedsOrder = !off1.isMoving || (off1.targetQueue.last != targetNode && difficulty != .story)
        if off1NeedsOrder && off1.currentNodeId != targetNode {
            engine.orderUnit(unitId: off1.id, to: targetNode, transport: .car)
        }

        // Solo officer mode (e.g. Thief Story / Police Extreme): off1 actively pursues & deploys tactical cordon roadblocks
        if officers.count == 1 {
            if off1.blockingEdgeId == nil && off1.blockCooldown <= 0 && (obs.surroundPercent >= (difficulty == .story ? 28 : 12) || (difficulty != .story && off1Dist < 0.34) || obs.brokerArrived) {
                if let blockEdge = engine.chapter.adjacentEdges(from: targetNode).first(where: { $0.id != off1.edgeId })
                    ?? engine.chapter.adjacentEdges(from: targetNode).first {
                    engine.orderBlock(officerId: off1.id, edgeId: blockEdge.id)
                }
            }
            if difficulty != .story && engine.sprintCooldown(for: off1.id) <= 0 && (off1Dist < 0.34 || obs.brokerArrived) {
                engine.triggerUrgentSprint(unitId: off1.id)
            }
            return
        }

        let off2 = officers[1]

        // Officer 2: transparent difficulty-scaled role splitting (NO hidden rigging!)
        switch difficulty {
        case .story:
            // Story reacts slowly & patrols together without proactive roadblocks
            if !off2.isMoving && off2.currentNodeId != targetNode {
                let fallback = obs.extractionNodeIds.first ?? targetNode
                engine.orderUnit(unitId: off2.id, to: rng.nextDouble() < 0.65 ? targetNode : fallback, transport: .walk)
            }

        case .standard:
            let flankTarget: Int
            if obs.brokerArrived, let exit = obs.extractionNodeIds.first {
                flankTarget = exit
            } else if engine.heldPoliceFieldItem == nil,
                      let nearbyDrop = obs.fieldDropNodeIds.min(by: { distance(from: off2.currentNodeId, to: $0, engine: engine) < distance(from: off2.currentNodeId, to: $1, engine: engine) }),
                      distance(from: off2.currentNodeId, to: nearbyDrop, engine: engine) < 0.22 {
                flankTarget = nearbyDrop
            } else if let known = obs.knownThiefNodeId {
                let off1DistToKnown = distance(from: off1.currentNodeId, to: known, engine: engine)
                if off1DistToKnown < 0.24 {
                    flankTarget = known
                } else {
                    let adj = engine.chapter.adjacentEdges(from: known).compactMap { $0.otherNode(from: known) }
                    flankTarget = adj.max(by: { distance(from: off1.currentNodeId, to: $0, engine: engine) < distance(from: off1.currentNodeId, to: $1, engine: engine) }) ?? known
                }
            } else {
                flankTarget = obs.extractionNodeIds.first ?? targetNode
            }
            if !off2.isMoving || off2.targetQueue.last != flankTarget {
                if off2.currentNodeId != flankTarget {
                    engine.orderUnit(unitId: off2.id, to: flankTarget, transport: .car)
                }
            }

            // Opportunistic roadblock on adjacent edge or broker exit
            if (obs.surroundPercent >= 18 || obs.brokerArrived) && off2.blockingEdgeId == nil && off2.blockCooldown <= 0 {
                if let blockEdge = engine.chapter.adjacentEdges(from: targetNode).first(where: { $0.id != off1.edgeId }) {
                    engine.orderBlock(officerId: off2.id, edgeId: blockEdge.id)
                }
            }

        case .extreme:
            // Extreme aggressively pinches, cuts off extraction, deploys roadblocks & silent siren + drone
            let bestCutOff: Int
            if obs.brokerArrived, let exit = obs.extractionNodeIds.first {
                bestCutOff = exit
            } else if let exit = obs.extractionNodeIds.min(by: {
                engine.shortestPath(from: targetNode, to: $0, for: .thief).count <
                engine.shortestPath(from: targetNode, to: $1, for: .thief).count
            }) {
                let route = engine.shortestPath(from: targetNode, to: exit, for: .thief)
                bestCutOff = route.first ?? exit
            } else {
                bestCutOff = targetNode
            }
            if !off2.isMoving || off2.targetQueue.last != bestCutOff {
                if off2.currentNodeId != bestCutOff {
                    engine.orderUnit(unitId: off2.id, to: bestCutOff, transport: .car)
                }
            }

            if off2.blockingEdgeId == nil && off2.blockCooldown <= 0 {
                if let edge = engine.chapter.adjacentEdges(from: bestCutOff).first {
                    engine.orderBlock(officerId: off2.id, edgeId: edge.id)
                }
            }
            if obs.surroundPercent < 25 && obs.availableCash >= 50 && engine.equipmentCooldown(for: .police) <= 0 && off1.silentSirenTimer <= 0 && rng.nextDouble() < 0.30 {
                engine.useEquipment(.silentSiren, unitId: off1.id)
            }
        }

        // Officer 3 (Police Story / Thief Extreme): guards extraction gate, picks up drops, or tri-flanks
        if officers.count >= 3 {
            let off3 = officers[2]
            let off3Target: Int
            if obs.brokerArrived, let exit = obs.extractionNodeIds.first {
                off3Target = exit
            } else if let nearbyDrop = obs.fieldDropNodeIds.min(by: {
                distance(from: off3.currentNodeId, to: $0, engine: engine) < distance(from: off3.currentNodeId, to: $1, engine: engine)
            }), engine.heldPoliceFieldItem == nil, distance(from: off3.currentNodeId, to: nearbyDrop, engine: engine) < 0.25 {
                off3Target = nearbyDrop
            } else if let known = obs.knownThiefNodeId {
                let adj = engine.chapter.adjacentEdges(from: known).compactMap { $0.otherNode(from: known) }
                off3Target = adj.max(by: { a, b in
                    let scoreA = distance(from: off1.currentNodeId, to: a, engine: engine) + distance(from: off2.currentNodeId, to: a, engine: engine)
                    let scoreB = distance(from: off1.currentNodeId, to: b, engine: engine) + distance(from: off2.currentNodeId, to: b, engine: engine)
                    return scoreA < scoreB
                }) ?? (obs.extractionNodeIds.first ?? known)
            } else {
                off3Target = obs.extractionNodeIds.last ?? targetNode
            }
            if (!off3.isMoving || off3.targetQueue.last != off3Target) && off3.currentNodeId != off3Target {
                engine.orderUnit(unitId: off3.id, to: off3Target, transport: difficulty == .story ? .walk : .car)
            }
        }
    }

    private func stepThief(engine: ChaseEngine, obs: PublicObservation, difficulty: Difficulty, isHumanBaseline: Bool) {
        let thief = engine.thiefUnit

        // Treasure raid prioritizes unclaimed treasures first, then extraction
        if obs.mode == .treasureRaid {
            if engine.isHotPursuitActive && thief.disguiseCharges > 0 && thief.disguiseTimer <= 0 && obs.surroundPercent >= 20 {
                engine.triggerDisguise()
            }
            if let nextTreasure = obs.unclaimedTreasureHintNodeIds.first {
                if thief.currentNodeId != nextTreasure && !thief.isMoving {
                    engine.orderUnit(unitId: thief.id, to: nextTreasure, transport: obs.availableCash >= 40 ? .bike : .walk)
                }
                return
            }
        }

        let policeNodes = Array(obs.visiblePoliceNodes.values)
        let nearestPoliceDist = policeNodes.map { distance(from: thief.currentNodeId, to: $0, engine: engine) }.min() ?? 1.0

        // Active Hot Pursuit counterplay: break line-of-sight via Disguise or Sprint
        if engine.isHotPursuitActive {
            if thief.disguiseCharges > 0 && thief.disguiseTimer <= 0 && (difficulty == .extreme || (difficulty == .standard && obs.surroundPercent >= 25)) {
                engine.triggerDisguise()
                let escapeCandidates = engine.chapter.nodes.map(\.id).filter { $0 != thief.currentNodeId && !(engine.chapter.node(id: $0)?.isDeadEnd ?? false) }
                let flee = pickSafestNode(from: escapeCandidates, avoiding: policeNodes, engine: engine)
                engine.orderUnit(unitId: thief.id, to: flee, transport: isMetroPair(thief.currentNodeId, flee, engine: engine) ? .metro : .walk)
                return
            } else if difficulty != .story && engine.sprintCooldown(for: thief.id) <= 0 {
                engine.triggerUrgentSprint(unitId: thief.id)
            }
        }

        // Disguise when cornered (smart thieves break contact earlier before hitting 100% pinch)
        let disguiseThreshold: Double = difficulty == .extreme ? 38 : (difficulty == .story ? 82 : 55)
        if obs.surroundPercent >= disguiseThreshold && thief.disguiseCharges > 0 && thief.disguiseTimer <= 0 {
            engine.triggerDisguise()
            if difficulty == .extreme {
                let escapeCandidates = engine.chapter.nodes.map(\.id).filter { $0 != thief.currentNodeId && !(engine.chapter.node(id: $0)?.isDeadEnd ?? false) }
                let flee = pickSafestNode(from: escapeCandidates, avoiding: policeNodes, engine: engine)
                engine.orderUnit(unitId: thief.id, to: flee, transport: isMetroPair(thief.currentNodeId, flee, engine: engine) ? .metro : .walk)
            }
            return
        }

        // Thief symmetrical item warfare: use held field item & core loadout
        if difficulty != .story && engine.heldThiefFieldItem != nil && (nearestPoliceDist < 0.24 || obs.surroundPercent >= 30) {
            engine.useFieldItem(role: .thief, unitId: thief.id)
        }
        if difficulty != .story && engine.equipmentCooldown(for: .thief) <= 0 {
            if nearestPoliceDist < 0.24 && obs.availableCash >= 15 && engine.cctvJamTimer <= 0 && (difficulty == .extreme || rng.nextDouble() < 0.35) {
                engine.useEquipment(.cctvLoop, unitId: thief.id)
            } else if nearestPoliceDist < 0.26 && obs.surroundPercent >= 18 && obs.availableCash >= 15 && rng.nextDouble() < (difficulty == .extreme ? 0.50 : 0.25) {
                engine.useEquipment(.decoyBag, unitId: thief.id)
            }
        }

        // Extreme thief uses free metroExpress (or stationBike) boost when pressured!
        if difficulty == .extreme && nearestPoliceDist < 0.30 && engine.equipmentCooldown(for: .thief) <= 0 && thief.speedBoostTimer <= 0 {
            if !engine.useEquipment(.metroExpress, unitId: thief.id), obs.availableCash >= 10 {
                engine.useEquipment(.stationBike, unitId: thief.id)
            }
        }

        // Urgent sprint escape burst when police close in
        if difficulty != .story && nearestPoliceDist < 0.19 && obs.surroundPercent >= 25 && engine.sprintCooldown(for: thief.id) <= 0 {
            engine.triggerUrgentSprint(unitId: thief.id)
        }

        // Story opponent thief STILL attempts 1 signature taxi bluff so beginners experience it,
        // then mostly wanders without optimal evasion.
        if difficulty == .story && !storyBluffAttempted && obs.elapsedTime >= 16.0 && obs.activeDispatch == nil && obs.availableCash >= 110 && engine.taxiCancelCooldown <= 0 {
            let baitNodes = engine.chapter.nodes.filter { $0.id != thief.currentNodeId && !policeNodes.contains($0.id) }
            if let bait = baitNodes.randomElement(using: &rng) {
                storyBluffAttempted = true
                engine.bookTaxi(to: bait.id)
            }
        }

        // Cancel taxi bluff ONLY to detour AWAY from police (never walk straight into a guarded exit!)
        if let dispatch = obs.activeDispatch,
           policeNodes.contains(dispatch.toNodeId) || (difficulty == .story && obs.elapsedTime >= 24.0 && rng.nextDouble() < 0.45) {
            let safeCandidates = engine.chapter.nodes.map(\.id).filter {
                $0 != thief.currentNodeId && $0 != dispatch.toNodeId && !(engine.chapter.node(id: $0)?.isDeadEnd ?? false)
            }
            let detour = pickSafestNode(from: safeCandidates, avoiding: policeNodes, engine: engine)
            let detourMode: TransportMode = (difficulty == .extreme && obs.availableCash >= 20 && isMetroPair(thief.currentNodeId, detour, engine: engine)) ? .metro : .walk
            engine.cancelTaxiAndDetour(to: detour)
            if detourMode != .walk {
                engine.orderUnit(unitId: thief.id, to: detour, transport: detourMode)
            }
            return
        }

        // Smart taxi bluffing: only when NOT already cornered, and only BEFORE broker arrives
        // (prevents Extreme Thief from burning cash / stalling on endless bluffs!)
        let bluffChance: Double = isHumanBaseline ? 0.14 : (difficulty == .extreme ? 0.11 : (difficulty == .standard ? 0.14 : 0.0))
        if bluffChance > 0 && !obs.brokerArrived && obs.activeDispatch == nil && obs.surroundPercent < 25 && nearestPoliceDist > 0.22 && obs.availableCash >= 160 && engine.taxiCancelCooldown <= 0 && rng.nextDouble() < bluffChance {
            let farBaits = engine.chapter.nodes.filter {
                $0.id != thief.currentNodeId &&
                !policeNodes.contains($0.id) &&
                distance(from: thief.currentNodeId, to: $0.id, engine: engine) >= 0.35
            }
            if let bait = farBaits.randomElement(using: &rng) {
                engine.bookTaxi(to: bait.id)
            }
        }

        guard !thief.isMoving else {
            // Extreme thief redirects mid-route only early on an edge when heavily surrounded (avoids zigzagging!)
            if difficulty == .extreme && obs.surroundPercent >= 40 && thief.progress < 0.35 {
                let candidates = engine.chapter.nodes.map(\.id).filter { $0 != thief.currentNodeId && !(engine.chapter.node(id: $0)?.isDeadEnd ?? false) }
                let escape = pickSafestNode(from: candidates, avoiding: policeNodes, engine: engine)
                if escape != thief.targetQueue.last {
                    let mode: TransportMode = (obs.availableCash >= 15 && isMetroPair(thief.currentNodeId, escape, engine: engine)) ? .metro : (obs.availableCash >= 10 ? .bike : .walk)
                    engine.orderUnit(unitId: thief.id, to: escape, transport: mode)
                }
            }
            return
        }

        // When pinned down during Hot Pursuit, duck into an adjacent secret alley to vanish & break pursuit!
        if engine.isHotPursuitActive {
            let secretTargets = engine.chapter.adjacentEdges(from: thief.currentNodeId)
                .filter { $0.roadKind == .alley }
                .compactMap { $0.otherNode(from: thief.currentNodeId) }
                .filter { dest in
                    guard !(engine.chapter.node(id: dest)?.isDeadEnd ?? false),
                          !policeNodes.contains(dest) else { return false }
                    let d = policeNodes.map { distance(from: dest, to: $0, engine: engine) }.min() ?? 1.0
                    return d > 0.10
                }
            if let alleyExit = secretTargets.max(by: { a, b in
                (policeNodes.map { distance(from: a, to: $0, engine: engine) }.min() ?? 0) <
                (policeNodes.map { distance(from: b, to: $0, engine: engine) }.min() ?? 0)
            }) {
                engine.orderUnit(unitId: thief.id, to: alleyExit, transport: .walk)
                return
            }
        }

        // If broker has arrived, dash to extraction gate (story hesitates slightly and walks; extreme picks fastest route & avoids infinite stalling!)
        if obs.brokerArrived, let gate = obs.extractionNodeIds.first {
            let gateDistToPolice = policeNodes.map { distance(from: gate, to: $0, engine: engine) }.min() ?? 1.0
            if difficulty == .story {
                engine.orderUnit(unitId: thief.id, to: gate, transport: .walk)
                return
            }
            if difficulty == .extreme && gateDistToPolice < 0.11 && obs.surroundPercent < 25 && obs.elapsedTime < engine.brokerArrivalTime + 35 {
                // Brief decoy juke only if exit is tightly camped and plenty of time remains
                let decoyCandidates = engine.chapter.nodes.map(\.id).filter { $0 != gate && $0 != thief.currentNodeId && !(engine.chapter.node(id: $0)?.isDeadEnd ?? false) }
                let safe = pickSafestNode(from: decoyCandidates, avoiding: policeNodes, engine: engine)
                engine.orderUnit(unitId: thief.id, to: safe, transport: isMetroPair(thief.currentNodeId, safe, engine: engine) ? .metro : .walk)
                return
            }
            if difficulty == .extreme && engine.sprintCooldown(for: thief.id) <= 0 {
                engine.triggerUrgentSprint(unitId: thief.id)
            }
            if difficulty == .extreme && engine.heldThiefFieldItem != nil {
                engine.useFieldItem(role: .thief, unitId: thief.id)
            }
            let mode: TransportMode
            if difficulty == .extreme && obs.availableCash >= 35 {
                mode = isMetroPair(thief.currentNodeId, gate, engine: engine) ? .metro : .taxi
            } else if obs.availableCash >= 25 && isMetroPair(thief.currentNodeId, gate, engine: engine) {
                mode = .metro
            } else if obs.availableCash >= 15 {
                mode = .bike
            } else {
                mode = .walk
            }
            engine.orderUnit(unitId: thief.id, to: gate, transport: mode)
            return
        }

        // Grab nearby tactical field item drop when safe!
        if difficulty != .story && engine.heldThiefFieldItem == nil && obs.surroundPercent < 22,
           let nearbyDrop = obs.fieldDropNodeIds.min(by: { distance(from: thief.currentNodeId, to: $0, engine: engine) < distance(from: thief.currentNodeId, to: $1, engine: engine) }),
           distance(from: thief.currentNodeId, to: nearbyDrop, engine: engine) < 0.20,
           (policeNodes.map { distance(from: nearbyDrop, to: $0, engine: engine) }.min() ?? 1.0) > 0.18 {
            engine.orderUnit(unitId: thief.id, to: nearbyDrop, transport: .walk)
            return
        }

        // Treasure contesting: Story eagerly walks toward nearby treasures (easier to catch!);
        // Extreme only contests if police are safely far away!
        let treasureChance: Double = difficulty == .story ? 0.55 : (difficulty == .extreme ? 0.30 : 0.42)
        let minSafeTreasureDist: Double = difficulty == .story ? 0.0 : (difficulty == .extreme ? 0.32 : 0.20)
        if obs.surroundPercent < 25,
           let nearestTreasure = obs.unclaimedTreasureHintNodeIds.min(by: {
               distance(from: thief.currentNodeId, to: $0, engine: engine) <
               distance(from: thief.currentNodeId, to: $1, engine: engine)
           }),
           (policeNodes.map { distance(from: nearestTreasure, to: $0, engine: engine) }.min() ?? 1.0) >= minSafeTreasureDist,
           rng.nextDouble() < treasureChance {
            let transport: TransportMode = (difficulty != .story && obs.availableCash >= 35 && isMetroPair(thief.currentNodeId, nearestTreasure, engine: engine)) ? .metro : .walk
            engine.orderUnit(unitId: thief.id, to: nearestTreasure, transport: transport)
            return
        }

        // Movement choice:
        // Story picks a random/local non-dead-end node (even occasionally lingering near search spots!)
        // Standard & Extreme pick the node maximizing distance from ALL visible police!
        let candidates = engine.chapter.nodes.map(\.id).filter { $0 != thief.currentNodeId && !(engine.chapter.node(id: $0)?.isDeadEnd ?? false) }
        let target: Int
        if difficulty == .story {
            if rng.nextDouble() < 0.65 {
                target = pickSafestNode(from: candidates, avoiding: policeNodes, engine: engine)
            } else {
                let adj = engine.chapter.adjacentEdges(from: thief.currentNodeId)
                    .compactMap { $0.otherNode(from: thief.currentNodeId) }
                    .filter { !policeNodes.contains($0) }
                target = (adj.isEmpty ? candidates : adj).randomElement(using: &rng) ?? candidates[0]
            }
        } else if difficulty == .extreme {
            target = pickSafestNodeExtreme(from: candidates, avoiding: policeNodes, engine: engine)
        } else {
            target = pickSafestNode(from: candidates, avoiding: policeNodes, engine: engine)
        }

        let transport: TransportMode
        if difficulty == .extreme {
            if isMetroPair(thief.currentNodeId, target, engine: engine) && obs.availableCash >= 15 {
                transport = .metro
            } else if nearestPoliceDist < 0.28 && obs.availableCash >= 35 {
                transport = .moto
            } else if obs.availableCash >= 10 {
                transport = .bike
            } else {
                transport = .walk
            }
        } else if difficulty != .story && obs.surroundPercent >= 35 && obs.availableCash >= 20 {
            transport = isMetroPair(thief.currentNodeId, target, engine: engine) ? .metro : .bike
        } else {
            transport = .walk
        }
        engine.orderUnit(unitId: thief.id, to: target, transport: transport)
    }

    private func pickSafestNode(from candidates: [Int], avoiding policeNodes: [Int], engine: ChaseEngine) -> Int {
        guard !candidates.isEmpty else { return engine.chapter.thiefStartNode }
        guard !policeNodes.isEmpty else { return candidates[rng.nextInt(in: 0..<candidates.count)] }
        let policeSet = Set(policeNodes)
        let origin = engine.thiefUnit.currentNodeId

        return candidates.max { a, b in
            scoreThiefCandidate(a, origin: origin, policeNodes: policeNodes, policeSet: policeSet, engine: engine, extreme: false) <
            scoreThiefCandidate(b, origin: origin, policeNodes: policeNodes, policeSet: policeSet, engine: engine, extreme: false)
        } ?? candidates[0]
    }

    private func pickSafestNodeExtreme(from candidates: [Int], avoiding policeNodes: [Int], engine: ChaseEngine) -> Int {
        guard !candidates.isEmpty else { return engine.chapter.thiefStartNode }
        guard !policeNodes.isEmpty else { return candidates[rng.nextInt(in: 0..<candidates.count)] }
        let policeSet = Set(policeNodes)
        let origin = engine.thiefUnit.currentNodeId
        return candidates.max { a, b in
            scoreThiefCandidate(a, origin: origin, policeNodes: policeNodes, policeSet: policeSet, engine: engine, extreme: true) <
            scoreThiefCandidate(b, origin: origin, policeNodes: policeNodes, policeSet: policeSet, engine: engine, extreme: true)
        } ?? candidates[0]
    }

    /// Evaluates candidate escape node strictly using `PublicObservation`-derived `policeNodes`.
    /// Penalizes first-hop proximity to any visible officer AND 2-edge cul-de-sacs.
    private func scoreThiefCandidate(
        _ nodeId: Int,
        origin: Int,
        policeNodes: [Int],
        policeSet: Set<Int>,
        engine: ChaseEngine,
        extreme: Bool
    ) -> Double {
        let destDist = policeNodes.map { distance(from: nodeId, to: $0, engine: engine) }.min() ?? 0
        let path = engine.shortestPath(from: origin, to: nodeId, for: .thief)
        var penalty = 0.0
        if let firstHop = path.first {
            let hopDist = policeNodes.map { distance(from: firstHop, to: $0, engine: engine) }.min() ?? 1.0
            if policeSet.contains(firstHop) {
                penalty += 0.85
            } else if hopDist < 0.18 {
                penalty += (0.18 - hopDist) * 3.0
            }
            // Avoid ducking into a tight 2-edge cul-de-sac near police
            let hopDegree = engine.chapter.adjacentEdges(from: firstHop).count
            if hopDegree <= 2 && hopDist < 0.30 {
                penalty += 0.25
            }
        }
        // Check second hop too for extreme so thief routes away from chokepoints
        if extreme && path.count >= 2 {
            let secondHop = path[1]
            let secondDist = policeNodes.map { distance(from: secondHop, to: $0, engine: engine) }.min() ?? 1.0
            if policeSet.contains(secondHop) {
                penalty += 0.45
            } else if secondDist < 0.14 {
                penalty += (0.14 - secondDist) * 2.0
            }
        }
        let degreeBonus = Double(engine.chapter.adjacentEdges(from: nodeId).count) * (extreme ? 0.035 : 0.015)
        let cctvPenalty = extreme && engine.chapter.adjacentEdges(from: nodeId).filter(\.hasCCTV).count > 2 ? 0.03 : 0.0
        return destDist + degreeBonus - cctvPenalty - penalty
    }

    private func distance(from a: Int, to b: Int, engine: ChaseEngine) -> Double {
        guard let na = engine.chapter.node(id: a), let nb = engine.chapter.node(id: b) else { return 0 }
        return hypot(na.x - nb.x, na.y - nb.y)
    }

    private func isMetroPair(_ a: Int, _ b: Int, engine: ChaseEngine) -> Bool {
        let m = Set(engine.chapter.metroLoopNodeIds)
        return m.contains(a) && m.contains(b)
    }
}

// MARK: - Zero-Network Local Q Advisor

public enum LocalQAdvisor {
    /// Produces crisp Korean 1-line tactical advice strictly from `PublicObservation`.
    public static func advise(observation obs: PublicObservation, chapter: ChapterDefinition) -> QAdvice {
        if obs.role == .police {
            if obs.surroundPercent >= 80 && obs.surroundPercent < 100 {
                return QAdvice(
                    message: "포위 80% 돌파! 다른 방향 형사나 이동 검문으로 퇴로를 잠그세요!",
                    highlightedNodeId: obs.knownThiefNodeId,
                    urgency: .critical
                )
            }
            if let dispatch = obs.activeDispatch {
                let targetName = chapter.node(id: dispatch.toNodeId)?.name ?? "배차 지점"
                if dispatch.verifiedReal == false {
                    return QAdvice(
                        message: "가짜 배차 간파! \(targetName) 말고 반대편 출구를 막으세요.",
                        highlightedNodeId: obs.extractionNodeIds.first,
                        urgency: .critical
                    )
                }
                return QAdvice(
                    message: "\(targetName) 택시 배차 수신 — 함정일 수 있으니 승차 대조로 확인!",
                    highlightedNodeId: dispatch.toNodeId,
                    urgency: .warn
                )
            }
            if let pulse = obs.treasurePulseNodes.first {
                let name = chapter.node(id: pulse)?.name ?? "파장 지점"
                return QAdvice(
                    message: "\(name)에서 보물 파장 감지! 선점하면 +200만·노출 보너스.",
                    highlightedNodeId: pulse,
                    urgency: .warn
                )
            }
            if obs.brokerArrived, let exit = obs.extractionNodeIds.first {
                let name = chapter.node(id: exit)?.name ?? "탈출구"
                return QAdvice(
                    message: "브로커 차량 도착! \(name) 진입로를 봉쇄하세요.",
                    highlightedNodeId: exit,
                    urgency: .critical
                )
            }
            if let known = obs.knownThiefNodeId {
                let name = chapter.node(id: known)?.name ?? "제보 지점"
                let ageStr = obs.knownThiefAge.map { "\(Int($0))초 전" } ?? ""
                return QAdvice(
                    message: "\(name) (\(ageStr)) — 두 형사를 나눠 앞뒤 길목을 끊으세요.",
                    highlightedNodeId: known,
                    urgency: .info
                )
            }
            return QAdvice(
                message: "\(chapter.gimmick.displayName) 발동 중 · 주요 환승역을 분할 수색하세요.",
                highlightedNodeId: chapter.metroLoopNodeIds.first,
                urgency: .info
            )
        } else {
            // Thief advice
            if obs.surroundPercent >= 75 {
                return QAdvice(
                    message: "위험! 포위율 \(Int(obs.surroundPercent))% — 변장이나 지하철로 방향을 꺾으세요!",
                    highlightedNodeId: chapter.metroLoopNodeIds.first,
                    urgency: .critical
                )
            }
            if obs.brokerArrived, let exit = obs.extractionNodeIds.first {
                let name = chapter.node(id: exit)?.name ?? "탈출구"
                return QAdvice(
                    message: "지금이 기회! \(name) 브로커 차량으로 달려가세요!",
                    highlightedNodeId: exit,
                    urgency: .critical
                )
            }
            if obs.mode == .treasureRaid, let rem = obs.remainingRaidSeconds, rem <= 45 {
                return QAdvice(
                    message: "레이드 \(Int(rem))초 남음! 남은 보물 펄스를 서둘러 회수하세요.",
                    highlightedNodeId: obs.unclaimedTreasureHintNodeIds.first,
                    urgency: .critical
                )
            }
            if let dispatch = obs.activeDispatch {
                let name = chapter.node(id: dispatch.toNodeId)?.name ?? "예약 지점"
                return QAdvice(
                    message: "경찰이 \(name) 배차를 확인 중 — 예약 취소 후 반대편으로 우회하세요.",
                    highlightedNodeId: dispatch.toNodeId,
                    urgency: .warn
                )
            }
            if let hint = obs.unclaimedTreasureHintNodeIds.first {
                return QAdvice(
                    message: "레이더 열기를 따라 유물을 확보하면 +500만 원과 변장을 얻습니다.",
                    highlightedNodeId: hint,
                    urgency: .info
                )
            }
            return QAdvice(
                message: "CCTV 구간을 피하고, 택시 예약·취소로 경찰 시선을 흔드세요.",
                highlightedNodeId: obs.extractionNodeIds.first,
                urgency: .info
            )
        }
    }
}

private extension Array {
    func randomElement(using rng: inout SplitMix64) -> Element? {
        guard !isEmpty else { return nil }
        return self[rng.nextInt(in: 0..<count)]
    }
}
