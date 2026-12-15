import Foundation
import BOKKICityData
import BOKKICore

/// Strictly ZERO-CHEATING Detective AI Solver.
/// Compile-time invariant: accepts ONLY `PublicGameState` — physically cannot access `SecretMrXState`!
public enum DetectiveAISolver {

    /// Selects the optimal (or tier-calibrated) move for the active police unit strictly from `PublicGameState`.
    public static func selectMove(
        fast: FastCityGraph,
        publicState: PublicGameState,
        unitIndex: Int,
        profile: DetectiveAIProfile,
        rng: inout SeededGenerator
    ) -> PoliceMoveCommand? {
        let legal = Classic1983RuleSet.legalPoliceMoves(graph: fast.graph, state: publicState, unitIndex: unitIndex)
        guard !legal.isEmpty else { return nil }
        if legal.count == 1 { return legal[0] }

        let belief = FastBeliefState.build(fast: fast, publicState: publicState, evasionBeta: profile.evasionBeta)

        // Instant Forced Capture check when |B_t| == 1 (all tiers Lv.2+ always take guaranteed capture!)
        if profile.usesExactBelief && belief.candidates.count == 1 {
            var targetNode = -1
            belief.candidates.forEach { targetNode = $0 }
            if let killMove = legal.first(where: { $0.toNode == targetNode && $0.transport == .taxi })
                ?? legal.first(where: { $0.toNode == targetNode && $0.transport == .bus })
                ?? legal.first(where: { $0.toNode == targetNode }) {
                return killMove
            }
        }

        // Lv.6 APEX: True Joint Squad Beam Search + Belief-Space Expectimax/Minimax (strictly PublicGameState-only!)
        if profile.useApexJointBeam {
            if let apexMove = selectApexJointMove(
                fast: fast,
                publicState: publicState,
                belief: belief,
                unitIndex: unitIndex,
                profile: profile
            ) {
                return apexMove.move
            }
        }

        // Lv.3~5: Coordinate full squad targets (eliminates clumping & builds true multi-angle pincer nets)
        var plannedPositions = publicState.policeUnits.map(\.node)
        if profile.jointCoordinationPasses > 0 {
            plannedPositions = coordinateSquadTargets(
                fast: fast,
                publicState: publicState,
                belief: belief,
                profile: profile
            )
        }

        let otherPositions = plannedPositions.enumerated().compactMap { $0.offset == unitIndex ? nil : $0.element }

        // Precompute 1-hop Mr. X escape frontier mask for interception scoring (Lv.3~5)
        var otherMask = NodeBitSet256.empty
        for p in otherPositions { otherMask.insert(p) }
        let escapeRimMask: NodeBitSet256 = (profile.wCutSet > 0 && belief.candidates.count <= 35)
            ? fast.mrXReachableMask(from: belief.candidates, wallet: publicState.mrXWallet, blocked: otherMask)
            : .empty

        var scored: [(PoliceMoveCommand, Float)] = []
        scored.reserveCapacity(legal.count)

        for cmd in legal {
            let s = scoreSingleUnitMove(
                fast: fast,
                publicState: publicState,
                belief: belief,
                escapeRimMask: escapeRimMask,
                unitIndex: unitIndex,
                cmd: cmd,
                otherPolicePositions: otherPositions,
                profile: profile
            )
            scored.append((cmd, s))
        }

        // Mix only nearly equal GM choices. Leave clear winners and the shared game RNG untouched.
        if profile.level == .grandmaster && publicState.slot >= 14 && publicState.patrolVariant == nil {
            let best = scored.map(\.1).max() ?? 0
            let close = scored.filter { best - $0.1 <= 0.07 }
            var tieRNG = rng
            return pickWithTemperature(scored: close, temperature: 0.05, rng: &tieRNG)
        }
        return pickWithTemperature(scored: scored, temperature: profile.softmaxTemp, rng: &rng)
    }

    /// Compare legal first actions across the entire unmoved squad. APEX proposes
    /// one beam winner per anchor. Other levels share one coordinated formation.
    public static func selectBestFlexibleMove(
        fast: FastCityGraph,
        publicState: PublicGameState,
        movableIndices: [Int],
        profile: DetectiveAIProfile,
        rng: inout SeededGenerator
    ) -> PoliceMoveCommand? {
        guard case .policeFlexibleTurn(let remaining) = publicState.phase else { return nil }
        let ready = Set(movableIndices).intersection(remaining).sorted()
        let belief = FastBeliefState.build(fast: fast, publicState: publicState, evasionBeta: profile.evasionBeta)
        let planned = profile.jointCoordinationPasses > 0 && !profile.useApexJointBeam
            ? coordinateSquadTargets(fast: fast, publicState: publicState, belief: belief, profile: profile)
            : publicState.policeUnits.map(\.node)
        var choices: [(PoliceMoveCommand, Float)] = []
        for i in ready {
            let moves = Classic1983RuleSet.legalPoliceMoves(graph: fast.graph, state: publicState, unitIndex: i)
            guard !moves.isEmpty else { continue }
            // Check the full legal list before beam pruning or ticket penalties.
            if belief.candidates.count == 1, let kill = moves.first(where: { belief.candidates.contains($0.toNode) }) {
                return kill
            }
            if profile.useApexJointBeam, let best = selectApexJointMove(
                fast: fast, publicState: publicState, belief: belief, unitIndex: i, profile: profile
            ) {
                // Compare the complete formation across anchors, not the anchor's proximity.
                choices.append((best.move, best.score))
                continue
            }
            let others = planned.enumerated().compactMap { $0.offset == i ? nil : $0.element }
            var blocked = NodeBitSet256.empty
            for node in others { blocked.insert(node) }
            let rim = fast.mrXReachableMask(from: belief.candidates, wallet: publicState.mrXWallet, blocked: blocked)
            for move in moves {
                let score = scoreSingleUnitMove(
                    fast: fast, publicState: publicState, belief: belief, escapeRimMask: rim,
                    unitIndex: i, cmd: move, otherPolicePositions: others, profile: profile
                )
                // Prefer moves that open a blocked teammate's exit over ones that seal it.
                var next = publicState
                next.policeUnits[i].node = move.toNode
                var mobility: Float = 0
                for j in remaining where j != i {
                    if Classic1983RuleSet.legalPoliceMoves(graph: fast.graph, state: next, unitIndex: j).isEmpty {
                        mobility -= 3
                    }
                }
                choices.append((move, score + mobility))
            }
        }
        guard !choices.isEmpty else { return nil }
        return pickWithTemperature(scored: choices, temperature: profile.softmaxTemp, rng: &rng)
    }

    private static func coordinateSquadTargets(
        fast: FastCityGraph,
        publicState: PublicGameState,
        belief: FastBeliefState,
        profile: DetectiveAIProfile
    ) -> [Int] {
        var positions = publicState.policeUnits.map(\.node)
        let unitCount = publicState.policeUnits.count
        let activeUnits: [Int]
        switch publicState.phase {
        case .policeTurn(let startIdx):
            activeUnits = Array(startIdx..<unitCount)
        case .policeFlexibleTurn(let remaining):
            activeUnits = remaining
        default:
            return positions
        }

        for _ in 0..<profile.jointCoordinationPasses {
            for uIdx in activeUnits {
                let legal = Classic1983RuleSet.legalPoliceMoves(graph: fast.graph, state: publicState, unitIndex: uIdx)
                guard !legal.isEmpty else { continue }
                let others = positions.enumerated().compactMap { $0.offset == uIdx ? nil : $0.element }
                var otherMask = NodeBitSet256.empty
                for p in others { otherMask.insert(p) }
                let rim = (profile.wCutSet > 0 && belief.candidates.count <= 35)
                    ? fast.mrXReachableMask(from: belief.candidates, wallet: publicState.mrXWallet, blocked: otherMask)
                    : .empty

                var bestNode = positions[uIdx]
                var bestScore: Float = -1e9
                for cmd in legal where !otherMask.contains(cmd.toNode) {
                    let s = scoreSingleUnitMove(
                        fast: fast,
                        publicState: publicState,
                        belief: belief,
                        escapeRimMask: rim,
                        unitIndex: uIdx,
                        cmd: cmd,
                        otherPolicePositions: others,
                        profile: profile
                    )
                    if s > bestScore {
                        bestScore = s
                        bestNode = cmd.toNode
                    }
                }
                positions[uIdx] = bestNode
            }
        }
        return positions
    }

    /// Linear-gradient encirclement scoring: closing distance NEVER stalls at long range!
    private static func scoreSingleUnitMove(
        fast: FastCityGraph,
        publicState: PublicGameState,
        belief: FastBeliefState,
        escapeRimMask: NodeBitSet256,
        unitIndex: Int,
        cmd: PoliceMoveCommand,
        otherPolicePositions: [Int],
        profile: DetectiveAIProfile
    ) -> Float {
        let unit = publicState.policeUnits[unitIndex]
        let fromNode = unit.node
        let toNode = cmd.toNode
        let allPositions = otherPolicePositions + [toNode]

        // 0. Never waste Subway on a 1-hop Taxi overlap when Taxi/Bus is available!
        if profile.avoidRedundantSubway && cmd.transport == .subway && fast.isRedundantSubwayOverlap(from: fromNode, to: toNode) {
            if (unit.role == .bobby) || (unit.wallet.taxi > 0 && (unit.wallet.taxi > 2 || (publicState.slot < 14 && unit.wallet.subway <= 1))) {
                return -25.0
            }
        }

        // 1. Direct Capture Probability + Exact O(1) Mutual-Information EIG
        let pCap: Float = profile.usesExactBelief ? belief.posterior[toNode] : 0
        let eig: Float
        if profile.usesExactBelief && profile.wEIG > 0 && pCap > 1e-6 {
            let q = max(0, 1.0 - pCap)
            let hc = -pCap * log2(pCap)
            let hq = q > 1e-6 ? (-q * log2(q)) : 0
            eig = hc + hq
        } else {
            eig = 0
        }

        // 2. Linear Distance Gradient (fixes long-range hub camping!)
        // Every 1 hop closer to the belief mass yields a strong, consistent positive gradient.
        var distScore: Float = 0
        var minDistToBelief: Int = 99
        if profile.usesExactBelief && !belief.candidates.isEmpty {
            var expectedUnitDist: Float = 0
            var expectedTeamMinDist: Float = 0
            var expectedSecondDist: Float = 0
            var coveredWithin1Hop: Float = 0

            belief.candidates.forEach { cand in
                let prob = belief.posterior[cand]
                let dUnit = fast.policeDistance(toNode, cand)
                if dUnit < minDistToBelief { minDistToBelief = dUnit }
                let (dTeam1, dTeam2) = fast.twoClosestPoliceDistances(from: cand, to: allPositions)
                expectedUnitDist += prob * Float(dUnit)
                expectedTeamMinDist += prob * Float(dTeam1)
                expectedSecondDist += prob * Float(dTeam2)
                if dUnit <= 1 { coveredWithin1Hop += prob }
            }
            // Team min + second-closest distance drives multi-angle encirclement nets; unit dist keeps far units sprinting in!
            distScore = -(0.45 * expectedUnitDist + 0.40 * expectedTeamMinDist + 0.15 * expectedSecondDist)
                + coveredWithin1Hop * 1.1
        } else {
            // Lv.1 Rookie: chases only lastRevealedNode (blind to non-reveal ticket narrowing)
            let anchor = publicState.lastRevealedNode ?? 1
            let d = fast.policeDistance(toNode, anchor)
            minDistToBelief = d
            distScore = -Float(d)
        }

        // 3. Scoped Hub Control (ONLY reward hubs within 2 hops of belief — never camp distant hubs!)
        let hubVal: Float = (minDistToBelief <= 2) ? fast.hubScore[toNode] : 0.0
        var pursuit: Float = 0
        if profile.usesExactBelief {
            if belief.candidates.count == 1, minDistToBelief >= 5 {
                belief.candidates.forEach { target in
                    let before = fast.policeDistance(fromNode, target)
                    if before >= 5 && minDistToBelief > before { pursuit -= 1.5 }
                }
            }
            if minDistToBelief >= 4 {
                let history = publicState.policeVisitHistory
                if history.dropLast().last?[unitIndex] == toNode { pursuit -= 1.4 }
                else if history.dropLast(2).last?[unitIndex] == toNode { pursuit -= 0.7 }
            }
            // BLACK only signals a possibility. Weight onward corridor exits by public mass.
            if publicState.travelLog.last?.publicTicket == .black {
                let repeated = publicState.travelLog.dropLast().last?.publicTicket == .black
                let possible = belief.candidates.intersection(fast.corridorMask)
                possible.forEach { origin in
                    // After two passes, guard potential landing sites even if K has no passes left.
                    var exits = NodeBitSet256.empty
                    if publicState.mrXWallet.black > 0 { exits = fast.neighborsMask(of: origin, via: .corridor) }
                    if repeated { exits.insert(origin) }
                    var best: Float = 0
                    exits.forEach { exit in
                        let d = fast.policeDistance(toNode, exit)
                        if d < fast.minPoliceDistance(from: exit, to: otherPolicePositions) {
                            best = max(best, d == 0 ? 1 : (d == 1 ? 0.7 : (d == 2 ? 0.3 : 0)))
                        }
                    }
                    pursuit += (repeated ? 12 : 6) * belief.posterior[origin] * best
                }
            }
        }

        // 4. Dynamic Cut-Set & Escape-Rim Interception (Lv.3~5)
        var cutVal: Float = 0
        if profile.wCutSet > 0 && !belief.candidates.isEmpty && belief.candidates.count <= 35 {
            // Reward stepping directly onto Mr. X's 1-hop escape rim OR covering many belief candidates from 1 hop away!
            if escapeRimMask.contains(toNode) {
                cutVal += 0.65
            }
            var threatCover = fast.neighborsMask(of: toNode, viaTicket: .taxi)
                .union(fast.neighborsMask(of: toNode, viaTicket: .bus))
            if publicState.permitsSubway(for: unit) {
                threatCover = threatCover.union(fast.neighborsMask(of: toNode, viaTicket: .subway))
            }
            var nextTurnCaptureMass: Float = 0
            var trappedEscapeNodes = 0
            belief.candidates.forEach { cand in
                if threatCover.contains(cand) {
                    nextTurnCaptureMass += belief.posterior[cand]
                }
            }
            // Count how many escape-rim nodes this detective can immediately strike next turn
            let struckRim = threatCover.intersection(escapeRimMask)
            trappedEscapeNodes = struckRim.count
            cutVal += nextTurnCaptureMass * 1.35 + Float(trappedEscapeNodes) / Float(max(1, escapeRimMask.count)) * 0.90

            // Lv.5: True 2-Ply Adversarial Survival Check when |B_t| <= 18
            // Checks how many legal Mr. X escape nodes survive after our squad places `toNode`!
            if profile.lookaheadDepth >= 2 {
                var blocked = NodeBitSet256.empty
                for p in otherPolicePositions { blocked.insert(p) }
                let remBefore = belief.candidates.subtracting(blocked)
                let fBefore = fast.mrXReachableMask(from: remBefore, wallet: publicState.mrXWallet, blocked: blocked).count
                blocked.insert(toNode)
                let remAfter = belief.candidates.subtracting(blocked)
                let fAfterMask = fast.mrXReachableMask(from: remAfter, wallet: publicState.mrXWallet, blocked: blocked)
                let fAfter = fAfterMask.count
                let ratio = Float(max(0, fBefore - fAfter)) / Float(max(1, fBefore))
                cutVal += ratio * 1.45

                // Forced Mate-in-2 Bonus: if every single node in `fAfterMask` is within 1 hop of our squad next turn!
                if remAfter.isEmpty {
                    cutVal += 12.0 // Immediate squad-level forced capture!
                } else if (profile.level == .grandmaster || profile.level == .apex) && fAfter <= 12 && fAfter > 0 {
                    var squadStrike = NodeBitSet256.empty
                    for p in allPositions {
                        squadStrike = squadStrike.union(fast.neighborsMask(of: p, viaTicket: .taxi))
                            .union(fast.neighborsMask(of: p, viaTicket: .bus))
                    }
                    let unguardedEscapes = fAfterMask.subtracting(squadStrike).count
                    if unguardedEscapes == 0 {
                        cutVal += 4.5 // Every possible next-turn Mr. X exit is covered by a 1-hop police strike!
                    } else {
                        cutVal += Float(fAfter - unguardedEscapes) / Float(fAfter) * 1.6
                    }
                }
            }
        }

        // 5. Anti-Clumping (relaxes smoothly when |B_t| <= 6 so squad can converge for the kill!)
        var clumpPenalty: Float = 0
        if profile.wClump > 0 {
            let tightRelax = max(Float(0), 1.0 - Float(belief.candidates.count) / 6.0)
            let scale = 1.0 - tightRelax
            for other in otherPolicePositions {
                let d = fast.policeDistance(toNode, other)
                if d == 1 { clumpPenalty += 0.85 * scale }
                else if d == 2 { clumpPenalty += 0.25 * scale }
            }
        }

        // 6. Ticket Conservation Law + Hard Taxi-Only Stranding Veto (0 cost for infinite Bobbies!)
        var ticketPenalty: Float = 0
        if unit.role == .detective {
            var nextWallet = unit.wallet
            let ticket: TicketType = (cmd.transport == .taxi) ? .taxi : (cmd.transport == .bus ? .bus : .subway)
            _ = nextWallet.spend(ticket)

            // Hard veto if destination has 0 legal exits next turn (except guaranteed capture)
            let nextExits =
                (nextWallet.taxi > 0 ? fast.neighborsMask(of: toNode, via: .taxi).count : 0) +
                (nextWallet.bus > 0 ? fast.neighborsMask(of: toNode, via: .bus).count : 0) +
                (nextWallet.subway > 0 ? fast.neighborsMask(of: toNode, via: .subway).count : 0)
            if nextExits == 0 && pCap < 0.85 {
                return profile.hardStuckVeto ? -50.0 : -2.0
            }
            // Protect against walking onto one of the 11 taxi-only stations with 0 taxis left (covered above) or 1 taxi left
            if fast.taxiOnlyMask.contains(toNode) && nextWallet.taxi <= 1 && pCap < 0.40 {
                ticketPenalty += profile.hardStuckVeto ? 2.8 : 0.2
            }

            // Preserve at least one usable way out when a wallet is nearly exhausted.
            if publicState.slot < publicState.maxSlots && pCap < 0.4 &&
                (nextWallet.taxi == 0 || nextWallet.bus == 0) {
                var exits = NodeBitSet256.empty
                if nextWallet.taxi > 0 { exits = exits.union(fast.neighborsMask(of: toNode, via: .taxi)) }
                if nextWallet.bus > 0 { exits = exits.union(fast.neighborsMask(of: toNode, via: .bus)) }
                if nextWallet.subway > 0 { exits = exits.union(fast.neighborsMask(of: toNode, via: .subway)) }
                for other in otherPolicePositions { exits.remove(other) }
                if exits.count < 2 { ticketPenalty += exits.isEmpty ? 5 : 1 }
            }

            // Balanced ticket costs calibrated against linear 1-hop distance = ~1.3 points:
            // - Taxi: cheap default; conserve slightly when low
            // - Bus: worth using to conserve Taxi or close >=1 hop
            // - Subway: worth using when closing >=2 hops or striking near belief (not for 1-hop hops!)
            let remSlots = max(1, publicState.maxSlots - publicState.slot)
            switch cmd.transport {
            case .taxi:
                let taxiScarcity: Float = (unit.wallet.taxi <= 3 && remSlots > 6) ? 0.55 : 0.05
                ticketPenalty += taxiScarcity
            case .bus:
                let busScarcity: Float = (unit.wallet.bus <= 2 && remSlots > 6) ? 0.45 : 0.14
                ticketPenalty += busScarcity
            case .subway:
                let feedBoost: Float = (publicState.mrXWallet.subway <= 1) ? 0.45 : 0.18
                let subScarcity: Float = 0.55 + 0.55 / Float(max(1, unit.wallet.subway))
                let earlyMult: Float = (publicState.slot < 6 && minDistToBelief > 3) ? profile.earlySubwayMultiplier : 1.0
                ticketPenalty += (subScarcity + feedBoost) * earlyMult
            case .corridor:
                ticketPenalty += 99
            }
        }

        // Anti-oscillation: small penalty if stepping right back onto the node we occupied 1 round ago while far from Mr. X
        var revisitPenalty: Float = 0
        if publicState.policeVisitHistory.count >= 2 && minDistToBelief >= 2 {
            let prevRoundNodes = publicState.policeVisitHistory[publicState.policeVisitHistory.count - 2]
            if unitIndex < prevRoundNodes.count && prevRoundNodes[unitIndex] == toNode {
                revisitPenalty = 0.45
            }
        }

        let forcedBonus: Float = (belief.candidates.count == 1 && belief.candidates.contains(toNode)) ? 120.0 : 0.0

        return forcedBonus + 0.35 * pursuit
            - surfaceReserveCost(cmd, fast: fast, state: publicState)
            - subwayReserveCost(cmd, state: publicState, probability: pCap, fast: fast, belief: belief)
            + profile.wCapture * pCap
            + profile.wEIG * eig
            + profile.wProximity * distScore
            + profile.wHub * hubVal
            + profile.wCutSet * cutVal
            - profile.wClump * clumpPenalty
            - profile.wTicket * ticketPenalty
            - revisitPenalty
    }

    /// Prefer the less depleted wallet entry only for a legal, same-destination substitute.
    static func surfaceReserveCost(_ cmd: PoliceMoveCommand, fast: FastCityGraph, state: PublicGameState) -> Float {
        let unit = state.policeUnits[cmd.unitIndex]
        guard unit.role == .detective, state.slot < state.maxSlots else { return 0 }
        let wallet = unit.wallet
        let cost: Float
        switch cmd.transport {
        case .taxi where wallet.taxi <= 2: cost = wallet.taxi == 1 ? 2.4 : 1.2
        case .bus where wallet.bus == 1: cost = 1.6
        default: return 0
        }
        let alternatives = Classic1983RuleSet.legalPoliceMoves(graph: fast.graph, state: state, unitIndex: cmd.unitIndex)
        return alternatives.contains { other in
            guard other.toNode == cmd.toNode else { return false }
            switch other.transport {
            case .taxi: return cmd.transport != .taxi && wallet.taxi > 2
            case .bus: return cmd.transport != .bus && wallet.bus > 1
            case .subway: return wallet.subway > 1 || (state.slot >= 14 && wallet.subway > 0)
            default: return false
            }
        } ? cost : 0
    }

    /// Keep a late interception available. A forced move or certain arrest still takes priority.
    static func subwayReserveCost(_ cmd: PoliceMoveCommand, state: PublicGameState, probability: Float, fast: FastCityGraph? = nil, belief: FastBeliefState? = nil) -> Float {
        guard cmd.transport == .subway, state.slot <= 13, probability < 0.5 else { return 0 }
        let unit = state.policeUnits[cmd.unitIndex]
        guard unit.role == .detective else { return 0 }
        let previous = state.policeVisitHistory.dropLast().last
        let reversal = previous?[cmd.unitIndex] == cmd.toNode
        let scarcity: Float = unit.wallet.subway <= 1 ? (state.slot <= 6 ? 6 : 2) : 0
        var backtrack: Float = reversal ? 2.5 : 0
        if reversal, let fast, let belief, belief.candidates.count == 1,
           let target = state.travelLog.last?.revealedNode, belief.candidates.contains(target) {
            // A single edge saves at most one hop from here. Compare the best legal surface alternative.
            let surface = Classic1983RuleSet.legalPoliceMoves(graph: fast.graph, state: state, unitIndex: cmd.unitIndex)
                .filter { $0.transport == .taxi || $0.transport == .bus }
                .map { fast.policeDistance($0.toNode, target) }.min()
            if let surface, surface > fast.policeDistance(unit.node, target),
               surface >= fast.policeDistance(cmd.toNode, target) + 2 {
                backtrack *= 0.30
            }
        }
        return (scarcity + backtrack) * (1 - 2 * probability)
    }

    internal static func pickWithTemperature<T>(
        scored: [(T, Float)],
        temperature: Float,
        rng: inout SeededGenerator
    ) -> T {
        if temperature <= 0.001 || scored.count == 1 {
            return scored.max(by: { $0.1 < $1.1 })!.0
        }
        let maxS = scored.map(\.1).max() ?? 0
        var weights: [Double] = []
        weights.reserveCapacity(scored.count)
        var sum: Double = 0
        for (_, s) in scored {
            let scaled = Double(max(-20.0, (s - maxS) / temperature))
            let w = exp(scaled)
            weights.append(w)
            sum += w
        }
        let u = Double(rng.next() % 1_000_000) / 1_000_000.0 * sum
        var acc: Double = 0
        for (idx, w) in weights.enumerated() {
            acc += w
            if acc >= u { return scored[idx].0 }
        }
        return scored.max(by: { $0.1 < $1.1 })!.0
    }

    // MARK: - Lv.6 APEX: Joint Squad Beam Search + Belief-Space Expectimax/Minimax (100% Zero-Cheating!)

    private struct ApexBeamBranch {
        var positions: [Int]
        var firstUnitMove: PoliceMoveCommand?
        var ticketPenaltyAcc: Float
        var heuristicAcc: Float
    }

    private static func selectApexJointMove(
        fast: FastCityGraph,
        publicState: PublicGameState,
        belief: FastBeliefState,
        unitIndex: Int,
        profile: DetectiveAIProfile
    ) -> (move: PoliceMoveCommand, score: Float)? {
        let unitCount = publicState.policeUnits.count
        var activeUnits: [Int]
        switch publicState.phase {
        case .policeTurn(let startIdx):
            activeUnits = Array(startIdx..<unitCount)
        case .policeFlexibleTurn(let remaining):
            activeUnits = remaining
        default:
            activeUnits = [unitIndex]
        }
        // Always anchor `unitIndex` at index 0 so every beam branch records its concrete move!
        if let pos = activeUnits.firstIndex(of: unitIndex) {
            activeUnits.remove(at: pos)
        }
        activeUnits.insert(unitIndex, at: 0)

        let basePositions = publicState.policeUnits.map(\.node)
        var baseMask = NodeBitSet256.empty
        for p in basePositions { baseMask.insert(p) }
        let baseRim: NodeBitSet256 = (belief.candidates.count <= 40)
            ? fast.mrXReachableMask(from: belief.candidates, wallet: publicState.mrXWallet, blocked: baseMask)
            : .empty

        // Pre-rank top 6 legal moves per active unit (pruning redundant subway overlaps & hard dead-ends)
        let perUnitTopK = 6
        var unitCandidates: [[(PoliceMoveCommand, Float, Float)]] = [] // (cmd, singleScore, ticketCost)
        unitCandidates.reserveCapacity(activeUnits.count)

        for uIdx in activeUnits {
            let legal = Classic1983RuleSet.legalPoliceMoves(graph: fast.graph, state: publicState, unitIndex: uIdx)
            guard !legal.isEmpty else {
                unitCandidates.append([])
                continue
            }
            let others = basePositions.enumerated().compactMap { $0.offset == uIdx ? nil : $0.element }
            var ranked: [(PoliceMoveCommand, Float, Float)] = []
            ranked.reserveCapacity(legal.count)
            let unit = publicState.policeUnits[uIdx]
            for cmd in legal {
                let s = scoreSingleUnitMove(
                    fast: fast,
                    publicState: publicState,
                    belief: belief,
                    escapeRimMask: baseRim,
                    unitIndex: uIdx,
                    cmd: cmd,
                    otherPolicePositions: others,
                    profile: profile
                )
                let tkCost = surfaceReserveCost(cmd, fast: fast, state: publicState)
                    + apexTicketCost(unit: unit, cmd: cmd, publicState: publicState)
                    + subwayReserveCost(cmd, state: publicState, probability: belief.posterior[cmd.toNode], fast: fast, belief: belief)
                ranked.append((cmd, s, tkCost))
            }
            ranked.sort { $0.1 > $1.1 }
            // Keep at most 1 best transport per destination (preferring lower ticket cost if scores tie)
            var dedup: [(PoliceMoveCommand, Float, Float)] = []
            var seenDest = Set<Int>()
            for item in ranked {
                if seenDest.insert(item.0.toNode).inserted {
                    dedup.append(item)
                    if dedup.count >= perUnitTopK { break }
                }
            }
            unitCandidates.append(dedup)
        }

        guard let firstUnitMoves = unitCandidates.first, !firstUnitMoves.isEmpty else { return nil }
        if firstUnitMoves.count == 1, case .policeTurn = publicState.phase { return (firstUnitMoves[0].0, 0) }

        // Expand joint squad formations via Beam Search (beamWidth = 14)
        let beamWidth = 14
        var beam: [ApexBeamBranch] = [
            ApexBeamBranch(positions: basePositions, firstUnitMove: nil, ticketPenaltyAcc: 0, heuristicAcc: 0)
        ]

        for (stepIdx, uIdx) in activeUnits.enumerated() {
            let candidates = unitCandidates[stepIdx]
            if candidates.isEmpty { continue }
            var nextBeam: [ApexBeamBranch] = []
            nextBeam.reserveCapacity(beam.count * candidates.count)

            for branch in beam {
                for (cmd, singleScore, tkCost) in candidates {
                    // Enforce non-overlapping joint squad occupancy (two police can never share a node!)
                    var conflict = false
                    for (j, p) in branch.positions.enumerated() where j != uIdx {
                        if p == cmd.toNode { conflict = true; break }
                    }
                    if conflict { continue }

                    var nextPos = branch.positions
                    nextPos[uIdx] = cmd.toNode
                    // Slight pairwise synergy adjustment to discourage clumping early during beam expansion
                    var pairAdj: Float = 0
                    if belief.candidates.count > 6 {
                        for prevStep in 0..<stepIdx {
                            let prevU = activeUnits[prevStep]
                            let d = fast.policeDistance(cmd.toNode, nextPos[prevU])
                            if d == 1 { pairAdj -= 0.7 }
                            else if d == 2 { pairAdj -= 0.2 }
                        }
                    }
                    nextBeam.append(ApexBeamBranch(
                        positions: nextPos,
                        firstUnitMove: stepIdx == 0 ? cmd : branch.firstUnitMove,
                        ticketPenaltyAcc: branch.ticketPenaltyAcc + tkCost,
                        heuristicAcc: branch.heuristicAcc + singleScore + pairAdj
                    ))
                }
            }

            if nextBeam.isEmpty { break }
            nextBeam.sort { $0.heuristicAcc > $1.heuristicAcc }
            // Keep top unique formations
            var trimmed: [ApexBeamBranch] = []
            trimmed.reserveCapacity(beamWidth)
            var seenFormations = Set<[Int]>()
            for br in nextBeam {
                if seenFormations.insert(br.positions).inserted {
                    trimmed.append(br)
                    if trimmed.count >= beamWidth { break }
                }
            }
            beam = trimmed
        }

        // Final Belief-Space Expectimax + Minimax Worst-Case Evaluation on every complete joint formation!
        var bestMove = firstUnitMoves[0].0
        var bestJointScore: Float = -1e9
        for branch in beam {
            guard let firstMove = branch.firstUnitMove else { continue }
            let jointScore = evaluateApexJointFormation(
                fast: fast,
                publicState: publicState,
                belief: belief,
                formation: branch.positions,
                ticketPenaltyAcc: branch.ticketPenaltyAcc
            )
            if jointScore > bestJointScore {
                bestJointScore = jointScore
                bestMove = firstMove
            }
        }
        return (bestMove, bestJointScore)
    }

    /// Evaluates an entire police squad formation `[p0, p1, ...]` strictly inside PUBLIC belief space.
    /// Zero cheating: uses ONLY `belief` (derived from `PublicGameState`) and `publicState.mrXWallet`.
    private static func evaluateApexJointFormation(
        fast: FastCityGraph,
        publicState: PublicGameState,
        belief: FastBeliefState,
        formation: [Int],
        ticketPenaltyAcc: Float
    ) -> Float {
        var formationMask = NodeBitSet256.empty
        var directCaptureProb: Float = 0
        for p in formation {
            formationMask.insert(p)
            directCaptureProb += belief.posterior[p]
        }

        let remB = belief.candidates.subtracting(formationMask)
        // 1. Mathematical Quantum Wipeout (100% guaranteed arrest this round!)
        if remB.isEmpty {
            return 1200.0 - ticketPenaltyAcc
        }

        // 2. Public-Wallet Expectimax + Minimax over Phantom K's next possible ticket (honoring dynamic `publicState.revealSlots`!)
        let mrXWallet = publicState.mrXWallet
        let nextSlot = publicState.slot + 1
        let isNextReveal = publicState.revealSlots.contains(nextSlot)

        let ticketWeights: [(TicketType, Float)] = [
            (.taxi, mrXWallet.taxi > 0 ? 0.44 : 0),
            (.bus, mrXWallet.bus > 0 ? 0.28 : 0),
            (.subway, mrXWallet.subway > 0 ? 0.16 : 0),
            (.black, mrXWallet.black > 0 ? (isNextReveal ? 0.04 : 0.12) : 0)
        ]
        var weightSum: Float = 0
        var expectedLogFrontier: Float = 0
        var worstFrontier: Int = 0
        var unionEscapes = NodeBitSet256.empty

        for (ticket, w) in ticketWeights where w > 0 {
            var nextMask = NodeBitSet256.empty
            remB.forEach { u in
                nextMask = nextMask.union(fast.neighborsMask(of: u, viaTicket: ticket))
            }
            nextMask = nextMask.subtracting(formationMask)
            let cnt = nextMask.count
            weightSum += w
            expectedLogFrontier += w * log2(Float(max(1, cnt + 1)))
            if cnt > worstFrontier { worstFrontier = cnt }
            unionEscapes = unionEscapes.union(nextMask)
        }
        if weightSum > 0 { expectedLogFrontier /= weightSum }

        // If Mr. X has 0 legal next-turn escapes from EVERY surviving belief node -> Forced Surround Victory!
        if unionEscapes.isEmpty {
            return 850.0 + directCaptureProb * 40.0 - ticketPenaltyAcc
        }

        // 3. Joint 1-Hop Strike Net over `unionEscapes` (verifies TRUE Forced Mate-in-2 without Double-Move or single-unit conflict! `ISSUE-016`)
        var squadStrikeMask = NodeBitSet256.empty
        var unitStrikeMasks: [NodeBitSet256] = []
        unitStrikeMasks.reserveCapacity(formation.count)
        for (idx, p) in formation.enumerated() {
            let unit = publicState.policeUnits[idx]
            var uMask = NodeBitSet256.empty
            if unit.role == .bobby || unit.wallet.taxi > 0 {
                uMask = uMask.union(fast.neighborsMask(of: p, via: .taxi))
            }
            if unit.role == .bobby || unit.wallet.bus > 0 {
                uMask = uMask.union(fast.neighborsMask(of: p, via: .bus))
            }
            if publicState.permitsSubway(for: unit) {
                uMask = uMask.union(fast.neighborsMask(of: p, via: .subway))
            }
            unitStrikeMasks.append(uMask)
            squadStrikeMask = squadStrikeMask.union(uMask)
        }
        let unguardedMask = unionEscapes.subtracting(squadStrikeMask)
        let unguardedCount = unguardedMask.count
        let escapeCount = unionEscapes.count
        let coverRatio = Float(escapeCount - unguardedCount) / Float(max(1, escapeCount))

        // True Forced Mate-in-2 holds ONLY when:
        // - Phantom K has ZERO Express 2X remaining (cannot 2-hop out of the 1-hop strike net!), AND
        // - Either next turn is a Reveal turn (single revealed target covered by any unit), OR
        //   every escape node can be simultaneously assigned to a DISTINCT police unit (bipartite matching)!
        let canDoubleMoveEscape = (mrXWallet.doubleMove > 0) && (publicState.slot <= publicState.maxSlots - 2)
        var isProvenForcedMate2 = false
        if !canDoubleMoveEscape && unguardedCount == 0 && remB.count <= 22 {
            if isNextReveal {
                isProvenForcedMate2 = true
            } else if escapeCount <= formation.count {
                var escapeList: [Int] = []
                escapeList.reserveCapacity(escapeCount)
                unionEscapes.forEach { escapeList.append($0) }
                isProvenForcedMate2 = hasDistinctUnitStrikeMatching(escapeNodes: escapeList, unitStrikeMasks: unitStrikeMasks)
            }
        }

        var mate2Bonus: Float = 0
        if isProvenForcedMate2 {
            mate2Bonus = 65.0
        } else if remB.count <= 28 {
            mate2Bonus = coverRatio * 14.0 - Float(unguardedCount) * 0.45
        }

        // 4. Multi-Angle Triangular Encirclement over BOTH Surviving Belief (`remB`) AND Next-Turn Escape Frontier (`unionEscapes`)!
        // Predictive Interception: cut off where Phantom K WILL BE next turn, not just where he WAS!
        var remMass: Float = 0
        var sumD1: Float = 0
        var sumD2: Float = 0
        var sumD3: Float = 0
        var within1HopMass: Float = 0
        var hubControl: Float = 0

        remB.forEach { cand in
            let p = belief.posterior[cand]
            remMass += p
            var d1 = 99, d2 = 99, d3 = 99
            for pol in formation {
                let d = fast.policeDistance(pol, cand)
                if d < d1 { d3 = d2; d2 = d1; d1 = d }
                else if d < d2 { d3 = d2; d2 = d }
                else if d < d3 { d3 = d }
            }
            sumD1 += p * Float(d1)
            sumD2 += p * Float(min(d2, 8))
            sumD3 += p * Float(min(d3, 10))
            if d1 <= 1 { within1HopMass += p }
        }
        if remMass > 1e-6 {
            sumD1 /= remMass
            sumD2 /= remMass
            sumD3 /= remMass
            within1HopMass /= remMass
        }

        // Predictive frontier pincer score over `unionEscapes` (anticipates Phantom K's escape hubs & corridors!)
        var frontierD1Sum: Float = 0
        var frontierD2Sum: Float = 0
        var frontierDoubleStrike: Float = 0
        var fCount: Float = 0
        if escapeCount <= 48 {
            unionEscapes.forEach { esc in
                var d1 = 99, d2 = 99
                for pol in formation {
                    let d = fast.policeDistance(pol, esc)
                    if d < d1 { d2 = d1; d1 = d }
                    else if d < d2 { d2 = d }
                }
                let hubW: Float = 1.0 + fast.hubScore[esc] * 0.65
                frontierD1Sum += Float(d1) * hubW
                frontierD2Sum += Float(min(d2, 8)) * hubW
                if d1 <= 1 && d2 <= 2 { frontierDoubleStrike += hubW }
                fCount += hubW
            }
            if fCount > 1e-6 {
                frontierD1Sum /= fCount
                frontierD2Sum /= fCount
                frontierDoubleStrike /= fCount
            }
        }

        // Hub control bonus only for detectives actively positioned near the belief cloud
        for pol in formation {
            var nearest = 99
            remB.forEach { cand in
                let d = fast.policeDistance(pol, cand)
                if d < nearest { nearest = d }
            }
            if nearest <= 2 { hubControl += fast.hubScore[pol] }
        }

        // 5. Anti-Clumping (relaxes naturally when |remB| <= 6 so squad collapses for the kill)
        var clump: Float = 0
        if remB.count > 6 {
            for i in 0..<formation.count {
                for j in (i + 1)..<formation.count {
                    let d = fast.policeDistance(formation[i], formation[j])
                    if d == 1 { clump += 1.25 }
                    else if d == 2 { clump += 0.35 }
                }
            }
        }

        // 6. Upcoming Reveal Horizon Bonus: pre-tighten around belief hubs right before Reveal Slots!
        let revealBonus: Float = isNextReveal ? (within1HopMass * 5.0 + coverRatio * 4.5 + frontierDoubleStrike * 3.0) : 0

        return mate2Bonus
            + directCaptureProb * 48.0
            + within1HopMass * 6.5
            + coverRatio * 6.2
            + frontierDoubleStrike * 4.5
            - (sumD1 * 3.6 + sumD2 * 2.1 + sumD3 * 0.9)
            - (frontierD1Sum * 2.6 + frontierD2Sum * 1.4)
            - expectedLogFrontier * 3.2
            - log2(Float(max(1, worstFrontier + 1))) * 1.9
            + hubControl * 1.25
            + revealBonus
            - clump
            - ticketPenaltyAcc
    }

    private static func apexTicketCost(unit: PoliceUnit, cmd: PoliceMoveCommand, publicState: PublicGameState) -> Float {
        guard unit.role == .detective else { return 0 }
        let remSlots = max(1, publicState.maxSlots - publicState.slot)
        switch cmd.transport {
        case .taxi:
            return (unit.wallet.taxi <= 3 && remSlots > 6) ? 0.9 : 0.08
        case .bus:
            return (unit.wallet.bus <= 2 && remSlots > 6) ? 0.75 : 0.22
        case .subway:
            let feed: Float = (publicState.mrXWallet.subway <= 1) ? 0.95 : 0.35
            return feed + 0.85 + 0.7 / Float(max(1, unit.wallet.subway))
        case .corridor:
            return 99.0
        }
    }

    /// Exact bipartite matching check (`ISSUE-016`): verifies every target node in `escapeNodes` can be
    /// simultaneously covered by a DISTINCT police unit (prevents claiming "Forced Mate" when one detective must be in two places!).
    private static func hasDistinctUnitStrikeMatching(
        escapeNodes: [Int],
        unitStrikeMasks: [NodeBitSet256]
    ) -> Bool {
        let m = escapeNodes.count
        let n = unitStrikeMasks.count
        guard m <= n else { return false }
        var matchUnitForEscape = Array(repeating: -1, count: m)

        func dfs(_ u: Int, _ visited: inout [Bool]) -> Bool {
            for eIdx in 0..<m where !visited[eIdx] {
                if unitStrikeMasks[u].contains(escapeNodes[eIdx]) {
                    visited[eIdx] = true
                    if matchUnitForEscape[eIdx] == -1 || dfs(matchUnitForEscape[eIdx], &visited) {
                        matchUnitForEscape[eIdx] = u
                        return true
                    }
                }
            }
            return false
        }

        var matched = 0
        for u in 0..<n {
            var visited = Array(repeating: false, count: m)
            if dfs(u, &visited) {
                matched += 1
                if matched == m { return true }
            }
        }
        return matched == m
    }
}
