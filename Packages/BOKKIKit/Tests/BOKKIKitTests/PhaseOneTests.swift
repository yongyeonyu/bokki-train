import Foundation
import Testing
import BOKKICityData
@testable import BOKKICore
@testable import BOKKIDeduction
import BOKKIAI

private typealias Rules = Classic1983RuleSet
private struct Round {
    let graph: CityGraph
    let initial: FullGameState
    var state: FullGameState
    var actions = [RecordedAction]()
    let scenario: SoloCase

    init(_ scenario: SoloCase = .classic4D, seed: UInt64 = 1983,
         order: DetectiveTurnOrder = .fixed1983) throws {
        self.scenario = scenario
        let base = try CityGraph.loadBundledDaegu()
        var config = try GameConfig.officialPreset(playerCount: scenario == .patrol ? 2 : scenario == .classic5D ? 6 : 5,
                                                   turnOrder: order, seed: seed)
        if scenario == .lab {
            config = .daeguCustom(terrain: TerrainTrial(nightStart: 13, mountainLimit: 4, iceDelay: 1,
                underground: .taxi, cable: .subway, exposeExpress: true), seed: seed)
        }
        graph = try config.terrain?.graph(from: base) ?? base
        initial = try Rules.newGame(graph: graph, config: config)
        state = initial
    }

    var journal: MatchJournal { .init(initial: initial, actions: actions) }
    func save(_ revision: UInt64 = 1, side: SoloSide = .detectives, level: Int = 5,
              rng: UInt64 = 0, as override: SoloCase? = nil) -> LocalMatchSave {
        LocalMatchSave(revision: revision, scenario: override ?? scenario, side: side, difficultyRaw: level,
            cityPackVersion: graph.pack.version, aiRNGState: rng, journal: journal, state: state)
    }

    mutating func step(double: Bool = false) throws {
        let board = Rules.scopedBoard(state)
        let micro = state.encounter != nil
        var map = graph
        if micro, let terrain = state.pub.terrain, let zone = TerrainTrial.zone(state.secret.currentNode) {
            map = terrain.microGraph(zone: zone)
        }
        if let i = Rules.movablePoliceUnitIndices(graph: map, state: board.pub).last {
            let options = Rules.legalPoliceMoves(graph: map, state: board.pub, unitIndex: i)
            let cmd = try #require(options.first { $0.toNode == board.secret.currentNode } ?? options.first)
            actions.append(.police(cmd))
            state = try micro ? Rules.applyEncounter(.police(cmd), state: state, macro: graph)
                : Rules.applyPoliceMove(graph: map, state: board, command: cmd)
        } else {
            let options = Rules.legalMrXMoves(graph: map, state: board)
            let cmd = try #require(options.first { $0.activateDoubleMove == double })
            actions.append(.phantom(cmd))
            state = try micro ? Rules.applyEncounter(.phantom(cmd), state: state, macro: graph)
                : Rules.applyMrXMove(graph: map, state: board, command: cmd)
        }
    }

    mutating func complete() throws {
        while !state.pub.isFinished || state.encounter != nil { try step() }
    }
}

@Suite("Phase 1a")
struct PhaseOneTests {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    var store: LocalMatchStore { LocalMatchStore(directory: directory) }

    @Test func standings() throws {
        var keys = Set<CareerKey>()
        for scenario in [SoloCase.classic4D, .classic5D, .patrol] {
            for order in [DetectiveTurnOrder.fixed1983, .freeCooperative] {
                let key = try scenario.standingsKey(turnOrder: order)
                #expect(try Round(scenario, order: order).state.pub.standingsKey == key)
                for side in [SoloSide.detectives, .phantom] {
                    for level in 1...6 { keys.insert(.init(standingsKey: key, side: side, difficultyRaw: level)) }
                }
            }
        }
        #expect(keys.count == 72)
    }

    @Test func resumeDouble() async throws {
        var round = try Round()
        try round.step(double: true)
        var rng = SeededGenerator(seed: 123)
        _ = rng.next()
        try await store.saveActive(round.save(rng: rng.rawState), replacing: nil)
        let restored = try #require(try await store.loadActive())
        #expect(restored.state.pub.phase == .mrXDoubleMoveSecondStep)
        var copy = SeededGenerator(restoringState: restored.aiRNGState)
        #expect(SeededGenerator(restoringState: 0).rawState == 0)
        let fast = FastCityGraph(graph: round.graph)
        let cmd = try #require(MrXAISolver.selectMove(fast: fast, state: round.state, profile: .default(for: .rookie), rng: &rng))
        let actual = MrXAISolver.selectMove(fast: fast, state: restored.state, profile: .default(for: .rookie), rng: &copy)
        #expect(actual == cmd && copy.rawState == rng.rawState)
    }

    @Test func replacement() async throws {
        let a = try Round(), b = try Round(.patrol)
        let db = store
        #expect(try await db.loadActive() == nil)
        try await db.saveActive(a.save(3), replacing: nil)
        try await db.saveActive(b.save(as: .tutorial), replacing: a.state.pub.matchId)
        #expect(try await db.loadActive()?.revision == 3)
        await #expect(throws: LocalMatchError.staleRevision) { try await db.saveActive(a.save(2), replacing: nil) }
        await #expect(throws: LocalMatchError.wrongMatch) { try await db.saveActive(b.save(), replacing: "wrong") }
        try await db.saveActive(b.save(), replacing: a.state.pub.matchId)
        try await db.discard(matchID: b.state.pub.matchId)
        for round in [a,b] {
            await #expect(throws: LocalMatchError.closedMatch) { try await db.saveActive(round.save(9), replacing: nil) }
        }
    }

    @Test func finishOnce() async throws {
        var round = try Round()
        try await store.saveActive(round.save(), replacing: nil)
        try round.complete()
        let final = round.save(2)
        try await store.saveActive(final, replacing: nil)
        let stats = try #require(try await store.finish(final))
        #expect(stats.games == 1)
        #expect(try await store.finish(final) == stats)
        #expect(try await store.loadActive() == nil)
        await #expect(throws: LocalMatchError.closedMatch) { try await store.saveActive(final, replacing: nil) }
        let key = CareerKey(standingsKey: round.state.pub.standingsKey, side: .detectives, difficultyRaw: 5)
        #expect(try await store.stats(for: key) == stats)
    }

    @Test func lab() async throws {
        var round = try Round(.lab)
        try await store.saveActive(round.save(), replacing: nil)
        #expect(try await store.loadActive()?.state == round.state)
        try round.complete()
        #expect(try await store.finish(round.save(2)) == nil)
        #expect(try await store.loadActive() == nil)
        let key = CareerKey(standingsKey: round.state.pub.standingsKey, side: .detectives, difficultyRaw: 5)
        #expect(try await store.stats(for: key) == nil)
    }

    @Test func archiveVersions() async throws {
        let round = try Round()
        try await store.saveActive(round.save(), replacing: nil)
        let file = directory.appendingPathComponent("solo-matches.json")
        let data = try Data(contentsOf: file)
        var root = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        var active = try #require(root["active"] as? [String: Any])
        root["schemaVersion"] = 0
        active["schemaVersion"] = 0
        root["active"] = active
        let old = try JSONSerialization.data(withJSONObject: root)
        try old.write(to: file)
        #expect(try await store.loadActive()?.schemaVersion == 1)
        #expect(try Data(contentsOf: file) == old)
        root["schemaVersion"] = 1
        active["schemaVersion"] = 1
        active["cityPackVersion"] = "wrong"
        root["active"] = active
        let wrong = try JSONSerialization.data(withJSONObject: root)
        for (bytes, error) in [(wrong, LocalMatchError.cityMismatch),
                               (Data(#"{"schemaVersion":9}"#.utf8), .unsupportedVersion(9)),
                               (Data("bad".utf8), .corruptFile)] {
            try bytes.write(to: file)
            await #expect(throws: error) { try await store.loadActive() }
            await #expect(throws: error) { try await store.saveActive(round.save(2), replacing: nil) }
            #expect(try Data(contentsOf: file) == bytes)
        }
    }

    @Test func invalidJournal() async throws {
        var r = try Round()
        try r.step()
        r.state.pub.policeVisitHistory = []
        let bad = r.save()
        await #expect(throws: LocalMatchError.invalidJournal) { try await store.saveActive(bad, replacing: nil) }
        r.state.pub.policeVisitHistory = r.initial.pub.policeVisitHistory
        r.state.pub.policeUnits[0].wallet.taxi += 1
        let altered = r.save()
        await #expect(throws: LocalMatchError.invalidJournal) { try await store.saveActive(altered, replacing: nil) }
    }

    @Test func review() throws {
        var r = try Round(order: .freeCooperative)
        #expect(throws: RuleError.postGameReplayUnavailableBeforeFinish) {
            try DeductionEngine.review(graph: r.graph, finalState: r.state, journal: r.journal)
        }
        try r.step(double: true)
        try r.complete()
        let report = try DeductionEngine.review(graph: r.graph, finalState: r.state, journal: r.journal)
        #expect(report.slots.map(\.slot) == Array(0...r.state.pub.slot))
        #expect(report.slots[1].doubleStep == 1 && report.slots[2].doubleStep == 2)
        #expect(report.slots.prefix(2).allSatisfy { $0.accuracyPercent == nil && $0.moves.isEmpty })
        var replay = r.initial
        func check(_ pub: PublicGameState) {
            let belief = DeductionEngine.computeBelief(graph: r.graph, publicState: pub)
            let row = report.slots[pub.slot]
            #expect(row.candidateCount == belief.exactCandidates.count)
            #expect(abs(row.entropyBits - belief.entropyBits) < 1e-8)
        }
        for (index, action) in r.actions.enumerated() {
            switch action {
            case .phantom(let cmd):
                check(replay.pub)
                replay = try Rules.applyMrXMove(graph: r.graph, state: replay, command: cmd)
            case .police(let cmd):
                let evaluated = DeductionEngine.evaluatePoliceMoves(graph: r.graph, publicState: replay.pub, unitIndex: cmd.unitIndex)
                let row = try #require(report.slots[replay.pub.slot].moves.first { $0.actionIndex == index })
                #expect(row.evaluation.command == cmd)
                #expect(row.evaluation.grade == evaluated.first { $0.command == cmd }?.grade)
                replay = try Rules.applyPoliceMove(graph: r.graph, state: replay, command: cmd)
            }
        }
        check(replay.pub)
        let slots = report.nearMisses.map(\.slot)
        #expect(slots == slots.sorted() && !slots.contains(1))
        #expect(report.nearMisses == DeductionEngine.detectNearMissMoments(graph: r.graph, fullState: r.state))
        #expect(DeductionEngine.accuracy([.brilliant, .best, .good, .inaccuracy, .blunder]) == 40)
    }

    @Test func bilingualSighting() throws {
        let graph = Case0TutorialScenario.makeGraph()
        var state = Case0TutorialScenario.makeInitialState(graph: graph)
        let cmd = try #require(Case0TutorialScenario.nextMrXCommand(graph: graph, state: state))
        state = try Rules.applyMrXMove(graph: graph, state: state, command: cmd)
        for lang in BOKKILanguage.allCases {
            let prompt = Case0TutorialScenario.coachPrompt(graph: graph, publicState: state.pub, language: lang)
            #expect(["#5", "#3", "#8", "#10", "#6", "D1"].allSatisfy { prompt.headlineKo.contains($0) })
        }
        state.pub.slot = 6
        state.pub.lastRevealedSlot = 6
        state.pub.lastRevealedNode = 6
        for lang in BOKKILanguage.allCases {
            let prompt = Case0TutorialScenario.coachPrompt(graph: graph, publicState: state.pub, language: lang)
            #expect(prompt.badgeKo.contains(lang == .ko ? "6턴" : "TURN-6"))
            #expect(prompt.headlineKo.contains(lang == .ko ? "6턴" : "Turn 6"))
        }
    }
}

extension PhaseOneTests {
    @Test func encounterCheckpoint() async throws {
        for seed in 1...200 {
            var round = try Round(.lab, seed: UInt64(seed))
            let moves = Rules.legalMrXMoves(graph: round.graph, state: round.state)
            guard let move = moves.first(where: { move in
                guard let zone = TerrainTrial.zone(move.toNode) else { return false }
                return round.state.pub.policeUnits.contains { TerrainTrial.zone($0.node) == zone }
            }) else { continue }
            round.state = try Rules.applyMrXMove(graph: round.graph, state: round.state, command: move)
            round.actions.append(.phantom(move))
            guard round.state.encounter != nil else { continue }
            var unresolved = round.state
            unresolved.pub.phase = .finished(winner: .detectivesCaptured)
            #expect(throws: RuleError.postGameReplayUnavailableBeforeFinish) {
                try DeductionEngine.review(graph: round.graph, finalState: unresolved, journal: round.journal)
            }
            try await store.saveActive(round.save(), replacing: nil)
            #expect(try await store.loadActive()?.state == round.state)
            try round.step()
            try await store.saveActive(round.save(2), replacing: nil)
            #expect(try await store.loadActive()?.state == round.state)
            return
        }
        Issue.record("Missing encounter fixture")
    }

    @Test func careerBySideAndLevel() async throws {
        var captures = 0, escapes = 0
        for seed in 1...6 {
            var round = try Round(.classic5D, seed: UInt64(seed))
            try round.complete()
            let capture = round.state.pub.phase == .finished(winner: .detectivesCaptured)
                || round.state.pub.phase == .finished(winner: .detectivesSurroundedMrX)
            if capture { captures += 1 } else { escapes += 1 }
            for side in [SoloSide.detectives, .phantom] {
                let db = LocalMatchStore(directory: directory.appendingPathComponent(side.rawValue))
                let save = round.save(side: side, level: seed)
                let stats = try #require(try await db.finish(save))
                #expect(stats.games == 1)
                #expect(stats.wins == (capture == (side == .detectives) ? 1 : 0))
                #expect(stats.fastestCaptureSlot == (capture && side == .detectives ? round.state.pub.slot : nil))
                #expect(stats.escapeWins == (!capture && side == .phantom ? 1 : 0))
            }
        }
        #expect(captures + escapes == 6)
    }
}

extension PhaseOneTests {
    @Test func delayedWriteWithinSameSlot() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        var round = try Round()
        try round.step()
        let beforePolice = round.save(2)
        try round.step()
        let afterPolice = round.save(3)
        #expect(beforePolice.state.pub.slot == afterPolice.state.pub.slot)
        try await store.saveActive(afterPolice, replacing: nil)
        await #expect(throws: LocalMatchError.staleRevision) {
            try await store.saveActive(beforePolice, replacing: nil)
        }
        #expect(try await store.loadActive()?.state == afterPolice.state)
    }

    @Test func persistedSideAndLevelBuckets() async throws {
        defer { try? FileManager.default.removeItem(at: directory) }
        let db = store
        for side in [SoloSide.detectives, .phantom] {
            for level in 1...6 {
                var round = try Round(.patrol, seed: UInt64(level))
                try round.complete()
                let save = round.save(side: side, level: level)
                let stats = try #require(try await db.finish(save))
                let key = CareerKey(standingsKey: round.state.pub.standingsKey, side: side, difficultyRaw: level)
                #expect(try await db.stats(for: key) == stats)
                let captured = round.state.pub.phase == .finished(winner: .detectivesCaptured)
                    || round.state.pub.phase == .finished(winner: .detectivesSurroundedMrX)
                #expect(stats.games == 1)
                #expect(stats.wins == (captured == (side == .detectives) ? 1 : 0))
                #expect(stats.escapeWins == (side == .phantom && !captured ? 1 : 0))
                #expect(stats.fastestCaptureSlot == (side == .detectives && captured ? round.state.pub.slot : nil))
            }
        }
    }
}

extension PhaseOneTests {
    @Test func simultaneousNearMisses() {
        let graph = Case0TutorialScenario.makeGraph()
        var state = Case0TutorialScenario.makeInitialState(graph: graph)
        state.pub.phase = .finished(winner: .detectivesCaptured)
        state.pub.slot = 3
        state.pub.policeVisitHistory = [[11,12], [3,8], [5,9]]
        for slot in 1...3 {
            state.pub.travelLog.append(.init(slot: slot, publicTicket: .taxi, isRevealSlot: false,
                revealedNode: nil, isDoubleMoveStep: slot <= 2 ? slot : nil))
            state.secret.trajectory.append(.init(slot: slot, fromNode: 10, toNode: 5,
                actualTransport: .taxi, ticketSpent: .taxi, usedDoubleMove: slot <= 2))
        }
        // #5 is the same station, #9 connects by subway only.
        let moments = DeductionEngine.detectNearMissMoments(graph: graph, fullState: state)
        #expect(moments.map(\.slot) == [2,2])
        #expect(moments.map(\.unitId) == ["D1","D2"])
    }
}
