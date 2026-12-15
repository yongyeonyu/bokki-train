import Foundation
import BOKKICityData
import BOKKICore

public struct BeliefSnapshot: Sendable, Equatable {
    public let slot: Int
    public let exactCandidates: Set<Int>
    public let posterior: [Int: Double] // Sums to 1.0 over exactCandidates
    public let entropyBits: Double      // Shannon entropy H(b_t) in bits
    public let topSuspects: [(nodeId: Int, probability: Double)]

    public static func == (lhs: BeliefSnapshot, rhs: BeliefSnapshot) -> Bool {
        lhs.slot == rhs.slot &&
        lhs.exactCandidates == rhs.exactCandidates &&
        abs(lhs.entropyBits - rhs.entropyBits) < 1e-9
    }
}

public enum MoveGrade: String, Codable, Sendable, Equatable {
    case brilliant = "!!"
    case best = "!"
    case good = "○"
    case inaccuracy = "?!"
    case blunder = "??"
}

public struct MoveEvaluation: Sendable, Equatable {
    public let command: PoliceMoveCommand
    public let score: Double
    public let captureProbability: Double
    public let expectedEntropyDrop: Double
    public let isForcedCaptureNow: Bool
    public let grade: MoveGrade
}

public struct MindLabScore: Sendable, Equatable {
    public let precision: Double
    public let recall: Double
    public let f1Score: Double        // 0...100
    public let falsePositives: Set<Int>
    public let falseNegatives: Set<Int>
}

public struct NearMissMoment: Sendable, Equatable {
    public let slot: Int
    public let unitId: String
    public let policeNode: Int
    public let mrXNode: Int
}

/// Core Mathematical Deduction Engine (`BOKKIDeduction`):
/// - Exact BeliefSet tracking (Slot-0 Start Pool + Negative Observation Pruning)
/// - Bayesian HMM Posterior distribution with rational-evasion transition softmax
/// - Shannon Entropy & Expected Information Gain (EIG) move grading (`!!` / `!` / `?!` / `??`)
/// - Adversarial Quantum Mr. X Oracle for 100% deterministic Daily Forced-Capture Puzzles
public enum DeductionEngine {

    /// Computes Exact BeliefSet + Bayesian HMM Posterior + Shannon Entropy from strictly PUBLIC state only.
    public static func computeBelief(
        graph: CityGraph,
        publicState: PublicGameState,
        evasionBeta: Double = 0.65
    ) -> BeliefSnapshot {
        let initialPolice = Set(publicState.policeVisitHistory.first ?? publicState.policeUnits.map(\.node))
        var candidates = Set(graph.pack.startCardPool).subtracting(initialPolice)
        if candidates.isEmpty {
            candidates = Set(graph.allNodeIds()).subtracting(initialPolice)
        }

        // Uniform prior over valid Slot-0 Start Pool
        var dist: [Int: Double] = [:]
        let uniformP = 1.0 / Double(max(1, candidates.count))
        for n in candidates { dist[n] = uniformP }

        // Replay each public TravelLog entry with exact policeRoundIdx alignment (Double-Move Step 1 does NOT run a police round!)
        var policeRoundIdx = 0
        for (idx, entry) in publicState.travelLog.enumerated() {
            let policeBefore = Set(publicState.policeVisitHistory[min(policeRoundIdx, publicState.policeVisitHistory.count - 1)])
            let didPoliceMoveAfterThisEntry = (entry.isDoubleMoveStep != 1)
            if didPoliceMoveAfterThisEntry {
                policeRoundIdx += 1
            }
            let policeAfter: Set<Int>
            if didPoliceMoveAfterThisEntry {
                if policeRoundIdx < publicState.policeVisitHistory.count {
                    policeAfter = Set(publicState.policeVisitHistory[policeRoundIdx])
                } else {
                    policeAfter = publicState.occupiedPoliceNodes
                }
            } else {
                // During Double-Move Step 1, police have not moved yet
                policeAfter = policeBefore
            }

            if entry.isRevealSlot, let revealed = entry.revealedNode {
                candidates = [revealed]
                dist = [revealed: 1.0]
            } else {
                let hopDistFromPolice = graph.multiSourceHopDistances(from: policeBefore)
                var nextCandidates = Set<Int>()
                var nextDist: [Int: Double] = [:]

                for u in candidates {
                    let pu = dist[u] ?? 0
                    guard pu > 0 else { continue }
                    let reachable = graph.neighbors(of: u, viaTicket: entry.publicTicket)
                        .subtracting(policeBefore)
                    guard !reachable.isEmpty else { continue }

                    // Rational Mr. X transition policy softmax(beta * escapeScore)
                    var weights: [Int: Double] = [:]
                    var weightSum = 0.0
                    for v in reachable {
                        let dPolice = Double(hopDistFromPolice[v] ?? 6)
                        let escapeDeg = Double(graph.neighbors(of: v, viaTicket: .black).count)
                        let score = min(dPolice, 5.0) * 1.1 + log2(1.0 + escapeDeg) * 0.45
                        let w = exp(evasionBeta * score)
                        weights[v] = w
                        weightSum += w
                    }
                    guard weightSum > 0 else { continue }
                    for (v, w) in weights {
                        nextCandidates.insert(v)
                        nextDist[v, default: 0] += pu * (w / weightSum)
                    }
                }

                candidates = nextCandidates
                dist = nextDist
            }

            // Negative observation pruning: if game hasn't ended in capture, Mr. X is NOT on policeAfter nodes
            let isCapturedFinal = (idx == publicState.travelLog.count - 1) &&
                (publicState.phase == .finished(winner: .detectivesCaptured))
            if !isCapturedFinal {
                candidates.subtract(policeAfter)
                for p in policeAfter { dist.removeValue(forKey: p) }
            }

            // Re-normalize posterior
            let totalP = dist.values.reduce(0, +)
            if totalP > 0 {
                for key in dist.keys { dist[key]! /= totalP }
            } else if !candidates.isEmpty {
                let eq = 1.0 / Double(candidates.count)
                dist = Dictionary(uniqueKeysWithValues: candidates.map { ($0, eq) })
            }
        }

        let entropy = shannonEntropy(dist)
        var pairs: [(nodeId: Int, probability: Double)] = []
        pairs.reserveCapacity(dist.count)
        for (nodeId, prob) in dist {
            pairs.append((nodeId: nodeId, probability: prob))
        }
        pairs.sort { lhs, rhs in
            if lhs.probability == rhs.probability {
                return lhs.nodeId < rhs.nodeId
            }
            return lhs.probability > rhs.probability
        }

        return BeliefSnapshot(
            slot: publicState.slot,
            exactCandidates: candidates,
            posterior: dist,
            entropyBits: entropy,
            topSuspects: Array(pairs.prefix(8))
        )
    }

    /// Shannon entropy H(b) = -sum(p * log2(p)) in bits.
    public static func shannonEntropy(_ distribution: [Int: Double]) -> Double {
        var h = 0.0
        for p in distribution.values where p > 1e-12 {
            h -= p * log2(p)
        }
        return max(0.0, h)
    }

    /// Evaluates every legal move for the active police unit using Expected Information Gain + Capture Prob + Cut-Set control.
    public static func evaluatePoliceMoves(
        graph: CityGraph,
        publicState: PublicGameState,
        unitIndex: Int
    ) -> [MoveEvaluation] {
        let legal = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: publicState, unitIndex: unitIndex)
        guard !legal.isEmpty else { return [] }

        let belief = computeBelief(graph: graph, publicState: publicState)
        let hNow = belief.entropyBits
        let otherPolice = Set(publicState.policeUnits.enumerated().compactMap { $0.offset == unitIndex ? nil : $0.element.node })

        struct RawEval {
            let cmd: PoliceMoveCommand
            let score: Double
            let capProb: Double
            let eig: Double
            let forcedNow: Bool
        }

        var raw: [RawEval] = []
        raw.reserveCapacity(legal.count)

        for cmd in legal {
            let pCap = belief.posterior[cmd.toNode] ?? 0.0
            let forcedNow = (belief.exactCandidates.count == 1 && belief.exactCandidates.contains(cmd.toNode))

            // Expected entropy after observing whether cmd.toNode captures Mr. X:
            // With prob pCap -> entropy becomes 0; with prob (1 - pCap) -> posterior removes cmd.toNode & renormalizes.
            var remDist = belief.posterior
            remDist.removeValue(forKey: cmd.toNode)
            let remSum = remDist.values.reduce(0, +)
            let hMiss: Double
            if remSum > 1e-12 {
                for k in remDist.keys { remDist[k]! /= remSum }
                hMiss = shannonEntropy(remDist)
            } else {
                hMiss = 0.0
            }
            let expectedHAfter = (1.0 - pCap) * hMiss
            let eig = max(0.0, hNow - expectedHAfter)

            // Hub / Cut-Set encirclement value: how close does moving to `toNode` press against belief mass?
            let newPoliceSet = otherPolice.union([cmd.toNode])
            let dists = graph.multiSourceHopDistances(from: newPoliceSet)
            var weightedProximity = 0.0
            for (cand, prob) in belief.posterior {
                let d = Double(dists[cand] ?? 6)
                weightedProximity += prob / (1.0 + d)
            }

            // 1983 Ticket Conservation penalty: spending Subway feeds Mr. X a Subway ticket!
            let ticketPenalty: Double
            switch cmd.transport {
            case .taxi: ticketPenalty = 0.01
            case .bus: ticketPenalty = 0.04
            case .subway: ticketPenalty = 0.12
            case .corridor: ticketPenalty = 1.0
            }

            let totalScore = (forcedNow ? 10.0 : 0.0) +
                pCap * 4.0 +
                eig * 1.4 +
                weightedProximity * 1.2 -
                ticketPenalty

            raw.append(RawEval(cmd: cmd, score: totalScore, capProb: pCap, eig: eig, forcedNow: forcedNow))
        }

        let bestScore = raw.map(\.score).max() ?? 0.0
        return raw
            .sorted { $0.score > $1.score }
            .map { r in
                let delta = bestScore - r.score
                let grade: MoveGrade
                if r.forcedNow || (delta <= 0.01 && r.eig >= 0.9) {
                    grade = .brilliant
                } else if delta <= 0.05 {
                    grade = .best
                } else if delta <= 0.18 {
                    grade = .good
                } else if delta <= 0.45 {
                    grade = .inaccuracy
                } else {
                    grade = .blunder
                }
                return MoveEvaluation(
                    command: r.cmd,
                    score: r.score,
                    captureProbability: r.capProb,
                    expectedEntropyDrop: r.eig,
                    isForcedCaptureNow: r.forcedNow,
                    grade: grade
                )
            }
    }

    // MARK: - Bayesian Mind Lab Scorer (User Manual Marking vs Exact BeliefSet)

    public static func scoreMindLabMarking(userMarked: Set<Int>, exactBelief: Set<Int>) -> MindLabScore {
        let tp = userMarked.intersection(exactBelief).count
        let fp = userMarked.subtracting(exactBelief)
        let fn = exactBelief.subtracting(userMarked)
        let precision = userMarked.isEmpty ? (exactBelief.isEmpty ? 1.0 : 0.0) : Double(tp) / Double(userMarked.count)
        let recall = exactBelief.isEmpty ? 1.0 : Double(tp) / Double(exactBelief.count)
        let f1 = (precision + recall) > 0 ? (2.0 * precision * recall / (precision + recall)) * 100.0 : 0.0
        return MindLabScore(
            precision: precision,
            recall: recall,
            f1Score: f1,
            falsePositives: fp,
            falseNegatives: fn
        )
    }

    // MARK: - Adversarial Quantum Phantom K Oracle (Daily 3-Turn Forced-Capture Puzzle Verifier)

    /// Strict Legal-Move Quantum Forced-Capture Verifier (`ISSUE-015`):
    /// Replays actual legal police moves (`Classic1983RuleSet.legalPoliceMoves`) with initial occupancy, ticket budgets,
    /// and exact turn-count match (rejecting teleportation, occupancy collisions, and length truncation!).
    public static func verifyLegalQuantumForcedCapture(
        graph: CityGraph,
        initialBelief: Set<Int>,
        initialPoliceUnits: [PoliceUnit],
        mrXPublicTicketsPerTurn: [TicketType],
        policeMoveRounds: [[PoliceMoveCommand]]
    ) -> (isForcedCapture: Bool, isLegalSequence: Bool, survivingNodes: Set<Int>) {
        guard !mrXPublicTicketsPerTurn.isEmpty,
              mrXPublicTicketsPerTurn.count == policeMoveRounds.count else {
            return (false, false, initialBelief)
        }

        var units = initialPoliceUnits
        var belief = initialBelief
        let initOccupied = Set(units.map(\.node))
        guard initOccupied.count == units.count else {
            return (false, false, initialBelief)
        }
        // Eliminate any belief node already occupied at start? No — initial belief must not collide with initial police!
        belief.subtract(initOccupied)

        for t in 0..<mrXPublicTicketsPerTurn.count {
            let ticket = mrXPublicTicketsPerTurn[t]
            let prevPolice = Set(units.map(\.node))

            // 1. Quantum Phantom K expands into every legal neighbor not occupied by police before this turn
            var expanded = Set<Int>()
            for u in belief {
                for v in graph.neighbors(of: u, viaTicket: ticket) where !prevPolice.contains(v) {
                    expanded.insert(v)
                }
            }

            // 2. Validate & apply EVERY police move in this round legally (no teleportation, no double-move, no stacking!)
            let roundMoves = policeMoveRounds[t]
            var movedIndices = Set<Int>()
            for cmd in roundMoves {
                guard cmd.unitIndex >= 0 && cmd.unitIndex < units.count else {
                    return (false, false, expanded)
                }
                guard movedIndices.insert(cmd.unitIndex).inserted else {
                    return (false, false, expanded)
                }
                let tempPub = PublicGameState(
                    cityId: graph.pack.cityId,
                    maxSlots: graph.pack.maxSlots,
                    revealSlots: graph.pack.revealSlots,
                    turnOrder: .freeCooperative,
                    slot: t + 1,
                    phase: .policeFlexibleTurn(remainingUnitIndices: Array(0..<units.count)),
                    policeUnits: units,
                    mrXWallet: TicketWallet(taxi: 4, bus: 3, subway: 3),
                    burnedMrXTickets: TicketWallet(taxi: 0, bus: 0, subway: 0),
                    travelLog: [],
                    lastRevealedSlot: nil,
                    lastRevealedNode: nil,
                    policeVisitHistory: [],
                    seedCommitment: "quantum-oracle"
                )
                let legalMoves = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: tempPub, unitIndex: cmd.unitIndex)
                guard legalMoves.contains(cmd) else {
                    return (false, false, expanded)
                }
                if units[cmd.unitIndex].role == .detective {
                    let tk: TicketType = (cmd.transport == .taxi ? .taxi : (cmd.transport == .bus ? .bus : .subway))
                    guard units[cmd.unitIndex].wallet.spend(tk) else {
                        return (false, false, expanded)
                    }
                }
                units[cmd.unitIndex].node = cmd.toNode
                expanded.remove(cmd.toNode)
            }

            belief = expanded
            if belief.isEmpty {
                return (true, true, [])
            }
        }
        return (belief.isEmpty, true, belief)
    }

    /// Legacy position-set helper (strictly rejects turn-length mismatch; prefer `verifyLegalQuantumForcedCapture` for puzzle certification!).
    public static func verifyQuantumForcedCapture(
        graph: CityGraph,
        initialBelief: Set<Int>,
        mrXPublicTicketsPerTurn: [TicketType],
        policePositionsPerTurn: [Set<Int>],
        initialPolicePositions: Set<Int> = []
    ) -> (isForcedCapture: Bool, survivingNodes: Set<Int>) {
        guard mrXPublicTicketsPerTurn.count == policePositionsPerTurn.count else {
            return (false, initialBelief)
        }
        var belief = initialBelief.subtracting(initialPolicePositions)
        var prevPolice = initialPolicePositions

        for t in 0..<mrXPublicTicketsPerTurn.count {
            let ticket = mrXPublicTicketsPerTurn[t]
            let policeNow = policePositionsPerTurn[t]

            var expanded = Set<Int>()
            for u in belief {
                for v in graph.neighbors(of: u, viaTicket: ticket) where !prevPolice.contains(v) {
                    expanded.insert(v)
                }
            }
            expanded.subtract(policeNow)
            belief = expanded
            prevPolice = policeNow
            if belief.isEmpty {
                return (true, [])
            }
        }
        return (belief.isEmpty, belief)
    }

    // MARK: - Post-Game "Near-Miss" Highlight Detector (Strictly Gated on `.finished`!)

    public static func detectNearMissMoments(graph: CityGraph, fullState: FullGameState) -> [NearMissMoment] {
        guard fullState.pub.isFinished else { return [] }
        var moments: [NearMissMoment] = []
        var policeRoundIdx = 0
        for (idx, step) in fullState.secret.trajectory.enumerated() {
            let logEntry = idx < fullState.pub.travelLog.count ? fullState.pub.travelLog[idx] : nil
            if logEntry?.isDoubleMoveStep == 1 {
                continue // Police did not move between Double-Move Step 1 and Step 2
            }
            policeRoundIdx += 1
            guard policeRoundIdx < fullState.pub.policeVisitHistory.count else { break }
            let policeNodes = fullState.pub.policeVisitHistory[policeRoundIdx]
            let adjacentToMrX = graph.neighbors(of: step.toNode, via: .taxi)
            for (uIdx, pNode) in policeNodes.enumerated() where pNode != step.toNode {
                if adjacentToMrX.contains(pNode) {
                    let unitId = uIdx < fullState.pub.policeUnits.count ? fullState.pub.policeUnits[uIdx].id : "P\(uIdx + 1)"
                    moments.append(NearMissMoment(
                        slot: step.slot,
                        unitId: unitId,
                        policeNode: pNode,
                        mrXNode: step.toNode
                    ))
                }
            }
        }
        return moments
    }
}
