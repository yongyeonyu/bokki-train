#if DEBUG
import Foundation
import SwiftUI
import SpriteKit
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

        // 8. P1B-1: Cafe Table 400ms Hold-to-Peek, Zero-Leak Masked Projection & Background Remask!
        do {
            let graph = try! CityGraph.loadBundledDaegu()
            var session = try! LocalTableSession.create(graph: graph, playerCount: 4, seatNames: ["K", "D1", "D2", "D3"], turnOrder: .fixed1983, seed: 2026)
            let seat0 = session.activeSeat()!.id
            let maskedNil = (session.visibleProjection().phantomCurrentNode == nil && session.visibleProjection().phantomWallet == nil)
            try! session.beginPeek(seatId: seat0, nowMs: 1000)
            let rejected399: Bool = {
                do { try session.completePeek(seatId: seat0, nowMs: 1399); return false }
                catch TableSessionError.peekDurationTooShort { return true }
                catch { return false }
            }()
            try! session.completePeek(seatId: seat0, nowMs: 1400)
            let revealedHasNode = (session.visibleProjection().phantomCurrentNode != nil)
            session.remaskImmediately()
            let remaskedNil = (session.visibleProjection().phantomCurrentNode == nil)
            let ok = maskedNil && rejected399 && revealedHasNode && remaskedNil
            results.append(.init(id: "P1B-1_CafeTableCurtain400msAndRemask", passed: ok, detail: "masked=\(maskedNil) rej399=\(rejected399) rev=\(revealedHasNode) remask=\(remaskedNil)"))
        }

        // 9. P1B-2: Cafe Table 180° Flip + Auto-Mask on Seat Handoff (Detective NEVER sees Phantom secret!)
        do {
            let graph = try! CityGraph.loadBundledDaegu()
            var session = try! LocalTableSession.create(graph: graph, playerCount: 2, seatNames: ["K", "Det"], turnOrder: .fixed1983, seed: 2027)
            let kSeat = session.activeSeat()!.id
            session.toggleSeatRotation(seatId: kSeat)
            let flipped = session.activeSeat()?.rotated180 == true
            try! session.beginPeek(seatId: kSeat, nowMs: 1000)
            try! session.completePeek(seatId: kSeat, nowMs: 1450)
            let kMove = Classic1983RuleSet.legalMrXMoves(graph: graph, state: session.state).first(where: { !$0.activateDoubleMove })!
            try! session.applyPhantomMove(graph: graph, command: kMove, seatId: kSeat, expectedSequence: session.commandSequence)
            let handedOffMasked: Bool = {
                if case .maskedHandoff(let next) = session.curtain { return next != kSeat }
                return false
            }()
            let detSeat = session.activeSeat()!.id
            try! session.beginPeek(seatId: detSeat, nowMs: 2000)
            try! session.completePeek(seatId: detSeat, nowMs: 2500)
            let detNeverSeesK = (session.visibleProjection().phantomCurrentNode == nil && session.visibleProjection().phantomTrajectory == nil)
            let ok = flipped && handedOffMasked && detNeverSeesK
            results.append(.init(id: "P1B-2_CafeTable180FlipAndZeroLeakHandoff", passed: ok, detail: "flipped=\(flipped) maskedHandoff=\(handedOffMasked) detZeroLeak=\(detNeverSeesK)"))
        }

        // 10. P1B-3: Apple Watch Snapshot Zero-Leak Role Isolation + Wrist-Down Redaction!
        do {
            let graph = try! CityGraph.loadBundledDaegu()
            let st = try! Classic1983RuleSet.newGame(graph: graph, config: .competitiveFourDetective(seed: 2028))
            let detSnap = WatchCompanionSnapshot.project(graph: graph, state: st, for: .detective, sequence: 1, activeDetectiveUnitIndex: 0)
            let kSnap = WatchCompanionSnapshot.project(graph: graph, state: st, for: .phantom, sequence: 1, activeDetectiveUnitIndex: nil)
            let redacted = kSnap.redactedForWristDown()
            let detNoSecret = (detSnap.secretCurrentNode == nil && detSnap.secretStationNameKo == nil && !detSnap.allowLockScreenOrNotificationSecret)
            let kHasSecret = (kSnap.secretCurrentNode == st.secret.currentNode && !kSnap.legalOptions.isEmpty && !kSnap.allowLockScreenOrNotificationSecret)
            let wristScrubbed = (redacted.secretCurrentNode == nil && redacted.secretStationNameKo == nil && redacted.legalOptions.isEmpty)
            let ok = detNoSecret && kHasSecret && wristScrubbed
            results.append(.init(id: "P1B-3_WatchRoleIsolationAndWristRedaction", passed: ok, detail: "detNoSecret=\(detNoSecret) kHasSecret=\(kHasSecret) wristScrubbed=\(wristScrubbed)"))
        }

        // 11. P0-01: Cafe Table Secret Camera Reset on Remask & Seat Handoff (Zero Camera Leakage!)
        do {
            let dir = root.appendingPathComponent("p0_01_cam", isDirectory: true)
            let vm = GameSessionViewModel(storeDirectory: dir)
            vm.tablePlayerCount = 2
            vm.startCafeTableSession()
            let skView = SKView(frame: CGRect(x: 0, y: 0, width: 800, height: 800))
            let scene = DaeguNoirMapScene(size: CGSize(width: 800, height: 800))
            skView.presentScene(scene)
            scene.sync(from: vm)
            let overviewCenter = scene.currentCameraCenter
            let overviewScale = scene.currentCameraScale

            // Reveal Phantom K seat and simulate zooming onto secret position
            let kSeat = vm.tableSession!.activeSeat()!.id
            vm.tableBeginPeek(seatId: kSeat)
            try? await Task.sleep(for: .milliseconds(430))
            vm.tableCompletePeek(seatId: kSeat)
            scene.sync(from: vm)
            scene.panCamera(screenDelta: CGPoint(x: 120, y: -90))
            scene.setCameraScale(0.55, snapInteger: false)
            let movedOffOverview = hypot(scene.currentCameraCenter.x - overviewCenter.x, scene.currentCameraCenter.y - overviewCenter.y) > 10

            // Remask immediately -> camera MUST snap back to exact overview with no secret bookmark!
            vm.tableRemaskImmediately()
            scene.sync(from: vm)
            let resetDist = hypot(scene.currentCameraCenter.x - overviewCenter.x, scene.currentCameraCenter.y - overviewCenter.y)
            let scaleDiff = abs(scene.currentCameraScale - overviewScale)
            let remaskResetOK = (resetDist < 1.0 && scaleDiff < 0.02 && vm.focusRequestNodeId == nil && vm.savedMapCamera == nil)

            // Now reveal, execute a non-2X Phantom move -> handoff MUST also remask & snap camera back to overview!
            vm.tableBeginPeek(seatId: kSeat)
            try? await Task.sleep(for: .milliseconds(430))
            vm.tableCompletePeek(seatId: kSeat)
            scene.sync(from: vm)
            scene.panCamera(screenDelta: CGPoint(x: -110, y: 80))
            let kChoice = vm.tableLegalMoveChoices().first(where: { $0.phantomCommand?.activateDoubleMove == false })!
            vm.commitTableMoveChoice(kChoice)
            scene.sync(from: vm)
            let handoffDist = hypot(scene.currentCameraCenter.x - overviewCenter.x, scene.currentCameraCenter.y - overviewCenter.y)
            let handoffResetOK = (handoffDist < 1.0 && vm.focusRequestNodeId == nil && vm.savedMapCamera == nil)

            let ok = movedOffOverview && remaskResetOK && handoffResetOK
            results.append(.init(id: "P0-01_TableCameraResetOnRemaskAndHandoff", passed: ok, detail: "moved=\(movedOffOverview) remaskOK=\(remaskResetOK) handoffOK=\(handoffResetOK)"))
        }

        // 12. P1-01: Solo -> Cafe Table Journal Isolation (Cafe Table NEVER corrupts Solo save or blocks subsequent Solo start!)
        do {
            let dir = root.appendingPathComponent("p1_01_iso", isDirectory: true)
            let vm = GameSessionViewModel(storeDirectory: dir)
            vm.selectScenario(.classicDaegu4D)
            vm.selectDifficulty(.rookie)
            vm.humanSide = .phantom
            vm.startClassicOrExperimentalMatch(replacingConfirmedMatchID: nil)
            await vm.waitForPendingPersistence()
            let soloId = vm.activeSavedMatch?.state.pub.matchId ?? ""

            vm.tablePlayerCount = 2
            vm.startCafeTableSession()
            await vm.waitForPendingPersistence()
            // Simulate finished tabletop state and verify refreshDerivedState NEVER triggers solo finish persistence!
            if var ts = vm.tableSession {
                var finishedState = ts.state
                finishedState.pub.phase = .finished(winner: .detectivesCaptured)
                vm.state = finishedState
                vm.refreshDerivedState()
                await vm.waitForPendingPersistence()
                _ = ts
            }
            let store = LocalMatchStore(directory: dir)
            let diskAfterTable = try? await store.loadActive()?.state.pub.matchId
            let soloPreserved = !soloId.isEmpty && diskAfterTable == soloId
            let noBlockedFinish = !vm.hasPendingFailedFinish
            vm.exitCafeTableToHome()
            vm.startClassicOrExperimentalMatch(replacingConfirmedMatchID: soloId)
            let canStartSoloAgain = (vm.route == .match && vm.state.pub.matchId != soloId)
            let ok = soloPreserved && noBlockedFinish && canStartSoloAgain
            results.append(.init(id: "P1-01_SoloToCafeTableJournalIsolation", passed: ok, detail: "soloPreserved=\(soloPreserved) noBlockedFinish=\(noBlockedFinish) canStartAgain=\(canStartSoloAgain)"))
        }

        // 13. P1-02 & P1-03: Watch Initial Broadcast on Solo Entry + Host Ack Rejection on Masked Curtain & Immediate Remask on Accepted Move!
        do {
            let dir = root.appendingPathComponent("p1_02_03_watch", isDirectory: true)
            let vm = GameSessionViewModel(storeDirectory: dir)
            WatchSessionBridge.shared.broadcast(snapshot: WatchCompanionSnapshot.project(
                graph: Case0TutorialScenario.makeGraph(),
                state: Case0TutorialScenario.makeInitialState(graph: Case0TutorialScenario.makeGraph()),
                for: .spectator,
                sequence: 9999,
                activeDetectiveUnitIndex: nil
            ))
            vm.selectScenario(.classicDaegu4D)
            vm.selectDifficulty(.rookie)
            vm.humanSide = .phantom
            vm.startClassicOrExperimentalMatch(replacingConfirmedMatchID: nil)
            let initialSyncFired = (WatchSessionBridge.shared.lastBroadcastSequence == vm.matchRevision)

            // Cafe Table Watch command MUST be rejected with accepted == false while curtain is masked!
            vm.tablePlayerCount = 2
            vm.watchRoleBinding = .phantom
            vm.startCafeTableSession()
            let session0 = vm.tableSession!
            let legalMove = Classic1983RuleSet.legalMrXMoves(graph: vm.graph, state: session0.state).first(where: { !$0.activateDoubleMove })!
            let envMasked = WatchCommandEnvelope(matchId: session0.state.pub.matchId, sequence: session0.commandSequence, commandId: "cmd-masked-1", role: .phantom, phantomMove: legalMove)
            let maskedAck = vm.handleIncomingWatchCommand(envMasked)
            let maskedRejected = (!maskedAck.accepted && vm.tableSession?.commandSequence == 0)

            // Reveal Phantom seat legitimately -> Watch command succeeds, immediately remasks & resets camera!
            let kSeat = session0.activeSeat()!.id
            vm.tableBeginPeek(seatId: kSeat)
            try? await Task.sleep(for: .milliseconds(430))
            vm.tableCompletePeek(seatId: kSeat)
            let resetNonceBefore = vm.immediateBoardResetNonce
            let envRevealed = WatchCommandEnvelope(matchId: session0.state.pub.matchId, sequence: session0.commandSequence, commandId: "cmd-revealed-2", role: .phantom, phantomMove: legalMove)
            let revealedAck = vm.handleIncomingWatchCommand(envRevealed)
            let remaskedAfterWatch: Bool = {
                guard let cur = vm.tableSession?.curtain else { return false }
                if case .maskedHandoff = cur { return true }
                return false
            }()
            let cameraResetAfterWatch = (vm.immediateBoardResetNonce > resetNonceBefore)
            let ok = initialSyncFired && maskedRejected && revealedAck.accepted && remaskedAfterWatch && cameraResetAfterWatch
            results.append(.init(id: "P1-02_03_WatchInitialSyncAndCurtainAck", passed: ok, detail: "initSync=\(initialSyncFired) maskedRej=\(maskedRejected) revAcc=\(revealedAck.accepted) remask=\(remaskedAfterWatch) camReset=\(cameraResetAfterWatch)"))
        }

        // 14. P1-04: Camera Bookmark Preserved Across SKView/Scene Recreation + All 5 MatchLayout Modes Verified!
        do {
            let dir = root.appendingPathComponent("p1_04_cam_layout", isDirectory: true)
            let vm = GameSessionViewModel(storeDirectory: dir)
            vm.selectScenario(.classicDaegu4D)
            vm.selectDifficulty(.rookie)
            vm.humanSide = .phantom
            vm.startClassicOrExperimentalMatch(replacingConfirmedMatchID: nil)

            let view1 = SKView(frame: CGRect(x: 0, y: 0, width: 393, height: 600))
            let scene1 = DaeguNoirMapScene(size: CGSize(width: 393, height: 600))
            view1.presentScene(scene1)
            scene1.sync(from: vm)
            scene1.panCamera(screenDelta: CGPoint(x: 95, y: -70))
            scene1.setCameraScale(0.68, snapInteger: false)
            let savedCenter = scene1.currentCameraCenter
            let hasBookmark = (vm.savedMapCamera != nil)

            // Recreate brand-new SKView + DaeguNoirMapScene at rotated landscape dimensions!
            let view2 = SKView(frame: CGRect(x: 0, y: 0, width: 520, height: 393))
            let scene2 = DaeguNoirMapScene(size: CGSize(width: 520, height: 393))
            view2.presentScene(scene2)
            scene2.sync(from: vm)
            let restoredDist = hypot(scene2.currentCameraCenter.x - savedCenter.x, scene2.currentCameraCenter.y - savedCenter.y)
            let cameraPreserved = hasBookmark && (restoredDist < 1.5)

            // Verify all 5 adaptive MatchLayout modes deterministically!
            let mPhoneP = MatchView.resolveLayout(size: CGSize(width: 393, height: 852), isPad: false, horizontalSizeClass: .compact, verticalSizeClass: .regular) == .phonePortrait
            let mPhoneL = MatchView.resolveLayout(size: CGSize(width: 852, height: 393), isPad: false, horizontalSizeClass: .regular, verticalSizeClass: .compact) == .phoneLandscape
            let mPadL   = MatchView.resolveLayout(size: CGSize(width: 1376, height: 1032), isPad: true, horizontalSizeClass: .regular, verticalSizeClass: .regular) == .padLandscape
            let mPadP   = MatchView.resolveLayout(size: CGSize(width: 1032, height: 1376), isPad: true, horizontalSizeClass: .regular, verticalSizeClass: .regular) == .padPortrait
            let mComp   = MatchView.resolveLayout(size: CGSize(width: 480, height: 1032), isPad: true, horizontalSizeClass: .compact, verticalSizeClass: .regular) == .compactWindow
            let allFiveModes = mPhoneP && mPhoneL && mPadL && mPadP && mComp

            let ok = cameraPreserved && allFiveModes
            results.append(.init(id: "P1-04_CameraRecreationAndFiveLayoutModes", passed: ok, detail: "camPreserved=\(cameraPreserved) dist=\(String(format: "%.2f", restoredDist)) all5Modes=\(allFiveModes)"))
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
