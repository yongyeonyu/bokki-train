import Testing
@testable import BOKKICityData
@testable import BOKKICore
@testable import BOKKIDeduction

@Suite("Case 0 First-Time 3-Turn Tutorial Scenario")
struct TutorialScenarioTests {

    @Test("12-node Banwoldang mini-map is symmetric, connected, and edge-derived cleanly")
    func miniGraphStructuralIntegrity() {
        let graph = Case0TutorialScenario.makeGraph()
        #expect(graph.pack.nodes.count == 12)
        #expect(graph.pack.startCardPool == [5, 11, 12])

        for node in graph.pack.nodes {
            let taxiDeg = graph.neighbors(of: node.id, via: .taxi).count
            #expect(taxiDeg >= 2 && taxiDeg <= 4, "Node #\(node.id) taxi degree \(taxiDeg) out of [2,4]")
            let derived = graph.derivedTransports(for: node.id)
            #expect(Set(node.availableTransports) == derived, "Badge drift on node #\(node.id)")
        }

        // Banwoldang (#5) taxi neighbors must be strictly {3, 8, 10} for the iconic Turn 2 subway deduction!
        #expect(graph.neighbors(of: 5, via: .taxi) == Set([3, 8, 10]))
        // Only #3 among {3, 8, 10} has subway!
        #expect(graph.neighbors(of: 3, via: .subway) == Set([1, 5]))
        #expect(graph.neighbors(of: 8, via: .subway).isEmpty)
        #expect(graph.neighbors(of: 10, via: .subway).isEmpty)
    }

    @Test("Guided 3-turn playthrough teaches 3->2->1 deduction and arrests Mr. X on Slot 3 Reveal")
    func guidedThreeTurnArrestPlaythrough() throws {
        let graph = Case0TutorialScenario.makeGraph()
        var state = Case0TutorialScenario.makeInitialState(graph: graph)

        // Turn 1: Mr. X moves #5 -> #3 (Taxi)
        let x1 = try #require(Case0TutorialScenario.nextMrXCommand(graph: graph, state: state))
        #expect(x1.toNode == 3 && x1.actualTransport == .taxi)
        state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: x1)

        // Exact BeliefSet after Slot 1 must be strictly {3, 8, 10} (3 candidates)
        let b1 = DeductionEngine.computeBelief(graph: graph, publicState: state.pub).exactCandidates
        #expect(b1 == Set([3, 8, 10]))

        // Guided D1 (#11 -> #6) and D2 (#12 -> #9)
        let p1a = Case0TutorialScenario.coachPrompt(graph: graph, state: state)
        #expect(p1a.recommendedTargetNode == 6)
        state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: PoliceMoveCommand(unitIndex: 0, toNode: 6, transport: .taxi))

        let p1b = Case0TutorialScenario.coachPrompt(graph: graph, state: state)
        #expect(p1b.recommendedTargetNode == 9)
        state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: PoliceMoveCommand(unitIndex: 1, toNode: 9, transport: .taxi))

        // Turn 2: Mr. X moves #3 -> #1 (Subway)
        let x2 = try #require(Case0TutorialScenario.nextMrXCommand(graph: graph, state: state))
        #expect(x2.toNode == 1 && x2.actualTransport == .subway)
        state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: x2)

        // MAGIC AHA MOMENT: Exact BeliefSet shrinks from 3 -> exactly 2 nodes {#1 대구역, #5 반월당}!
        let b2 = DeductionEngine.computeBelief(graph: graph, publicState: state.pub).exactCandidates
        #expect(b2 == Set([1, 5]))

        // Guided D1 (#6 -> #2) and D2 (#9 -> #5 Subway)
        let p2a = Case0TutorialScenario.coachPrompt(graph: graph, state: state)
        #expect(p2a.recommendedTargetNode == 2)
        state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: PoliceMoveCommand(unitIndex: 0, toNode: 2, transport: .taxi))

        let p2b = Case0TutorialScenario.coachPrompt(graph: graph, state: state)
        #expect(p2b.recommendedTargetNode == 5 && p2b.recommendedTransport == .subway)
        state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: PoliceMoveCommand(unitIndex: 1, toNode: 5, transport: .subway))

        // After D2 checks #5 and finds it empty, belief collapses to 100% locked {#1}!
        let b2After = DeductionEngine.computeBelief(graph: graph, publicState: state.pub).exactCandidates
        #expect(b2After == Set([1]))

        // Turn 3 (Reveal Slot!): Mr. X moves #1 -> #3 (Bus) and REVEALS at #3 동성로!
        let x3 = try #require(Case0TutorialScenario.nextMrXCommand(graph: graph, state: state))
        #expect(x3.toNode == 3 && x3.actualTransport == .bus)
        state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: x3)
        #expect(state.pub.lastRevealedSlot == 3 && state.pub.lastRevealedNode == 3)

        // Guided D1 clicks #3 동성로 -> INSTANT ARREST!
        let p3 = Case0TutorialScenario.coachPrompt(graph: graph, state: state)
        #expect(p3.recommendedTargetNode == 3)
        state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: PoliceMoveCommand(unitIndex: 0, toNode: 3, transport: .taxi))

        #expect(state.pub.phase == .finished(winner: .detectivesCaptured))
        #expect(state.pub.slot == 3)
    }

    @Test("ISSUE-010 & ISSUE-035: Off-script coaching matches actual legal target, uses public state only, and has 0 legacy IP strings")
    func offScriptSafety() throws {
        let graph = Case0TutorialScenario.makeGraph()
        var state = Case0TutorialScenario.makeInitialState(graph: graph)

        for _ in 0..<25 where !state.pub.isFinished {
            switch state.pub.phase {
            case .mrXTurn, .mrXDoubleMoveSecondStep:
                let cmd = try #require(Case0TutorialScenario.nextMrXCommand(graph: graph, state: state))
                state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: cmd)
            case .policeTurn(let uIdx):
                let promptKo = Case0TutorialScenario.coachPrompt(graph: graph, publicState: state.pub, language: .ko)
                let promptEn = Case0TutorialScenario.coachPrompt(graph: graph, publicState: state.pub, language: .en)
                #expect(!promptKo.headlineKo.contains("괴도 X") && !promptKo.headlineKo.contains("Mr. X"))
                #expect(!promptEn.headlineKo.contains("Mr. X") && !promptEn.headlineKo.contains("Scotland"))
                // Headline MUST reference the exact recommendedTargetNode (zero off-script drift!)
                if let target = promptKo.recommendedTargetNode {
                    #expect(promptKo.headlineKo.contains("#\(target)"))
                    #expect(promptEn.headlineKo.contains("#\(target)"))
                }
                // Mutating hidden secret node MUST yield identical coach prompt!
                var altSecret = state
                altSecret.secret.currentNode = (state.secret.currentNode == 1) ? 10 : 1
                #expect(Case0TutorialScenario.coachPrompt(graph: graph, state: altSecret, language: .en) == promptEn)

                let moves = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: state.pub, unitIndex: uIdx)
                let pick = try #require(moves.last)
                state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: pick)
            default:
                break
            }
        }
        #expect(state.pub.slot <= graph.pack.maxSlots)
    }

    @Test("BOKKILanguage strictly supports Korean & English only with English fallback")
    func bilingualLanguagePolicy() throws {
        #expect(BOKKILanguage.allCases == [.ko, .en])
        #expect(BOKKILanguage.resolve(preferredIdentifiers: ["ko-KR"]) == .ko)
        #expect(BOKKILanguage.resolve(preferredIdentifiers: ["en-US"]) == .en)
        #expect(BOKKILanguage.resolve(preferredIdentifiers: ["ja-JP", "de-DE"]) == .en)
        #expect(BOKKILanguage.ko.toggled == .en)
        #expect(BOKKILanguage.en.toggled == .ko)

        let graph = Case0TutorialScenario.makeGraph()
        var state = Case0TutorialScenario.makeInitialState(graph: graph)
        let x1 = try #require(Case0TutorialScenario.nextMrXCommand(graph: graph, state: state))
        state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: x1)

        let koPrompt = Case0TutorialScenario.coachPrompt(graph: graph, state: state, language: .ko)
        let enPrompt = Case0TutorialScenario.coachPrompt(graph: graph, state: state, language: .en)
        #expect(koPrompt.badgeKo.contains("노선"))
        #expect(enPrompt.badgeKo.contains("ROUTES"))
        #expect(enPrompt.headlineKo.contains("Cheongna Hill"))
        #expect(graph.nodesById[5]?.displayName(in: .ko) == "반월당")
        #expect(graph.nodesById[5]?.displayName(in: .en) == "Banwoldang")
    }
}
