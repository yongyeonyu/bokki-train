import Testing
import Foundation
import BOKKICore
import BOKKIDeduction
import BOKKICityData

struct DaeguCampaignTests {
    @Test func progression() throws {
        let full = try CityGraph.loadBundledDaegu()
        for (i, stage) in DaeguCampaignStage.allCases.enumerated() {
            let (g, s) = try stage.start(seed: 7)
            let ids = Set(g.allNodeIds())
            #expect(ids.count == [12,28,52,100,100][i])
            #expect(s.pub.maxSlots == [6,12,18,24,20][i])
            #expect(s.pub.policeUnits.count == [2,3,4,4,4][i])
            #expect(s.pub.revealSlots == [[3,6],[3,7,11],[3,8,13,18],[3,8,13,18,24],[3,7,11,15,19]][i])
            #expect(s.pub.enablesInvestigationActions == [1,2,4].contains(i))
            #expect(Set(g.pack.startCardPool).isSubset(of: ids))
            #expect(Set(g.pack.startCardPool).count > stage.detectives)
            #expect(g.multiSourceHopDistances(from: [1]).count == ids.count)
            if stage == .night {
                #expect(ids.isSuperset(of: [1,26,80,86]))
                #expect(g.pack.edges.contains { $0.transport == .corridor })
            }
            if stage == .downtown || stage == .night {
                #expect(g.pack.edges == full.pack.edges.filter { ids.contains($0.from) && ids.contains($0.to) })
                for n in g.pack.nodes {
                    #expect(Set(n.availableTransports) == g.derivedTransports(for: n.id))
                }
            }
        }
    }

    @Test func canvassBoundaryAndBudget() throws {
        let (g, initial) = try DaeguCampaignStage.night.start(seed: 9)
        var s = initial
        s.pub.phase = .policeTurn(unitIndex: 0)
        let origin = s.pub.policeUnits[0].node
        let distances = g.multiSourceHopDistances(from: [origin], includeCorridor: true)
        for distance in [2,3] {
            s.secret.currentNode = try #require(distances.first { $0.value == distance }?.key)
            try InvestigationRules.perform(.canvass, unit: 0, graph: g, state: &s)
            #expect(s.pub.investigation?.radioLog.last == .canvass(slot: 0, origin: origin, detectedWithin2Hops: distance == 2))
            #expect(s.pub.lastRevealedNode == nil)
        }
        #expect(throws: RuleError.self) { try InvestigationRules.perform(.canvass, unit: 0, graph: g, state: &s) }
    }

    @Test func checkpointBudgetAndTurnOwnership() throws {
        let (graph, initial) = try DaeguCampaignStage.downtown.start(seed: 41)
        var state = initial
        func place(_ index: Int) throws {
            try InvestigationRules.perform(.checkpoint, unit: index, graph: graph, state: &state)
        }
        #expect(throws: RuleError.invalidPhase) { try place(0) }
        state.pub.phase = .policeTurn(unitIndex: 0)
        #expect(throws: RuleError.invalidPhase) { try place(1) }
        try place(0)
        #expect(throws: RuleError.invalidPhase) { try place(0) }
        state.pub.phase = .policeTurn(unitIndex: 1)
        try place(1)
        state.pub.phase = .policeTurn(unitIndex: 2)
        #expect(throws: RuleError.invalidPhase) { try place(2) }
        #expect(state.pub.investigation?.checkpoints == 0)
        #expect(state.pub.investigation?.radioLog.count == 2)
        let encoded = try JSONEncoder().encode(state.pub)
        #expect(try JSONDecoder().decode(PublicGameState.self, from: encoded) == state.pub)
    }

    @Test func checkpointWindow() throws {
        let (g, initial) = try DaeguCampaignStage.lastTrain.start(seed: 1)
        var s = initial
        s.pub.phase = .policeTurn(unitIndex: 0)
        s.pub.policeUnits[0].node = 1
        try InvestigationRules.perform(.checkpoint, unit: 0, graph: g, state: &s)
        s.pub.policeUnits[0].node = 2
        s.pub.phase = .mrXTurn
        s.secret.currentNode = try #require(g.neighbors(of: 1, via: .taxi).first)
        for slot in [1,2,4] {
            s.pub.slot = slot - 1
            let move = try #require(Classic1983RuleSet.legalMrXMoves(graph: g, state: s).first { $0.toNode == 1 && $0.activateDoubleMove })
            let next = try Classic1983RuleSet.applyMrXMove(graph: g, state: s, command: move)
            #expect(next.pub.travelLog.last?.revealedNode == (slot <= 2 ? 1 : nil))
            #expect(next.pub.investigation?.expiresAfter[1] == (slot == 1 ? 2 : nil))
            if slot <= 2 { #expect(next.pub.investigation?.radioLog.last == .alarm(slot: slot, node: 1)) }
        }
    }

    @Test func gatesAndOccupancy() throws {
        let (g, initial) = try DaeguCampaignStage.lastTrain.start(seed: 2)
        var s = initial
        #expect(s.pub.escapeGateNodes == [27,74])
        for gate in s.pub.escapeGateNodes {
            s.secret.currentNode = try #require(g.neighbors(of: gate, viaTicket: .black).first)
            let move = try #require(Classic1983RuleSet.legalMrXMoves(graph: g, state: s).first { $0.toNode == gate && !$0.activateDoubleMove })
            s.pub.slot = 10
            #expect(try Classic1983RuleSet.applyMrXMove(graph: g, state: s, command: move).pub.escapedAtGate == nil)
            s.pub.slot = 11
            let result = try Classic1983RuleSet.applyMrXMove(graph: g, state: s, command: move)
            #expect(result.pub.escapedAtGate == gate)
            #expect(result.pub.phase == .finished(winner: .mrXSurvived24Slots))
            var blocked = s
            blocked.pub.policeUnits[0].node = gate
            #expect(throws: RuleError.destinationOccupiedByPolice) { try Classic1983RuleSet.applyMrXMove(graph: g, state: blocked, command: move) }
        }
    }

    @Test func classicIsolation() throws {
        let (g, initial) = try DaeguCampaignStage.citywide.start(seed: 3)
        var s = initial
        s.pub.phase = .policeTurn(unitIndex: 0)
        #expect(throws: RuleError.self) { try InvestigationRules.perform(.checkpoint, unit: 0, graph: g, state: &s) }
        let encoded = try JSONEncoder().encode(s.pub)
        #expect(!String(decoding: encoded, as: UTF8.self).contains("investigation"))
        let pub = try JSONDecoder().decode(PublicGameState.self, from: encoded)
        #expect(pub.escapeGateNodes.isEmpty && pub.escapeGateOpenSlot == nil)
    }

    @Test func mediatorUsesOnlyPublicInformation() throws {
        let (graph, initial) = try DaeguCampaignStage.downtown.start(seed: 8)
        var a = initial
        a.pub.phase = .policeTurn(unitIndex: 0)
        var b = a
        b.secret.currentNode = try #require(graph.allNodeIds().first {
            $0 != a.secret.currentNode && !a.pub.occupiedPoliceNodes.contains($0)
        })
        #expect(a.secret != b.secret)
        for language in BOKKILanguage.allCases {
            func advice(_ pub: PublicGameState) -> HQMediationAdvice {
                HQMediatorEngine.advise(graph: graph, publicState: pub,
                    belief: DeductionEngine.computeBelief(graph: graph, publicState: pub), language: language)
            }
            let brief = advice(a.pub)
            #expect(brief == advice(b.pub))
            #expect(!brief.headline.isEmpty && !brief.body.isEmpty)
            #expect(brief.recommendedUnitIndex == 0)
            #expect(brief.body.contains(language == .ko ? "김반장" : "Chief Kim"))
            let id = try #require(brief.focusStationId)
            let station = try #require(graph.nodesById[id])
            #expect(brief.body.contains("\(station.displayName(in: language))(#\(id))"))
            #expect(Classic1983RuleSet.legalPoliceMoves(graph: graph, state: a.pub, unitIndex: 0).contains { $0.toNode == id })
        }
    }

    @Test func mediatorWarnsAboutUnguardedGates() throws {
        let (graph, initial) = try DaeguCampaignStage.lastTrain.start(seed: 9)
        var pub = initial.pub
        pub.slot = 11
        pub.phase = .policeTurn(unitIndex: 1)
        pub.policeUnits[0].node = 27
        for language in BOKKILanguage.allCases {
            let result = HQMediatorEngine.advise(graph: graph, publicState: pub,
                belief: DeductionEngine.computeBelief(graph: graph, publicState: pub), language: language)
            #expect(result.body.contains("(#74)"))
            #expect(!result.body.components(separatedBy: ". ").first!.contains("(#27)"))
            #expect(result.body.contains("🛡️"))
        }
    }

    @Test func coachingUsesFirstPublicOccurrenceOnly() {
        for language in BOKKILanguage.allCases {
            var log: [TravelLogEntry] = []
            for ticket in [TicketType.taxi, .subway, .bus, .black] {
                let step = ticket == .black ? 1 : nil
                let entry = TravelLogEntry(slot: log.count + 1, publicTicket: ticket,
                                           isRevealSlot: false, revealedNode: nil, isDoubleMoveStep: step)
                let first = FieldCoach.firstClues(in: log + [entry], language: language)
                #expect(first.count == (ticket == .taxi ? 0 : ticket == .black ? 2 : 1))
                log.append(entry)
                #expect(FieldCoach.firstClues(in: log + [entry], language: language).isEmpty)
            }
        }
    }

    @Test func mediatorPrioritizesPublicCapture() throws {
        let graph = Case0TutorialScenario.makeGraph()
        var pub = Case0TutorialScenario.makeInitialState(graph: graph).pub
        pub.phase = .policeTurn(unitIndex: 0)
        pub.lastRevealedNode = 6
        let advice = HQMediatorEngine.advise(graph: graph, publicState: pub,
            belief: DeductionEngine.computeBelief(graph: graph, publicState: pub), language: .ko)
        #expect(advice.focusStationId == 6)
        #expect(advice.body.contains("청라언덕(#6)"))
    }
}
