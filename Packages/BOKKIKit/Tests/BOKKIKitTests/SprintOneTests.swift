import Testing
import BOKKICityData
import BOKKICore
import BOKKIDeduction
@testable import BOKKIAI

struct SprintOneTests {
    @Test func fixed1983RetainsSubway() throws {
        let graph = try CityGraph.loadBundledDaegu()
        let fast = FastCityGraph(graph: graph)
        let config = GameConfig.competitiveFourDetective(turnOrder: .fixed1983, seed: 1983)
        var state = try Classic1983RuleSet.newGame(graph: graph, config: config)
        var rng = SeededGenerator(seed: config.seed &* 6364136223846793005 &+ 1442695040888963407)
        var visits: [Int] = []
        for _ in 0..<30 {
            switch state.pub.phase {
            case .mrXTurn, .mrXDoubleMoveSecondStep:
                let move = try #require(MrXAISolver.selectMove(fast: fast, state: state, profile: .default(for: .grandmaster), rng: &rng))
                state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: move)
            case .policeTurn(let i):
                let move = try #require(DetectiveAISolver.selectMove(fast: fast, publicState: state.pub, unitIndex: i, profile: .default(for: .grandmaster), rng: &rng))
                state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: move)
                if i == 0 { visits.append(move.toNode) }
            default: Issue.record("Unexpected phase before slot 5"); return
            }
            if state.pub.slot == 5 && visits.count == 5 { break }
        }
        #expect(visits.count == 5)
        // PT-02c: F12 is the public, two-hop exception. F22 must still retain a ticket.
        #expect(Array(visits.prefix(3)) == [27, 5, 27])
        #expect(visits.last == 30)
        #expect(state.pub.policeUnits[0].wallet.subway >= 1)
    }

    @Test func reserveEndsAtFourteenAndAllowsCapture() throws {
        let graph = try CityGraph.loadBundledDaegu()
        var pub = try Classic1983RuleSet.newGame(graph: graph, config: .competitiveFourDetective(seed: 1)).pub
        pub.slot = 13
        pub.policeUnits[0].wallet.subway = 1
        let cmd = PoliceMoveCommand(unitIndex: 0, toNode: 5, transport: .subway)
        #expect(DetectiveAISolver.subwayReserveCost(cmd, state: pub, probability: 0) > 0)
        #expect(DetectiveAISolver.subwayReserveCost(cmd, state: pub, probability: 1) == 0)
        pub.slot = 14
        #expect(DetectiveAISolver.subwayReserveCost(cmd, state: pub, probability: 0) == 0)
        #expect(DetectiveAIProfile.default(for: .rookie).hardStuckVeto)
    }

    @Test func revealedReturnOnlyDiscountsTheBacktrack() throws {
        let graph = try CityGraph.loadBundledDaegu()
        let fast = FastCityGraph(graph: graph)
        var pub = try Classic1983RuleSet.newGame(graph: graph, config: .competitiveFourDetective(seed: 1983)).pub
        pub.slot = 3
        pub.policeUnits[0].node = 5
        pub.policeVisitHistory = [[27,14,81,9],[5,14,81,9]]
        let cmd = PoliceMoveCommand(unitIndex: 0, toNode: 27, transport: .subway)
        func cost(_ state: PublicGameState) -> Float {
            let belief = FastBeliefState.build(fast: fast, publicState: state, evasionBeta: 0.72)
            return DetectiveAISolver.subwayReserveCost(cmd, state: state, probability: 0, fast: fast, belief: belief)
        }
        #expect(cost(pub) == 2.5)
        pub.travelLog = [.init(slot: 3, publicTicket: .bus, isRevealSlot: true, revealedNode: 36)]
        #expect(abs(cost(pub) - 0.75) < 0.001)
        pub.policeUnits[0].wallet.subway = 1
        #expect(cost(pub) > 2.5)
        pub.travelLog = [.init(slot: 3, publicTicket: .bus, isRevealSlot: true, revealedNode: 11)]
        #expect(cost(pub) > 7)
    }

    @Test func surfaceReserveRequiresSpendableAlternative() throws {
        let graph = try CityGraph.loadBundledDaegu()
        let fast = FastCityGraph(graph: graph)
        var pub = try Classic1983RuleSet.newGame(graph: graph, config: .competitiveFourDetective(seed: 1983)).pub
        pub.slot = 19
        pub.policeUnits[0].node = 26
        func cost(_ wallet: TicketWallet, _ transport: TransportType) -> Float {
            var state = pub
            state.policeUnits[0].wallet = wallet
            return DetectiveAISolver.surfaceReserveCost(.init(unitIndex: 0, toNode: 27, transport: transport), fast: fast, state: state)
        }
        let last = cost(.init(taxi: 1, bus: 3, subway: 0), .taxi)
        let low = cost(.init(taxi: 2, bus: 3, subway: 0), .taxi)
        #expect(last > low && low > 0)
        #expect(cost(.init(taxi: 1, bus: 0, subway: 0), .taxi) == 0)
        #expect(cost(.init(taxi: 3, bus: 1, subway: 0), .bus) > 0)
        pub.slot = pub.maxSlots
        #expect(cost(.init(taxi: 1, bus: 3, subway: 0), .taxi) == 0)
    }

    @Test func twoPlayerPatrolRules() throws {
        let graph = try CityGraph.loadBundledDaegu()
        var config = try GameConfig.officialPreset(playerCount: 2, seed: 1983)
        var a = try Classic1983RuleSet.newGame(graph: graph, config: config)
        config.patrolVariant = .fivePasses
        var b = try Classic1983RuleSet.newGame(graph: graph, config: config)
        #expect(a.pub.rulesHash != b.pub.rulesHash)
        #expect(a.pub.mrXWallet.black == 3)
        #expect(b.pub.mrXWallet.black == 5)
        #expect(try GameConfig.officialPreset(playerCount: 3).patrolVariant == nil)
        a.pub.phase = .policeTurn(unitIndex: 3)
        a.pub.policeUnits[3].node = 27
        b.pub.phase = a.pub.phase
        b.pub.policeUnits = a.pub.policeUnits
        let moves = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: b.pub, unitIndex: 3)
        let sub = try #require(moves.first { $0.transport == .subway })
        let surface = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: a.pub, unitIndex: 3)
        #expect(surface == moves.filter { $0.transport != .subway })
        #expect(throws: RuleError.self) { try Classic1983RuleSet.applyPoliceMove(graph: graph, state: a, command: sub) }
        let next = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: a, command: #require(surface.first))
        #expect(next.pub.mrXWallet == a.pub.mrXWallet)
    }

    @Test func cooperativeOrderUsesPublicCapture() throws {
        let graph = try CityGraph.loadBundledDaegu()
        let fast = FastCityGraph(graph: graph)
        var pub = try Classic1983RuleSet.newGame(graph: graph, config: .competitiveFourDetective(seed: 1983)).pub
        pub.phase = .policeFlexibleTurn(remainingUnitIndices: [0, 1])
        pub.slot = 1
        let first = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: pub, unitIndex: 0)
        let second = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: pub, unitIndex: 1)
        let target = try #require(second.first { cmd in !first.contains { $0.toNode == cmd.toNode } })
        pub.travelLog = [.init(slot: 1, publicTicket: .taxi, isRevealSlot: true, revealedNode: target.toNode)]
        func choose(_ indices: [Int]) -> PoliceMoveCommand? {
            var rng = SeededGenerator(seed: 7)
            return DetectiveAISolver.selectBestFlexibleMove(fast: fast, publicState: pub, movableIndices: indices, profile: .default(for: .grandmaster), rng: &rng)
        }
        #expect(choose([0, 1]) == target)
        #expect(choose([1, 0, 1, 3]) == target)
        #expect(choose([3]) == nil)
    }
}

extension SprintOneTests {
    @Test func supporterAndPaidAcquisitionBoundaries() {
        for eligible in [true, false] {
            let early = ReleasePhasePolicy.resolve(context: UserPurchaseContext(
                originalBuildVersion: "2999",
                ownedNonConsumableSKUs: [ProductSKU.cityBusan, ProductSKU.aiBYOKConnector],
                supporterEligibleBeforeCutoff: eligible
            ))
            #expect(early.isEarlySupporter == eligible)
            #expect(early.complimentaryOnlinePassDays == (eligible ? 30 : 0))
        }
        for build in ["3000", "3999", "4000"] {
            let rights = ReleasePhasePolicy.resolve(context: UserPurchaseContext(originalBuildVersion: build, supporterEligibleBeforeCutoff: false))
            #expect(rights.permanentlyOwnedBrainLab == (build != "4000"))
            #expect(rights.permanentlyOwnedOfflineCityIds.contains("kr-busan") == (build != "4000"))
            #expect(rights.complimentaryOnlinePassDays == (build == "4000" ? 0 : 90))
        }
    }
}
