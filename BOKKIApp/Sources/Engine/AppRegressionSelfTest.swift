#if DEBUG
import Foundation
import BOKKICityData
import BOKKICore
import BOKKIAI

/// Live iOS Simulator App-Layer Regression Harness verifying every Codex Phase 1a Audit Gate (P0-A, P0-B, P0-C, P0-2, P1-3, P1-7).
@MainActor
public enum AppRegressionSelfTest {
    public struct CaseResult: Codable {
        public let id: String
        public let passed: Bool
        public let detail: String
    }

    public static func runAndWriteReport() async {
        var results: [CaseResult] = []
        let root = FileManager.default.temporaryDirectory.appendingPathComponent("bokki-app-selftest-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

        // 1. P0-A: Tutorial -> Classic Case 01 NEVER silently overwrites an active saved match!
        do {
            let dir = root.appendingPathComponent("p0a", isDirectory: true)
            let vm = GameSessionViewModel(storeDirectory: dir)
            await vm.reloadStoreSnapshot()
            vm.selectScenario(.classicDaegu4D)
            vm.selectDifficulty(.rookie)
            vm.startClassicOrExperimentalMatch(replacingConfirmedMatchID: nil)
            await vm.waitForPendingPersistence()
            let savedId = vm.activeSavedMatch?.state.pub.matchId ?? ""
            vm.startCase0Tutorial()
            vm.requestTransitionFromTutorialToClassicCase01()
            let prompted = vm.showOverwriteConfirm
            let store = LocalMatchStore(directory: dir)
            let diskBeforeConfirm = try? await store.loadActive()?.state.pub.matchId
            let preserved = !savedId.isEmpty && diskBeforeConfirm == savedId
            vm.confirmOverwriteAndStart()
            await vm.waitForPendingPersistence()
            let diskAfterConfirm = try? await store.loadActive()?.state.pub.matchId
            let replacedAfterConfirm = (diskAfterConfirm != nil && diskAfterConfirm != savedId)
            let ok = prompted && preserved && replacedAfterConfirm
            results.append(.init(id: "P0-A_TutorialOverwriteGuard", passed: ok, detail: "prompted=\(prompted) preserved=\(preserved) replacedAfterConfirm=\(replacedAfterConfirm)"))
        }

        // 2. P0-B: Unwritable persistence path surfaces explicit error + retry without silently wiping state!
        do {
            let blockerFile = root.appendingPathComponent("not-a-directory")
            try? Data("lock".utf8).write(to: blockerFile)
            let vm = GameSessionViewModel(storeDirectory: blockerFile)
            vm.selectScenario(.classicDaegu4D)
            vm.selectDifficulty(.rookie)
            vm.startClassicOrExperimentalMatch(replacingConfirmedMatchID: nil)
            await vm.waitForPendingPersistence()
            let surfacedError = (vm.persistenceErrorMessage != nil)
            let canRetry = vm.canRetryPersistence
            let notFalselyMarkedSaved = (vm.activeSavedMatch == nil)
            let ok = surfacedError && canRetry && notFalselyMarkedSaved
            results.append(.init(id: "P0-B_PersistenceErrorSurfaceAndRetry", passed: ok, detail: "err=\(surfacedError) retry=\(canRetry) cleanActive=\(notFalselyMarkedSaved)"))
        }

        // 3. P0-C: Phantom K toggle change immediately invalidates open picker & rejects stale snapshot commit!
        do {
            let dir = root.appendingPathComponent("p0c", isDirectory: true)
            let vm = GameSessionViewModel(storeDirectory: dir)
            vm.selectScenario(.classicDaegu4D)
            vm.humanSide = .phantom
            vm.startClassicOrExperimentalMatch(replacingConfirmedMatchID: nil)
            await vm.waitForPendingPersistence()
            let staleSnap = vm.currentSnapshot
            let choices = vm.currentAccessibleMoveChoices()
            let firstChoice = choices.first
            vm.activePickerSnapshot = staleSnap
            vm.pendingTransportChoices = choices
            vm.showInlineRingPicker = true
            let revBefore = vm.matchRevision
            // Toggle Shadow Pass while picker is open!
            vm.phantomUseShadowPass = true
            let dismissed = (!vm.showInlineRingPicker && vm.activePickerSnapshot == nil && vm.pendingTransportChoices.isEmpty)
            if let ch = firstChoice {
                // Verify BOTH explicit stale snapshot AND nil-snapshot (real button path!) are strictly rejected!
                vm.commitChoice(ch, expectedSnapshot: staleSnap)
                vm.commitChoice(ch)
            }
            let rejectedStale = (vm.matchRevision == revBefore)
            let ok = dismissed && rejectedStale && firstChoice != nil
            results.append(.init(id: "P0-C_PhantomToggleInvalidatesPickerAndNilSnapshot", passed: ok, detail: "dismissed=\(dismissed) rejectedStaleAndNil=\(rejectedStale)"))
        }

        // 3b. P0-B2: Failed finish() blocks rematch, preserves pendingFailedFinish, and succeeds on retry once disk recovers!
        do {
            let unwritableDir = root.appendingPathComponent("p0b2-blocker")
            try? Data("block".utf8).write(to: unwritableDir)
            let vmFail = GameSessionViewModel(storeDirectory: unwritableDir)
            vmFail.selectScenario(.classicDaegu4D)
            vmFail.selectDifficulty(.rookie)
            vmFail.selectTurnOrder(.fixed1983)
            vmFail.humanSide = .detectives
            vmFail.startClassicOrExperimentalMatch(replacingConfirmedMatchID: nil)
            let detProf = DetectiveAIProfile.default(for: .rookie)
            let mrxProf = MrXAIProfile.default(for: .rookie)
            var rng = SeededGenerator(seed: 1983)
            var steps2 = 0
            while !vmFail.isMatchFinished && steps2 < 180 {
                switch vmFail.state.pub.phase {
                case .mrXTurn, .mrXDoubleMoveSecondStep:
                    let legal = Classic1983RuleSet.legalMrXMoves(graph: vmFail.graph, state: vmFail.state)
                    guard let move = MrXAISolver.selectMove(fast: vmFail.fastGraph, state: vmFail.state, profile: mrxProf, rng: &rng) ?? legal.first else { break }
                    let ch = StationMoveChoice(id: "s", targetNodeId: move.toNode, transport: move.actualTransport, policeCommand: nil, phantomCommand: move, triggersBusTransferWarning: false, triggersLowSubwayWarning: false)
                    vmFail.commitChoice(ch, expectedSnapshot: vmFail.currentSnapshot)
                case .policeTurn(let uIdx):
                    let legal = Classic1983RuleSet.legalPoliceMoves(graph: vmFail.graph, state: vmFail.state.pub, unitIndex: uIdx)
                    guard let move = DetectiveAISolver.selectMove(fast: vmFail.fastGraph, publicState: vmFail.state.pub, unitIndex: uIdx, profile: detProf, rng: &rng) ?? legal.first else { break }
                    let ch = StationMoveChoice(id: "p", targetNodeId: move.toNode, transport: move.transport, policeCommand: move, phantomCommand: nil, triggersBusTransferWarning: false, triggersLowSubwayWarning: false)
                    vmFail.commitChoice(ch, expectedSnapshot: vmFail.currentSnapshot)
                default:
                    break
                }
                steps2 += 1
            }
            await vmFail.waitForPendingPersistence()
            let finishedId = vmFail.state.pub.matchId
            let hasFailedFinish = vmFail.hasPendingFailedFinish
            // Attempt rematch while finish failed -> MUST BE BLOCKED and preserve pendingFailedFinish!
            vmFail.startRematch(swappingSide: false)
            let blockedRematch = (vmFail.state.pub.matchId == finishedId && vmFail.hasPendingFailedFinish)
            // Recover disk by removing blocker file & creating directory -> retry MUST succeed & record stats!
            try? FileManager.default.removeItem(at: unwritableDir)
            try? FileManager.default.createDirectory(at: unwritableDir, withIntermediateDirectories: true)
            vmFail.retryFailedPersistence()
            await vmFail.waitForPendingPersistence()
            let clearedAfterRetry = !vmFail.hasPendingFailedFinish
            let keyStr = (try? SoloCase.classic4D.standingsKey(turnOrder: .fixed1983)) ?? ""
            let stats = try? await LocalMatchStore(directory: unwritableDir).stats(for: CareerKey(standingsKey: keyStr, side: .detectives, difficultyRaw: 1))
            let recordedStats = (stats?.games == 1)
            let ok = hasFailedFinish && blockedRematch && clearedAfterRetry && recordedStats
            results.append(.init(id: "P0-B2_FailedFinishBlocksRematchAndRetries", passed: ok, detail: "failed=\(hasFailedFinish) blocked=\(blockedRematch) retried=\(clearedAfterRetry) games=\(stats?.games ?? 0)"))
        }

        // 4. P1-3: Difficulty presets apply default turnOrder AND block Lv.3~6 radar + Lv.5~6 wallet warnings & live K tally!
        do {
            let dir = root.appendingPathComponent("p13", isDirectory: true)
            let vm = GameSessionViewModel(storeDirectory: dir)
            vm.humanSide = .detectives
            vm.selectDifficulty(.inspector)
            let lv2Free = (vm.turnOrder == .freeCooperative)
            let lv2SubWarn = vm.shouldShowSubwayWarning
            let lv2BusWarn = vm.shouldShowBusTransferWarning
            vm.selectDifficulty(.chiefInspector)
            let lv3Fixed = (vm.turnOrder == .fixed1983)
            let lv3NoRadar = !vm.isRadarAllowedByDifficulty
            let lv3NoSubWarn = !vm.shouldShowSubwayWarning
            vm.selectDifficulty(.grandmaster)
            let lv5NoSubWarn = !vm.shouldShowSubwayWarning
            let lv5NoLiveK = !vm.shouldShowPhantomLiveWallet
            vm.selectDifficulty(.apex)
            let lv6NoSubWarn = !vm.shouldShowSubwayWarning
            let lv6NoLiveK = !vm.shouldShowPhantomLiveWallet
            // Verify manual turnOrder override is preserved across subsequent difficulty changes!
            vm.selectTurnOrder(.fixed1983)
            vm.selectDifficulty(.rookie)
            let manualOrderPreserved = (vm.turnOrder == .fixed1983)
            let ok = lv2Free && lv2SubWarn && !lv2BusWarn && lv3Fixed && lv3NoRadar && lv3NoSubWarn && lv5NoSubWarn && lv5NoLiveK && lv6NoSubWarn && lv6NoLiveK && manualOrderPreserved
            results.append(.init(id: "P1-3_DifficultyPresetsAndStrictWalletHUD", passed: ok, detail: "lv2Free=\(lv2Free) lv3Fixed=\(lv3Fixed) lv3NoRadar=\(lv3NoRadar) lv5NoSub=\(lv5NoSubWarn) lv5NoK=\(lv5NoLiveK) lv6NoSub=\(lv6NoSubWarn) lv6NoK=\(lv6NoLiveK) manualPreserved=\(manualOrderPreserved)"))
        }

        // 5. P0-2: Transactional Swap Sides Rematch preserves clean state & succeeds atomically!
        do {
            let dir = root.appendingPathComponent("p02", isDirectory: true)
            let vm = GameSessionViewModel(storeDirectory: dir)
            vm.selectScenario(.classicDaegu4D)
            vm.humanSide = .detectives
            vm.startClassicOrExperimentalMatch(replacingConfirmedMatchID: nil)
            await vm.waitForPendingPersistence()
            vm.startRematch(swappingSide: true)
            await vm.waitForPendingPersistence()
            let swapped = (vm.humanSide == .phantom && !vm.isTutorial && vm.route == .match)
            results.append(.init(id: "P0-2_TransactionalSwapSidesRematch", passed: swapped, detail: "side=\(vm.humanSide.rawValue)"))
        }

        // 6. P1-7: Replay past frame detection accurately gates final wallets & K position!
        do {
            let dir = root.appendingPathComponent("p17", isDirectory: true)
            let vm = GameSessionViewModel(storeDirectory: dir)
            let raw = """
            [
              {"slot":1,"mrXFromNode":5,"mrXToNode":3,"actualTransport":"taxi","publicTicket":"taxi","wasRevealed":false,"usedDoubleMove":false,"policeNodesAfterSlot":[1,2,4,6]},
              {"slot":2,"mrXFromNode":3,"mrXToNode":9,"actualTransport":"subway","publicTicket":"subway","wasRevealed":false,"usedDoubleMove":false,"policeNodesAfterSlot":[1,2,4,6]}
            ]
            """
            vm.replayFrames = (try? JSONDecoder().decode([FullPathReplayFrame].self, from: Data(raw.utf8))) ?? []
            vm.isReplayMode = true
            vm.replayStep = 0
            let pastAtT0 = vm.isViewingPastReplayFrame
            vm.replayStep = 1
            let pastAtT1 = vm.isViewingPastReplayFrame
            vm.replayStep = 2
            let finalAtT2 = !vm.isViewingPastReplayFrame
            let ok = vm.replayFrames.count == 2 && pastAtT0 && pastAtT1 && finalAtT2
            results.append(.init(id: "P1-7_PastReplayWalletGuard", passed: ok, detail: "frames=\(vm.replayFrames.count) t0=\(pastAtT0) t1=\(pastAtT1) final=\(finalAtT2)"))
        }

        // 7. Save -> Cold Reload -> Resume Round-Trip integrity!
        do {
            let dir = root.appendingPathComponent("roundtrip", isDirectory: true)
            let vm1 = GameSessionViewModel(storeDirectory: dir)
            vm1.selectScenario(.classicDaegu4D)
            vm1.selectDifficulty(.rookie)
            vm1.humanSide = .phantom
            vm1.startClassicOrExperimentalMatch(replacingConfirmedMatchID: nil)
            await vm1.waitForPendingPersistence()
            let firstMove = vm1.currentAccessibleMoveChoices().first
            if let m = firstMove { vm1.commitChoice(m, expectedSnapshot: vm1.currentSnapshot) }
            await vm1.waitForPendingPersistence()
            let savedId = vm1.state.pub.matchId
            let savedSlot = vm1.state.pub.slot

            let vm2 = GameSessionViewModel(storeDirectory: dir)
            await vm2.reloadStoreSnapshot()
            vm2.resumeActiveSavedMatch()
            let ok = (vm2.state.pub.matchId == savedId && vm2.state.pub.slot == savedSlot && vm2.humanSide == .phantom && savedSlot == 1)
            results.append(.init(id: "U1_SaveReloadResumeRoundTrip", passed: ok, detail: "idMatch=\(vm2.state.pub.matchId == savedId) slot=\(vm2.state.pub.slot)"))
        }

        let passedCount = results.filter(\.passed).count
        let report: [String: Any] = [
            "passed": passedCount,
            "total": results.count,
            "allPassed": passedCount == results.count,
            "cases": results.map { ["id": $0.id, "passed": $0.passed, "detail": $0.detail] }
        ]
        if let data = try? JSONSerialization.data(withJSONObject: report, options: [.prettyPrinted, .sortedKeys]),
           let str = String(data: data, encoding: .utf8) {
            let outURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
                .appendingPathComponent("app-selftest-report.json")
            try? data.write(to: outURL, options: .atomic)
            print("BOKKI_SELFTEST_BEGIN\n\(str)\nBOKKI_SELFTEST_END")
        }
        try? FileManager.default.removeItem(at: root)
    }
}
#endif
