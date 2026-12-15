import Foundation
import BOKKICityData
import BOKKICore

/// 5-Tier Strategic Mr. X AI Solver (`FullGameState` + Simulated Detectives' Public `FastBeliefState`).
/// Prevents all classic Mr. X blunders: early 2x burn, pre-reveal Black waste, perimeter traps,
/// and deterministic exploitability (Lv.5 Restricted Nash mixing).
public enum MrXAISolver {

    public static func selectMove(
        fast: FastCityGraph,
        state: FullGameState,
        profile: MrXAIProfile,
        rng: inout SeededGenerator
    ) -> MrXMoveCommand? {
        let legal = Classic1983RuleSet.legalMrXMoves(graph: fast.graph, state: state)
        guard !legal.isEmpty else { return nil }
        if legal.count == 1 { return legal[0] }

        let policeNodes = state.pub.policeUnits.map(\.node)
        var occupiedMask = NodeBitSet256.empty
        for p in policeNodes { occupiedMask.insert(p) }

        let baseBelief: FastBeliefState? = profile.simulatesPublicBelief
            ? FastBeliefState.build(fast: fast, publicState: state.pub, evasionBeta: profile.hmmBeta)
            : nil

        let prevNode2 = state.secret.trajectory.count >= 2 ? state.secret.trajectory[state.secret.trajectory.count - 2].toNode : -1
        let nextSlot = state.pub.slot + 1
        let isNextSlotReveal = state.pub.revealSlots.contains(nextSlot)

        // Separate single-step moves vs atomic 2x activations
        let singleMoves = legal.filter { !$0.activateDoubleMove }
        let doubleMoves = legal.filter { $0.activateDoubleMove }

        // Check if ALL single-step moves leave Mr. X immediately threatened (adjacent to a police unit that can reach him)
        let allSinglesThreatened = singleMoves.allSatisfy { mv in
            countImmediatePoliceThreats(fast: fast, publicState: state.pub, node: mv.toNode) >= 1
        }
        let bestSingleThreatCount = singleMoves.map {
            countImmediatePoliceThreats(fast: fast, publicState: state.pub, node: $0.toNode)
        }.min() ?? 99

        var scored: [(MrXMoveCommand, Float)] = []
        scored.reserveCapacity(legal.count)

        // 1. Score all single-step moves
        for mv in singleMoves {
            let s = scoreSingleStep(
                fast: fast,
                state: state,
                move: mv,
                nextSlot: nextSlot,
                isReveal: isNextSlotReveal,
                baseBelief: baseBelief,
                policeNodes: policeNodes,
                occupiedMask: occupiedMask,
                prevNode2: prevNode2,
                profile: profile,
                isPartOfDoubleSecondStep: state.pub.phase == .mrXDoubleMoveSecondStep
            )
            scored.append((mv, s))
        }

        // 2. Score gated Double-Move (`2x`) activations by evaluating best atomic (Step1 -> Step2) pair
        if !doubleMoves.isEmpty && state.pub.phase == .mrXTurn {
            let emergency = allSinglesThreatened || (bestSingleThreatCount >= 2)

            for dm1 in doubleMoves {
                // Early 2x hard lock (prevents burning both 2x tokens by Turn 4!)
                if state.pub.slot <= profile.earlyDoubleMoveLockSlot && !emergency && state.pub.slot != 22 {
                    continue
                }
                guard let after1 = try? Classic1983RuleSet.applyMrXMove(graph: fast.graph, state: state, command: dm1) else {
                    continue
                }
                let step2Moves = Classic1983RuleSet.legalMrXMoves(graph: fast.graph, state: after1)
                guard !step2Moves.isEmpty else { continue }

                let bAfter1: FastBeliefState? = baseBelief.map {
                    let t1: TicketType = dm1.useBlackTicket ? .black : ticketType(for: dm1.actualTransport)
                    return $0.simulatedAfterMrX(
                        fast: fast,
                        publicTicket: t1,
                        revealedNode: isNextSlotReveal ? dm1.toNode : nil,
                        policeNodes: policeNodes,
                        evasionBeta: profile.hmmBeta
                    )
                }

                let slot2 = nextSlot + 1
                let isSlot2Reveal = state.pub.revealSlots.contains(slot2)
                var bestPairScore: Float = -1e9
                var bestStep2Threats = 99

                for dm2 in step2Moves {
                    let s2 = scoreSingleStep(
                        fast: fast,
                        state: after1,
                        move: dm2,
                        nextSlot: slot2,
                        isReveal: isSlot2Reveal,
                        baseBelief: bAfter1,
                        policeNodes: policeNodes,
                        occupiedMask: occupiedMask,
                        prevNode2: state.secret.currentNode,
                        profile: profile,
                        isPartOfDoubleSecondStep: true
                    )
                    if s2 > bestPairScore {
                        bestPairScore = s2
                        bestStep2Threats = countImmediatePoliceThreats(fast: fast, publicState: after1.pub, node: dm2.toNode)
                    }
                }

                // Compute Double-Move shadow price
                var cost2x = profile.baseDoubleMoveCost
                // Forced Win Override at Slot 22 -> 24 with 0 threats!
                if state.pub.slot == 22 && bestStep2Threats == 0 {
                    cost2x = -40.0
                } else if emergency && bestStep2Threats == 0 {
                    cost2x = 0.0
                } else {
                    // Last-token conservation: strongly protect the 2nd 2x until Slot 15+
                    if state.pub.mrXWallet.doubleMove == 1 && state.pub.slot <= 14 {
                        cost2x *= 2.4
                    }
                    // Reveal-Vanish discount: Slot 7->8(reveal)->9, 12->13(reveal)->14, 17->18(reveal)->19 when pressured
                    let dMinNow = fast.minPoliceDistance(from: state.secret.currentNode, to: policeNodes)
                    if isNextSlotReveal && dMinNow <= 2 {
                        cost2x *= 0.55
                    }
                    // Extra penalty if Step 1 isn't actually escaping pressure
                    if bestSingleThreatCount == 0 && dMinNow >= 3 && state.pub.slot < 18 {
                        cost2x += 3.0
                    }
                }

                // Add Step 1 Black Ticket cost if Step 1 also used Black
                let step1BlackCost: Float = dm1.useBlackTicket ? (profile.baseBlackCost * 0.9) : 0.0
                scored.append((dm1, bestPairScore - cost2x - step1BlackCost))
            }
        }

        // 3. Lv.4~5 2-ply & Lv.6 APEX 3-ply counter-simulation against simulated Detective squad
        // (APEX also counter-simulates top 2x Double-Move pairs + checks Ply-3 escape survival!)
        if profile.lookaheadAgainstDet && state.pub.phase == .mrXTurn && scored.count > 1 {
            scored.sort { $0.1 > $1.1 }
            // Increase the counter-search budget by tier.
            let width = profile.level == .superintendent ? 3 : (profile.useApexDeepCounter ? 10 : 6)
            let topK = min(width, scored.count)
            let patrolSearch = state.pub.patrolVariant != nil && profile.level >= .grandmaster
            let simDetLevel: DifficultyLevel = patrolSearch ? profile.level : profile.useApexDeepCounter
                ? .grandmaster
                : (profile.level == .grandmaster ? .superintendent : .chiefInspector)
            let simDetProfile = DetectiveAIProfile.default(for: simDetLevel)

            for i in 0..<topK {
                let (candMove, baseScore) = scored[i]
                if candMove.activateDoubleMove && !profile.useApexDeepCounter { continue }
                guard var afterX = try? Classic1983RuleSet.applyMrXMove(graph: fast.graph, state: state, command: candMove) else {
                    continue
                }

                // For APEX 2x Double-Move: apply the best legal Step 2 before simulating the police response!
                if candMove.activateDoubleMove {
                    let s2Moves = Classic1983RuleSet.legalMrXMoves(graph: fast.graph, state: afterX)
                    guard !s2Moves.isEmpty else { continue }
                    let slot2 = nextSlot + 1
                    let isS2Rev = state.pub.revealSlots.contains(slot2)
                    var bestS2 = s2Moves[0]
                    var bestS2Score: Float = -1e9
                    for dm2 in s2Moves {
                        let sc2 = scoreSingleStep(
                            fast: fast, state: afterX, move: dm2, nextSlot: slot2, isReveal: isS2Rev,
                            baseBelief: baseBelief, policeNodes: policeNodes, occupiedMask: occupiedMask,
                            prevNode2: state.secret.currentNode, profile: profile, isPartOfDoubleSecondStep: true
                        )
                        if sc2 > bestS2Score { bestS2Score = sc2; bestS2 = dm2 }
                    }
                    guard let afterX2 = try? Classic1983RuleSet.applyMrXMove(graph: fast.graph, state: afterX, command: bestS2) else {
                        continue
                    }
                    afterX = afterX2
                }

                // Ply 2: Simulate coordinated Detective squad response strictly from `afterX.pub`
                var simState = afterX
                var simRng = SeededGenerator(seed: UInt64(state.pub.slot * 997 + candMove.toNode * 31 + 17))
                var safety = 0
                while simState.encounter == nil && !simState.pub.isFinished && safety < 8 {
                    safety += 1
                    switch simState.pub.phase {
                    case .policeTurn(let uIdx):
                        guard let pMv = DetectiveAISolver.selectMove(fast: fast, publicState: simState.pub, unitIndex: uIdx, profile: simDetProfile, rng: &simRng),
                              let nextS = try? Classic1983RuleSet.applyPoliceMove(graph: fast.graph, state: simState, command: pMv) else {
                            safety = 99
                            continue
                        }
                        simState = nextS
                    case .policeFlexibleTurn(let remaining):
                        guard let pMv = DetectiveAISolver.selectBestFlexibleMove(fast: fast, publicState: simState.pub, movableIndices: remaining, profile: simDetProfile, rng: &simRng),
                              let nextS = try? Classic1983RuleSet.applyPoliceMove(graph: fast.graph, state: simState, command: pMv) else {
                            safety = 99
                            continue
                        }
                        simState = nextS
                    default:
                        safety = 99
                    }
                }

                var counterDelta: Float = 0
                if simState.pub.phase == .finished(winner: .waypointMissed) || simState.pub.phase == .finished(winner: .detectivesCaptured) || simState.pub.phase == .finished(winner: .detectivesSurroundedMrX) {
                    counterDelta = profile.useApexDeepCounter ? -90.0 : -45.0
                } else if simState.pub.phase == .finished(winner: .mrXSurvived24Slots) || simState.pub.phase == .finished(winner: .mrXAllPoliceStuck) {
                    counterDelta = 90.0 // Simulated survival wins outright!
                } else {
                    let myNode = simState.secret.currentNode
                    let postPolice = simState.pub.policeUnits.map(\.node)
                    let (d1, d2) = fast.twoClosestPoliceDistances(from: myNode, to: postPolice)
                    let postThreats = countImmediatePoliceThreats(fast: fast, publicState: simState.pub, node: myNode)
                    counterDelta = Float(min(d1, 4)) * 0.75 + Float(min(d2, 4)) * 0.25 - Float(postThreats) * 3.5

                    // Ply 3 (Lv.6 APEX): Verify OUR follow-up escape horizon AFTER detectives move!
                    // Catches 2-turn pocket traps before ever stepping into them!
                    if profile.useApexDeepCounter {
                        let ply3Moves = Classic1983RuleSet.legalMrXSingleSteps(
                            graph: fast.graph,
                            from: myNode,
                            wallet: simState.pub.mrXWallet,
                            occupiedPolice: simState.pub.occupiedPoliceNodes
                        )
                        var safePly3 = 0
                        var bestPly3Dist: Float = 0
                        let isPly3Rev = simState.pub.revealSlots.contains(simState.pub.slot + 1)
                        var postOcc = NodeBitSet256.empty
                        for p in postPolice { postOcc.insert(p) }
                        for m3 in ply3Moves {
                            let th3 = countImmediatePoliceThreats(fast: fast, publicState: simState.pub, node: m3.toNode)
                            let (pd1, pd2) = fast.twoClosestPoliceDistances(from: m3.toNode, to: postPolice)
                            if th3 == 0 && (!isPly3Rev || pd1 >= 2) {
                                safePly3 += 1
                                let dScore = Float(min(pd1, 4)) + 0.35 * Float(min(pd2, 4))
                                if dScore > bestPly3Dist { bestPly3Dist = dScore }
                            }
                        }
                        if safePly3 == 0 && simState.pub.slot < simState.pub.maxSlots {
                            counterDelta -= (simState.pub.mrXWallet.doubleMove > 0 ? 18.0 : 38.0)
                        } else {
                            counterDelta += log2(1.0 + Float(safePly3)) * 1.45 + bestPly3Dist * 0.65
                        }
                    }
                }
                scored[i] = (candMove, baseScore + counterDelta)
            }
        }

        // 4. Selection: Restricted Nash Mixing (Lv.5) vs Softmax Temperature (Lv.1~4)
        if let deltaWindow = profile.nashDeltaWindow {
            let bestS = scored.map(\.1).max() ?? -1e9
            let nearOptimal = scored.filter { $0.1 >= bestS - deltaWindow }
            return DetectiveAISolver.pickWithTemperature(scored: nearOptimal, temperature: profile.softmaxTemp, rng: &rng)
        }
        return DetectiveAISolver.pickWithTemperature(scored: scored, temperature: profile.softmaxTemp, rng: &rng)
    }

    private static func scoreSingleStep(
        fast: FastCityGraph,
        state: FullGameState,
        move: MrXMoveCommand,
        nextSlot: Int,
        isReveal: Bool,
        baseBelief: FastBeliefState?,
        policeNodes: [Int],
        occupiedMask: NodeBitSet256,
        prevNode2: Int,
        profile: MrXAIProfile,
        isPartOfDoubleSecondStep: Bool
    ) -> Float {
        let toNode = move.toNode
        let isReveal = isReveal || state.pub.terrain?.reveals(toNode,express:false) == true
        let (d1, d2) = fast.twoClosestPoliceDistances(from: toNode, to: policeNodes)
        let threats = countImmediatePoliceThreats(fast: fast, publicState: state.pub, node: toNode)

        // Compute remaining wallet after this step for safe-exit mobility check
        var nextWallet = state.pub.mrXWallet
        let spentTicket: TicketType = move.useBlackTicket ? .black : ticketType(for: move.actualTransport)
        _ = nextWallet.spend(spentTicket)

        var oneNodeMask = NodeBitSet256.empty
        oneNodeMask.insert(toNode)
        let nextExitsMask = fast.mrXReachableMask(from: oneNodeMask, wallet: nextWallet, blocked: occupiedMask)
        let safeExits = nextExitsMask.count

        // 1. Concave Safety + Lethal Trap Prevention
        var safetyScore = Float(min(d1, 4)) + 0.25 * Float(min(d2, 4))
        if isReveal && threats >= 1 {
            // Landing on a reveal slot where a detective can immediately step on you is instant death!
            safetyScore -= 60.0 * Float(threats)
        } else if threats >= 1 {
            safetyScore -= (4.5 + 3.0 * Float(threats))
        }
        if safeExits == 0 && nextSlot < state.pub.maxSlots {
            safetyScore -= 80.0 // Self-surrounded!
        } else if safeExits == 1 && nextSlot < state.pub.maxSlots {
            safetyScore -= 3.5  // Corner bottleneck warning
        }

        // 2. Mobility + Hub Access (prevent fleeing into dead-end corners!)
        let mobilityScore = log2(1.0 + Float(safeExits)) + fast.hubScore[toNode] * 0.45

        // 3. Public Belief Simulation: Entropy Maximization + HMM Decoy Deception
        var entropyScore: Float = 0
        var deceptionScore: Float = 0
        var entropyGainFromBlack: Float = 0

        if let b0 = baseBelief {
            let bNext = b0.simulatedAfterMrX(
                fast: fast,
                publicTicket: spentTicket,
                revealedNode: isReveal ? toNode : nil,
                policeNodes: policeNodes,
                evasionBeta: profile.hmmBeta
            )
            if profile.hmmBeta <= 0.001 {
                entropyScore = log2(Float(max(1, bNext.candidates.count)))
            } else {
                entropyScore = bNext.entropyBits
            }

            if profile.wDeception > 0 && !isReveal {
                let probOnMe = bNext.posterior[toNode]
                var decoyDist: Float = 0
                bNext.candidates.forEach { cand in
                    decoyDist += bNext.posterior[cand] * Float(fast.policeDistance(cand, toNode))
                }
                deceptionScore = -1.8 * probOnMe + 0.50 * min(decoyDist, 5.0)
                if threats >= 1 {
                    // Extra penalty if detectives are both adjacent AND assign high HMM probability to this node!
                    safetyScore -= 28.0 * probOnMe * Float(threats)
                }
            }

            // Measure actual entropy gain of Black Ticket vs revealing true transport
            if move.useBlackTicket && move.actualTransport != .corridor && !isReveal {
                let rawTicket = ticketType(for: move.actualTransport)
                let bNoBlack = b0.simulatedAfterMrX(
                    fast: fast,
                    publicTicket: rawTicket,
                    revealedNode: nil,
                    policeNodes: policeNodes,
                    evasionBeta: profile.hmmBeta
                )
                entropyGainFromBlack = max(0, bNext.entropyBits - bNoBlack.entropyBits)
            }
        }

        // 4. Black Ticket Shadow Price & Exclusive Sincheon Corridor Recognition
        var blackCost: Float = 0
        if move.useBlackTicket {
            let scarcity: Float = 1.0 + 1.4 / Float(max(1, state.pub.mrXWallet.black))
            let isExclusiveCorridor = fast.isExclusiveCorridorEdge(from: state.secret.currentNode, to: toNode)
            let isPostReveal = state.pub.revealSlots.contains(state.pub.slot) // Post-reveal turns!
            var slotMult: Float = 1.0

            if isExclusiveCorridor {
                // Genuine Thames/Sincheon express skip (2-3 police hops) -> heavily rewarded!
                slotMult = 0.35
            } else if nextSlot <= 2 {
                slotMult = 3.5 // Never waste Black on Slots 1-2 right before Slot 3 reveal!
            } else if isReveal {
                slotMult = 2.6 // Reveal slot exposes exact node anyway!
            } else if isPostReveal {
                slotMult = 0.50 // Post-reveal burst is THE golden Black Ticket timing!
            }

            blackCost = profile.baseBlackCost * scarcity * slotMult
            if !isExclusiveCorridor && !isPostReveal && entropyGainFromBlack < profile.minBlackEntropyGain && threats == 0 {
                blackCost += 2.2
            }
            // Penalize wasting Black on a redundant non-exclusive corridor edge when normal transport works
            if move.actualTransport == .corridor && !isExclusiveCorridor {
                blackCost += 2.5
            }
        }

        // 5. Anti-oscillation revisit penalty (don't bounce A -> B -> A needlessly unless escaping)
        let revisitPenalty: Float = (toNode == prevNode2 && threats == 0) ? profile.wRevisit : 0.0

        // Slight bonus for conserving scarce Subway/Bus tickets when Taxi is equally safe
        let ticketBias: Float = (move.actualTransport == .subway && state.pub.mrXWallet.subway <= 1) ? -0.35 : 0.0

        // 6. Lv.6 APEX Pre-Reveal Horizon Preparation (Turns 2, 7, 12, 17, 23):
        // Ensure we have >= 2 safe non-adjacent reveal pads available for tomorrow's Reveal Slot!
        var preRevealBonus: Float = 0
        if profile.useApexDeepCounter && state.pub.revealSlots.contains(nextSlot + 1) {
            var safeRevealPads = 0
            nextExitsMask.forEach { pad in
                if fast.minPoliceDistance(from: pad, to: policeNodes) >= 2 {
                    safeRevealPads += 1
                }
            }
            if safeRevealPads == 0 {
                preRevealBonus = -14.0
            } else if safeRevealPads >= 2 {
                preRevealBonus = 2.4
            }
        }

        // Unlimited surface travel makes uncontested onward exits especially valuable.
        if state.pub.patrolVariant != nil && profile.level >= .grandmaster && threats == 0 {
            var free = 0
            nextExitsMask.forEach { v in
                if countImmediatePoliceThreats(fast: fast, publicState: state.pub, node: v) == 0 { free += 1 }
            }
            preRevealBonus += 6 * log2(Float(1 + free))
        }
        if let target = state.secret.waypoint, state.secret.waypointCleared == false,
           threats == 0, safeExits > 0 {
            // Prefer safe progress, never replace the selected move outside the solver.
            if toNode == target {
                preRevealBonus += 18
            } else if nextSlot >= 8 && d1 > 2 {
                let gain = fast.policeDistance(state.secret.currentNode,target) - fast.policeDistance(toNode,target)
                let urgency = Float(nextSlot - 7) * 0.85
                preRevealBonus += Float(max(-1,min(1,gain))) * urgency * (isReveal ? 0.5 : 1)
            }
        }
        _ = isPartOfDoubleSecondStep
        return profile.wSafety * safetyScore
            + profile.wMobility * mobilityScore
            + profile.wEntropy * entropyScore
            + profile.wDeception * deceptionScore
            - blackCost
            - revisitPenalty
            + ticketBias
            + preRevealBonus
    }

    /// Counts how many police units can legally land directly on `node` on their upcoming turn.
    private static func countImmediatePoliceThreats(
        fast: FastCityGraph,
        publicState: PublicGameState,
        node: Int
    ) -> Int {
        var threats = 0
        for unit in publicState.policeUnits {
            let uNode = unit.node
            let canTaxi = (unit.role == .bobby || unit.wallet.taxi > 0) && fast.neighborsMask(of: uNode, via: .taxi).contains(node)
            let canBus = (unit.role == .bobby || unit.wallet.bus > 0) && fast.neighborsMask(of: uNode, via: .bus).contains(node)
            let canSub = publicState.permitsSubway(for: unit) && fast.neighborsMask(of: uNode, via: .subway).contains(node)
            if canTaxi || canBus || canSub {
                threats += 1
            }
        }
        return threats
    }

    private static func ticketType(for transport: TransportType) -> TicketType {
        switch transport {
        case .taxi: return .taxi
        case .bus: return .bus
        case .subway: return .subway
        case .corridor: return .black
        }
    }
}
