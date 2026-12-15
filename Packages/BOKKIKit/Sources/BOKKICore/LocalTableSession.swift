import BOKKICityData

public enum TableSeatRole: Codable, Sendable, Equatable {
    case phantom
    case detectiveSquad(unitIndices: [Int])
}

public struct TableSeat: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let displayName: String
    public let role: TableSeatRole
    public fileprivate(set) var rotated180: Bool
}

public enum PrivacyCurtainState: Codable, Sendable, Equatable {
    case maskedHandoff(nextSeatId: String)
    case holdingToPeek(seatId: String, startedAtMs: Int64)
    case revealed(seatId: String)
}

public enum TableSessionError: Error, Sendable, Equatable {
    case unauthorizedSeat, peekNotStarted, peekDurationTooShort, curtainClosed
    case sequenceMismatch, unauthorizedUnit
}

/// Allowlist for the shared display. PublicGameState itself includes the phantom wallet.
public struct TableVisibleProjection: Codable, Sendable, Equatable {
    public let phase: TurnPhase
    public let slot, maxSlots: Int
    public let revealSlots: [Int]
    public let policeUnits: [PoliceUnit]
    public let travelLog: [TravelLogEntry]
    public let phantomCurrentNode: Int?
    public let phantomTrajectory: [MrXStepRecord]?
    public let phantomWallet: TicketWallet?
}

/// Private authority. Only visibleProjection() should be passed to the shared board.
public struct LocalTableSession: Codable, Sendable, Equatable {
    public static let requiredPeekDurationMs: Int64 = 400
    public let seats: [TableSeat]
    public private(set) var state: FullGameState
    public private(set) var curtain: PrivacyCurtainState
    public private(set) var commandSequence: UInt64
    // Flexible phases also contain temporarily blocked units. Cache the playable subset.
    private var movableUnits: [Int]

    public static func create(
        graph: CityGraph, playerCount: Int, seatNames: [String],
        turnOrder: DetectiveTurnOrder, seed: UInt64
    ) throws -> LocalTableSession {
        let config = try GameConfig.officialPreset(playerCount: playerCount, turnOrder: turnOrder, seed: seed)
        let state = try Classic1983RuleSet.newGame(graph: graph, config: config)
        let seats = (0..<playerCount).map { index in
            let units = state.pub.policeUnits.indices.filter { $0 % (playerCount - 1) == index - 1 }
            let name = seatNames.indices.contains(index) ? seatNames[index] : ""
            return TableSeat(id: "seat-\(index)", displayName: name.isEmpty ? "P\(index + 1)" : name,
                             role: index == 0 ? .phantom : .detectiveSquad(unitIndices: units),
                             rotated180: false)
        }
        return LocalTableSession(seats: seats, state: state, curtain: .maskedHandoff(nextSeatId: seats[0].id),
                                 commandSequence: 0, movableUnits: [])
    }

    private func eligible(_ seat: TableSeat) -> Bool {
        switch (state.pub.phase, seat.role) {
        case (.mrXTurn, .phantom), (.mrXDoubleMoveSecondStep, .phantom): return true
        case (.policeTurn(let index), .detectiveSquad(let units)): return units.contains(index)
        case (.policeFlexibleTurn(let remaining), .detectiveSquad(let units)):
            return units.contains { remaining.contains($0) && movableUnits.contains($0) }
        default: return false
        }
    }

    public func activeSeat() -> TableSeat? {
        let id: String
        switch curtain {
        case .maskedHandoff(let next), .holdingToPeek(let next, _), .revealed(let next): id = next
        }
        return seats.first { $0.id == id && eligible($0) } ?? seats.first(where: eligible)
    }

    public mutating func beginPeek(seatId: String, nowMs: Int64) throws {
        guard case .maskedHandoff = curtain,
              seats.contains(where: { $0.id == seatId && eligible($0) }) else {
            throw TableSessionError.unauthorizedSeat
        }
        curtain = .holdingToPeek(seatId: seatId, startedAtMs: nowMs)
    }

    public mutating func completePeek(seatId: String, nowMs: Int64) throws {
        guard case .holdingToPeek(seatId, let start) = curtain else { throw TableSessionError.peekNotStarted }
        guard activeSeat()?.id == seatId else { throw TableSessionError.unauthorizedSeat }
        let (elapsed, overflow) = nowMs.subtractingReportingOverflow(start)
        guard !overflow, elapsed >= Self.requiredPeekDurationMs else { throw TableSessionError.peekDurationTooShort }
        curtain = .revealed(seatId: seatId)
    }

    public mutating func remaskImmediately() {
        if let seat = activeSeat() { curtain = .maskedHandoff(nextSeatId: seat.id) }
    }

    public mutating func toggleSeatRotation(seatId: String) {
        guard let index = seats.firstIndex(where: { $0.id == seatId }) else { return }
        var rotated = seats
        rotated[index].rotated180.toggle()
        self = Self(seats: rotated, state: state, curtain: curtain, commandSequence: commandSequence,
                    movableUnits: movableUnits)
    }

    private func authorize(_ id: String, _ sequence: UInt64) throws -> TableSeatRole {
        guard sequence == commandSequence, sequence < .max else { throw TableSessionError.sequenceMismatch }
        guard let seat = activeSeat(), seat.id == id else { throw TableSessionError.unauthorizedSeat }
        guard curtain == .revealed(seatId: id) else { throw TableSessionError.curtainClosed }
        return seat.role
    }

    public mutating func applyPhantomMove(
        graph: CityGraph, command: MrXMoveCommand, seatId: String, expectedSequence: UInt64
    ) throws {
        guard try authorize(seatId, expectedSequence) == .phantom else { throw TableSessionError.unauthorizedSeat }
        commit(try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: command), graph: graph)
    }

    public mutating func applyPoliceMove(
        graph: CityGraph, command: PoliceMoveCommand, seatId: String, expectedSequence: UInt64
    ) throws {
        guard case .detectiveSquad(let units) = try authorize(seatId, expectedSequence),
              units.contains(command.unitIndex) else { throw TableSessionError.unauthorizedUnit }
        commit(try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: command), graph: graph)
    }

    private mutating func commit(_ next: FullGameState, graph: CityGraph) {
        let previous = activeSeat()?.id
        state = next
        commandSequence += 1
        movableUnits = Classic1983RuleSet.movablePoliceUnitIndices(graph: graph, state: next.pub)
        if let seat = activeSeat(), seat.id != previous {
            curtain = .maskedHandoff(nextSeatId: seat.id)
        } else if next.pub.isFinished {
            curtain = .maskedHandoff(nextSeatId: "")
        }
    }

    public func visibleProjection() -> TableVisibleProjection {
        let board = state.pub
        let show = board.isFinished || activeSeat().map {
            $0.role == .phantom && curtain == .revealed(seatId: $0.id)
        } == true
        return TableVisibleProjection(
            phase: board.phase, slot: board.slot, maxSlots: board.maxSlots, revealSlots: board.revealSlots,
            policeUnits: board.policeUnits, travelLog: board.travelLog,
            phantomCurrentNode: show ? state.secret.currentNode : nil,
            phantomTrajectory: show ? state.secret.trajectory : nil,
            phantomWallet: show ? board.mrXWallet : nil)
    }
}
