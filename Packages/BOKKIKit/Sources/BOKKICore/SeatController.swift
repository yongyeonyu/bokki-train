import Foundation
import CryptoKit

// MARK: - Multi-AI Seat Architecture (Free Local Algorithm vs Paid Real AI / Multi-Agent Integration)

public enum LLMProvider: String, Codable, Sendable, CaseIterable, Hashable {
    case gemini           // Google Gemini API (gemini-2.5-flash / gemini-2.5-pro)
    case claude           // Anthropic Claude API (claude-sonnet / claude-haiku)
    case openAI           // OpenAI API (gpt-4o / gpt-4o-mini / o3-mini)
    case openAICompatible // xAI Grok, DeepSeek, OpenRouter, Ollama, LM Studio
}

public enum AIExecutionTrack: String, Codable, Sendable, Hashable {
    case byok         // User's own API key in iOS Keychain -> ₩0 server cost, unlimited multi-seat
    case managedCloud // One-tap Cloudflare AI Gateway proxy -> transparent per-seat credit cost
}

public enum ManagedModelTier: String, Codable, Sendable, Hashable {
    case fast     // e.g. Gemini 2.5 Flash -> 1 credit per seat-match
    case flagship // e.g. Gemini 2.5 Pro / Claude Sonnet -> 4 credits per seat-match

    public var creditCostPerSeatMatch: Int {
        switch self {
        case .fast: return 1
        case .flagship: return 4
        }
    }
}

public enum AITacticalMode: String, Codable, Sendable, Hashable {
    case pureLLMTelemetry     // LLM decides 100% from legal moves + objective board telemetry
    case commanderStaffHybrid // BOKKIAI(Lv.6) proposes Top-5 tactical moves; LLM leads bluffing/teamwork
}

public struct LLMAgentSeatConfig: Codable, Sendable, Equatable, Hashable {
    public let profileId: String
    public let displayName: String
    public let provider: LLMProvider
    public let modelId: String
    public let track: AIExecutionTrack
    public let managedTier: ManagedModelTier
    public let tacticalMode: AITacticalMode

    public init(
        profileId: String,
        displayName: String,
        provider: LLMProvider,
        modelId: String,
        track: AIExecutionTrack,
        managedTier: ManagedModelTier = .fast,
        tacticalMode: AITacticalMode = .pureLLMTelemetry
    ) {
        self.profileId = profileId
        self.displayName = displayName
        self.provider = provider
        self.modelId = modelId
        self.track = track
        self.managedTier = managedTier
        self.tacticalMode = tacticalMode
    }
}

public enum ExternalAgentProtocol: String, Codable, Sendable, Hashable {
    case mcp
    case webhook
}

public struct ExternalAgentEndpoint: Codable, Sendable, Equatable, Hashable {
    public let agentId: String
    public let displayName: String
    public let transport: ExternalAgentProtocol
    public let endpointURL: String

    public init(agentId: String, displayName: String, transport: ExternalAgentProtocol, endpointURL: String) {
        self.agentId = agentId
        self.displayName = displayName
        self.transport = transport
        self.endpointURL = endpointURL
    }
}

/// Transparent pre-match credit quote displayed BEFORE starting a Managed Cloud AI match (`ISSUE-028`).
public struct SeatCreditQuote: Sendable, Equatable {
    public let fastManagedSeats: Int
    public let flagshipManagedSeats: Int
    public let byokSeats: Int
    public let totalCredits: Int

    public func localizedEstimate(in language: BOKKILanguage) -> String {
        if totalCredits == 0 {
            return language == .ko ? "관리형 크레딧 0 소모 (로컬/BYOK)" : "0 managed credits (Local/BYOK)"
        }
        return language == .ko
            ? "예상 소모: Flash \(fastManagedSeats)석 + Pro \(flagshipManagedSeats)석 = \(totalCredits)크레딧"
            : "Estimated cost: Flash \(fastManagedSeats) + Pro \(flagshipManagedSeats) = \(totalCredits) credits"
    }
}

/// Unified controller plugged into EVERY seat (`Phantom K` and each police unit `D1..D4 / P1..P2`).
/// Cleanly enforces the product boundary:
/// - Free: `.human` + `.localAlgorithm(tier:)` (deterministic 6-tier offline `BOKKIAI` Lv.1~Lv.6 APEX)
/// - Paid: `.llmAPI(...)` + `.externalAgent(...)` (multi-provider LLM APIs & custom AI agents)
public enum SeatController: Codable, Sendable, Equatable, Hashable {
    case human(playerId: String)
    case localAlgorithm(tier: Int)
    case llmAPI(config: LLMAgentSeatConfig)
    case externalAgent(endpoint: ExternalAgentEndpoint)

    public var isPaidAI: Bool {
        switch self {
        case .human, .localAlgorithm: return false
        case .llmAPI, .externalAgent: return true
        }
    }

    public var isHuman: Bool {
        if case .human = self { return true }
        return false
    }

    public var humanPlayerId: String? {
        if case .human(let pid) = self {
            let trimmed = pid.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
        return nil
    }

    public var managedCreditCost: Int {
        switch self {
        case .llmAPI(let cfg) where cfg.track == .managedCloud:
            return cfg.managedTier.creditCostPerSeatMatch
        default:
            return 0
        }
    }
}

/// Complete seat roster for a match — supports:
/// 1) Free Classic (Human vs Local Algorithm Lv.1~6)
/// 2) Human vs Paid AI (e.g. Human Squad vs Gemini Pro Phantom K)
/// 3) Human + Multi-AI Co-op Squad (e.g. D1 Human + D2 Gemini + D3 Claude + D4 GPT)
/// 4) AI Seat Takeover / Autopilot (casual/solo only; strictly forbidden in Human Ranked!)
/// 5) AI vs AI Multi-Agent Spectator Showdown (0 human seats!)
public struct MatchSeatRoster: Codable, Sendable, Equatable {
    public var fugitive: SeatController
    public var policeSeats: [SeatController]
    public var seatGeneration: Int

    public init(fugitive: SeatController, policeSeats: [SeatController], seatGeneration: Int = 1) {
        self.fugitive = fugitive
        self.policeSeats = policeSeats
        self.seatGeneration = max(1, seatGeneration)
    }

    public var allSeats: [SeatController] {
        [fugitive] + policeSeats
    }

    /// True if ANY seat connects to a real LLM API or external AI Agent (requires paid entitlement or trial credit).
    public var requiresPaidAIEntitlement: Bool {
        allSeats.contains(where: \.isPaidAI)
    }

    /// Transparent total managed cloud credits required for this roster (BYOK & local bots always cost 0).
    public var managedCreditsRequired: Int {
        allSeats.reduce(0) { $0 + $1.managedCreditCost }
    }

    /// Detailed pre-match per-seat credit quote (`ISSUE-028`).
    public var creditQuote: SeatCreditQuote {
        var fast = 0
        var flagship = 0
        var byok = 0
        for seat in allSeats {
            if case .llmAPI(let cfg) = seat {
                switch cfg.track {
                case .byok:
                    byok += 1
                case .managedCloud:
                    if cfg.managedTier == .fast { fast += 1 } else { flagship += 1 }
                }
            }
        }
        return SeatCreditQuote(
            fastManagedSeats: fast,
            flagshipManagedSeats: flagship,
            byokSeats: byok,
            totalCredits: managedCreditsRequired
        )
    }

    /// True when 0 human seats exist (AI vs AI Multi-Agent Spectator & Benchmark Showdown!).
    public var isAIOnlySpectatorMatch: Bool {
        allSeats.allSatisfy { !$0.isHuman }
    }

    /// True when detectives combine at least 1 human player + at least 1 paid AI teammate!
    public var isHumanAICoopSquad: Bool {
        policeSeats.contains(where: \.isHuman) && policeSeats.contains(where: \.isPaidAI)
    }

    /// Strict `FairPlaySeal` guard (`ISSUE-005`):
    /// Human vs Human Ranked requires EVERY seat to be an authenticated human (ZERO local bots, ZERO paid AI, ZERO self-play same playerId across opposing sides!).
    public var isAllowedInHumanRanked: Bool {
        guard !policeSeats.isEmpty else { return false }
        guard let fugitiveId = fugitive.humanPlayerId else { return false }
        for seat in policeSeats {
            guard let policeId = seat.humanPlayerId else { return false }
            if policeId == fugitiveId { return false }
        }
        return true
    }

    /// Count of distinct external LLM providers connected simultaneously in this single match.
    public var distinctLLMProviders: Set<LLMProvider> {
        var set = Set<LLMProvider>()
        for seat in allSeats {
            if case .llmAPI(let cfg) = seat {
                set.insert(cfg.provider)
            }
        }
        return set
    }

    /// Hands over a police seat to an AI deputy (AI Autopilot / Seat Takeover) mid-match.
    /// Increments `seatGeneration` to invalidate any in-flight prior-owner decisions (`ISSUE-020`),
    /// and strictly rejects takeover when `isRankedMatch == true` (`ISSUE-005`).
    public func replacingPoliceSeat(
        at index: Int,
        with controller: SeatController,
        isRankedMatch: Bool = false
    ) -> MatchSeatRoster? {
        guard !isRankedMatch else { return nil }
        guard index >= 0 && index < policeSeats.count else { return nil }
        var copy = self
        copy.policeSeats[index] = controller
        copy.seatGeneration += 1
        return copy
    }

    /// Default Free-tier roster: Human Detectives vs Local Deterministic Algorithm AI.
    public static func freeHumanDetectivesVsAlgorithm(detectiveCount: Int = 4, tier: Int = 3) -> MatchSeatRoster {
        MatchSeatRoster(
            fugitive: .localAlgorithm(tier: tier),
            policeSeats: Array(repeating: .human(playerId: "local_player"), count: detectiveCount)
        )
    }

    /// Official 1v1 Human Ranked roster (authenticated fugitive vs authenticated detective commander).
    public static func humanRankedDuel(
        fugitivePlayerId: String,
        commanderPlayerId: String,
        detectiveCount: Int = 4
    ) -> MatchSeatRoster {
        MatchSeatRoster(
            fugitive: .human(playerId: fugitivePlayerId),
            policeSeats: Array(repeating: .human(playerId: commanderPlayerId), count: detectiveCount)
        )
    }
}

// MARK: - Turn-Bound Decision Envelope & Allowlisted Public Radio (`ISSUE-020`)

/// Allowlisted noir radio taunt codes for public broadcast (prevents arbitrary LLM prompt/profanity injection on public channels).
public enum RadioTauntCode: String, Codable, Sendable, CaseIterable, Hashable {
    case corridorSealed
    case lastTrainGone
    case niceTry
    case catchingUp
    case intoTheFog
    case silentRun

    public func text(in language: BOKKILanguage) -> String {
        switch (self, language) {
        case (.corridorSealed, .ko): return "신천대로 봉쇄는 끝났다."
        case (.corridorSealed, .en): return "The corridor is sealed."
        case (.lastTrainGone, .ko): return "막차는 끊겼다, 나와라."
        case (.lastTrainGone, .en): return "Last train is gone. Give it up."
        case (.niceTry, .ko): return "한 발 늦으셨군요, 반장님."
        case (.niceTry, .en): return "One station too late, Inspector."
        case (.catchingUp, .ko): return "포위망이 좁혀지고 있다."
        case (.catchingUp, .en): return "The net is closing in."
        case (.intoTheFog, .ko): return "안개 속으로 사라집니다."
        case (.intoTheFog, .en): return "Vanishing into the midnight fog."
        case (.silentRun, .ko): return "무전 침묵."
        case (.silentRun, .en): return "Radio silence."
        }
    }
}

/// Cryptographically binds an external/LLM AI decision to a single match turn, seat generation, sorted legal move list hash, and deadline (`ISSUE-020`).
public struct TurnDecisionEnvelope: Codable, Sendable, Equatable {
    public let matchId: String
    public let seatId: String
    public let seatGeneration: Int
    public let turnSequence: Int
    public let legalMovesHash: String
    public let expiresAtEpochMs: Int64

    public init(
        matchId: String,
        seatId: String,
        seatGeneration: Int,
        turnSequence: Int,
        legalMovesHash: String,
        expiresAtEpochMs: Int64
    ) {
        self.matchId = matchId
        self.seatId = seatId
        self.seatGeneration = seatGeneration
        self.turnSequence = turnSequence
        self.legalMovesHash = legalMovesHash
        self.expiresAtEpochMs = expiresAtEpochMs
    }

    public static func hashLegalMoves(_ canonicalMoveKeys: [String]) -> String {
        let joined = canonicalMoveKeys.joined(separator: "|")
        let digest = SHA256.hash(data: Data(joined.utf8))
        return digest.prefix(12).map { String(format: "%02x", $0) }.joined()
    }
}

public enum DecisionValidationError: Error, Sendable, Equatable {
    case staleMatchOrSeat
    case staleSeatGeneration(expected: Int, actual: Int)
    case staleTurnSequence(expected: Int, actual: Int)
    case legalMovesHashMismatch
    case responseExpired
    case turnAlreadyCommitted
    case moveIndexOutOfBounds(index: Int, count: Int)
}

/// Zero-Hallucination Structured Output returned by any LLM API or External AI Agent per turn.
public struct AgentDecisionResponse: Codable, Sendable, Equatable {
    public let moveIndex: Int
    public let envelope: TurnDecisionEnvelope?
    public let teamNote: String?          // Shared ONLY on police SquadRadioBus (hidden from fugitive)
    public let publicTauntCode: RadioTauntCode? // Strictly allowlisted public noir radio code!
    public let publicTaunt: String?       // Optional display fallback (ignored on public online rooms; code only!)
    public let secretThought: String      // Hidden until Post-Game "AI Inner Monologue Reveal" replay!

    public init(
        moveIndex: Int,
        envelope: TurnDecisionEnvelope? = nil,
        teamNote: String? = nil,
        publicTauntCode: RadioTauntCode? = nil,
        publicTaunt: String? = nil,
        secretThought: String
    ) {
        self.moveIndex = moveIndex
        self.envelope = envelope
        self.teamNote = teamNote
        self.publicTauntCode = publicTauntCode
        self.publicTaunt = publicTaunt
        self.secretThought = secretThought
    }

    /// Strictly validates `moveIndex` against legal move count (guarantees 0% illegal LLM hallucinations).
    public func validatedMoveIndex(legalMoveCount: Int) -> Int? {
        guard moveIndex >= 0 && moveIndex < legalMoveCount else { return nil }
        return moveIndex
    }

    /// Full race-safe validation (`ISSUE-020`): blocks late AI responses arriving after 10s fallback or seat handoff!
    public func validateForCommit(
        expected: TurnDecisionEnvelope,
        legalMoveCount: Int,
        nowEpochMs: Int64,
        committedTurnSequences: Set<Int>
    ) throws -> Int {
        guard !committedTurnSequences.contains(expected.turnSequence) else {
            throw DecisionValidationError.turnAlreadyCommitted
        }
        guard let env = envelope else {
            throw DecisionValidationError.staleMatchOrSeat
        }
        guard env.matchId == expected.matchId && env.seatId == expected.seatId else {
            throw DecisionValidationError.staleMatchOrSeat
        }
        guard env.seatGeneration == expected.seatGeneration else {
            throw DecisionValidationError.staleSeatGeneration(expected: expected.seatGeneration, actual: env.seatGeneration)
        }
        guard env.turnSequence == expected.turnSequence else {
            throw DecisionValidationError.staleTurnSequence(expected: expected.turnSequence, actual: env.turnSequence)
        }
        guard env.legalMovesHash == expected.legalMovesHash else {
            throw DecisionValidationError.legalMovesHashMismatch
        }
        guard nowEpochMs <= expected.expiresAtEpochMs && nowEpochMs <= env.expiresAtEpochMs else {
            throw DecisionValidationError.responseExpired
        }
        guard moveIndex >= 0 && moveIndex < legalMoveCount else {
            throw DecisionValidationError.moveIndexOutOfBounds(index: moveIndex, count: legalMoveCount)
        }
        return moveIndex
    }
}
