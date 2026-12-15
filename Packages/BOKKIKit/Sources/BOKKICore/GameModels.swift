import Foundation
import CryptoKit
import BOKKICityData

// MARK: - Ticket Wallet (Global Conservation Law)

public struct TicketWallet: Codable, Sendable, Equatable, Hashable {
    public var taxi: Int
    public var bus: Int
    public var subway: Int
    public var black: Int
    public var doubleMove: Int

    public init(taxi: Int, bus: Int, subway: Int, black: Int = 0, doubleMove: Int = 0) {
        self.taxi = taxi
        self.bus = bus
        self.subway = subway
        self.black = black
        self.doubleMove = doubleMove
    }

    public static let classicDetective = TicketWallet(taxi: 10, bus: 8, subway: 4)

    public static func classicMrX(detectiveCount: Int) -> TicketWallet {
        TicketWallet(taxi: 4, bus: 3, subway: 3, black: detectiveCount, doubleMove: 2)
    }

    public func count(for ticket: TicketType) -> Int {
        switch ticket {
        case .taxi: return taxi
        case .bus: return bus
        case .subway: return subway
        case .black: return black
        }
    }

    public mutating func add(_ ticket: TicketType, count: Int = 1) {
        switch ticket {
        case .taxi: taxi += count
        case .bus: bus += count
        case .subway: subway += count
        case .black: black += count
        }
    }

    public mutating func spend(_ ticket: TicketType) -> Bool {
        guard count(for: ticket) > 0 else { return false }
        add(ticket, count: -1)
        return true
    }
}

// MARK: - Police Units (Detectives + 2~3P Patrol Units)

public enum PoliceRole: String, Codable, Sendable, Hashable {
    case detective // Finite 10/8/4 tickets; spent tickets transfer to Phantom K (unless mutated)
    case bobby     // 2~3P Patrol rule: infinite tickets, never transfer to Phantom K, can capture
}

public struct PoliceUnit: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: String
    public let index: Int
    public let role: PoliceRole
    public var node: Int
    public var wallet: TicketWallet // Ignored (infinite) when role == .bobby

    public init(id: String, index: Int, role: PoliceRole, node: Int, wallet: TicketWallet = .classicDetective) {
        self.id = id
        self.index = index
        self.role = role
        self.node = node
        self.wallet = wallet
    }
}

// MARK: - Travel Log & Phases

public struct TravelLogEntry: Codable, Sendable, Equatable, Hashable {
    public let slot: Int
    public let publicTicket: TicketType
    public let isRevealSlot: Bool
    public let revealedNode: Int?
    public let isDoubleMoveStep: Int? // 1 or 2 if part of an Express 2X move, else nil

    public init(
        slot: Int,
        publicTicket: TicketType,
        isRevealSlot: Bool,
        revealedNode: Int?,
        isDoubleMoveStep: Int? = nil
    ) {
        self.slot = slot
        self.publicTicket = publicTicket
        self.isRevealSlot = isRevealSlot
        self.revealedNode = revealedNode
        self.isDoubleMoveStep = isDoubleMoveStep
    }
}

public enum GameWinner: String, Codable, Sendable, Equatable, Hashable {
    case waypointMissed
    case detectivesCaptured
    case detectivesSurroundedMrX
    case mrXSurvived24Slots
    case mrXAllPoliceStuck
}

public enum DetectiveTurnOrder: String, Codable, Sendable, Equatable, Hashable {
    case fixed1983       // Strict D1 -> D2 -> ... -> P1 -> P2 rotation
    case freeCooperative // Detectives choose move order within each round (unmoved units re-evaluated after each move)
}

public enum TurnPhase: Codable, Sendable, Equatable, Hashable {
    case mrXTurn
    case mrXDoubleMoveSecondStep
    case policeTurn(unitIndex: Int)
    /// Holds ALL unmoved police units in the current round so temporarily blocked units regain their turn once unblocked!
    case policeFlexibleTurn(remainingUnitIndices: [Int])
    case finished(winner: GameWinner)
}

// MARK: - Cryptographic SHA-256 Seed Commit-Reveal (Zero Seed Leakage!)

public enum SeedCommitmentVerifier {
    public static func generateRandomNonceHex() -> String {
        var rng = SystemRandomNumberGenerator()
        var bytes: [UInt8] = []
        bytes.reserveCapacity(32)
        for _ in 0..<4 {
            var word = rng.next().bigEndian
            withUnsafeBytes(of: &word) { bytes.append(contentsOf: $0) }
        }
        return bytes.map { String(format: "%02x", $0) }.joined()
    }

    public static func commit(
        matchId: String,
        cityId: String,
        rulesHash: String,
        seed: UInt64,
        nonceHex: String
    ) -> String {
        let canonical = "bokki-commit-v2|\(matchId)|\(cityId)|\(rulesHash)|\(seed)|\(nonceHex)"
        let digest = SHA256.hash(data: Data(canonical.utf8))
        return "sha256:" + digest.map { String(format: "%02x", $0) }.joined()
    }

    public static func verify(
        commitment: String,
        matchId: String,
        cityId: String,
        rulesHash: String,
        seed: UInt64,
        nonceHex: String
    ) -> Bool {
        let expected = commit(matchId: matchId, cityId: cityId, rulesHash: rulesHash, seed: seed, nonceHex: nonceHex)
        return commitment == expected
    }
}

// MARK: - Zero-Knowledge Partition: Public vs Secret State

public struct PublicGameState: Codable, Sendable, Equatable {
    public internal(set) var investigation: InvestigationRules?
    public var enablesInvestigationActions: Bool { investigation != nil }
    internal var gateNodes: [Int]?
    public var escapeGateNodes: [Int] { gateNodes ?? [] }
    public internal(set) var escapeGateOpenSlot: Int?
    public var gatesOpen: Bool { escapeGateOpenSlot.map { slot >= $0 } ?? false }
    public internal(set) var escapedAtGate: Int?
    public internal(set) var terrain: TerrainTrial?
    public internal(set) var pendingEntries: [Int: PendingEntry]?
    public internal(set) var policeMountainStay: [Int: Int]?
    public internal(set) var patrolVariant: PatrolVariant?

    public func permitsSubway(for unit: PoliceUnit) -> Bool {
        unit.role == .detective ? unit.wallet.subway > 0 : patrolVariant?.restrictsSubway != true
    }

    public let matchId: String
    public let cityId: String
    public let rulesHash: String
    public let mutatedRules: EffectiveMutatedRules?
    public let maxSlots: Int
    public let revealSlots: [Int]
    public let turnOrder: DetectiveTurnOrder
    public var slot: Int
    public var phase: TurnPhase
    public var policeUnits: [PoliceUnit]
    public var mrXWallet: TicketWallet
    public var burnedMrXTickets: TicketWallet
    /// Tracks detective tickets burned directly when `mutatedRules.ticketTransferEnabled == false` (preserves Global Conservation).
    public var burnedDetectiveTickets: TicketWallet
    /// Remaining shared corridor uses granted to police by `.addDetectiveCorridorAccess` (always 0 in Classic).
    public var remainingDetectiveCorridorUses: Int
    public var travelLog: [TravelLogEntry]
    public var lastRevealedSlot: Int?
    public var lastRevealedNode: Int?
    public var policeVisitHistory: [[Int]]
    /// Irreversible SHA-256 commitment over `matchId | cityId | rulesHash | seed | 256-bit secret nonce`.
    public let seedCommitment: String

    public init(
        matchId: String = "local-match",
        cityId: String,
        rulesHash: String = "classic-24-default",
        mutatedRules: EffectiveMutatedRules? = nil,
        maxSlots: Int,
        revealSlots: [Int],
        turnOrder: DetectiveTurnOrder,
        slot: Int,
        phase: TurnPhase,
        policeUnits: [PoliceUnit],
        mrXWallet: TicketWallet,
        burnedMrXTickets: TicketWallet,
        burnedDetectiveTickets: TicketWallet = TicketWallet(taxi: 0, bus: 0, subway: 0),
        remainingDetectiveCorridorUses: Int = 0,
        travelLog: [TravelLogEntry],
        lastRevealedSlot: Int?,
        lastRevealedNode: Int?,
        policeVisitHistory: [[Int]],
        seedCommitment: String
    ) {
        self.matchId = matchId
        self.cityId = cityId
        self.rulesHash = rulesHash
        self.mutatedRules = mutatedRules
        self.maxSlots = maxSlots
        self.revealSlots = revealSlots
        self.turnOrder = turnOrder
        self.slot = slot
        self.phase = phase
        self.policeUnits = policeUnits
        self.mrXWallet = mrXWallet
        self.burnedMrXTickets = burnedMrXTickets
        self.burnedDetectiveTickets = burnedDetectiveTickets
        self.remainingDetectiveCorridorUses = remainingDetectiveCorridorUses
        self.travelLog = travelLog
        self.lastRevealedSlot = lastRevealedSlot
        self.lastRevealedNode = lastRevealedNode
        self.policeVisitHistory = policeVisitHistory
        self.seedCommitment = seedCommitment
    }

    public var occupiedPoliceNodes: Set<Int> {
        Set(policeUnits.map(\.node))
    }

    public var isFinished: Bool {
        if case .finished = phase { return true }
        return false
    }
}

public struct FullPathReplayFrame: Codable, Sendable, Equatable {
    public let slot: Int
    public let mrXFromNode: Int
    public let mrXToNode: Int
    public let actualTransport: TransportType
    public let publicTicket: TicketType
    public let wasRevealed: Bool
    public let usedDoubleMove: Bool
    public let policeNodesAfterSlot: [Int]
}

public struct MrXStepRecord: Codable, Sendable, Equatable, Hashable {
    public let slot: Int
    public let fromNode: Int
    public let toNode: Int
    public let actualTransport: TransportType
    public let ticketSpent: TicketType
    public let usedDoubleMove: Bool
}

public struct SecretMrXState: Codable, Sendable, Equatable {
    public internal(set) var waypoint: Int?
    public internal(set) var waypointCleared: Bool?
    public internal(set) var mountainStay: Int?
    public var currentNode: Int
    public let startNode: Int
    public var trajectory: [MrXStepRecord]
    public let seed: UInt64
    public let commitmentNonceHex: String

    public init(
        currentNode: Int,
        startNode: Int,
        trajectory: [MrXStepRecord],
        seed: UInt64,
        commitmentNonceHex: String = ""
    ) {
        self.currentNode = currentNode
        self.startNode = startNode
        self.trajectory = trajectory
        self.seed = seed
        self.commitmentNonceHex = commitmentNonceHex
    }
}

/// Complete authoritative state held ONLY on server MatchRoomDO or local offline judge.
/// Never serialize `secret` to detective clients!
public struct FullGameState: Codable, Sendable, Equatable {
    public internal(set) var encounterPaths: [EncounterPath]?
    public internal(set) var encounter: Encounter?
    public internal(set) var lastEncounterZone: Int?
    public var pub: PublicGameState
    public var secret: SecretMrXState

    public init(pub: PublicGameState, secret: SecretMrXState) {
        self.pub = pub
        self.secret = secret
    }
}

// MARK: - Moves & Into-the-Breach Style Squad Pre-Move Staging

public struct MrXMoveCommand: Codable, Sendable, Equatable, Hashable {
    public let toNode: Int
    public let actualTransport: TransportType
    public let useBlackTicket: Bool
    public let activateDoubleMove: Bool

    public init(
        toNode: Int,
        actualTransport: TransportType,
        useBlackTicket: Bool = false,
        activateDoubleMove: Bool = false
    ) {
        self.toNode = toNode
        self.actualTransport = actualTransport
        self.useBlackTicket = useBlackTicket
        self.activateDoubleMove = activateDoubleMove
    }
}

public struct PoliceMoveCommand: Codable, Sendable, Equatable, Hashable {
    public let unitIndex: Int
    public let toNode: Int
    public let transport: TransportType

    public init(unitIndex: Int, toNode: Int, transport: TransportType) {
        self.unitIndex = unitIndex
        self.toNode = toNode
        self.transport = transport
    }
}

/// Pre-Move Staging Sandbox (Into the Breach style):
/// Commander stages moves for all detectives visually before committing sequentially.
public struct SquadStagingPlan: Sendable, Equatable {
    public var plannedMoves: [Int: PoliceMoveCommand] // keyed by unitIndex

    public init(plannedMoves: [Int: PoliceMoveCommand] = [:]) {
        self.plannedMoves = plannedMoves
    }
}

/// Explicit 2P experiments. Older saves without this option retain classic movement.
public enum PatrolVariant: String, Codable, Sendable {
    case surfaceOnly, fivePasses, combined

    public var restrictsSubway: Bool { self != .fivePasses }
    public var grantsFivePasses: Bool { self != .surfaceOnly }
}

public struct GameConfig: Codable, Sendable, Equatable {
    public var terrain: TerrainTrial?
    public var patrolVariant: PatrolVariant?
    public let matchId: String
    public let detectiveCount: Int // 2..5
    public let bobbyCount: Int     // 0..2 (2~3P Patrol rules)
    public let turnOrder: DetectiveTurnOrder
    public let seed: UInt64
    public let commitmentNonceHex: String?
    public let mutatedRules: EffectiveMutatedRules?

    /// Generates an unpredictable operational seed via the OS CSPRNG (never reuse constant seeds in live matches!).
    public static func randomOperationalSeed() -> UInt64 {
        var rng = SystemRandomNumberGenerator()
        return rng.next()
    }

    public init(
        matchId: String = UUID().uuidString,
        detectiveCount: Int = 5,
        bobbyCount: Int = 0,
        turnOrder: DetectiveTurnOrder = .fixed1983,
        seed: UInt64 = GameConfig.randomOperationalSeed(),
        commitmentNonceHex: String? = nil,
        mutatedRules: EffectiveMutatedRules? = nil
    ) {
        self.matchId = matchId
        self.detectiveCount = max(1, min(5, detectiveCount))
        self.bobbyCount = max(0, min(2, bobbyCount))
        self.turnOrder = turnOrder
        self.seed = seed
        self.commitmentNonceHex = commitmentNonceHex
        self.mutatedRules = mutatedRules
    }

    /// Strict official player-count preset (2...6 players including Phantom K; throws `invalidPlayerCount` outside 2...6!).
    /// - 2P: 3 Detectives + 2 Patrols (3 Shadow Passes)
    /// - 3P: 2 Detectives + 2 Patrols (2 Shadow Passes)
    /// - 4P: 3 Detectives + 0 Patrols (3 Shadow Passes)
    /// - 5P: 4 Detectives + 0 Patrols (4 Shadow Passes)
    /// - 6P: 5 Detectives + 0 Patrols (5 Shadow Passes)
    public static func officialPreset(
        playerCount: Int,
        turnOrder: DetectiveTurnOrder = .fixed1983,
        seed: UInt64 = GameConfig.randomOperationalSeed(),
        mutatedRules: EffectiveMutatedRules? = nil
    ) throws -> GameConfig {
        switch playerCount {
        case 2:
            var config = GameConfig(detectiveCount: 3, bobbyCount: 2, turnOrder: turnOrder, seed: seed, mutatedRules: mutatedRules)
            config.patrolVariant = .surfaceOnly
            return config
        case 3: return GameConfig(detectiveCount: 2, bobbyCount: 2, turnOrder: turnOrder, seed: seed, mutatedRules: mutatedRules)
        case 4: return GameConfig(detectiveCount: 3, bobbyCount: 0, turnOrder: turnOrder, seed: seed, mutatedRules: mutatedRules)
        case 5: return GameConfig(detectiveCount: 4, bobbyCount: 0, turnOrder: turnOrder, seed: seed, mutatedRules: mutatedRules)
        case 6: return GameConfig(detectiveCount: 5, bobbyCount: 0, turnOrder: turnOrder, seed: seed, mutatedRules: mutatedRules)
        default: throw RuleError.invalidPlayerCount(playerCount)
        }
    }

    /// Veteran-acclaimed 4-detective primary competitive preset for 100-node maps & 1v1 Commander Duels.
    public static func competitiveFourDetective(
        turnOrder: DetectiveTurnOrder = .freeCooperative,
        seed: UInt64 = GameConfig.randomOperationalSeed(),
        mutatedRules: EffectiveMutatedRules? = nil
    ) -> GameConfig {
        GameConfig(detectiveCount: 4, bobbyCount: 0, turnOrder: turnOrder, seed: seed, mutatedRules: mutatedRules)
    }
}

public enum RuleError: Error, Sendable, Equatable {
    case invalidPhase
    case invalidUnitIndex
    case invalidPlayerCount(Int)
    case illegalDestination
    case destinationOccupiedByPolice
    case insufficientTicket(TicketType)
    case doubleMoveNotAllowed
    case doubleMoveNoValidSecondStep
    case corridorRequiresBlackTicket
    case policeCannotUseCorridor
    case startPoolTooSmall
    case gameAlreadyFinished
    case postGameReplayUnavailableBeforeFinish
    case cyclicSquadStagingPlan
}

// MARK: - Deterministic PRNG (SplitMix64) for Unbiased Fisher-Yates & Cross-Platform Replay

public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64
    public var rawState: UInt64 { state }
    public init(restoringState: UInt64) { state = restoringState }


    public init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
