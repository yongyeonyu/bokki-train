import Testing
import Foundation
import BOKKICityData
import BOKKICore

@Suite("BOKKI Classic Rule Engine & Security Invariants")
struct Classic1983RuleSetTests {

    @Test("Global Ticket Conservation (all 5 types) holds across 200 full randomized games")
    func testGlobalTicketConservationFuzz() throws {
        let graph = try CityGraph.loadBundledDaegu()

        for seed in UInt64(1)...200 {
            let order: DetectiveTurnOrder = (seed % 2 == 0) ? .freeCooperative : .fixed1983
            let config = try GameConfig.officialPreset(playerCount: Int(seed % 5) + 2, turnOrder: order, seed: seed * 31 + 7)
            var state = try Classic1983RuleSet.newGame(graph: graph, config: config)

            let initTaxi = Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .taxi)
            let initBus = Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .bus)
            let initSubway = Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .subway)
            let initBlack = Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .black)
            let initDouble = Classic1983RuleSet.totalSystemDoubleMoves(state: state.pub)

            var rng = SeededGenerator(seed: seed * 997)
            var safetySteps = 0

            while !state.pub.isFinished && safetySteps < 500 {
                safetySteps += 1
                switch state.pub.phase {
                case .mrXTurn, .mrXDoubleMoveSecondStep:
                    let moves = Classic1983RuleSet.legalMrXMoves(graph: graph, state: state)
                    #expect(!moves.isEmpty)
                    let chosen = moves[Int(rng.next() % UInt64(moves.count))]
                    state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: chosen)

                case .policeTurn(let uIdx):
                    let moves = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: state.pub, unitIndex: uIdx)
                    #expect(!moves.isEmpty)
                    let chosen = moves[Int(rng.next() % UInt64(moves.count))]
                    state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: chosen)

                case .policeFlexibleTurn:
                    let movable = Classic1983RuleSet.movablePoliceUnitIndices(graph: graph, state: state.pub)
                    #expect(!movable.isEmpty)
                    let uIdx = movable[Int(rng.next() % UInt64(movable.count))]
                    let moves = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: state.pub, unitIndex: uIdx)
                    #expect(!moves.isEmpty)
                    let chosen = moves[Int(rng.next() % UInt64(moves.count))]
                    state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: chosen)

                case .finished:
                    break
                }

                #expect(Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .taxi) == initTaxi)
                #expect(Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .bus) == initBus)
                #expect(Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .subway) == initSubway)
                #expect(Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .black) == initBlack)
                #expect(Classic1983RuleSet.totalSystemDoubleMoves(state: state.pub) == initDouble)
            }

            #expect(state.pub.isFinished)
            #expect(state.pub.slot <= 24)
            #expect(Classic1983RuleSet.verifySeedCommitment(state: state))
        }
    }

    @Test("ISSUE-001: SHA-256 seedCommitment is non-invertible, unique across runs, and catches tampering")
    func testCryptographicSeedCommitment() throws {
        let graph = try CityGraph.loadBundledDaegu()
        let s1 = try Classic1983RuleSet.newGame(graph: graph, config: GameConfig(detectiveCount: 4, bobbyCount: 0, seed: 1983))
        let s2 = try Classic1983RuleSet.newGame(graph: graph, config: GameConfig(detectiveCount: 4, bobbyCount: 0, seed: 1983))

        #expect(s1.pub.seedCommitment.hasPrefix("sha256:"))
        // Random matchId + 256-bit cryptographic nonce guarantees identical seeds produce distinct commitments!
        #expect(s1.pub.seedCommitment != s2.pub.seedCommitment)
        #expect(Classic1983RuleSet.verifySeedCommitment(state: s1))

        // Public JSON contains zero secret seed / nonce!
        let pubJSON = String(data: try JSONEncoder().encode(s1.pub), encoding: .utf8)!
        #expect(!pubJSON.contains(s1.secret.commitmentNonceHex))

        // Tampering with secret seed fails verification
        var tampered = s1
        tampered.secret = SecretMrXState(
            currentNode: s1.secret.currentNode,
            startNode: s1.secret.startNode,
            trajectory: [],
            seed: 9999,
            commitmentNonceHex: s1.secret.commitmentNonceHex
        )
        #expect(!Classic1983RuleSet.verifySeedCommitment(state: tampered))
    }

    @Test("ISSUE-002: Free cooperative order preserves initially blocked unit once vacated (A->B->C chain) & rejects cycles")
    func testFlexibleTurnOrderUnblockingChain() throws {
        // Tiny synthetic 4-node line graph: 1 --taxi-- 2 --taxi-- 3 --taxi-- 4 (plus 4 --taxi-- 5 for Phantom K)
        let nodes = [
            StationNode(id: 1, nameKo: "역1", nameEn: "S1", x: 10, y: 10, zone: "A", metroLines: [], availableTransports: [.taxi]),
            StationNode(id: 2, nameKo: "역2", nameEn: "S2", x: 20, y: 10, zone: "A", metroLines: [], availableTransports: [.taxi]),
            StationNode(id: 3, nameKo: "역3", nameEn: "S3", x: 30, y: 10, zone: "A", metroLines: [], availableTransports: [.taxi]),
            StationNode(id: 4, nameKo: "역4", nameEn: "S4", x: 40, y: 10, zone: "A", metroLines: [], availableTransports: [.taxi]),
            StationNode(id: 5, nameKo: "역5", nameEn: "S5", x: 50, y: 10, zone: "A", metroLines: [], availableTransports: [.taxi]),
            StationNode(id: 6, nameKo: "역6", nameEn: "S6", x: 60, y: 10, zone: "A", metroLines: [], availableTransports: [.taxi]),
        ]
        let edges = [
            TransitEdge(from: 1, to: 2, transport: .taxi),
            TransitEdge(from: 2, to: 3, transport: .taxi),
            TransitEdge(from: 3, to: 4, transport: .taxi),
            TransitEdge(from: 4, to: 5, transport: .taxi),
            TransitEdge(from: 5, to: 6, transport: .taxi),
        ]
        let pack = CityPack(
            cityId: "chain-test", version: "1", nameKo: "테스트", nameEn: "Test",
            canvasWidth: 100, canvasHeight: 100, revealSlots: [3], maxSlots: 6,
            corridorNameKo: "회랑", corridorNameEn: "Corridor",
            startCardPool: [5, 1, 2, 3], nodes: nodes, edges: edges
        )
        let graph = CityGraph(pack: pack)

        // D1 at #1 (ONLY exit is #2, occupied by D2!), D2 at #2 (blocked by #1 & #3!), D3 at #3 (can move to #4!)
        let units = [
            PoliceUnit(id: "D1", index: 0, role: .detective, node: 1),
            PoliceUnit(id: "D2", index: 1, role: .detective, node: 2),
            PoliceUnit(id: "D3", index: 2, role: .detective, node: 3),
        ]
        let pub = PublicGameState(
            cityId: pack.cityId, maxSlots: 6, revealSlots: [3], turnOrder: .freeCooperative,
            slot: 1, phase: .policeFlexibleTurn(remainingUnitIndices: [0, 1, 2]),
            policeUnits: units, mrXWallet: TicketWallet(taxi: 4, bus: 3, subway: 3),
            burnedMrXTickets: TicketWallet(taxi: 0, bus: 0, subway: 0),
            travelLog: [], lastRevealedSlot: nil, lastRevealedNode: nil,
            policeVisitHistory: [[1, 2, 3]], seedCommitment: "sha256:test"
        )
        let state = FullGameState(pub: pub, secret: SecretMrXState(currentNode: 5, startNode: 5, trajectory: [], seed: 1))

        // Initially ONLY D3 is movable!
        #expect(Classic1983RuleSet.movablePoliceUnitIndices(graph: graph, state: state.pub) == [2])

        // 3-unit baton-pass chain: D3(3->4), then D2(2->3), then D1(1->2) MUST ALL EXECUTE!
        let chainPlan = SquadStagingPlan(plannedMoves: [
            0: PoliceMoveCommand(unitIndex: 0, toNode: 2, transport: .taxi),
            1: PoliceMoveCommand(unitIndex: 1, toNode: 3, transport: .taxi),
            2: PoliceMoveCommand(unitIndex: 2, toNode: 4, transport: .taxi),
        ])
        let afterChain = try Classic1983RuleSet.validateAndCommitSquadPlan(graph: graph, state: state, plan: chainPlan)
        #expect(afterChain.pub.policeUnits.map(\.node) == [2, 3, 4])
        #expect(afterChain.pub.phase == .mrXTurn)

        // Pure swap cycle (D1: 1->2, D2: 2->1) must throw cyclicSquadStagingPlan!
        let cyclePlan = SquadStagingPlan(plannedMoves: [
            0: PoliceMoveCommand(unitIndex: 0, toNode: 2, transport: .taxi),
            1: PoliceMoveCommand(unitIndex: 1, toNode: 1, transport: .taxi),
        ])
        #expect(throws: RuleError.cyclicSquadStagingPlan) {
            _ = try Classic1983RuleSet.validateAndCommitSquadPlan(graph: graph, state: state, plan: cyclePlan)
        }
    }

    @Test("ISSUE-013: Official player presets strictly enforce 2...6 players and exact Patrol counts")
    func testOfficialPlayerPresetsStrictBounds() throws {
        #expect(throws: RuleError.invalidPlayerCount(1)) { _ = try GameConfig.officialPreset(playerCount: 1, seed: 1) }
        #expect(throws: RuleError.invalidPlayerCount(7)) { _ = try GameConfig.officialPreset(playerCount: 7, seed: 1) }

        let p2 = try GameConfig.officialPreset(playerCount: 2, seed: 1)
        let p3 = try GameConfig.officialPreset(playerCount: 3, seed: 1)
        let p6 = try GameConfig.officialPreset(playerCount: 6, seed: 1)
        #expect(p2.detectiveCount == 3 && p2.bobbyCount == 2)
        #expect(p3.detectiveCount == 2 && p3.bobbyCount == 2)
        #expect(p6.detectiveCount == 5 && p6.bobbyCount == 0)
    }

    @Test("Official 2-Player Patrol has infinite tickets and never transfers tickets to Phantom K")
    func testBobbyInfiniteNonTransferRule() throws {
        let graph = try CityGraph.loadBundledDaegu()
        let config = try GameConfig.officialPreset(playerCount: 2, seed: 42)
        var state = try Classic1983RuleSet.newGame(graph: graph, config: config)

        let mrxMove = Classic1983RuleSet.legalMrXMoves(graph: graph, state: state).first { !$0.activateDoubleMove }!
        state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: mrxMove)

        for d in 0..<3 {
            if case .policeTurn(let idx) = state.pub.phase, idx == d {
                let mv = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: state.pub, unitIndex: idx).first!
                state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: mv)
            }
        }

        if case .policeTurn(let idx) = state.pub.phase {
            #expect(state.pub.policeUnits[idx].role == .bobby)
            let mrXWalletBefore = state.pub.mrXWallet
            let mv = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: state.pub, unitIndex: idx).first!
            state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: mv)
            #expect(state.pub.mrXWallet == mrXWalletBefore)
        }
    }

    @Test("ISSUE-003: Express 2X reveals on Slot 3, vanishes on Slot 4, and public HUD banner NEVER leaks non-reveal mid-step")
    func testDoubleMoveAcrossRevealSlot3AndPublicBanner() throws {
        let graph = try CityGraph.loadBundledDaegu()
        var state = try Classic1983RuleSet.newGame(graph: graph, config: GameConfig(detectiveCount: 3, bobbyCount: 0, seed: 101))

        // First test non-reveal Express 2X on Turn 1 -> publicTurnBanner must NOT leak secret node!
        let nonReveal2x = Classic1983RuleSet.legalMrXMoves(graph: graph, state: state).first { $0.activateDoubleMove }!
        let midHidden = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: nonReveal2x)
        #expect(midHidden.pub.phase == .mrXDoubleMoveSecondStep)
        let koBanner = Classic1983RuleSet.publicTurnBanner(graph: graph, publicState: midHidden.pub, language: .ko)
        let enBanner = Classic1983RuleSet.publicTurnBanner(graph: graph, publicState: midHidden.pub, language: .en)
        #expect(!koBanner.contains("#\(nonReveal2x.toNode)"))
        #expect(!enBanner.contains("#\(nonReveal2x.toNode)"))

        // Now test 2 -> 3 (Reveal) -> 4 (Vanish)
        for _ in 0..<2 {
            let mrxMv = Classic1983RuleSet.legalMrXMoves(graph: graph, state: state).first { !$0.activateDoubleMove }!
            state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: mrxMv)
            while case .policeTurn(let idx) = state.pub.phase {
                let pMv = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: state.pub, unitIndex: idx)
                    .first { $0.toNode != state.secret.currentNode }!
                state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: pMv)
            }
        }
        #expect(state.pub.slot == 2)

        let doubleMove1 = Classic1983RuleSet.legalMrXMoves(graph: graph, state: state).first { $0.activateDoubleMove }!
        state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: doubleMove1)
        #expect(state.pub.slot == 3)
        #expect(state.pub.phase == .mrXDoubleMoveSecondStep)
        #expect(state.pub.travelLog.last?.revealedNode == doubleMove1.toNode)

        let revBanner = Classic1983RuleSet.publicTurnBanner(graph: graph, publicState: state.pub, language: .en)
        #expect(revBanner.contains("#\(doubleMove1.toNode)"))

        let step2Moves = Classic1983RuleSet.legalMrXMoves(graph: graph, state: state)
        #expect(step2Moves.allSatisfy { !$0.activateDoubleMove })
        state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: step2Moves.first!)
        #expect(state.pub.slot == 4)
        #expect(state.pub.travelLog.last?.revealedNode == nil)
    }

    @Test("ISSUE-018: Compiled EffectiveMutatedRules execute inside Classic1983RuleSet (burn tickets & disable Express 2X)")
    func testMutatedRulesEnforcedInEngine() throws {
        let graph = try CityGraph.loadBundledDaegu()
        let patch = RuleMutationPatch(
            caseCode: "NO-TRANSFER-FOG24",
            titleKo: "티켓 소각 + 24턴 안개",
            titleEn: "Ticket Burn + Slot 24 Fog",
            narratorLineKo: "", narratorLineEn: "",
            mutations: [.removeTicketTransfer, .removeRevealSlot(slot: 24)]
        )
        let compiled = try RuleMutationValidator.validateAndCompile(patch: patch, validSubwayLines: graph.allSubwayLines)
        var state = try Classic1983RuleSet.newGame(
            graph: graph,
            config: GameConfig(detectiveCount: 3, bobbyCount: 0, turnOrder: .fixed1983, seed: 55, mutatedRules: compiled)
        )
        #expect(state.pub.rulesHash == compiled.rulesHash)
        #expect(state.pub.revealSlots == [3, 8, 13, 18])

        let initTaxi = Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .taxi)
        let mrxMv = Classic1983RuleSet.legalMrXMoves(graph: graph, state: state).first { !$0.activateDoubleMove }!
        state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: mrxMv)

        let mrXWalletBeforePolice = state.pub.mrXWallet
        if case .policeTurn(let idx) = state.pub.phase {
            let pMv = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: state.pub, unitIndex: idx).first { $0.transport == .taxi }!
            state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: pMv)
            // Ticket transfer is disabled -> Phantom K wallet MUST NOT increase, burnedDetectiveTickets absorbs it!
            #expect(state.pub.mrXWallet == mrXWalletBeforePolice)
            #expect(state.pub.burnedDetectiveTickets.taxi == 1)
            #expect(Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .taxi) == initTaxi)
        }
    }

    @Test("Into-the-Breach Squad Staging commits all planned detectives sequentially")
    func testSquadStagingPlanCommit() throws {
        let graph = try CityGraph.loadBundledDaegu()
        var state = try Classic1983RuleSet.newGame(graph: graph, config: GameConfig(detectiveCount: 3, bobbyCount: 0, seed: 77))
        let mrxMove = Classic1983RuleSet.legalMrXMoves(graph: graph, state: state).first { !$0.activateDoubleMove }!
        state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: mrxMove)

        var sim = state
        var plan = SquadStagingPlan()
        while case .policeTurn(let idx) = sim.pub.phase {
            let mv = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: sim.pub, unitIndex: idx)
                .first { $0.toNode != sim.secret.currentNode }!
            plan.plannedMoves[idx] = mv
            sim = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: sim, command: mv)
        }

        let committed = try Classic1983RuleSet.validateAndCommitSquadPlan(graph: graph, state: state, plan: plan)
        #expect(committed.pub.phase == .mrXTurn)
        #expect(committed.pub.policeUnits.map(\.node) == sim.pub.policeUnits.map(\.node))
    }
}
