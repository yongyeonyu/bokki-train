import Foundation
import BOKKICore
import BOKKICityData
import BOKKIAI
import BOKKIStore

public enum AgentInput: Sendable {
    case detective(DetectiveTurnWindowDTO), phantom(PhantomTurnWindowDTO)
    public var envelope: TurnDecisionEnvelope {
        switch self { case .detective(let x): x.envelope; case .phantom(let x): x.envelope }
    }
    public var keys: [String] {
        switch self {
        case .detective(let x): x.legalMoves.map(\.policyKey)
        case .phantom(let x): x.legalMoves.map(\.policyKey)
        }
    }
}
public enum TurnFailure: Error { case notAllowed, invalidTurn, stale, timeout, unavailable, malformed }
public enum TurnSignal: Sendable { case thinking, policyHit, querying, retrying, fallback, committed }
public enum Interrupt: Sendable { case unexpectedMove, exposure, blocked, encounter, takeover }
public struct TurnResult: Sendable {
    public let decision: AgentDecisionResponse
    public let fallbackUsed: Bool
}
public enum MockDemoAgent {
    public static func answer(_ input: AgentInput) -> AgentDecisionResponse {
        .init(moveIndex:0,envelope:input.envelope,secretThought:"")
    }
}
/// Values are canonical moves, never stale array indices. Sequence is the seat's next decision.
public struct PolicyPrefetchCache: Sendable {
    public enum Plan: Sendable { case branches([TicketType:String]), route([String]) }
    private struct Entry: Sendable { let generation, sequence: Int; let plan: Plan }
    private var entries: [String:Entry] = [:]
    public init() {}
    mutating func store(_ plan: Plan, seat:String, generation:Int, sequence:Int) throws {
        if let prior = entries[seat], prior.sequence >= sequence { throw TurnFailure.stale }
        switch plan {
        case .branches(let branches):
            guard seat != "K", branches.count == 4 else { throw TurnFailure.malformed }
        case .route(let route):
            guard seat == "K", (1...5).contains(route.count) else { throw TurnFailure.malformed }
        }
        entries[seat] = Entry(generation:generation,sequence:sequence,plan:plan)
    }
    mutating func take(_ input: AgentInput) -> Int? {
        let e = input.envelope
        guard let entry = entries.removeValue(forKey:e.seatId), entry.generation == e.seatGeneration,
              entry.sequence == e.turnSequence else { return nil }
        switch (entry.plan,input) {
        case (.branches(let map), .detective(let window)):
            guard let ticket = window.publicState.transitLog.last?.publicTicket, let key = map[ticket] else { return nil }
            return input.keys.firstIndex(of:key)
        case (.route(let path), .phantom):
            guard let key = path.first, let index = input.keys.firstIndex(of:key) else { return nil }
            if path.count > 1 {
                entries[e.seatId] = .init(generation:e.seatGeneration,sequence:e.turnSequence+1,plan:.route(Array(path.dropFirst())))
            }
            return index
        default: return nil
        }
    }
}

/// A judge constructs this value. Only AgentInput is passed into the external closure.
public struct AgentTurn: Sendable {
    let input: AgentInput
    let controller: SeatController
    let local: @Sendable () -> Int
    struct Boundary: Equatable, Sendable {
        let reveal: Int?
        let encounters: Int
        let active: Bool
        let microReveal: Int?
    }
    let boundary: Boundary
    public init(state: FullGameState, graph: CityGraph, roster: MatchSeatRoster, role: WindowRole,
                rights: ResolvedEntitlements, ranked: Bool, sequence: Int, expiresAtEpochMs: Int64,
                teamNotes:[String] = []) throws {
        guard !ranked, SeatAccess.permits(roster,rights:rights,ranked:ranked) else { throw TurnFailure.notAllowed }
        let authority = ServerAuthoritativeMatchDTO(state:state,roster:roster,sequence:sequence,expiresAtEpochMs:expiresAtEpochMs,radio:teamNotes)
        let board = Classic1983RuleSet.scopedBoard(state)
        let fast: FastCityGraph
        if case .micro(let parent,_,_,_) = state.activeScope, let terrain = state.pub.terrain {
            fast = FastCityGraph(graph:terrain.microGraph(zone:parent == 6 ? 0 : 1))
        } else { fast = FastCityGraph(graph:graph) }
        boundary = Boundary(reveal:state.pub.lastRevealedSlot, encounters:state.encounterPaths?.count ?? 0,
                            active:state.encounter != nil, microReveal:state.encounter?.board.lastRevealedSlot)
        switch try authority.projectWindow(for:role,graph:graph) {
        case .detective(let window):
            guard case .detective(let i) = role, let first = window.legalMoves.first else { throw TurnFailure.invalidTurn }
            input = .detective(window)
            controller = roster.policeSeats[i]
            let pub = board.pub
            local = {
                var rng = SeededGenerator(seed:UInt64(truncatingIfNeeded:sequence))
                let move = DetectiveAISolver.selectMove(fast:fast,publicState:pub,unitIndex:first.unitIndex,
                                                          profile:.default(for:.grandmaster),rng:&rng)
                return window.legalMoves.firstIndex { $0 == move } ?? 0
            }
        case .phantom(let window):
            guard !window.legalMoves.isEmpty else { throw TurnFailure.invalidTurn }
            input = .phantom(window)
            controller = roster.fugitive
            local = {
                var rng = SeededGenerator(seed:UInt64(truncatingIfNeeded:sequence))
                let move = MrXAISolver.selectMove(fast:fast,state:board,profile:.default(for:.grandmaster),rng:&rng)
                return window.legalMoves.firstIndex { $0 == move } ?? 0
            }
        default: throw TurnFailure.invalidTurn
        }
        guard controller.isPaidAI || controller == .mockDemo else { throw TurnFailure.notAllowed }
    }
}

/// One instance per match. A non-cooperative transport must never keep the judge waiting on scope exit.
public actor TurnOrchestrator {
    public typealias Query = @Sendable (AgentInput, Int) async throws -> AgentDecisionResponse
    private let matchId: String
    private var generation: Int
    private var epoch = 0
    private var boundary = AgentTurn.Boundary(reveal:nil,encounters:0,active:false,microReveal:nil)
    private var cache = PolicyPrefetchCache()
    private var latest: [String:Int] = [:]
    private var inFlight: [String:UUID] = [:]
    private let first, retry, total: Int
    public init(matchId:String, generation:Int = 1, firstMs:Int = 6000, retryMs:Int = 3500, totalMs:Int = 10000) {
        self.matchId = matchId
        self.generation = generation
        first = min(6000,max(1,firstMs))
        retry = min(3500,max(1,retryMs))
        total = min(10000,max(1,totalMs))
    }
    public func interrupt(_ reason: Interrupt, generation next:Int? = nil) {
        if let next, next < generation { return }
        if let next { generation = next }
        epoch += 1
        cache = PolicyPrefetchCache()
        inFlight.removeAll()
    }
    public func prefetch(seat:String, generation gen:Int, sequence:Int,
                         compute:@Sendable () async throws -> PolicyPrefetchCache.Plan) async throws {
        let token = epoch
        let value = try await compute()
        guard token == epoch, gen == generation, sequence > (latest[seat] ?? -1), inFlight[seat] == nil else { throw TurnFailure.stale }
        try cache.store(value,seat:seat,generation:gen,sequence:sequence)
    }
    private static var now: Int64 { Int64(Date().timeIntervalSince1970*1000) }
    private static func race<T:Sendable>(_ ms:Int, _ perform:@escaping @Sendable () async throws -> T) async throws -> T {
        let (stream, pipe) = AsyncStream<Result<T,Error>>.makeStream(bufferingPolicy:.bufferingOldest(1))
        let task = Task {
            do { pipe.yield(.success(try await perform())) } catch { pipe.yield(.failure(error)) }
        }
        let timer = Task {
            try await Task.sleep(for:.milliseconds(ms))
            pipe.yield(.failure(TurnFailure.timeout))
        }
        defer { task.cancel(); timer.cancel(); pipe.finish() }
        for await value in stream { return try value.get() }
        throw CancellationError()
    }

    public func decide(_ turn:AgentTurn, signal:@Sendable (TurnSignal)->Void = { _ in },
                       query:@escaping Query) async throws -> TurnResult {
        let input = turn.input, e = input.envelope
        let seat = e.seatId, id = UUID()
        guard e.matchId == matchId, e.seatGeneration == generation, e.turnSequence > (latest[seat] ?? -1),
              inFlight[seat] == nil, e.expiresAtEpochMs > Self.now else { throw TurnFailure.stale }
        if boundary != turn.boundary {
            boundary = turn.boundary
            interrupt(boundary.active ? .encounter : .exposure)
        }
        inFlight[seat] = id
        defer { if inFlight[seat] == id { inFlight[seat] = nil } }
        let start = ContinuousClock.now
        let deadline = start.advanced(by:.milliseconds(total))
        signal(.thinking)
        func commit(_ response: AgentDecisionResponse, fallback: Bool = false) throws -> TurnResult {
            try Task.checkCancellation()
            guard inFlight[seat] == id, e.seatGeneration == generation else { throw TurnFailure.stale }
            guard e.turnSequence > (latest[seat] ?? -1) else { throw TurnFailure.stale }
            if fallback {
                // Only locally constructed decisions may outlive the transport deadline.
                guard response.envelope == e, response.validatedMoveIndex(legalMoveCount:input.keys.count) != nil
                else { throw TurnFailure.malformed }
            } else {
                _ = try response.validateForCommit(expected:e,legalMoveCount:input.keys.count,
                                                  nowEpochMs:Self.now,committedTurnSequences:[])
            }
            latest[seat] = e.turnSequence
            signal(.committed)
            return .init(decision:response,fallbackUsed:fallback)
        }
        if turn.controller == .mockDemo { return try commit(MockDemoAgent.answer(input)) }
        if let index = cache.take(input) {
            signal(.policyHit)
            return try commit(.init(moveIndex:index,envelope:e,secretThought:""))
        }
        let backup = Task.detached { turn.local() }
        defer { backup.cancel() }
        func remainingMs() -> Int {
            let remaining = ContinuousClock.now.duration(to:deadline).components
            return min(Int(remaining.seconds*1000 + remaining.attoseconds/1_000_000_000_000_000),Int(e.expiresAtEpochMs-Self.now)) - 20
        }
        for attempt in 0...1 {
            try Task.checkCancellation()
            guard inFlight[seat] == id else { throw TurnFailure.stale }
            let ms = remainingMs()
            if ms <= 0 { break }
            signal(attempt == 0 ? .querying : .retrying)
            do {
                let value = try await Self.race(min(ms,attempt == 0 ? first : retry)) { try await query(input,attempt) }
                guard value.envelope == e else { throw TurnFailure.malformed }
                return try commit(value)
            } catch is DecisionValidationError { continue }
              catch TurnFailure.malformed { continue }
              catch is DecodingError { continue }
              catch is CancellationError { throw CancellationError() }
              catch TurnFailure.stale { throw TurnFailure.stale }
              catch { break }
        }
        guard inFlight[seat] == id else { throw TurnFailure.stale }
        signal(.fallback)
        let budget = remainingMs() + 15
        let index = budget > 0 ? (try? await Self.race(budget) { await backup.value }) ?? 0 : 0
        return try commit(.init(moveIndex:index,envelope:e,secretThought:""),fallback:true)
    }
    public func review(_ replay:PostGameReplayRevealDTO, localReport:String,
                       largeModel:@escaping @Sendable (PostGameReplayRevealDTO) async throws -> String) async -> String {
        (try? await Self.race(15000) { try await largeModel(replay) }) ?? localReport
    }
}
