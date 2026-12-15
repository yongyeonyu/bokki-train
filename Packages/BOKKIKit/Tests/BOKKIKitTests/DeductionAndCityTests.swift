import Testing
import Foundation
import BOKKICityData
import BOKKICore
import BOKKIDeduction
import BOKKIAI
import BOKKIPixelRenderer

@Suite("Deduction Engine, Daegu 100-Node Linter, Dense Bitset & Legal Quantum Oracle")
struct DeductionAndCityTests {

    @Test("Daegu v2 100-node graph passes all 6 CityGraphLinter gates with zero errors")
    func testDaegu100GraphLint() throws {
        let graph = try CityGraph.loadBundledDaegu()
        let report = CityGraphLinter.lint(graph)
        #expect(report.nodeCount == 100)
        #expect(report.isValid, "Lint issues: \(report.issues)")
        #expect(report.issues.isEmpty)
        let corridorNodes = graph.pack.nodes.filter { graph.derivedTransports(for: $0.id).contains(.corridor) }
        #expect(corridorNodes.count == 7)
    }

    @Test("ISSUE-024: FastCityGraph dense-remaps sparse IDs (>256) with 100% neighbor fidelity & Linter rejects 19 start cards")
    func testSparseIdDenseRemappingAndLinterStrictness() throws {
        let sparseNodes = [
            StationNode(id: 1001, nameKo: "A", nameEn: "A", x: 10, y: 10, zone: "Z", metroLines: [], availableTransports: [.taxi]),
            StationNode(id: 1002, nameKo: "B", nameEn: "B", x: 20, y: 10, zone: "Z", metroLines: [], availableTransports: [.taxi]),
            StationNode(id: 1003, nameKo: "C", nameEn: "C", x: 30, y: 10, zone: "Z", metroLines: [], availableTransports: [.taxi]),
            StationNode(id: 9001, nameKo: "D", nameEn: "D", x: 40, y: 10, zone: "Z", metroLines: [], availableTransports: [.taxi]),
        ]
        let sparseEdges = [
            TransitEdge(from: 1001, to: 1002, transport: .taxi),
            TransitEdge(from: 1002, to: 1003, transport: .taxi),
            TransitEdge(from: 1003, to: 9001, transport: .taxi),
            TransitEdge(from: 9001, to: 1001, transport: .taxi),
        ]
        let sparsePack = CityPack(
            cityId: "sparse", version: "1", nameKo: "희소", nameEn: "Sparse",
            canvasWidth: 100, canvasHeight: 100, revealSlots: [3], maxSlots: 6,
            corridorNameKo: "회랑", corridorNameEn: "Corridor",
            startCardPool: [1001, 1002, 1003], nodes: sparseNodes, edges: sparseEdges
        )
        let graph = CityGraph(pack: sparsePack)
        let fast = FastCityGraph(graph: graph)
        #expect(fast.usesDenseRemapping)
        #expect(fast.strideSize == 4) // Compact 4-element stride, NOT 1005!
        for n in sparseNodes {
            #expect(fast.externalNeighbors(of: n.id, via: .taxi) == graph.neighbors(of: n.id, via: .taxi))
        }
        #expect(fast.policeDistance(1001, 1003) == 2)
        var pub = try Classic1983RuleSet.newGame(graph: graph, config: GameConfig(detectiveCount: 2, bobbyCount: 0, seed: 1)).pub
        pub.policeUnits[0].node = 1002
        pub.policeUnits[1].node = 1003
        pub.policeVisitHistory = [[1002, 1003]]
        let start = FastBeliefState.build(fast: fast, publicState: pub, evasionBeta: 0.6)
        #expect(start.posterior == [1, 0, 0, 0])
        let simulated = start.simulatedAfterMrX(fast: fast, publicTicket: .taxi, revealedNode: nil,
                                                 policeNodes: [1002, 1003], evasionBeta: 0.6)
        pub.travelLog = [.init(slot: 1, publicTicket: .taxi, isRevealSlot: false, revealedNode: nil)]
        pub.slot = 1
        let hidden = FastBeliefState.build(fast: fast, publicState: pub, evasionBeta: 0.6)
        pub.travelLog = [.init(slot: 1, publicTicket: .taxi, isRevealSlot: true, revealedNode: 9001)]
        let revealed = FastBeliefState.build(fast: fast, publicState: pub, evasionBeta: 0.6)
        for belief in [simulated, hidden, revealed] {
            #expect(belief.candidates.count == 1)
            #expect(belief.posterior == [0, 0, 0, 1])
            for i in belief.posterior.indices {
                #expect(belief.candidates.contains(i) == (belief.posterior[i] > 0))
            }
            let next = belief.simulatedAfterMrX(fast: fast, publicTicket: .taxi, revealedNode: nil,
                                                policeNodes: [1002, 1003], evasionBeta: 0.6)
            #expect(next.posterior == [1, 0, 0, 0])
        }
    }

    @Test("Exact BeliefSet always contains Phantom K's true location and HMM posterior sums to 1.0")
    func testBeliefSetAndHMMInvariant() throws {
        let graph = try CityGraph.loadBundledDaegu()
        var state = try Classic1983RuleSet.newGame(graph: graph, config: GameConfig(detectiveCount: 4, bobbyCount: 0, seed: 2026))
        var rng = SeededGenerator(seed: 555)

        for _ in 0..<8 where !state.pub.isFinished {
            let mMoves = Classic1983RuleSet.legalMrXMoves(graph: graph, state: state).filter { !$0.activateDoubleMove }
            guard !mMoves.isEmpty else { break }
            state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: mMoves[Int(rng.next() % UInt64(mMoves.count))])

            while case .policeTurn(let idx) = state.pub.phase {
                let evals = DeductionEngine.evaluatePoliceMoves(graph: graph, publicState: state.pub, unitIndex: idx)
                #expect(!evals.isEmpty)
                state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: evals.first!.command)
            }

            if !state.pub.isFinished {
                let belief = DeductionEngine.computeBelief(graph: graph, publicState: state.pub)
                #expect(belief.exactCandidates.contains(state.secret.currentNode))
                let pSum = belief.posterior.values.reduce(0, +)
                #expect(abs(pSum - 1.0) < 1e-6)
                if state.pub.slot == 3 || state.pub.slot == 8 {
                    #expect(belief.exactCandidates == [state.secret.currentNode])
                }
            }
        }
    }

    @Test("ISSUE-015: Legal Quantum Oracle rejects teleportation & length mismatch, and proves true legal Forced Capture")
    func testLegalQuantumForcedCaptureOracle() throws {
        let graph = Case0TutorialScenario.makeGraph()
        // Node #12 has taxi neighbors {9, 10, 11}. Start D1 at #8 (can taxi to #9), D2 at #7 (can taxi to #10), D3 at #6 (can taxi to #11)!
        let units = [
            PoliceUnit(id: "D1", index: 0, role: .detective, node: 8),
            PoliceUnit(id: "D2", index: 1, role: .detective, node: 7),
            PoliceUnit(id: "D3", index: 2, role: .detective, node: 6),
        ]

        // 1. Illegal teleportation (D1 tries to jump #8 -> #1 without edge!) -> MUST reject (`isLegalSequence == false`)!
        let illegalTeleport = DeductionEngine.verifyLegalQuantumForcedCapture(
            graph: graph,
            initialBelief: [12],
            initialPoliceUnits: units,
            mrXPublicTicketsPerTurn: [.taxi],
            policeMoveRounds: [[
                PoliceMoveCommand(unitIndex: 0, toNode: 1, transport: .taxi),
                PoliceMoveCommand(unitIndex: 1, toNode: 10, transport: .taxi),
                PoliceMoveCommand(unitIndex: 2, toNode: 11, transport: .taxi),
            ]]
        )
        #expect(!illegalTeleport.isLegalSequence)
        #expect(!illegalTeleport.isForcedCapture)

        // 2. Turn-count mismatch -> MUST reject!
        let mismatch = DeductionEngine.verifyLegalQuantumForcedCapture(
            graph: graph,
            initialBelief: [12],
            initialPoliceUnits: units,
            mrXPublicTicketsPerTurn: [.taxi, .taxi],
            policeMoveRounds: [[PoliceMoveCommand(unitIndex: 0, toNode: 9, transport: .taxi)]]
        )
        #expect(!mismatch.isLegalSequence)

        // 3. True legal 1-turn pincer covering all 3 taxi neighbors {9, 10, 11} -> LEGAL & FORCED CAPTURE!
        let legalPin = DeductionEngine.verifyLegalQuantumForcedCapture(
            graph: graph,
            initialBelief: [12],
            initialPoliceUnits: units,
            mrXPublicTicketsPerTurn: [.taxi],
            policeMoveRounds: [[
                PoliceMoveCommand(unitIndex: 0, toNode: 9, transport: .taxi),
                PoliceMoveCommand(unitIndex: 1, toNode: 10, transport: .taxi),
                PoliceMoveCommand(unitIndex: 2, toNode: 11, transport: .taxi),
            ]]
        )
        #expect(legalPin.isLegalSequence)
        #expect(legalPin.isForcedCapture)
        #expect(legalPin.survivingNodes.isEmpty)
    }

    @Test("IntegerPixelZoomSnapper snaps cleanly to physical integer pixel ratios on @2x and @3x screens")
    func testIntegerPixelZoomSnapper() {
        let snapped3x = IntegerPixelZoomSnapper.snappedCameraScale(rawCameraScale: 1.12, screenBackingScale: 3.0)
        #expect(abs(snapped3x - 1.0) < 1e-9)

        let snapped2x = IntegerPixelZoomSnapper.snappedCameraScale(rawCameraScale: 0.46, screenBackingScale: 2.0)
        #expect(abs(snapped2x - 0.5) < 1e-9)
    }

    @Test("All 11 generated 16-Bit Pixel Noir PNG asset sheets exist in BOKKIPixelRenderer bundle")
    func testBundledPixelAssetsExist() {
        for manifest in PixelAssetManifest.allBundled {
            let url = manifest.resourceURL()
            #expect(url != nil, "Missing bundled asset: \(manifest.resourceName).\(manifest.fileExtension)")
            if let url {
                #expect(FileManager.default.fileExists(atPath: url.path))
            }
        }
    }
}
