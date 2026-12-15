import Foundation
import Testing
import BOKKICityData
@testable import BOKKICore
import BOKKIAgentBridge
import BOKKIStore

private typealias Rules = Classic1983RuleSet
private let bot = SeatController.externalAgent(endpoint:.init(agentId:"test",displayName:"Local",transport:.mcp,endpointURL:"https://example.invalid"))
private func roster(_ seat: SeatController = bot) -> MatchSeatRoster {
    .init(fugitive:seat,policeSeats:Array(repeating:seat,count:4))
}
private func rights(_ paid:Bool = true) -> ResolvedEntitlements {
    ReleasePhasePolicy.resolve(context:.init(originalBuildVersion:"4000",
        ownedNonConsumableSKUs:paid ? [ProductSKU.aiBYOKConnector] : [],supporterEligibleBeforeCutoff:false))
}
private func project(_ s: FullGameState, _ g: CityGraph, _ role: WindowRole) throws -> ProjectedWindow {
    try ServerAuthoritativeMatchDTO(state:s,roster:roster(),sequence:1,expiresAtEpochMs:12345,
        radio:["radio-only"],thoughts:["K":["thought-only"]]).projectWindow(for:role,graph:g)
}
private func bytes(_ w: ProjectedWindow) throws -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    let data: Data
    switch w {
    case .detective(let v): data = try encoder.encode(v)
    case .phantom(let v): data = try encoder.encode(v)
    case .spectator(let v): data = try encoder.encode(v)
    case .narrator(let v): data = try encoder.encode(v)
    case .replay(let v): data = try encoder.encode(v)
    }
    return String(decoding:data,as:UTF8.self)
}
private func turn(_ s: FullGameState,_ g:CityGraph,_ role:WindowRole = .phantom,_ seat:SeatController = bot) throws -> AgentTurn {
    try AgentTurn(state:s,graph:g,roster:roster(seat),role:role,rights:rights(seat != .mockDemo),ranked:false,
                  sequence:1,expiresAtEpochMs:Int64(Date().timeIntervalSince1970*1000)+30000)
}
private let offline: TurnOrchestrator.Query = { _,_ in throw TurnFailure.unavailable }

@Suite struct RealtimeTests {
    let graph: CityGraph
    let state: FullGameState
    init() throws {
        graph = try CityGraph.loadBundledDaegu()
        state = try Rules.newGame(graph:graph,config:.competitiveFourDetective(seed:1983))
    }

    @Test func storeBoundary() {
        for cutoff in [true,false] {
            let r = ReleasePhasePolicy.resolve(context:.init(originalBuildVersion:"2999",ownedNonConsumableSKUs:[ProductSKU.passAllKorea],supporterEligibleBeforeCutoff:cutoff))
            #expect(r.isEarlySupporter == cutoff)
        }
        for (active,grace) in [(false,true),(true,false),(false,false)] {
            let r = ReleasePhasePolicy.resolve(context:.init(originalBuildVersion:"4000",isOnlinePassActive:active,isOnlinePassInGracePeriod:grace,supporterEligibleBeforeCutoff:false))
            #expect(SeatAccess.permits(roster(),rights:r,ranked:false) == (active || grace))
            #expect(!r.permanentlyOwnedBYOK)
        }
        #expect(SeatAccess.permits(roster(),rights:rights(),ranked:false))
        #expect(!SeatAccess.permits(roster(),rights:rights(),ranked:true))
        #expect(SeatAccess.permits(roster(.mockDemo),rights:rights(false),ranked:false))
        for level in 1...6 {
            #expect(SeatAccess.permits(roster(.localAlgorithm(tier:level)),rights:rights(false),ranked:false))
        }
    }

    @Test func shadowBytesAndReplayGate() throws {
        let m = try #require(Rules.legalMrXMoves(graph:graph,state:state).first { $0.useBlackTicket && !$0.activateDoubleMove })
        let s = try Rules.applyMrXMove(graph:graph,state:state,command:m)
        var changed = s
        changed.secret.currentNode = 987654321
        changed.secret.waypoint = 987654322
        changed.secret.trajectory = []
        for role in [WindowRole.detective(0),.spectator,.narrator(.ko),.narrator(.en)] {
            let text = try bytes(project(changed,graph,role))
            #expect(text == (try bytes(project(s,graph,role))))
            for key in ["98765432","currentNode","actualTransport","trajectory","waypoint","secretThought","thought-only","nonce","seed","myNodeHistory","revealedNode"] {
                #expect(!text.contains(key))
            }
        }
        let k = try bytes(project(s,graph,.phantom))
        #expect(!k.contains("radio-only"))
        #expect(throws:RuleError.self) { try project(s,graph,.replay) }
        var done = s
        done.pub.phase = .finished(winner:.detectivesCaptured)
        let replay = try bytes(project(done,graph,.replay))
        #expect(replay.contains("thought-only") && replay.contains("actualTransport"))
        #expect(Rules.verifySeedCommitment(state:done))
    }

    @Test func policyHitAndDemo() async throws {
        for seat in [bot,.mockDemo] {
            let actor = TurnOrchestrator(matchId:state.pub.matchId)
            let key = try #require(Rules.legalMrXMoves(graph:graph,state:state).first?.policyKey)
            try await actor.prefetch(seat:"K",generation:1,sequence:1) { .route(Array(repeating:key,count:5)) }
            let t = try turn(state,graph,.phantom,seat)
            let start = ContinuousClock.now
            let result = try await actor.decide(t,query:offline)
            #expect(start.duration(to:.now) < .milliseconds(200))
            #expect(!result.fallbackUsed)
            await #expect(throws:TurnFailure.stale) { try await actor.decide(t,query:offline) }
        }
        let move = try #require(Rules.legalMrXMoves(graph:graph,state:state).first { !$0.activateDoubleMove })
        let s = try Rules.applyMrXMove(graph:graph,state:state,command:move)
        let actor = TurnOrchestrator(matchId:s.pub.matchId)
        let key = try #require(Rules.legalPoliceMoves(graph:graph,state:s.pub,unitIndex:0).first?.policyKey)
        try await actor.prefetch(seat:"D1",generation:1,sequence:1) { .branches([.taxi:key,.black:key,.bus:key,.subway:key]) }
        let result = try await actor.decide(turn(s,graph,.detective(0)),query:offline)
        #expect(!result.fallbackUsed)
    }

    @Test func retryTimeoutAndFailure() async throws {
        for mode in 0...3 {
            let t = try turn(state,graph)
            // Only the timeout case races a deliberately short synthetic deadline.
            let actor = mode == 1
                ? TurnOrchestrator(matchId:state.pub.matchId,firstMs:100,retryMs:100,totalMs:500)
                : TurnOrchestrator(matchId:state.pub.matchId)
            let result = try await actor.decide(t) { input,attempt in
                if mode == 1 { try await Task.sleep(for:.seconds(2)) }
                if mode == 2 { throw TurnFailure.unavailable }
                return .init(moveIndex:mode == 0 && attempt == 1 ? 0 : 9999,envelope:input.envelope,secretThought:"")
            }
            #expect(result.fallbackUsed == (mode != 0), "scenario \(mode)")
            #expect(Rules.legalMrXMoves(graph:graph,state:state).indices.contains(result.decision.moveIndex))
        }
    }

    @Test func expiredAndInvalidPrefetch() async throws {
        let actor = TurnOrchestrator(matchId:state.pub.matchId)
        await #expect(throws:TurnFailure.malformed) {
            try await actor.prefetch(seat:"K",generation:1,sequence:1) { .route(Array(repeating:"invalid", count:6)) }
        }
        let expired = try AgentTurn(state:state,graph:graph,roster:roster(),role:.phantom,rights:rights(),
                                    ranked:false,sequence:1,expiresAtEpochMs:0)
        await #expect(throws:TurnFailure.stale) { try await actor.decide(expired,query:offline) }
    }

    @Test func discardInterruptedPlan() async throws {
        let actor = TurnOrchestrator(matchId:state.pub.matchId)
        let key = try #require(Rules.legalMrXMoves(graph:graph,state:state).first?.policyKey)
        try await actor.prefetch(seat:"K",generation:1,sequence:1) { .route([key]) }
        await actor.interrupt(.blocked)
        let result = try await actor.decide(turn(state,graph),query:offline)
        #expect(result.fallbackUsed)
    }

    @Test func takeoverDiscardsInFlight() async throws {
        let t = try turn(state,graph)
        let actor = TurnOrchestrator(matchId:state.pub.matchId)
        let (stream,pipe) = AsyncStream<Void>.makeStream()
        let (resume,gate) = AsyncStream<Void>.makeStream()
        let task = Task {
            defer { pipe.finish() }
            return try await actor.decide(t) { input,_ in
                pipe.finish()
                for await _ in resume {}
                return MockDemoAgent.answer(input)
            }
        }
        for await _ in stream {}
        await actor.interrupt(.takeover,generation:2)
        gate.finish()
        await #expect(throws:TurnFailure.stale) { try await task.value }
    }
}

extension RealtimeTests {
    private func trial(_ expose:Bool = true) -> TerrainTrial {
        .init(nightStart:13,mountainLimit:4,iceDelay:1,underground:.taxi,cable:.bus,exposeExpress:expose)
    }

    @Test func classicAndTerrain() throws {
        #expect(state.pub.rulesHash == "classic-\(graph.pack.cityId)-m24-r3,8,13,18,24")
        let data = try JSONEncoder().encode(state)
        #expect(!String(decoding:data,as:UTF8.self).contains("terrain"))
        #expect(try JSONDecoder().decode(FullGameState.self,from:data) == state)
        let t = trial(), g = try t.graph(from:graph)
        #expect(throws:RuleError.self) { try Rules.newGame(graph:g,config:.competitiveFourDetective(seed:1983)) }
        let s = try Rules.newGame(graph:g,config:.daeguCustom(terrain:t,seed:1983))
        #expect(s.pub.standingsKey != state.pub.standingsKey)
        #expect(s.pub.ruleProfile == .daeguCustom)
        #expect(Rules.verifySeedCommitment(state:s))
        for id in [2,3] {
            #expect(g.pack.edges.contains { ($0.from == id || $0.to == id) && $0.line == "L3" })
            #expect(g.pack.edges.contains { ($0.from == id || $0.to == id) && $0.line != "L3" })
        }
        for node in g.pack.nodes where node.metroLines.contains("L3") && ![2,3].contains(node.id) {
            for mode in [TransportType.taxi,.bus,.corridor] {
                #expect(graph.neighbors(of:node.id,via:mode).isSubset(of:g.neighbors(of:node.id,via:mode)))
            }
            #expect(!g.neighbors(of:node.id,via:.subway).isEmpty)
            #expect(!g.pack.edges.contains { ($0.from == node.id || $0.to == node.id) && $0.transport == .subway && $0.line != "L3" })
        }
        #expect(!t.open(112,slot:12) && t.open(112,slot:13))
        #expect(t.reveals(102,express:false))
        #expect(t.reveals(6,express:true) && !trial(false).reveals(6,express:true))
    }

    @Test func delayedEntryAndDescent() throws {
        let t = trial(), g = try t.graph(from:graph)
        var s = try Rules.newGame(graph:g,config:.daeguCustom(terrain:t,seed:1983))
        s.secret.currentNode = 101
        s.secret.mountainStay = 4
        s.pub.policeUnits[0].node = 4
        let moves = Rules.legalMrXMoves(graph:g,state:s)
        #expect(!moves.isEmpty && moves.allSatisfy { !TerrainTrial.mountains.contains($0.toNode) && !$0.activateDoubleMove })
        s.pub.phase = .policeTurn(unitIndex:0)
        let move = try #require(Rules.legalPoliceMoves(graph:g,state:s.pub,unitIndex:0).first { $0.toNode == 109 })
        var wait = try Rules.applyPoliceMove(graph:g,state:s,command:move)
        #expect(wait.pub.policeUnits[0] == s.pub.policeUnits[0])
        wait.pub.phase = .policeTurn(unitIndex:0)
        #expect(Rules.legalPoliceMoves(graph:g,state:wait.pub,unitIndex:0) == [move])
        let arrived = try Rules.applyPoliceMove(graph:g,state:wait,command:move)
        #expect(arrived.pub.policeUnits[0].node == 109)
        #expect(arrived.pub.mrXWallet.taxi == s.pub.mrXWallet.taxi + 1)
    }

    @Test func mandatoryEncounter() throws {
        let t = trial(), g = try t.graph(from:graph)
        var s = try Rules.newGame(graph:g,config:.daeguCustom(terrain:t,seed:1983))
        s.secret.currentNode = 1
        s.secret.waypoint = 6
        for i in 0..<4 { s.pub.policeUnits[i].node = [4,20,21,22][i] }
        let move = try #require(Rules.legalMrXMoves(graph:g,state:s).first { $0.toNode == 6 && !$0.activateDoubleMove })
        s = try Rules.applyMrXMove(graph:g,state:s,command:move)
        #expect(s.pub.lastRevealedNode == 6 && s.secret.waypointCleared == true)
        #expect(s.activeScope == .micro(parentZoneId:6,microGraphId:"dongseongro-8",remainingMicroTurns:3,returnAnchor:6))
        #expect(Rules.legalMrXMoves(graph:g,state:s).isEmpty)
        let inside = try bytes(project(s,g,.detective(0)))
        let outside = try bytes(project(s,g,.detective(1)))
        #expect(inside.contains("activeMicroView") && !outside.contains("activeMicroView"))
        let micro = t.microGraph(zone:0)
        for _ in 0..<8 where s.encounter != nil {
            let c = Rules.scopedBoard(s)
            let action: Rules.ScopeMove
            if case .policeTurn = c.pub.phase {
                action = .police(try #require(Rules.legalPoliceMoves(graph:micro,state:c.pub,unitIndex:0).first))
            } else {
                action = .phantom(try #require(Rules.legalMrXMoves(graph:micro,state:c).first))
            }
            s = try Rules.applyEncounter(action,state:s,macro:g)
        }
        #expect(s.activeScope == .macro && s.encounterPaths?.count == 1)
    }
}

extension RealtimeTests {
    @Test func localFallbackAfterTransportExpiry() async throws {
        let actor = TurnOrchestrator(matchId:state.pub.matchId)
        let expiry = Date().addingTimeInterval(1)
        let t = try AgentTurn(state:state,graph:graph,roster:roster(),role:.phantom,rights:rights(),
                              ranked:false,sequence:1,expiresAtEpochMs:Int64(expiry.timeIntervalSince1970*1000))
        let result = try await actor.decide(t,signal:{ event in
            // Model the judge resuming after a scheduler stall at the fallback boundary.
            if case .fallback = event { Thread.sleep(until:expiry.addingTimeInterval(0.02)) }
        },query:offline)
        let e = try #require(result.decision.envelope)
        let count = Rules.legalMrXMoves(graph:graph,state:state).count
        #expect(result.fallbackUsed && result.decision.validatedMoveIndex(legalMoveCount:count) != nil)
        #expect(throws:DecisionValidationError.responseExpired) {
            try result.decision.validateForCommit(expected:e,legalMoveCount:count,nowEpochMs:e.expiresAtEpochMs+1,committedTurnSequences:[])
        }
    }

    @Test func exposureInvalidatesOncePerRound() async throws {
        let actor = TurnOrchestrator(matchId:state.pub.matchId)
        var s = state
        s.pub.slot = 3
        s.pub.lastRevealedSlot = 3
        s.pub.lastRevealedNode = s.secret.currentNode
        s.pub.travelLog = [.init(slot:3,publicTicket:.taxi,isRevealSlot:true,revealedNode:s.secret.currentNode,isDoubleMoveStep:nil)]
        for i in 0...1 {
            s.pub.phase = .policeTurn(unitIndex:i)
            let key = try #require(Rules.legalPoliceMoves(graph:graph,state:s.pub,unitIndex:i).first?.policyKey)
            try await actor.prefetch(seat:s.pub.policeUnits[i].id,generation:1,sequence:1) {
                .branches([.taxi:key,.bus:key,.subway:key,.black:key])
            }
            let r = try await actor.decide(turn(s,graph,.detective(i)),query:offline)
            #expect(r.fallbackUsed == (i == 0))
        }
    }

    @Test func finalEncounterDefersFinishAndPreservesWallets() throws {
        let t = trial(), g = try t.graph(from:graph)
        for order in [DetectiveTurnOrder.fixed1983,.freeCooperative] {
            var s = try Rules.newGame(graph:g,config:.daeguCustom(terrain:t,seed:1983,order:order))
            s.pub.slot = 24
            s.secret.currentNode = 1
            s.secret.waypointCleared = true
            for i in 0..<4 { s.pub.policeUnits[i].node = [20,21,22,5][i] }
            s.pub.phase = order == .fixed1983 ? .policeTurn(unitIndex:3) : .policeFlexibleTurn(remainingUnitIndices:[3])
            let command = try #require(Rules.legalPoliceMoves(graph:g,state:s.pub,unitIndex:3).first { $0.toNode == 4 })
            s = try Rules.applyPoliceMove(graph:g,state:s,command:command)
            #expect(s.encounter != nil && !s.pub.isFinished)
            let publicJSON = try bytes(project(s,g,.spectator))
            #expect(!publicJSON.contains("finished"))
            #expect(throws:RuleError.self) { try project(s,g,.replay) }
            let suspended = s.pub
            s = try JSONDecoder().decode(FullGameState.self,from:JSONEncoder().encode(s))
            // Complete the last micro police turn without capturing K.
            s.encounter?.board.slot = 3
            s.encounter?.board.phase = .policeTurn(unitIndex:0)
            let c = Rules.scopedBoard(s)
            let escape = try #require(Rules.legalPoliceMoves(graph:t.microGraph(zone:0),state:c.pub,unitIndex:0).first {
                $0.toNode != c.secret.currentNode
            })
            s = try Rules.applyEncounter(.police(escape),state:s,macro:g)
            #expect(s.encounter == nil && s.pub.phase == .finished(winner:.mrXSurvived24Slots))
            #expect(s.pub.policeUnits == suspended.policeUnits && s.pub.mrXWallet == suspended.mrXWallet)
            #expect(s.pub.policeVisitHistory.count == suspended.policeVisitHistory.count + 1)
        }
    }

    @Test func surfaceTunnelCableAndZeroStepReplay() throws {
        let t = trial(), g = try t.graph(from:graph)
        #expect(g.neighbors(of:80,via:.corridor).contains(86))
        #expect(g.neighbors(of:6,via:.corridor).isSuperset(of:[1,4]))
        #expect(g.neighbors(of:4,via:t.underground).contains(7))
        for (start,end) in [(98,102),(94,108)] {
            #expect(g.neighbors(of:start,via:t.cable).contains(end))
            #expect(t.delay(.init(unitIndex:0,toNode:end,transport:t.cable),from:start) == 0)
        }
        var s = state
        s.pub.phase = .finished(winner:.detectivesSurroundedMrX)
        guard case .replay(let replay) = try project(s,graph,.replay) else { Issue.record("Missing replay"); return }
        #expect(replay.path.isEmpty && replay.startNode == s.secret.startNode)
    }
}
