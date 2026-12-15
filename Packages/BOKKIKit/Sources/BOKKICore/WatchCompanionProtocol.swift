import BOKKICityData

public enum WatchRole: String, Codable, Sendable, Equatable {
    case phantom, detective, spectator
}

public struct WatchMoveOption: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let toNode: Int
    public let stationNameKo, stationNameEn: String
    public let transport: TransportType
    public let usesShadowPass, activatesExpress2X: Bool

    fileprivate init(graph: CityGraph, node: Int, transport: TransportType,
                     shadow: Bool = false, express: Bool = false) {
        id = "\(node)-\(transport.rawValue)-\(shadow)-\(express)"
        toNode = node
        stationNameKo = graph.nodesById[node]?.nameKo ?? String(node)
        stationNameEn = graph.nodesById[node]?.nameEn ?? String(node)
        self.transport = transport
        usesShadowPass = shadow
        activatesExpress2X = express
    }
}

public struct WatchCompanionSnapshot: Codable, Sendable, Equatable {
    public let matchId: String
    public let sequence: UInt64
    public let role: WatchRole
    public let slot, maxSlots: Int
    public let nextRevealSlot: Int?
    /// Echo this index in PoliceMoveCommand. The host independently checks ownership.
    public let activeDetectiveUnitIndex: Int?
    public let isMyTurn, isWristRedactedDefault: Bool
    public let allowLockScreenOrNotificationSecret: Bool
    public let lastSightingSlot, lastSightingNode: Int?
    public let recentPublicTickets: [TicketType]
    public private(set) var legalOptions: [WatchMoveOption]
    public private(set) var secretCurrentNode: Int?
    public private(set) var secretStationNameKo, secretStationNameEn: String?

    public static func project(
        graph: CityGraph, state: FullGameState, for role: WatchRole, sequence: UInt64,
        activeDetectiveUnitIndex: Int?
    ) -> WatchCompanionSnapshot {
        let board = state.pub
        var options: [WatchMoveOption] = []
        var node: Int?
        switch role {
        case .phantom:
            node = state.secret.currentNode
            if board.phase == .mrXTurn || board.phase == .mrXDoubleMoveSecondStep {
                options = Classic1983RuleSet.legalMrXMoves(graph: graph, state: state).map {
                    WatchMoveOption(graph: graph, node: $0.toNode, transport: $0.actualTransport,
                                    shadow: $0.useBlackTicket, express: $0.activateDoubleMove)
                }
            }
        case .detective:
            if let index = activeDetectiveUnitIndex, state.encounter == nil,
               Classic1983RuleSet.movablePoliceUnitIndices(graph: graph, state: board).contains(index) {
                options = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: board, unitIndex: index).map {
                    WatchMoveOption(graph: graph, node: $0.toNode, transport: $0.transport)
                }
            }
        case .spectator: break
        }
        let station = node.flatMap { graph.nodesById[$0] }
        return Self(matchId: board.matchId, sequence: sequence, role: role, slot: board.slot,
                    maxSlots: board.maxSlots, nextRevealSlot: board.revealSlots.filter { $0 > board.slot }.min(),
                    activeDetectiveUnitIndex: role == .detective && !options.isEmpty ? activeDetectiveUnitIndex : nil,
                    isMyTurn: !options.isEmpty, isWristRedactedDefault: role == .phantom,
                    allowLockScreenOrNotificationSecret: false,
                    lastSightingSlot: board.lastRevealedSlot, lastSightingNode: board.lastRevealedNode,
                    recentPublicTickets: board.travelLog.suffix(5).map(\.publicTicket), legalOptions: options,
                    secretCurrentNode: node, secretStationNameKo: station?.nameKo, secretStationNameEn: station?.nameEn)
    }

    public func redactedForWristDown() -> Self {
        var copy = self
        copy.secretCurrentNode = nil
        copy.secretStationNameKo = nil
        copy.secretStationNameEn = nil
        copy.legalOptions = []
        return copy
    }
}

// Apply the same disclosure policy to incoming WatchConnectivity payloads.
extension WatchCompanionSnapshot {
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        matchId = try c.decode(String.self, forKey: .matchId)
        sequence = try c.decode(UInt64.self, forKey: .sequence)
        role = try c.decode(WatchRole.self, forKey: .role)
        slot = try c.decode(Int.self, forKey: .slot)
        maxSlots = try c.decode(Int.self, forKey: .maxSlots)
        nextRevealSlot = try c.decodeIfPresent(Int.self, forKey: .nextRevealSlot)
        isWristRedactedDefault = role == .phantom
        allowLockScreenOrNotificationSecret = false
        lastSightingSlot = try c.decodeIfPresent(Int.self, forKey: .lastSightingSlot)
        lastSightingNode = try c.decodeIfPresent(Int.self, forKey: .lastSightingNode)
        recentPublicTickets = try c.decode([TicketType].self, forKey: .recentPublicTickets)
        isMyTurn = role == .spectator ? false : try c.decode(Bool.self, forKey: .isMyTurn)
        activeDetectiveUnitIndex = role == .detective && isMyTurn
            ? try c.decodeIfPresent(Int.self, forKey: .activeDetectiveUnitIndex) : nil
        legalOptions = isMyTurn ? try c.decode([WatchMoveOption].self, forKey: .legalOptions) : []
        if role == .phantom {
            secretCurrentNode = try c.decodeIfPresent(Int.self, forKey: .secretCurrentNode)
            secretStationNameKo = try c.decodeIfPresent(String.self, forKey: .secretStationNameKo)
            secretStationNameEn = try c.decodeIfPresent(String.self, forKey: .secretStationNameEn)
        }
    }
}

public struct WatchCommandEnvelope: Codable, Sendable, Equatable {
    public let matchId: String
    public let sequence: UInt64
    public let commandId: String
    public let role: WatchRole
    public let phantomMove: MrXMoveCommand?
    public let policeMove: PoliceMoveCommand?

    public init(matchId: String, sequence: UInt64, commandId: String, role: WatchRole,
                phantomMove: MrXMoveCommand? = nil, policeMove: PoliceMoveCommand? = nil) {
        self.matchId = matchId
        self.sequence = sequence
        self.commandId = commandId
        self.role = role
        self.phantomMove = phantomMove
        self.policeMove = policeMove
    }
}

public enum WatchCommandError: Error, Sendable, Equatable {
    case matchMismatch, sequenceMismatch, duplicateCommand, roleMismatch, invalidCommand
}

/// Keep one gate per match on the authority. Supply trusted bindings from the host.
public struct WatchCommandGate: Sendable {
    private var accepted = Set<String>()

    public init() {}

    public mutating func validate(
        _ envelope: WatchCommandEnvelope, expectedMatchId: String, expectedSequence: UInt64,
        expectedRole: WatchRole, activeDetectiveUnitIndex: Int? = nil
    ) throws {
        guard envelope.matchId == expectedMatchId else { throw WatchCommandError.matchMismatch }
        guard envelope.sequence == expectedSequence else { throw WatchCommandError.sequenceMismatch }
        guard envelope.role == expectedRole, expectedRole != .spectator else { throw WatchCommandError.roleMismatch }
        guard !envelope.commandId.isEmpty else { throw WatchCommandError.invalidCommand }
        switch (expectedRole, envelope.phantomMove, envelope.policeMove) {
        case (.phantom, .some, nil): break
        case (.detective, nil, let move?):
            guard move.unitIndex == activeDetectiveUnitIndex else { throw WatchCommandError.roleMismatch }
        default: throw WatchCommandError.invalidCommand
        }
        guard accepted.insert(envelope.commandId).inserted else { throw WatchCommandError.duplicateCommand }
    }
}
