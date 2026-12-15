import Testing
import Foundation
import BOKKICityData
import BOKKICore
import BOKKIDeduction
import BOKKIAI

@Suite("5-Tier Zero-Cheating AI Engine & Calibration")
struct BOKKIAITests {

    @Test("ISSUE-038: Zero-Cheating Invariant — Distinct hidden trajectories with identical public log yield bit-identical PublicGameState wire bytes & AI output")
    func testDetectiveAIZeroCheatingInvariant() throws {
        let graph = try CityGraph.loadBundledDaegu()
        let fast = FastCityGraph(graph: graph)

        let base = try Classic1983RuleSet.newGame(
            graph: graph,
            config: GameConfig(
                matchId: "zero-cheat-test",
                detectiveCount: 4,
                bobbyCount: 0,
                turnOrder: .fixed1983,
                seed: 42,
                commitmentNonceHex: "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
            )
        )
        let taxiMoves = Classic1983RuleSet.legalMrXMoves(graph: graph, state: base).filter { !$0.activateDoubleMove && !$0.useBlackTicket && $0.actualTransport == .taxi }
        #expect(taxiMoves.count >= 2)
        // Execute TWO genuinely different hidden taxi moves from the same start -> different secret.currentNode, identical public projection!
        let state1 = try Classic1983RuleSet.applyMrXMove(graph: graph, state: base, command: taxiMoves[0])
        let state2 = try Classic1983RuleSet.applyMrXMove(graph: graph, state: base, command: taxiMoves[1])

        #expect(state1.secret.currentNode != state2.secret.currentNode)
        let enc = JSONEncoder()
        enc.outputFormatting = [.sortedKeys]
        let bytes1 = try enc.encode(state1.pub)
        let bytes2 = try enc.encode(state2.pub)
        #expect(bytes1 == bytes2, "Public wire serialization leaked secret trajectory!")

        for level in DifficultyLevel.allCases {
            let prof = DetectiveAIProfile.default(for: level)
            var rng1 = SeededGenerator(seed: 12345)
            var rng2 = SeededGenerator(seed: 12345)
            let out1 = DetectiveAISolver.selectMove(fast: fast, publicState: state1.pub, unitIndex: 0, profile: prof, rng: &rng1)
            let out2 = DetectiveAISolver.selectMove(fast: fast, publicState: state2.pub, unitIndex: 0, profile: prof, rng: &rng2)
            #expect(out1 == out2, "Detective Lv.\(level.rawValue) diverged on hidden state!")
        }
    }

    @Test("Double-Move BeliefSet Soundness holds in both FastBeliefState and DeductionEngine across 30 full AI games")
    func testDoubleMoveBeliefSoundness() throws {
        let graph = try CityGraph.loadBundledDaegu()
        let fast = FastCityGraph(graph: graph)
        let detProf = DetectiveAIProfile.default(for: .chiefInspector)
        let mrxProf = MrXAIProfile.default(for: .grandmaster)
        var sawDoubleMove = false

        for seed in UInt64(100)...129 {
            var state = try Classic1983RuleSet.newGame(graph: graph, config: GameConfig.competitiveFourDetective(turnOrder: .fixed1983, seed: seed))
            var rng = SeededGenerator(seed: seed * 313)
            var steps = 0

            while !state.pub.isFinished && steps < 300 {
                steps += 1
                switch state.pub.phase {
                case .mrXTurn, .mrXDoubleMoveSecondStep:
                    let mv = MrXAISolver.selectMove(fast: fast, state: state, profile: mrxProf, rng: &rng)!
                    if mv.activateDoubleMove { sawDoubleMove = true }
                    state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: mv)
                case .policeTurn(let uIdx):
                    let mv = DetectiveAISolver.selectMove(fast: fast, publicState: state.pub, unitIndex: uIdx, profile: detProf, rng: &rng)!
                    state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: mv)
                case .policeFlexibleTurn:
                    let uIdx = Classic1983RuleSet.movablePoliceUnitIndices(graph: graph, state: state.pub)[0]
                    let mv = DetectiveAISolver.selectMove(fast: fast, publicState: state.pub, unitIndex: uIdx, profile: detProf, rng: &rng)!
                    state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: mv)
                case .finished:
                    break
                }

                if !state.pub.isFinished && state.pub.phase == .mrXTurn {
                    let fb = FastBeliefState.build(fast: fast, publicState: state.pub, evasionBeta: 0.65)
                    #expect(fb.candidates.contains(state.secret.currentNode))
                    let db = DeductionEngine.computeBelief(graph: graph, publicState: state.pub)
                    #expect(db.exactCandidates.contains(state.secret.currentNode))
                }
            }
        }
        #expect(sawDoubleMove, "Expected at least one Double Move during 30 Lv.5 Mr. X games")
    }

    @Test("5-Tier Skill Separation: Lv.5 decisively outperforms Lv.1 on both Detective and Mr. X sides")
    func testFiveTierSkillSeparation() throws {
        let graph = try CityGraph.loadBundledDaegu()
        let fast = FastCityGraph(graph: graph)

        func runWinCount(detLv: DifficultyLevel, mrxLv: DifficultyLevel, count: Int) throws -> Int {
            let dProf = DetectiveAIProfile.default(for: detLv)
            let xProf = MrXAIProfile.default(for: mrxLv)
            var detWins = 0
            for i in 0..<count {
                var state = try Classic1983RuleSet.newGame(graph: graph, config: GameConfig.competitiveFourDetective(turnOrder: .fixed1983, seed: UInt64(500 + i * 19)))
                var rng = SeededGenerator(seed: UInt64(900 + i * 41))
                while !state.pub.isFinished {
                    switch state.pub.phase {
                    case .mrXTurn, .mrXDoubleMoveSecondStep:
                        let mv = MrXAISolver.selectMove(fast: fast, state: state, profile: xProf, rng: &rng)!
                        state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: mv)
                    case .policeTurn(let uIdx):
                        let mv = DetectiveAISolver.selectMove(fast: fast, publicState: state.pub, unitIndex: uIdx, profile: dProf, rng: &rng)!
                        state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: mv)
                    case .policeFlexibleTurn:
                        let uIdx = Classic1983RuleSet.movablePoliceUnitIndices(graph: graph, state: state.pub)[0]
                        let mv = DetectiveAISolver.selectMove(fast: fast, publicState: state.pub, unitIndex: uIdx, profile: dProf, rng: &rng)!
                        state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: mv)
                    case .finished:
                        break
                    }
                }
                if state.pub.phase == .finished(winner: .detectivesCaptured) || state.pub.phase == .finished(winner: .detectivesSurroundedMrX) {
                    detWins += 1
                }
            }
            return detWins
        }

        let det5VsX1 = try runWinCount(detLv: .grandmaster, mrxLv: .rookie, count: 16)
        let det1VsX5 = try runWinCount(detLv: .rookie, mrxLv: .grandmaster, count: 16)
        let detApexVsX1 = try runWinCount(detLv: .apex, mrxLv: .rookie, count: 10)
        let det1VsXApex = try runWinCount(detLv: .rookie, mrxLv: .apex, count: 10)
        #expect(det5VsX1 >= 13, "Lv.5 Detectives should crush Lv.1 Mr. X (got \(det5VsX1)/16)")
        #expect(det1VsX5 <= 3, "Lv.5 Mr. X should crush Lv.1 Detectives (got detWins=\(det1VsX5)/16)")
        #expect(detApexVsX1 >= 9, "Lv.6 APEX Detectives should dominate Lv.1 Mr. X (got \(detApexVsX1)/10)")
        #expect(det1VsXApex <= 2, "Lv.6 APEX Mr. X should dominate Lv.1 Detectives (got detWins=\(det1VsXApex)/10)")
    }

    @Test("DifficultyGraduationEngine handles T2->T3 cliff bridge and diagnostic rescue cleanly")
    func testDifficultyGraduationFlow() {
        // 2 dominant T2 wins -> triggers T2->T3 anti-cliff bridge (NOT abrupt radar yank)
        let t2History = [
            MatchSummaryForFlow(side: .detective, tier: .inspector, didWin: true, endSlot: 13),
            MatchSummaryForFlow(side: .detective, tier: .inspector, didWin: true, endSlot: 14)
        ]
        if case .bridgeT2ToT3 = DifficultyGraduationEngine.evaluate(recentSameRoleAndTier: t2History) {
            // Expected
        } else {
            Issue.record("Expected T2->T3 bridge recommendation")
        }

        // 3 losses with Sincheon corridor escapes -> corridor pulse diagnostic rescue without insulting downgrade
        let corrLosses = [
            MatchSummaryForFlow(side: .detective, tier: .chiefInspector, didWin: false, endSlot: 24, mrXUsedCorridorEscape: true),
            MatchSummaryForFlow(side: .detective, tier: .chiefInspector, didWin: false, endSlot: 24, mrXUsedCorridorEscape: true),
            MatchSummaryForFlow(side: .detective, tier: .chiefInspector, didWin: false, endSlot: 24, mrXUsedCorridorEscape: false)
        ]
        if case .diagnosticRescue(_, let suggestLower) = DifficultyGraduationEngine.evaluate(recentSameRoleAndTier: corrLosses) {
            #expect(suggestLower == nil)
        } else {
            Issue.record("Expected corridor diagnostic rescue")
        }
    }
}
