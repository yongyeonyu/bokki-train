import BOKKICityData
import Foundation

/// Egress allowlist. Never encode the authority or its mutable game state as a window.
public struct PublicTurnBoard: Encodable, Sendable {
    public let slotIndex, maxSlots: Int
    public let revealSlots: [Int]
    public let phase: TurnPhase
    public let policeUnits: [PoliceUnit]
    public let entryDelayRemaining: [Int:Int]
    public let transitLog: [TravelLogEntry]
    public let phantomRemainingWallet: TicketWallet
    public let dayNightPhase, season: String?
    init(_ board: PublicGameState) {
        slotIndex = board.slot
        maxSlots = board.maxSlots
        revealSlots = board.revealSlots
        phase = board.phase
        policeUnits = board.policeUnits
        entryDelayRemaining = board.pendingEntries?.mapValues { $0.remaining + 1 } ?? [:]
        transitLog = board.travelLog.map {
            TravelLogEntry(slot:$0.slot, publicTicket:$0.publicTicket, isRevealSlot:$0.isRevealSlot,
                           revealedNode:$0.isRevealSlot ? $0.revealedNode : nil, isDoubleMoveStep:$0.isDoubleMoveStep)
        }
        phantomRemainingWallet = board.mrXWallet
        dayNightPhase = board.terrain.map { board.slot >= $0.nightStart ? "night" : "day" }
        season = board.terrain == nil ? nil : "winter"
    }
}
public struct DetectiveTurnWindowDTO: Encodable, Sendable {
    public let envelope: TurnDecisionEnvelope
    public let publicState: PublicTurnBoard
    public let activeMicroView: PublicTurnBoard?
    public let squadRadioFeed: [String]
    public let publicTauntFeed: [RadioTauntCode]
    public let legalMoves: [PoliceMoveCommand]
}
public struct PhantomTurnWindowDTO: Encodable, Sendable {
    public let envelope: TurnDecisionEnvelope
    public let publicState: PublicTurnBoard
    public let myWallet: TicketWallet
    public let myCurrentNodeId: Int
    public let myNodeHistory: [Int]
    public let myMicroBlockId, myMountainStayTurns, mySecretWaypointId: Int?
    public let waypointCleared: Bool?
    public let legalMoves: [MrXMoveCommand]
    public let horizonHint = 5
}
public struct SpectatorPublicWindowDTO: Encodable, Sendable {
    public let publicState: PublicTurnBoard
    public let publicTauntFeed: [RadioTauntCode]
}
public struct NarratorEventWindowDTO: Encodable, Sendable {
    public enum Event: String, Encodable, Sendable { case headline, reveal, forcedExposure, matchEnd }
    public let eventType: Event
    public let confirmedStation: String?
    public let transportIcon: TicketType?
    public let dayNightPhase, season: String?
    public let daeguDialectEnabled: Bool
    public let locale: BOKKILanguage
    public let forbiddenTopics = ["2003_subway_disaster"]
    // Never forward free-form model output to the live feed.
    public var approvedLine: String {
        guard let station = confirmedStation else { return locale == .ko ? "운행 기록 확인 중" : "Checking the transit log" }
        return locale == .ko ? "\(station) 목격" : "Spotted at \(station)"
    }
}
public struct PostGameReplayRevealDTO: Encodable, Sendable {
    public let startNode: Int
    public let encounterPaths: [EncounterPath]
    public let path: [MrXStepRecord]
    public let secretThoughtArchive: [String:[String]]
    public let squadRadioArchive: [String]
    public let secretWaypointId: Int?
    public let rngSeedReveal: UInt64
    public let nonce, commitment, matchId, cityId, rulesHash: String
}
public enum WindowRole: Sendable {
    case detective(Int), phantom, spectator, narrator(BOKKILanguage), replay
}
public enum ProjectedWindow: Sendable {
    case detective(DetectiveTurnWindowDTO), phantom(PhantomTurnWindowDTO)
    case spectator(SpectatorPublicWindowDTO), narrator(NarratorEventWindowDTO), replay(PostGameReplayRevealDTO)
}
public extension PoliceMoveCommand {
    var policyKey: String { "p:\(unitIndex):\(toNode):\(transport.rawValue)" }
}
public extension MrXMoveCommand {
    var policyKey: String { "k:\(toNode):\(actualTransport.rawValue):\(useBlackTicket):\(activateDoubleMove)" }
}
public struct ServerAuthoritativeMatchDTO: Sendable {
    private let state: FullGameState
    private let roster: MatchSeatRoster
    private let sequence: Int
    private let deadline: Int64
    private let radio: [String]
    private let thoughts: [String:[String]]
    private let taunts: [RadioTauntCode]
    public init(state: FullGameState, roster: MatchSeatRoster, sequence: Int, expiresAtEpochMs: Int64,
                radio:[String] = [], thoughts:[String:[String]] = [:], taunts:[RadioTauntCode] = []) {
        self.state = state
        self.roster = roster
        self.sequence = sequence
        deadline = expiresAtEpochMs
        self.radio = radio
        self.thoughts = thoughts
        self.taunts = taunts
    }
    /// The judge must bind the authenticated seat to the role before projection.
    public func projectWindow(for role: WindowRole, graph: CityGraph) throws -> ProjectedWindow {
        let pub = state.pub
        let board = PublicTurnBoard(pub)
        let active = Classic1983RuleSet.scopedBoard(state)
        var map = graph
        if case .micro(let parent,_,_,_) = state.activeScope, let trial = pub.terrain {
            map = trial.microGraph(zone:parent == 6 ? 0 : 1)
        }
        func envelope(_ seat: String, _ keys: [String]) -> TurnDecisionEnvelope {
            .init(matchId:pub.matchId,seatId:seat,seatGeneration:roster.seatGeneration,turnSequence:sequence,
                  legalMovesHash:TurnDecisionEnvelope.hashLegalMoves(keys),expiresAtEpochMs:deadline)
        }
        switch role {
        case .detective(let i):
            guard pub.policeUnits.indices.contains(i), roster.policeSeats.indices.contains(i) else { throw RuleError.invalidUnitIndex }
            let inside = state.encounter?.officer == i
            let index = inside ? 0 : i
            let movable = (inside || state.encounter == nil) && Classic1983RuleSet.movablePoliceUnitIndices(graph:map,state:active.pub).contains(index)
            let moves = movable ? Classic1983RuleSet.legalPoliceMoves(graph:map,state:active.pub,unitIndex:index) : []
            return .detective(.init(envelope:envelope(pub.policeUnits[i].id,moves.map(\.policyKey)),publicState:board,
                                    activeMicroView:inside ? PublicTurnBoard(active.pub) : nil,squadRadioFeed:radio,publicTauntFeed:taunts,legalMoves:moves))
        case .phantom:
            let moves = Classic1983RuleSet.legalMrXMoves(graph:map,state:active)
            return .phantom(.init(envelope:envelope("K",moves.map(\.policyKey)), publicState:PublicTurnBoard(active.pub),
                myWallet:active.pub.mrXWallet,myCurrentNodeId:active.secret.currentNode,myNodeHistory:[active.secret.startNode]+active.secret.trajectory.map(\.toNode),
                myMicroBlockId:state.encounter?.hidden.currentNode,myMountainStayTurns:state.secret.mountainStay,
                mySecretWaypointId:state.secret.waypoint,waypointCleared:state.secret.waypointCleared,legalMoves:moves))
        case .spectator: return .spectator(.init(publicState:board,publicTauntFeed:taunts))
        case .narrator(let locale):
            let last = board.transitLog.last
            let name = last?.revealedNode.flatMap { graph.nodesById[$0]?.displayName(in:locale) }
            let safeName = name.flatMap { $0.contains("2003") ? nil : $0 }
            let event: NarratorEventWindowDTO.Event = pub.isFinished && state.encounter == nil ? .matchEnd : safeName == nil ? .headline :
                pub.revealSlots.contains(pub.slot) ? .reveal : .forcedExposure
            return .narrator(.init(eventType:event,confirmedStation:safeName,transportIcon:last?.publicTicket,
                dayNightPhase:board.dayNightPhase,season:board.season,daeguDialectEnabled:locale == .ko && safeName != nil,locale:locale))
        case .replay:
            guard pub.isFinished, state.encounter == nil else { throw RuleError.postGameReplayUnavailableBeforeFinish }
            return .replay(.init(startNode:state.secret.startNode,encounterPaths:state.encounterPaths ?? [],path:state.secret.trajectory,secretThoughtArchive:thoughts,squadRadioArchive:radio,
                secretWaypointId:state.secret.waypoint,rngSeedReveal:state.secret.seed,nonce:state.secret.commitmentNonceHex,
                commitment:pub.seedCommitment,matchId:pub.matchId,cityId:pub.cityId,rulesHash:pub.rulesHash))
        }
    }
}
