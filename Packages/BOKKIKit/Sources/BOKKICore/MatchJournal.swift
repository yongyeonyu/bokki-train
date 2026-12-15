import Foundation
import BOKKICityData

public enum SoloSide: String, Codable, Sendable, Hashable {
    case detectives, phantom
}
public enum SoloCase: Int, Codable, Sendable {
    case tutorial = 0, classic4D = 1, classic5D = 2, patrol = 3, lab = 4
}
public enum RecordedAction: Codable, Sendable, Equatable {
    case phantom(MrXMoveCommand)
    case police(PoliceMoveCommand)
}
public struct MatchJournal: Codable, Sendable {
    public let initial: FullGameState
    public let actions: [RecordedAction]

    public init(initial: FullGameState,
                actions: [RecordedAction] = []) {
        self.initial = initial
        self.actions = actions
    }
}
public struct LocalMatchSave: Codable, Sendable {
    public let schemaVersion: Int
    public let revision: UInt64
    public let savedAt: Date
    public let scenario: SoloCase
    public let side: SoloSide
    public let difficultyRaw: Int
    public let cityPackVersion: String
    public let engineVersion: String
    public let aiRNGState: UInt64
    public let journal: MatchJournal
    public let state: FullGameState
    public static let currentEngineVersion = "phase1a-v1"

    public init(schemaVersion: Int = 1,
                revision: UInt64,
                savedAt: Date = Date(),
                scenario: SoloCase,
                side: SoloSide,
                difficultyRaw: Int,
                cityPackVersion: String,
                engineVersion: String = LocalMatchSave.currentEngineVersion,
                aiRNGState: UInt64,
                journal: MatchJournal,
                state: FullGameState) {
        self.schemaVersion = schemaVersion
        self.revision = revision
        self.savedAt = savedAt
        self.scenario = scenario
        self.side = side
        self.difficultyRaw = difficultyRaw
        self.cityPackVersion = cityPackVersion
        self.engineVersion = engineVersion
        self.aiRNGState = aiRNGState
        self.journal = journal
        self.state = state
    }
}
public struct CareerKey: Codable, Hashable, Sendable {
    public let standingsKey: String
    public let side: SoloSide
    public let difficultyRaw: Int

    public init(standingsKey: String,
                side: SoloSide,
                difficultyRaw: Int) {
        self.standingsKey = standingsKey
        self.side = side
        self.difficultyRaw = difficultyRaw
    }
}
public struct CareerStats: Codable, Sendable, Equatable {
    public let games: Int
    public let wins: Int
    public let fastestCaptureSlot: Int?
    public let escapeWins: Int

    public init(games: Int,
                wins: Int,
                fastestCaptureSlot: Int?,
                escapeWins: Int) {
        self.games = games
        self.wins = wins
        self.fastestCaptureSlot = fastestCaptureSlot
        self.escapeWins = escapeWins
    }
}

public enum LocalMatchError: Error, Equatable, Sendable {
    case unsupportedVersion(Int), incompatibleEngine, corruptFile, cityMismatch
    case invalidMatch, invalidJournal, staleRevision, wrongMatch, closedMatch, unfinished
}

extension SoloCase {
    private static let bundled = Result { try CityGraph.loadBundledDaegu() }
    package static func daegu() throws -> CityGraph { try bundled.get() }

    package static func preset(_ state: FullGameState) throws -> SoloCase {
        let units = state.pub.policeUnits
        switch (units.count, units.filter { $0.role == .bobby }.count) {
        case (4, 0): return state.pub.terrain == nil ? .classic4D : .lab
        case (5, 0): return .classic5D
        case (5, 2): return .patrol
        default: throw LocalMatchError.invalidMatch
        }
    }

    private func configuration(order: DetectiveTurnOrder, initial: FullGameState?) throws -> GameConfig {
        guard self != .tutorial else { throw LocalMatchError.invalidMatch }
        var config = GameConfig(matchId: initial?.pub.matchId ?? "card",
                                detectiveCount: self == .patrol ? 3 : self == .classic5D ? 5 : 4,
                                bobbyCount: self == .patrol ? 2 : 0, turnOrder: order,
                                seed: initial?.secret.seed ?? 1,
                                commitmentNonceHex: initial?.secret.commitmentNonceHex ?? "card")
        if self == .patrol { config.patrolVariant = .surfaceOnly }
        if self == .lab {
            guard let terrain = initial?.pub.terrain else { throw LocalMatchError.invalidMatch }
            config.terrain = terrain
        }
        return config
    }

    public func standingsKey(turnOrder: DetectiveTurnOrder = .fixed1983) throws -> String {
        let config = try configuration(order: turnOrder, initial: nil)
        return try Classic1983RuleSet.newGame(graph: Self.daegu(), config: config).pub.standingsKey
    }

    fileprivate func validate(_ initial: FullGameState, graph: CityGraph) throws {
        let config = try configuration(order: initial.pub.turnOrder, initial: initial)
        guard !initial.pub.matchId.isEmpty,
              try Classic1983RuleSet.newGame(graph: graph, config: config) == initial
        else { throw LocalMatchError.invalidMatch }
    }
}

extension MatchJournal {
    /// Rebuild from the official deal. Never use decoded node indices or wallets as engine input.
    package func replay(graph: CityGraph, scenario: SoloCase, final: FullGameState,
                        before: (Int, RecordedAction, PublicGameState) throws -> Void = { _,_,_ in }) throws {
        try scenario.validate(initial, graph: graph)
        guard !final.pub.policeVisitHistory.isEmpty else { throw LocalMatchError.invalidJournal }
        var state = initial
        for (index, action) in actions.enumerated() {
            try before(index, action, state.pub)
            if state.encounter != nil {
                let move: Classic1983RuleSet.ScopeMove
                switch action {
                case .phantom(let cmd): move = .phantom(cmd)
                case .police(let cmd): move = .police(cmd)
                }
                state = try Classic1983RuleSet.applyEncounter(move, state: state, macro: graph)
                continue
            }
            switch action {
            case .phantom(let cmd):
                state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: cmd)
            case .police(let cmd):
                state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: cmd)
            }
            // Child IDs and commitment nonces are fresh on each deal. Restore only those two inputs.
            if let child = state.encounter, let identity = final.encounter,
               let terrain = state.pub.terrain, let zone = TerrainTrial.zone(state.secret.currentNode) {
                guard !identity.board.matchId.isEmpty, !identity.hidden.commitmentNonceHex.isEmpty,
                      var restored = try Classic1983RuleSet.makeEncounter(terrain, zone: zone,
                        officer: child.officer, state: state, restoring: identity)
                else { throw LocalMatchError.invalidJournal }
                restored.resume = child.resume
                state.encounter = restored
            }
        }
        guard state == final else { throw LocalMatchError.invalidJournal }
    }
}
