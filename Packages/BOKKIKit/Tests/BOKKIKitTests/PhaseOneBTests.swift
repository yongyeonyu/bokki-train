import Foundation
import Testing
import BOKKICityData
import BOKKICore

private typealias Rules = Classic1983RuleSet

struct PhaseOneBTests {
    private let graph = try! CityGraph.loadBundledDaegu()

    private func table(_ count: Int = 4, order: DetectiveTurnOrder = .fixed1983) throws -> LocalTableSession {
        try .create(graph: graph, playerCount: count, seatNames: ["K", "D"],
                    turnOrder: order, seed: 1983)
    }

    private func reveal(_ game: inout LocalTableSession) throws {
        let id = try #require(game.activeSeat()?.id)
        try game.beginPeek(seatId: id, nowMs: 0)
        try game.completePeek(seatId: id, nowMs: 400)
    }

    private func checkHidden(_ game: LocalTableSession) {
        let view = game.visibleProjection()
        #expect(view.phantomCurrentNode == nil)
        #expect(view.phantomTrajectory == nil)
        #expect(view.phantomWallet == nil)
    }

    @Test func officialSeats() throws {
        let squads = [
            [[0, 1, 2, 3, 4]], [[0, 2], [1, 3]], [[0], [1], [2]],
            [[0], [1], [2], [3]], [[0], [1], [2], [3], [4]]
        ]
        for (offset, units) in squads.enumerated() {
            var game = try table(offset + 2)
            #expect(game.seats.count == offset + 2)
            #expect(game.seats[0].role == .phantom)
            #expect(game.seats[0].displayName == "K")
            #expect(game.seats.dropFirst().map(\.role) == units.map { .detectiveSquad(unitIndices: $0) })
            let patrols = game.state.pub.policeUnits.filter { $0.role == .bobby }.map(\.index)
            #expect(patrols == [[3, 4], [2, 3], [], [], []][offset])
            game.toggleSeatRotation(seatId: game.seats[1].id)
            #expect(game.seats[1].rotated180)
            #expect(!game.seats[0].rotated180)
            let data = try JSONEncoder().encode(game)
            #expect(try JSONDecoder().decode(LocalTableSession.self, from: data) == game)
        }
        #expect(throws: RuleError.invalidPlayerCount(7)) { try table(7) }
    }

    @Test func holdBoundaryAndCancellation() throws {
        var game = try table()
        let id = game.seats[0].id
        checkHidden(game)
        #expect(throws: TableSessionError.unauthorizedSeat) {
            try game.beginPeek(seatId: game.seats[1].id, nowMs: 0)
        }
        try game.beginPeek(seatId: id, nowMs: 100)
        checkHidden(game)
        #expect(throws: TableSessionError.peekDurationTooShort) {
            try game.completePeek(seatId: id, nowMs: 499)
        }
        checkHidden(game)
        try game.completePeek(seatId: id, nowMs: 500)
        #expect(game.visibleProjection().phantomCurrentNode == game.state.secret.currentNode)
        game.remaskImmediately()
        #expect(game.curtain == .maskedHandoff(nextSeatId: id))
        checkHidden(game)
        try game.beginPeek(seatId: id, nowMs: 600)
        game.remaskImmediately()
        #expect(throws: TableSessionError.peekNotStarted) { try game.completePeek(seatId: id, nowMs: 1000) }
    }

    @Test func expressAndPoliceHandoff() throws {
        var game = try table()
        let id = game.seats[0].id
        let first = try #require(Rules.legalMrXMoves(graph: graph, state: game.state).first { $0.activateDoubleMove })
        #expect(throws: TableSessionError.curtainClosed) {
            try game.applyPhantomMove(graph: graph, command: first, seatId: id, expectedSequence: 0)
        }
        try reveal(&game)
        try game.applyPhantomMove(graph: graph, command: first, seatId: id, expectedSequence: 0)
        #expect(game.state.pub.phase == .mrXDoubleMoveSecondStep)
        #expect(game.curtain == .revealed(seatId: id))
        #expect(game.visibleProjection().phantomTrajectory?.count == 1)
        let second = try #require(Rules.legalMrXMoves(graph: graph, state: game.state).first)
        #expect(throws: TableSessionError.sequenceMismatch) {
            try game.applyPhantomMove(graph: graph, command: second, seatId: id, expectedSequence: 0)
        }
        try game.applyPhantomMove(graph: graph, command: second, seatId: id, expectedSequence: 1)
        let detective = game.seats[1].id
        #expect(game.curtain == .maskedHandoff(nextSeatId: detective))
        checkHidden(game)
        try reveal(&game)
        checkHidden(game)
        let other = try #require(Rules.legalPoliceMoves(graph: graph, state: game.state.pub, unitIndex: 1).first)
        #expect(throws: TableSessionError.unauthorizedUnit) {
            try game.applyPoliceMove(graph: graph, command: other, seatId: detective, expectedSequence: 2)
        }
        let move = try #require(Rules.legalPoliceMoves(graph: graph, state: game.state.pub, unitIndex: 0)
            .first { $0.toNode != game.state.secret.currentNode })
        try game.applyPoliceMove(graph: graph, command: move, seatId: detective, expectedSequence: 2)
        #expect(game.commandSequence == 3)
        #expect(game.curtain == .maskedHandoff(nextSeatId: game.seats[2].id))
        checkHidden(game)
    }

    @Test func flexibleSeatChoiceAndWatchUnit() throws {
        var game = try table(3, order: .freeCooperative)
        try reveal(&game)
        let move = try #require(Rules.legalMrXMoves(graph: graph, state: game.state).first { !$0.activateDoubleMove })
        try game.applyPhantomMove(graph: graph, command: move, seatId: game.seats[0].id, expectedSequence: 0)
        let id = game.seats[2].id
        try game.beginPeek(seatId: id, nowMs: 0)
        try game.completePeek(seatId: id, nowMs: 400)
        checkHidden(game)
        let snapshot = WatchCompanionSnapshot.project(graph: graph, state: game.state, for: .detective,
                                                        sequence: 1, activeDetectiveUnitIndex: 1)
        let moves = Rules.legalPoliceMoves(graph: graph, state: game.state.pub, unitIndex: 1)
        #expect(snapshot.legalOptions.map(\.toNode) == moves.map(\.toNode))
        #expect(snapshot.isMyTurn)
        #expect(snapshot.activeDetectiveUnitIndex == 1)
        #expect(try JSONDecoder().decode(WatchCompanionSnapshot.self, from: JSONEncoder().encode(snapshot)) == snapshot)
        #expect(snapshot.secretCurrentNode == nil)
        let police = try #require(moves.first { $0.toNode != game.state.secret.currentNode })
        try game.applyPoliceMove(graph: graph, command: police, seatId: id, expectedSequence: 1)
        #expect(game.curtain == .revealed(seatId: id))
        #expect(!WatchCompanionSnapshot.project(graph: graph, state: game.state, for: .detective,
                                                 sequence: 2, activeDetectiveUnitIndex: 1).isMyTurn)
    }

    @Test func twoPlayerRoundThroughFinish() throws {
        var game = try table(2)
        while !game.state.pub.isFinished {
            let seat = try #require(game.activeSeat())
            if case .maskedHandoff = game.curtain {
                checkHidden(game)
                try reveal(&game)
            }
            let sequence = game.commandSequence
            switch seat.role {
            case .phantom:
                let move = try #require(Rules.legalMrXMoves(graph: graph, state: game.state).first)
                try game.applyPhantomMove(graph: graph, command: move, seatId: seat.id, expectedSequence: sequence)
            case .detectiveSquad:
                checkHidden(game)
                let unit = try #require(Rules.movablePoliceUnitIndices(graph: graph, state: game.state.pub).first)
                let move = try #require(Rules.legalPoliceMoves(graph: graph, state: game.state.pub, unitIndex: unit).first)
                try game.applyPoliceMove(graph: graph, command: move, seatId: seat.id, expectedSequence: sequence)
            }
            if let next = game.activeSeat() {
                let expected: PrivacyCurtainState = next.id == seat.id
                    ? .revealed(seatId: seat.id) : .maskedHandoff(nextSeatId: next.id)
                #expect(game.curtain == expected)
            }
        }
        #expect(game.activeSeat() == nil)
        #expect(game.visibleProjection().phantomCurrentNode == game.state.secret.currentNode)
        #expect(game.visibleProjection().phantomTrajectory == game.state.secret.trajectory)
    }

    @Test func watchPrivacyOnWire() throws {
        let state = try table().state
        let node = try #require(graph.nodesById[state.secret.currentNode])
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        for role in [WatchRole.detective, .spectator] {
            let view = WatchCompanionSnapshot.project(graph: graph, state: state, for: role,
                                                       sequence: 0, activeDetectiveUnitIndex: 0)
            let bytes = try encoder.encode(view)
            let json = String(decoding: bytes, as: UTF8.self)
            #expect(!json.contains("secret"))
            #expect(!json.contains(node.nameKo))
            #expect(!json.contains(node.nameEn))
            #expect(!json.contains(":\(node.id),"))
            #expect(!view.allowLockScreenOrNotificationSecret)
            #expect(view.legalOptions.isEmpty)
            var alternate = state
            alternate.secret.currentNode = try #require(graph.allNodeIds().first { $0 != node.id })
            let other = WatchCompanionSnapshot.project(graph: graph, state: alternate, for: role,
                                                        sequence: 0, activeDetectiveUnitIndex: 0)
            #expect(try encoder.encode(other) == bytes)
        }
        let view = WatchCompanionSnapshot.project(graph: graph, state: state, for: .phantom,
                                                   sequence: 0, activeDetectiveUnitIndex: nil)
        #expect(view.isWristRedactedDefault)
        #expect(!view.allowLockScreenOrNotificationSecret)
        #expect(view.secretCurrentNode == node.id)
        #expect(view.secretStationNameKo == node.nameKo)
        #expect(view.secretStationNameEn == node.nameEn)
        #expect(!view.legalOptions.isEmpty)
        #expect(try JSONDecoder().decode(WatchCompanionSnapshot.self, from: encoder.encode(view)) == view)
        let down = view.redactedForWristDown()
        #expect(down.secretCurrentNode == nil)
        #expect(down.secretStationNameKo == nil)
        #expect(down.secretStationNameEn == nil)
        #expect(down.legalOptions.isEmpty)
        var wire = try #require(JSONSerialization.jsonObject(with: encoder.encode(view)) as? [String: Any])
        wire["role"] = "spectator"
        wire["allowLockScreenOrNotificationSecret"] = true
        let decoded = try JSONDecoder().decode(WatchCompanionSnapshot.self, from: JSONSerialization.data(withJSONObject: wire))
        #expect(decoded.secretCurrentNode == nil)
        #expect(decoded.legalOptions.isEmpty)
        #expect(!decoded.allowLockScreenOrNotificationSecret)
    }

    @Test func watchCommandValidation() throws {
        var gate = WatchCommandGate()
        let state = try table().state
        let move = try #require(Rules.legalMrXMoves(graph: graph, state: state).first)
        let envelope = WatchCommandEnvelope(matchId: "m", sequence: 1, commandId: "a", role: .phantom, phantomMove: move)
        #expect(throws: WatchCommandError.sequenceMismatch) {
            try gate.validate(envelope, expectedMatchId: "m", expectedSequence: 2, expectedRole: .phantom)
        }
        #expect(throws: WatchCommandError.matchMismatch) {
            try gate.validate(envelope, expectedMatchId: "x", expectedSequence: 1, expectedRole: .phantom)
        }
        #expect(throws: WatchCommandError.roleMismatch) {
            try gate.validate(envelope, expectedMatchId: "m", expectedSequence: 1, expectedRole: .detective)
        }
        let police = PoliceMoveCommand(unitIndex: 1, toNode: 2, transport: .taxi)
        let mixed = WatchCommandEnvelope(matchId: "m", sequence: 1, commandId: "a", role: .phantom,
                                         phantomMove: move, policeMove: police)
        #expect(throws: WatchCommandError.invalidCommand) {
            try gate.validate(mixed, expectedMatchId: "m", expectedSequence: 1, expectedRole: .phantom)
        }
        try gate.validate(envelope, expectedMatchId: "m", expectedSequence: 1, expectedRole: .phantom)
        #expect(throws: WatchCommandError.duplicateCommand) {
            try gate.validate(envelope, expectedMatchId: "m", expectedSequence: 1, expectedRole: .phantom)
        }
        let detective = WatchCommandEnvelope(matchId: "m", sequence: 2, commandId: "b", role: .detective, policeMove: police)
        #expect(throws: WatchCommandError.roleMismatch) {
            try gate.validate(detective, expectedMatchId: "m", expectedSequence: 2, expectedRole: .detective,
                              activeDetectiveUnitIndex: 0)
        }
        try gate.validate(detective, expectedMatchId: "m", expectedSequence: 2, expectedRole: .detective,
                          activeDetectiveUnitIndex: 1)
    }
}
