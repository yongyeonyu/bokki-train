import Foundation
import BOKKICityData
import BOKKICore
import BOKKIDeduction
import BOKKIAI

/// BOKKI Train Live Playtest & 5x5 Difficulty Matrix Benchmark CLI (`bokki-playtest`)
/// Usage:
///   bokki-playtest matrix [--games 40] [--preset 4d|5d|2p] [--order fixed|flex]
///   bokki-playtest watch  [--det 3] [--mrx 3] [--seed 42] [--preset 4d|5d|2p]
@main
struct BOKKIPlaytestCLI {
    static func main() throws {
        let args = CommandLine.arguments
        let mode = args.count > 1 ? args[1] : "matrix"

        let graph = try CityGraph.loadBundledDaegu()
        let fast = FastCityGraph(graph: graph)

        func argValue(_ flag: String, default def: String) -> String {
            if let i = args.firstIndex(of: flag), i + 1 < args.count {
                return args[i + 1]
            }
            return def
        }

        let preset = argValue("--preset", default: "4d")
        let orderStr = argValue("--order", default: "fixed")
        let turnOrder: DetectiveTurnOrder = (orderStr == "flex") ? .freeCooperative : .fixed1983

        switch mode {
        case "watch":
            let detLv = DifficultyLevel(rawValue: Int(argValue("--det", default: "3")) ?? 3) ?? .chiefInspector
            let mrxLv = DifficultyLevel(rawValue: Int(argValue("--mrx", default: "3")) ?? 3) ?? .chiefInspector
            let seed = UInt64(argValue("--seed", default: "1983")) ?? 1983
            try runWatchGame(fast: fast, detLv: detLv, mrxLv: mrxLv, preset: preset, turnOrder: turnOrder, seed: seed)

        case "apex-bench":
            let games = Int(argValue("--games", default: "60")) ?? 60
            try runApexBenchmark(fast: fast, games: games, preset: preset, turnOrder: turnOrder)

        default:
            let games = Int(argValue("--games", default: "40")) ?? 40
            try runMatrix(fast: fast, gamesPerCell: games, preset: preset, turnOrder: turnOrder)
        }
    }

    static func makeConfig(preset: String, turnOrder: DetectiveTurnOrder, seed: UInt64) throws -> GameConfig {
        switch preset {
        case "5d": return GameConfig(detectiveCount: 5, bobbyCount: 0, turnOrder: turnOrder, seed: seed)
        case "2p", "2p-a", "2p-b", "2p-ab", "2p-classic":
            var config = try GameConfig.officialPreset(playerCount: 2, turnOrder: turnOrder, seed: seed)
            switch preset {
            case "2p-a": config.patrolVariant = .surfaceOnly
            case "2p-b": config.patrolVariant = .fivePasses
            case "2p-ab": config.patrolVariant = .combined
            case "2p-classic": config.patrolVariant = nil
            default: break
            }
            return config
        default:   return GameConfig.competitiveFourDetective(turnOrder: turnOrder, seed: seed)
        }
    }

    struct SimStats {
        var games = 0
        var detWins = 0
        var captured = 0
        var surrounded = 0
        var survived24 = 0
        var allStuck = 0
        var captureSlotSum = 0
        var earlyCapLt8 = 0
        var nearMissSum = 0
        var anyUnitStuckGames = 0
        var redundantSubwayMoves = 0
        var totalSubwayMoves = 0
        var blackUsedTotal = 0
        var blackExclusiveCorridor = 0
        var blackPostReveal = 0
        var doubleMovesTotal = 0
        var doubleMovesBeforeSlot7 = 0
        var beliefViolationCount = 0
        var totalDetDecisionMs: Double = 0
        var detDecisions = 0
        var totalMrXDecisionMs: Double = 0
        var mrxDecisions = 0
    }

    static func simulateOneGame(
        fast: FastCityGraph,
        detProfile: DetectiveAIProfile,
        mrxProfile: MrXAIProfile,
        config: GameConfig,
        stats: inout SimStats
    ) throws {
        var state = try Classic1983RuleSet.newGame(graph: fast.graph, config: config)
        var rng = SeededGenerator(seed: config.seed &* 6364136223846793005 &+ 1442695040888963407)
        let initTaxi = Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .taxi)
        let initBus = Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .bus)
        let initSub = Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .subway)
        let initBlack = Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .black)
        let initDouble = Classic1983RuleSet.totalSystemDoubleMoves(state: state.pub)
        var hadStuckUnit = false
        var guardSteps = 0

        while !state.pub.isFinished && guardSteps < 400 {
            guardSteps += 1
            switch state.pub.phase {
            case .mrXTurn, .mrXDoubleMoveSecondStep:
                let t0 = ContinuousClock.now
                guard let mv = MrXAISolver.selectMove(fast: fast, state: state, profile: mrxProfile, rng: &rng) else {
                    fatalError("No legal Mr. X move when phase is Mr. X")
                }
                let dt = t0.duration(to: .now)
                stats.totalMrXDecisionMs += Double(dt.components.seconds) * 1000.0 + Double(dt.components.attoseconds) / 1e15
                stats.mrxDecisions += 1

                if mv.useBlackTicket {
                    stats.blackUsedTotal += 1
                    if fast.isExclusiveCorridorEdge(from: state.secret.currentNode, to: mv.toNode) {
                        stats.blackExclusiveCorridor += 1
                    }
                    if fast.graph.revealSlotSet.contains(state.pub.slot) {
                        stats.blackPostReveal += 1
                    }
                }
                if mv.activateDoubleMove {
                    stats.doubleMovesTotal += 1
                    if state.pub.slot <= 6 { stats.doubleMovesBeforeSlot7 += 1 }
                }
                state = try Classic1983RuleSet.applyMrXMove(graph: fast.graph, state: state, command: mv)

            case .policeTurn(let uIdx):
                // Track if any earlier unit was skipped due to being stuck
                for u in 0..<state.pub.policeUnits.count where u != uIdx {
                    if Classic1983RuleSet.legalPoliceMoves(graph: fast.graph, state: state.pub, unitIndex: u).isEmpty {
                        hadStuckUnit = true
                    }
                }
                let t0 = ContinuousClock.now
                guard let mv = DetectiveAISolver.selectMove(fast: fast, publicState: state.pub, unitIndex: uIdx, profile: detProfile, rng: &rng) else {
                    fatalError("No legal police move for active unit")
                }
                let dt = t0.duration(to: .now)
                stats.totalDetDecisionMs += Double(dt.components.seconds) * 1000.0 + Double(dt.components.attoseconds) / 1e15
                stats.detDecisions += 1

                if mv.transport == .subway {
                    stats.totalSubwayMoves += 1
                    if fast.isRedundantSubwayOverlap(from: state.pub.policeUnits[uIdx].node, to: mv.toNode) {
                        stats.redundantSubwayMoves += 1
                    }
                }
                state = try Classic1983RuleSet.applyPoliceMove(graph: fast.graph, state: state, command: mv)

            case .policeFlexibleTurn:
                let movable = Classic1983RuleSet.movablePoliceUnitIndices(graph: fast.graph, state: state.pub)
                guard let uIdx = movable.first else {
                    fatalError("policeFlexibleTurn entered with 0 movable units")
                }
                let t0 = ContinuousClock.now
                guard let mv = DetectiveAISolver.selectMove(fast: fast, publicState: state.pub, unitIndex: uIdx, profile: detProfile, rng: &rng) else {
                    fatalError("No legal flexible move")
                }
                let dt = t0.duration(to: .now)
                stats.totalDetDecisionMs += Double(dt.components.seconds) * 1000.0 + Double(dt.components.attoseconds) / 1e15
                stats.detDecisions += 1
                if mv.transport == .subway {
                    stats.totalSubwayMoves += 1
                    if fast.isRedundantSubwayOverlap(from: state.pub.policeUnits[uIdx].node, to: mv.toNode) {
                        stats.redundantSubwayMoves += 1
                    }
                }
                state = try Classic1983RuleSet.applyPoliceMove(graph: fast.graph, state: state, command: mv)

            case .finished:
                break
            }

            // Hard Invariant Checks: Global Ticket Conservation (ALL 5 types!) + Exact BeliefSet Soundness!
            precondition(Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .taxi) == initTaxi, "Taxi conservation violated!")
            precondition(Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .bus) == initBus, "Bus conservation violated!")
            precondition(Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .subway) == initSub, "Subway conservation violated!")
            precondition(Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .black) == initBlack, "Shadow Pass conservation violated!")
            precondition(Classic1983RuleSet.totalSystemDoubleMoves(state: state.pub) == initDouble, "Express 2X conservation violated!")

            if !state.pub.isFinished {
                let fastBelief = FastBeliefState.build(fast: fast, publicState: state.pub, evasionBeta: 0.6)
                if !fastBelief.candidates.contains(state.secret.currentNode) {
                    stats.beliefViolationCount += 1
                }
            }
        }
        precondition(state.pub.isFinished, "Game hit 400-step safety cap without terminating (seed=\(config.seed))!")

        stats.games += 1
        if hadStuckUnit { stats.anyUnitStuckGames += 1 }
        stats.nearMissSum += DeductionEngine.detectNearMissMoments(graph: fast.graph, fullState: state).count

        if case .finished(let winner) = state.pub.phase {
            switch winner {
            case .detectivesCaptured:
                stats.detWins += 1
                stats.captured += 1
                stats.captureSlotSum += state.pub.slot
                if state.pub.slot < 8 { stats.earlyCapLt8 += 1 }
            case .detectivesSurroundedMrX:
                stats.detWins += 1
                stats.surrounded += 1
                stats.captureSlotSum += state.pub.slot
                if state.pub.slot < 8 { stats.earlyCapLt8 += 1 }
            case .mrXSurvived24Slots:
                stats.survived24 += 1
            case .mrXAllPoliceStuck:
                stats.allStuck += 1
            }
        }
    }

    static func runApexBenchmark(fast: FastCityGraph, games: Int, preset: String, turnOrder: DetectiveTurnOrder) throws {
        print("==========================================================================")
        print("  BOKKI TRAIN — Lv.6 APEX vs Lv.5 GRANDMASTER BENCHMARK (\(games) games/matchup)")
        print("==========================================================================")
        let matchups: [(String, DifficultyLevel, DifficultyLevel)] = [
            ("Lv.5 Det vs Lv.5 MrX (Baseline)", .grandmaster, .grandmaster),
            ("Lv.6 APEX Det vs Lv.5 MrX      ", .apex, .grandmaster),
            ("Lv.5 Det vs Lv.6 APEX MrX      ", .grandmaster, .apex),
            ("Lv.6 APEX Det vs Lv.6 APEX MrX ", .apex, .apex),
            ("Lv.6 APEX Det vs Lv.3 MrX      ", .apex, .chiefInspector),
            ("Lv.3 Det vs Lv.6 APEX MrX      ", .chiefInspector, .apex),
        ]
        for (label, dLv, xLv) in matchups {
            var st = SimStats()
            let dProf = DetectiveAIProfile.default(for: dLv)
            let xProf = MrXAIProfile.default(for: xLv)
            for g in 0..<games {
                let cfg = try makeConfig(preset: preset, turnOrder: turnOrder, seed: UInt64(50_000 + g * 53))
                try simulateOneGame(fast: fast, detProfile: dProf, mrxProfile: xProf, config: cfg, stats: &st)
            }
            let wr = Double(st.detWins) / Double(max(1, st.games)) * 100.0
            let avgCap = st.detWins > 0 ? Double(st.captureSlotSum) / Double(st.detWins) : 0.0
            let detMs = st.totalDetDecisionMs / Double(max(1, st.detDecisions))
            let xMs = st.totalMrXDecisionMs / Double(max(1, st.mrxDecisions))
            print(String(
                format: "%@ | DetWR:%5.1f%% | AvgCap:%4.1f | ms(D/X):%5.2f / %5.2f | Violations:%d",
                label, wr, avgCap, detMs, xMs, st.beliefViolationCount
            ))
        }
    }

    static func runMatrix(fast: FastCityGraph, gamesPerCell: Int, preset: String, turnOrder: DetectiveTurnOrder) throws {
        let levels = DifficultyLevel.allCases
        let n = levels.count
        print("==========================================================================")
        print("  BOKKI TRAIN — \(n)x\(n) DIFFICULTY MATRIX TOURNAMENT (Daegu 100-Node v2)")
        print("  Preset: \(preset.uppercased()) | TurnOrder: \(turnOrder.rawValue) | Games/Cell: \(gamesPerCell) (Total \(gamesPerCell * n * n))")
        print("==========================================================================")

        var winMatrix = Array(repeating: Array(repeating: 0.0, count: n), count: n)
        var diagStats: [SimStats] = []
        var totalBeliefViolations = 0

        for detLv in levels {
            var rowStr = String(format: "Det Lv.%d |", detLv.rawValue)
            for mrxLv in levels {
                var st = SimStats()
                let dProf = DetectiveAIProfile.default(for: detLv)
                let xProf = MrXAIProfile.default(for: mrxLv)
                for g in 0..<gamesPerCell {
                    // Identical seed across all 6x6 cells for unbiased pairwise tier comparison (`ISSUE-014`)!
                    let seed = UInt64(10000 + g * 37)
                    let cfg = try makeConfig(preset: preset, turnOrder: turnOrder, seed: seed)
                    try simulateOneGame(fast: fast, detProfile: dProf, mrxProfile: xProf, config: cfg, stats: &st)
                }
                let wr = Double(st.detWins) / Double(max(1, st.games)) * 100.0
                winMatrix[detLv.rawValue - 1][mrxLv.rawValue - 1] = wr
                totalBeliefViolations += st.beliefViolationCount
                rowStr += String(format: " %5.1f%% |", wr)
                if detLv == mrxLv { diagStats.append(st) }
            }
            print(rowStr)
        }

        print("--------------------------------------------------------------------------")
        let headerCols = levels.map { " X Lv.\($0.rawValue) " }.joined(separator: "|")
        print("         |\(headerCols)| (Detective Win %)")
        print("==========================================================================")
        print("DIAGONAL TELEMETRY (Lv.k Det vs Lv.k Mr. X):")
        for (idx, st) in diagStats.enumerated() {
            let lv = idx + 1
            let wr = Double(st.detWins) / Double(max(1, st.games)) * 100.0
            let avgCap = st.detWins > 0 ? Double(st.captureSlotSum) / Double(st.detWins) : 0.0
            let earlyPct = Double(st.earlyCapLt8) / Double(max(1, st.games)) * 100.0
            let nm = Double(st.nearMissSum) / Double(max(1, st.games))
            let stuckAllPct = Double(st.allStuck) / Double(max(1, st.games)) * 100.0
            let stuckAnyPct = Double(st.anyUnitStuckGames) / Double(max(1, st.games)) * 100.0
            let redSubPct = st.totalSubwayMoves > 0 ? Double(st.redundantSubwayMoves) / Double(st.totalSubwayMoves) * 100.0 : 0.0
            let blkAvg = Double(st.blackUsedTotal) / Double(max(1, st.games))
            let dblAvg = Double(st.doubleMovesTotal) / Double(max(1, st.games))
            let dblEarly = st.doubleMovesTotal > 0 ? Double(st.doubleMovesBeforeSlot7) / Double(st.doubleMovesTotal) * 100.0 : 0.0
            let detMs = st.totalDetDecisionMs / Double(max(1, st.detDecisions))
            let xMs = st.totalMrXDecisionMs / Double(max(1, st.mrxDecisions))
            print(String(
                format: "Lv.%d | DetWR:%5.1f%% | AvgCap:%4.1f | <Slot8:%4.1f%% | NM:%4.2f | Stuck(All/Any):%4.1f%%/%4.1f%% | RedSub:%4.1f%% | Blk:%3.1f(Corr:%d,PostRev:%d) | 2x:%3.1f(Early:%4.1f%%) | ms(D/X):%.2f/%.2f",
                lv, wr, avgCap, earlyPct, nm, stuckAllPct, stuckAnyPct, redSubPct, blkAvg, st.blackExclusiveCorridor, st.blackPostReveal, dblAvg, dblEarly, detMs, xMs
            ))
        }
        print("Total BeliefSet Soundness Violations (must be 0): \(totalBeliefViolations)")
    }

    static func runWatchGame(
        fast: FastCityGraph,
        detLv: DifficultyLevel,
        mrxLv: DifficultyLevel,
        preset: String,
        turnOrder: DetectiveTurnOrder,
        seed: UInt64
    ) throws {
        let cfg = try makeConfig(preset: preset, turnOrder: turnOrder, seed: seed)
        var state = try Classic1983RuleSet.newGame(graph: fast.graph, config: cfg)
        var rng = SeededGenerator(seed: cfg.seed &* 6364136223846793005 &+ 1442695040888963407)
        let dProf = DetectiveAIProfile.default(for: detLv)
        let xProf = MrXAIProfile.default(for: mrxLv)

        func name(_ id: Int) -> String {
            let ko = fast.graph.nodesById[id]?.nameKo ?? "?"
            return "#\(id)(\(ko))"
        }

        print("=== LIVE PLAYTEST WATCH: Det Lv.\(detLv.rawValue) (\(detLv.titleKo)) vs Mr.X Lv.\(mrxLv.rawValue) (\(mrxLv.titleKo)) | Seed \(seed) ===")
        print("Start: Mr.X = \(name(state.secret.startNode)) | Police = \(state.pub.policeUnits.map { "\($0.id):\(name($0.node))" }.joined(separator: ", "))")

        while !state.pub.isFinished {
            switch state.pub.phase {
            case .mrXTurn, .mrXDoubleMoveSecondStep:
                let mv = MrXAISolver.selectMove(fast: fast, state: state, profile: xProf, rng: &rng)!
                let fromN = state.secret.currentNode
                state = try Classic1983RuleSet.applyMrXMove(graph: fast.graph, state: state, command: mv)
                let revTag = state.pub.travelLog.last?.isRevealSlot == true ? " 🚨[REVEAL]" : ""
                let dmTag = mv.activateDoubleMove ? " ⚡[2X-START]" : ""
                let blkTag = mv.useBlackTicket ? " 🖤[BLACK via \(mv.actualTransport.rawValue)]" : " [\(mv.actualTransport.rawValue)]"
                let belief = FastBeliefState.build(fast: fast, publicState: state.pub, evasionBeta: 0.65)
                print(String(format: "Slot %2d | Mr.X %@ -> %@%@%@%@ | |B|=%2d H=%.2fb", state.pub.slot, name(fromN), name(mv.toNode), blkTag, dmTag, revTag, belief.candidates.count, belief.entropyBits))

            case .policeTurn(let uIdx):
                let mv = DetectiveAISolver.selectMove(fast: fast, publicState: state.pub, unitIndex: uIdx, profile: dProf, rng: &rng)!
                let unit = state.pub.policeUnits[uIdx]
                state = try Classic1983RuleSet.applyPoliceMove(graph: fast.graph, state: state, command: mv)
                let minD = fast.policeDistance(mv.toNode, state.secret.currentNode)
                let closeTag = (minD == 1) ? " 🔥[NEAR-MISS!]" : (minD == 0 ? " 🚨[ARREST!!]" : "")
                print("        | \(unit.id) \(name(unit.node)) -> \(name(mv.toNode)) [\(mv.transport.rawValue)] (dToX=\(minD))\(closeTag)")

            case .policeFlexibleTurn:
                let uIdx = Classic1983RuleSet.movablePoliceUnitIndices(graph: fast.graph, state: state.pub)[0]
                let mv = DetectiveAISolver.selectMove(fast: fast, publicState: state.pub, unitIndex: uIdx, profile: dProf, rng: &rng)!
                let unit = state.pub.policeUnits[uIdx]
                state = try Classic1983RuleSet.applyPoliceMove(graph: fast.graph, state: state, command: mv)
                let minD = fast.policeDistance(mv.toNode, state.secret.currentNode)
                print("        | \(unit.id) \(name(unit.node)) -> \(name(mv.toNode)) [\(mv.transport.rawValue)] (dToX=\(minD))")

            case .finished:
                break
            }
        }

        let nms = DeductionEngine.detectNearMissMoments(graph: fast.graph, fullState: state)
        print("=== RESULT: \(state.pub.phase) at Slot \(state.pub.slot) | Near-Misses: \(nms.count) | Mr.X Wallet Left: T:\(state.pub.mrXWallet.taxi) B:\(state.pub.mrXWallet.bus) M:\(state.pub.mrXWallet.subway) Blk:\(state.pub.mrXWallet.black) 2x:\(state.pub.mrXWallet.doubleMove) ===")
    }
}
