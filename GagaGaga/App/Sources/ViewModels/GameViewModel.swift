import Foundation
import SwiftUI
import Combine
import GagaCore

enum AppRoute: Equatable {
    case home
    case campaign
    case match
    case replay
    case vault
}

struct MindGameCutInBanner: Identifiable, Equatable {
    let id = UUID()
    let speaker: CharacterSpeaker
    let headline: String
    let detail: String
    let isPlayerWin: Bool
}

struct RadioClashBanner: Identifiable, Equatable {
    let id = UUID()
    let speaker: CharacterSpeaker
    let line: String
    let isTaunt: Bool
}

@MainActor
final class GameViewModel: ObservableObject {
    @Published var route: AppRoute = .home
    @Published var vaultInitialTab: Int = 0
    @Published var selectedProvinceId: String = NationalScenarios.provinces[0].id
    @Published var selectedChapter: ChapterDefinition = DaeguScenarios.ch01Junggu
    @Published var selectedRole: GameRole = .police
    @Published var selectedDifficulty: Difficulty = .standard
    @Published var selectedUnitId: Int = 0
    @Published var selectedTransport: TransportMode = .car

    private(set) var engine: ChaseEngine?
    private let ai = TacticalAI(seed: 777)
    let scene = DioramaMapScene(size: CGSize(width: 1024, height: 600))
    let persistence: PersistenceStore
    let store: StoreManager
    let audio = GameAudioManager.shared

    // UI states
    @Published var isSlowMoActive: Bool = false
    @Published var currentSpeed: Double = 1.0
    @Published var isBlockTargetingMode: Bool = false
    @Published var isTaxiBookingMode: Bool = false
    @Published var isQExpanded: Bool = true
    @Published var showPaywall: Bool = false
    @Published var showSettingsSheet: Bool = false
    @Published var toastMessage: String?

    // Published Match Metrics + Phase C Dopamine HUD State
    @Published var elapsedSeconds: Double = 0
    @Published var raidRemainingSeconds: Double?
    @Published var availableCash: Int = 280
    @Published var lockedCash: Int = 0
    @Published var surroundPercent: Double = 0
    @Published var activeTaxiBooking: TaxiBooking?
    @Published var taxiCooldown: Double = 0
    @Published var equipCooldown: Double = 0
    @Published var activeLoadout: [EquipmentKind] = [.roadblock, .droneRecon, .verifyBoarding]
    @Published var heldFieldItem: FieldItemKind?
    @Published var empSlowActive: Bool = false
    @Published var chopperSpotActive: Bool = false
    @Published var mediatorQCooldown: Double = 0
    @Published var mediatorQBrokerShiftUsed: Bool = false
    @Published var mediatorQBanner: (headline: String, detail: String)?
    @Published var showMediatorQDrawer: Bool = false
    @Published var thiefAllyTier: ThiefAllyTier = .localAlly
    @Published var policeCountInMatch: Int = 2
    @Published var zoomTransitionTarget: ChapterDefinition?
    @Published var zoomTransitionProvinceId: String = "daegu"
    @Published var zoomTransitionProgress: CGFloat = 0
    @Published var qAdvice: QAdvice = QAdvice(message: "지도를 터치하거나 형사를 드래그해 출동하세요.")
    @Published var radarReading: RadarReading = RadarReading(heat: 0, tier: .cold, distanceMeters: 0, compassHint: "", nearestSpotId: nil, nearestRiddle: nil)
    @Published var treasuresClaimedCount: Int = 0
    @Published var treasuresTotalCount: Int = 3
    @Published var unitsSnapshot: [UnitState] = []
    @Published var activeSearchProgress: Double?
    @Published var canSearchHere: Bool = false
    @Published var isCriticalDigOpen: Bool = false
    @Published var brokerArrived: Bool = false
    @Published var activeGimmickBanner: String?
    @Published var canDisguise: Bool = false
    @Published var disguiseCharges: Int = 0

    // Dopamine Indicators
    @Published var currentAct: Int = 1
    @Published var currentActLabel: String = "1막 · 탐색"
    @Published var comboMultiplier: Double = 1.0
    @Published var wantedStars: Int = 1
    @Published var isFeverTime: Bool = false
    @Published var nearMissBanner: String?
    @Published var activeCutIn: MindGameCutInBanner?
    @Published var activeRadioClash: RadioClashBanner?
    @Published var chaseTension: Double = 0
    @Published var secondsUntilBroker: Double = 72
    @Published var sprintCooldown: Double = 0
    @Published var isPincerLocked: Bool = false
    @Published var isHotPursuitActive: Bool = false
    @Published var hotPursuitRemaining: Double = 0
    @Published var bridgeOpen: Bool = true
    @Published var clutchWindowRemaining: Double = 0
    @Published var isClutchWindowOpen: Bool = false
    @Published var finisherBanner: (title: String, subtitle: String, isWin: Bool)?
    @Published var uTurnTickets: Int = ChaseEngine.initialUTurnTickets
    @Published var canExecuteUTurn: Bool = false
    @Published var isSelectedUnitMoving: Bool = false
    @Published var isSelectedUnitMetroUTurnPending: Bool = false
    @Published var selectedUnitActiveTransport: TransportMode = .car
    @Published var isMatchPaused: Bool = false
    @Published var activeCityEvent: ActiveCityEvent?
    @Published var activeMissions: [MatchMissionStatus] = []
    @Published var ftueStep: Int? = nil
    private var hitStopRemaining: Double = 0
    private var lastSurroundMilestone: Int = 0
    private let lightSnapHaptic = UIImpactFeedbackGenerator(style: .light)

    // Drama Cutscene & Signature B&W Slash Overlay
    @Published var cutsceneQueue: [CutsceneBeat] = []
    @Published var cutsceneIndex: Int = 0
    @Published var slashFlashTitle: String?
    private var cutsceneCompletionAction: (() -> Void)?

    // Replay State (w/ 3s auto truth highlight)
    @Published var lastReplaySummary: ReplaySummary?
    @Published var replaySnapshots: [ReplaySnapshot] = []
    @Published var replayChapter: ChapterDefinition = DaeguScenarios.ch01Junggu
    @Published var replayShowTruth: Bool = true
    @Published var replayCursor: Double = 0
    @Published var isAutoHighlighting: Bool = false

    @Published var progressSnapshot: PlayerProgress

    private var loopCancellable: AnyCancellable?
    private var lastFrameTimestamp: Date?
    private var accumulator: Double = 0
    private var hudTickCounter: Int = 0
    private var toastDismissTask: Task<Void, Never>?
    private var cutInDismissTask: Task<Void, Never>?
    private var radioClashDismissTask: Task<Void, Never>?
    private var mediatorQBannerTask: Task<Void, Never>?
    private var nearMissDismissTask: Task<Void, Never>?
    private var autoHighlightTask: Task<Void, Never>?
    private var lastRadarPingTime: Double = -99
    private var lastHeartbeatTime: Double = -99
    private var cancellables = Set<AnyCancellable>()

    init(persistence: PersistenceStore = PersistenceStore()) {
        self.persistence = persistence
        self.progressSnapshot = persistence.progress
        self.store = StoreManager(initialUnlocked: persistence.progress.unlockedFullGame) { [weak persistence] unlocked in
            persistence?.setFullGameUnlocked(unlocked)
        }
        self.store.$isFullGameUnlocked
            .receive(on: DispatchQueue.main)
            .sink { [weak self] unlocked in
                guard let self else { return }
                self.persistence.setFullGameUnlocked(unlocked)
                self.progressSnapshot = self.persistence.progress
            }
            .store(in: &cancellables)

        wireSceneCallbacks()
        audio.setVolumes(music: progressSnapshot.musicVolume, sfx: progressSnapshot.sfxVolume)
        audio.startTitleBGM()
    }

    private func wireSceneCallbacks() {
        scene.onSelectNode = { [weak self] nodeId in Task { @MainActor in self?.handleNodeTap(nodeId) } }
        scene.onCommandOrder = { [weak self] unitId, nodeId in Task { @MainActor in self?.handleOrder(unitId: unitId, targetNodeId: nodeId) } }
        scene.onCommandBlockEdge = { [weak self] unitId, edgeId in Task { @MainActor in self?.handleBlockEdge(unitId: unitId, edgeId: edgeId) } }
        scene.onSlowMoChanged = { [weak self] active in Task { @MainActor in self?.handleSlowMo(active) } }
        scene.onHoverNodeChanged = { [weak self] nodeId in
            Task { @MainActor in
                guard let self, nodeId != nil else { return }
                self.lightSnapHaptic.impactOccurred()
                self.audio.playUITap(volumeScale: 0.35)
            }
        }
    }

    // MARK: - Loadout Deck Helpers

    func selectedLoadout(for role: GameRole) -> [EquipmentKind] {
        persistence.selectedLoadout(for: role)
    }

    func toggleLoadoutItem(_ kind: EquipmentKind, role: GameRole) {
        var current = selectedLoadout(for: role)
        if current.contains(kind) {
            return // always keep 3 equipped
        }
        if current.count >= 3 {
            current.removeFirst()
        }
        current.append(kind)
        persistence.updateLoadout(role: role, equipment: current)
        progressSnapshot = persistence.progress
        audio.play(.uiTap, volumeScale: 0.7)
    }

    // MARK: - Navigation & Launching

    func startCampaignChapter(_ chapter: ChapterDefinition, role: GameRole, skipIntro: Bool = false, animateZoom: Bool = false) {
        if !persistence.isChapterPlayable(chapter, role: role) {
            showPaywall = true
            audio.play(.uiAlert)
            return
        }
        selectedChapter = chapter
        selectedRole = role
        selectedTransport = role == .police ? .car : .walk
        if animateZoom {
            let provId = NationalScenarios.provinces.first(where: { $0.chapters.contains(where: { $0.id == chapter.id }) })?.id ?? "daegu"
            zoomTransitionProvinceId = provId
            zoomTransitionProgress = 0
            zoomTransitionTarget = chapter
            audio.play(.orderWhoosh, haptic: .medium)
            withAnimation(.easeInOut(duration: 0.95)) {
                zoomTransitionProgress = 1.0
            }
            Task { @MainActor [weak self] in
                try? await Task.sleep(for: .milliseconds(980))
                guard let self else { return }
                self.launchEngine(chapter: chapter, role: role, mode: .campaign, skipIntro: skipIntro)
                withAnimation(.easeOut(duration: 0.25)) {
                    self.zoomTransitionTarget = nil
                    self.zoomTransitionProgress = 0
                }
            }
        } else {
            launchEngine(chapter: chapter, role: role, mode: .campaign, skipIntro: skipIntro)
        }
    }

    func startTreasureRaid(_ chapter: ChapterDefinition = DaeguScenarios.ch03Suseong) {
        if !persistence.progress.isModePlayable(.treasureRaid) {
            showPaywall = true
            audio.play(.uiAlert)
            return
        }
        selectedChapter = chapter
        selectedRole = .thief
        selectedTransport = .moto
        launchEngine(chapter: chapter, role: .thief, mode: .treasureRaid, skipIntro: true)
    }

    func startSandbox(chapter: ChapterDefinition, role: GameRole) {
        if !persistence.progress.isModePlayable(.sandbox) {
            showPaywall = true
            audio.play(.uiAlert)
            return
        }
        selectedChapter = chapter
        selectedRole = role
        selectedTransport = role == .police ? .car : .walk
        launchEngine(chapter: chapter, role: role, mode: .sandbox, skipIntro: true)
    }

    func playTrueEndingCutscene() {
        guard persistence.isTrueEndingUnlocked else { return }
        audio.play(.revealStinger)
        presentCutscene(DaeguScenarios.trueEndingCutscene) { [weak self] in self?.route = .vault }
    }

    private func launchEngine(chapter: ChapterDefinition, role: GameRole, mode: GameMode, skipIntro: Bool) {
        let seed = UInt64.random(in: 1...UInt64.max)
        self.selectedChapter = chapter
        self.selectedRole = role
        let loadout = selectedLoadout(for: role)
        let newEngine = ChaseEngine(chapter: chapter, playerRole: role, difficulty: selectedDifficulty, mode: mode, seed: seed, loadout: loadout)
        self.engine = newEngine
        self.activeLoadout = newEngine.activeLoadout
        self.ai.reset(seed: seed &+ 99)
        self.selectedUnitId = newEngine.units.first(where: { $0.role == role })?.id ?? 0
        self.currentSpeed = 1.0
        self.isBlockTargetingMode = false
        self.isTaxiBookingMode = false
        self.isSlowMoActive = false
        self.activeCutIn = nil
        self.nearMissBanner = nil
        self.mediatorQBanner = nil
        self.showMediatorQDrawer = false
        self.activeGimmickBanner = chapter.gimmick.displayName
        self.isMatchPaused = false
        self.activeCityEvent = nil
        self.ftueStep = (mode == .campaign && !progressSnapshot.hasCompletedFTUE) ? 0 : nil
        self.route = .match
        scene.configure(with: newEngine)
        audio.startMatchAudio(for: chapter, state: mode == .treasureRaid ? .chase : .calm)
        refreshHUDFromEngine()

        if !skipIntro && !chapter.openingCutscene(role: role).isEmpty {
            pauseLoopForCutscene()
            presentCutscene(chapter.openingCutscene(role: role)) { [weak self] in self?.startLoop() }
        } else {
            startLoop()
        }
    }

    func exitMatchToHome() {
        autoHighlightTask?.cancel()
        stopLoop()
        isMatchPaused = false
        ftueStep = nil
        audio.setSlowMoHeartbeat(false)
        audio.startTitleBGM()
        route = .home
    }

    func toggleMatchPause() {
        guard route == .match else { return }
        isMatchPaused.toggle()
        audio.play(.uiTap, volumeScale: 0.7)
        if isMatchPaused {
            audio.setSlowMoHeartbeat(false)
        }
    }

    func resumeMatch() {
        isMatchPaused = false
        lastFrameTimestamp = Date()
        audio.play(.uiTap, volumeScale: 0.65)
    }

    func dismissFTUE() {
        ftueStep = nil
        persistence.markFTUECompleted()
        progressSnapshot = persistence.progress
    }

    var nextChapterInCampaign: ChapterDefinition? {
        let ordered = StoryCatalog.orderedStoryProvinceIds.flatMap { pid in
            NationalScenarios.provinces.first(where: { $0.id == pid })?.chapters ?? []
        }
        guard let idx = ordered.firstIndex(where: { $0.id == selectedChapter.id }), idx + 1 < ordered.count else {
            return nil
        }
        return ordered[idx + 1]
    }

    func rematchCurrentChapter() {
        isMatchPaused = false
        launchEngine(chapter: selectedChapter, role: selectedRole, mode: engine?.mode ?? .campaign, skipIntro: true)
    }

    func playOppositeRoleRematch() {
        isMatchPaused = false
        let opp = selectedRole.opposite
        guard persistence.isChapterPlayable(selectedChapter, role: opp) else {
            showPaywall = true
            audio.play(.uiAlert)
            return
        }
        selectedRole = opp
        selectedTransport = opp == .police ? .car : .walk
        launchEngine(chapter: selectedChapter, role: opp, mode: .campaign, skipIntro: false)
    }

    func startNextChapter() {
        isMatchPaused = false
        guard let next = nextChapterInCampaign else {
            route = .campaign
            return
        }
        guard persistence.isChapterPlayable(next, role: selectedRole) else {
            showPaywall = true
            audio.play(.uiAlert)
            return
        }
        selectedChapter = next
        if let pid = NationalScenarios.provinces.first(where: { $0.chapters.contains(where: { $0.id == next.id }) })?.id {
            selectedProvinceId = pid
        }
        launchEngine(chapter: next, role: selectedRole, mode: .campaign, skipIntro: false)
    }

    // MARK: - Game Loop

    private func startLoop() {
        stopLoop()
        lastFrameTimestamp = Date()
        loopCancellable = Timer.publish(every: 1.0 / 30.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] now in self?.tickFrame(now: now) }
    }

    private func stopLoop() {
        loopCancellable?.cancel()
        loopCancellable = nil
        lastFrameTimestamp = nil
    }

    private func pauseLoopForCutscene() {
        stopLoop()
        audio.setSlowMoHeartbeat(false)
    }

    private func tickFrame(now: Date) {
        guard let engine, cutsceneQueue.isEmpty, route == .match, !isMatchPaused else {
            lastFrameTimestamp = now
            return
        }
        let rawDt = lastFrameTimestamp.map { min(0.1, max(0, now.timeIntervalSince($0))) } ?? (1.0 / 30.0)
        lastFrameTimestamp = now

        // Brief real-time Hit-Stop impact freeze (~100ms) for tactile dopamine punch!
        if hitStopRemaining > 0 {
            hitStopRemaining = max(0, hitStopRemaining - rawDt)
            return
        }

        accumulator += rawDt
        let fixedStep = 1.0 / 30.0
        while accumulator >= fixedStep && !engine.isFinished {
            engine.step(rawDelta: fixedStep)
            let effectiveAiDt = fixedStep * engine.timeScale
            ai.step(engine: engine, role: engine.playerRole.opposite, difficulty: engine.difficulty, dt: effectiveAiDt)
            accumulator -= fixedStep
        }

        drainEngineEvents(engine)
        hudTickCounter += 1
        if hudTickCounter % 2 == 0 {
            refreshHUDFromEngine()
        }
        scene.syncState(engine: engine, selectedUnitId: selectedUnitId, highlightedNodeId: qAdvice.highlightedNodeId, blockMode: isBlockTargetingMode, taxiMode: isTaxiBookingMode)

        if radarReading.heat >= 0.45 && (elapsedSeconds - lastRadarPingTime) > (1.8 - radarReading.heat * 1.1) {
            lastRadarPingTime = elapsedSeconds
            switch radarReading.tier {
            case .hot, .onSpot: audio.play(.radarHot, volumeScale: 0.45)
            case .warm: audio.play(.radarWarm, volumeScale: 0.32)
            case .cold: break
            }
        }

        // Distance-based heartbeat haptic & subtle audio pulse under high chase tension
        if chaseTension >= 0.55 {
            let norm = max(0, min(1, (chaseTension - 0.55) / 0.45))
            let period = 0.95 - norm * (0.95 - 0.42)
            if (elapsedSeconds - lastHeartbeatTime) >= period {
                lastHeartbeatTime = elapsedSeconds
                let style: UIImpactFeedbackGenerator.FeedbackStyle = chaseTension >= 0.80 ? .medium : .light
                audio.play(.heartbeatSlowMo, volumeScale: Float(0.22 + norm * 0.32), haptic: style)
            }
        }
    }

    private func drainEngineEvents(_ engine: ChaseEngine) {
        for event in engine.consumeEvents() {
            switch event {
            case .toast(let msg):
                showToast(msg)
            case .sfx(let name):
                switch name {
                case "dispatch": audio.play(.taxiDispatch, haptic: .medium)
                case "bluff": audio.play(.bluffCancel, haptic: .light)
                case "siren": audio.play(.sirenPulse, haptic: .rigid)
                case "cuff": audio.play(.cuffArrest, haptic: .heavy)
                case "escape": audio.play(.escapeCar, haptic: .heavy)
                case "treasure": audio.play(.treasureFound, haptic: .heavy)
                case "crit_dig": audio.play(.critDig, haptic: .heavy)
                case "drone": audio.play(.droneScan, haptic: .light)
                case "confirm": audio.play(.uiConfirm)
                default: break
                }
            case .nearMiss(let delta, let nodeId):
                hitStopRemaining = 0.09
                audio.play(.nearMissWhoosh, haptic: .heavy)
                let pt = engine.chapter.node(id: nodeId).map { NormPoint(x: $0.x, y: $0.y) }
                scene.triggerClutchZoomPunch(normPoint: pt, intensity: 1.14)
                scene.triggerCameraShake(amplitude: 7.5, duration: 0.24)
                scene.triggerSpeedLines(colorHex: "#F59E0B", duration: 0.65)
                if let pt {
                    scene.spawnFloatingPop(text: String(format: "간발의 차 %.1f초!", delta), colorHex: "#FACC15", at: pt, scale: 1.12)
                }
                showNearMiss(String(format: "간발의 차! %.1f초 차이로 엇갈렸다!", delta))
            case .clutchHitStop(let title):
                hitStopRemaining = 0.10
                audio.play(.cutInObjection, haptic: .heavy)
                scene.triggerClutchZoomPunch(normPoint: engine.unitPosition(engine.thiefUnit), intensity: 1.18)
                scene.triggerCameraShake(amplitude: 9.0, duration: 0.28)
                triggerSlashFlash(title: title)
            case .clutchSurgeTriggered(let role, let headline, let detail, let pt):
                hitStopRemaining = 0.11
                let hex = role == .police ? "#38BDF8" : "#FACC15"
                audio.play(.cutInObjection, volumeScale: 1.0, haptic: .heavy)
                scene.triggerClutchZoomPunch(normPoint: pt, intensity: 1.18)
                scene.triggerCameraShake(amplitude: 10.5, duration: 0.30)
                scene.triggerSpeedLines(colorHex: hex, duration: 0.85)
                scene.spawnFloatingPop(text: headline, subtext: detail, colorHex: hex, at: pt, scale: 1.25)
            case .uTurnExecuted(let unitId, let role, let isMetro, let pt, let rem):
                scene.triggerUTurnVFX(unitId: unitId, isMetro: isMetro, isPolice: role == .police, normPoint: pt, remainingTickets: rem)
                if isMetro {
                    audio.playMetroDepart(volumeScale: 0.90, haptic: .medium)
                } else {
                    audio.playTireScreech(volumeScale: 0.95, haptic: .heavy)
                }
            case .metroUTurnQueued(_, _):
                audio.playMetroDepart(volumeScale: 0.72, haptic: .medium)
            case .cityEventStarted(let kind, _):
                activeCityEvent = engine.activeCityEvent
                scene.triggerCityEventBannerFX(kind: kind)
                scene.spawnFloatingPop(text: "돌발! \(kind.title)", subtext: kind.detail, colorHex: kind.colorHex, at: NormPoint(x: 0.5, y: 0.45), scale: 1.18)
                audio.play(.uiAlert, volumeScale: 0.9, haptic: .heavy)
            case .cityEventEnded(let kind):
                activeCityEvent = nil
                showToast("이벤트 종료: \(kind.title)")
            case .mindGameCutIn(let speaker, let headline, let detail, let isPlayerWin):
                audio.play(isPlayerWin ? .cutInObjection : .uiAlert, haptic: .heavy)
                scene.triggerCameraShake(amplitude: 6.0, duration: 0.20)
                showCutIn(MindGameCutInBanner(speaker: speaker, headline: headline, detail: detail, isPlayerWin: isPlayerWin))
            case .radioClash(let speaker, let line, let isTaunt):
                audio.playVoiceBlip(for: speaker, volumeScale: 0.85)
                showRadioClash(RadioClashBanner(speaker: speaker, line: line, isTaunt: isTaunt))
            case .sprintActivated(let unitId, _):
                let isPolice = engine.unit(id: unitId)?.role == .police
                scene.triggerSprintBurst(unitId: unitId, isPolice: isPolice)
                scene.triggerSpeedLines(colorHex: isPolice ? "#38BDF8" : "#FACC15", duration: 0.60)
                audio.playEngineSurge(volumeScale: 0.95, haptic: .heavy)
            case .fieldItemSpawned:
                audio.play(.radarWarm, volumeScale: 0.45)
            case .fieldItemPickedUp(let role, let item, let nodeId):
                if role == engine.playerRole {
                    audio.play(.treasureFound, volumeScale: 0.8, haptic: .medium)
                    if let n = engine.chapter.node(id: nodeId) {
                        scene.triggerFieldItemVFX(role: role, item: item, normPoint: NormPoint(x: n.x, y: n.y))
                    }
                }
            case .fieldItemActivated(let role, let item, let pt):
                scene.triggerFieldItemVFX(role: role, item: item, normPoint: pt)
                scene.triggerSpeedLines(colorHex: role == .police ? "#22D3EE" : "#F59E0B", duration: 0.55)
                audio.play(.cutInObjection, volumeScale: 0.75, haptic: .heavy)
            case .hotPursuitStarted(_, _):
                hitStopRemaining = 0.10
                scene.triggerHotPursuitFlash(normPoint: engine.unitPosition(engine.thiefUnit))
                scene.triggerSpeedLines(colorHex: "#EF4444", duration: 0.90)
                audio.play(.sirenPulse, volumeScale: 1.0, haptic: .heavy)
                audio.playTireScreech(volumeScale: 0.72)
                audio.setBGMState(.climax)
            case .hotPursuitEnded(let escaped):
                if escaped {
                    showToast("추격전 종료 — 시야 이탈")
                }
            case .disguiseSlipPast(_, _):
                scene.triggerDisguiseSlipPop(normPoint: engine.unitPosition(engine.thiefUnit))
                audio.play(.bluffCancel, volumeScale: 0.75, haptic: .light)
            case .mediatorQBroadcast(let headline, let detail):
                showMediatorQBanner(headline: headline, detail: detail)
                audio.play(.radioSquelch, volumeScale: 0.85, haptic: .medium)
            case .comboChanged(let mult):
                if mult > 1.0 {
                    audio.play(.comboUp, haptic: .medium)
                    if mult >= 1.5, let pUnit = engine.unit(id: selectedUnitId) ?? engine.units.first(where: { $0.role == engine.playerRole }) {
                        scene.spawnFloatingPop(text: String(format: "COMBO ×%.1f!", mult), colorHex: "#FACC15", at: engine.unitPosition(pUnit), scale: min(1.3, 0.95 + CGFloat(mult) * 0.12))
                    }
                }
            case .actChanged(let act, let label):
                currentAct = act
                currentActLabel = label
                showToast(label)
                if act >= 3 {
                    audio.setBGMState(.climax)
                } else if act == 2 {
                    audio.setBGMState(.chase)
                }
            case .feverActivated:
                audio.setBGMState(.climax)
                audio.play(.cutInObjection, haptic: .heavy)
                showToast("피버 타임! 황금 탈출구가 열렸습니다!")
            case .thiefVanished(let point, let reason):
                scene.triggerThiefVanishEffect(normPoint: point, reason: reason)
                audio.play(.nearMissWhoosh, volumeScale: 0.92, haptic: .medium)
                showToast(reason)
            case .triggerTwistCutscene:
                let beats = engine.chapter.twistCutscene(role: engine.playerRole)
                if !beats.isEmpty {
                    audio.play(.revealStinger, haptic: .heavy)
                    pauseLoopForCutscene()
                    presentCutscene(beats) { [weak self] in self?.startLoop() }
                }
            case .blackAndWhiteSlash(let title):
                triggerSlashFlash(title: title)
            case .treasureClaimed(let spotTitle, let by, let relicId):
                audio.play(.treasureFound, haptic: .heavy)
                if let spot = engine.treasureSpots.first(where: { $0.title == spotTitle }),
                   let node = engine.chapter.node(id: spot.nodeId) {
                    scene.spawnFloatingPop(
                        text: by == .police ? "+200만 유물 확보!" : "+500만 보물 탈취!",
                        subtext: spotTitle,
                        colorHex: "#FACC15",
                        at: NormPoint(x: node.x, y: node.y),
                        scale: 1.18
                    )
                }
                if let relicId {
                    persistence.recordOutcome(
                        chapterId: engine.chapter.id,
                        role: engine.playerRole,
                        mode: engine.mode,
                        outcome: MatchOutcome(won: false, winner: by, reason: "", elapsedSeconds: engine.elapsedTime, scoreCash: 0, treasuresFound: 1, bluffsSucceeded: 0),
                        relicIdsClaimed: [relicId]
                    )
                    progressSnapshot = persistence.progress
                }
                showToast("보물 확보: \(spotTitle) (\(by.displayName))")
            case .dispatchAlert(let fromId, let toId):
                let fName = engine.chapter.node(id: fromId)?.name ?? "출발"
                let tName = engine.chapter.node(id: toId)?.name ?? "목적지"
                showToast("택시 배차 감지! \(fName) → \(tName)")
                audio.play(.taxiDispatch, haptic: .medium)
            case .bluffResult(let success, let detail):
                if success {
                    scene.spawnFloatingPop(text: "블러핑 성공!", subtext: "경찰 교란", colorHex: "#F59E0B", at: engine.unitPosition(engine.thiefUnit), scale: 1.15)
                }
                showToast(success ? "블러핑 성공! \(detail)" : detail)
                audio.play(success ? .bluffCancel : .uiAlert, haptic: .medium)
            case .gimmickShift(let msg):
                activeGimmickBanner = msg
                showToast(msg)
                audio.play(.radioSquelch, haptic: .medium)
            case .brokerArrived(let nodeId):
                let name = engine.chapter.node(id: nodeId)?.name ?? "탈출구"
                showToast("합류 차량 도착! \(name)으로 집결!")
                audio.play(.uiAlert, haptic: .heavy)
                audio.setBGMState(.climax)
            case .matchEnded(let outcome):
                handleMatchEnded(outcome, engine: engine)
            }
        }
    }

    private func handleMatchEnded(_ outcome: MatchOutcome, engine: ChaseEngine) {
        stopLoop()
        audio.setSlowMoHeartbeat(false)
        audio.play(outcome.winner == .police ? .cuffArrest : .escapeCar, haptic: .heavy)

        let summary = engine.replayRecorder.buildSummary(outcome: outcome, chapter: engine.chapter)
        persistence.recordSummary(summary, role: engine.playerRole, mode: engine.mode, relicIdsClaimed: engine.claimedRelicIds)
        progressSnapshot = persistence.progress

        replayChapter = engine.chapter
        replaySnapshots = engine.replayRecorder.snapshots
        lastReplaySummary = summary
        replayCursor = Double(max(0, replaySnapshots.count - 1))
        replayShowTruth = true

        let endingBeats = engine.chapter.endingCutscene(role: engine.playerRole, won: outcome.won)
        let proceed = { [weak self] in
            self?.finisherBanner = nil
            if !endingBeats.isEmpty {
                self?.presentCutscene(endingBeats) { [weak self] in self?.openReplay(autoHighlight: true) }
            } else {
                self?.openReplay(autoHighlight: true)
            }
        }
        if route == .match {
            let title = outcome.winner == .police ? "검거 완료!" : "완벽 탈출!"
            finisherBanner = (title: title, subtitle: outcome.reason, isWin: outcome.won)
            scene.triggerSpeedLines(colorHex: outcome.winner == .police ? "#38BDF8" : "#FACC15", duration: 0.90)
            scene.triggerClutchZoomPunch(normPoint: engine.unitPosition(engine.thiefUnit), intensity: 1.16)
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(850))
                proceed()
            }
        } else {
            proceed()
        }
    }

    func openReplay(autoHighlight: Bool = false) {
        stopLoop()
        autoHighlightTask?.cancel()
        route = .replay
        audio.play(.stampSlam, haptic: .heavy)
        updateReplayFrame()

        // 3-second Automatic Truth Highlight playback centered on the peak dramatic moment!
        if autoHighlight, let summary = lastReplaySummary, replaySnapshots.count > 4 {
            let peakTime = summary.peakDramaticTimestamp
            let startIdx = replaySnapshots.firstIndex(where: { $0.time >= max(0, peakTime - 2.5) }) ?? 0
            let endIdx = replaySnapshots.lastIndex(where: { $0.time <= peakTime + 2.5 }) ?? (replaySnapshots.count - 1)
            if endIdx > startIdx {
                isAutoHighlighting = true
                replayCursor = Double(startIdx)
                updateReplayFrame()
                autoHighlightTask = Task { @MainActor in
                    let steps = min(24, endIdx - startIdx)
                    for step in 1...steps {
                        try? await Task.sleep(for: .milliseconds(120))
                        guard !Task.isCancelled, self.route == .replay else { break }
                        let idx = startIdx + Int(Double(endIdx - startIdx) * Double(step) / Double(steps))
                        self.replayCursor = Double(idx)
                        self.updateReplayFrame()
                    }
                    self.isAutoHighlighting = false
                }
            }
        }
    }

    func updateReplayFrame() {
        guard !replaySnapshots.isEmpty else { return }
        let idx = max(0, min(replaySnapshots.count - 1, Int(replayCursor.rounded())))
        scene.configureReplay(chapter: replayChapter, snapshot: replaySnapshots[idx], showTruth: replayShowTruth)
    }

    // MARK: - Player Tactical Commands

    func selectUnit(_ unitId: Int) {
        selectedUnitId = unitId
        audio.play(.uiTap, volumeScale: 0.6)
        refreshHUDFromEngine()
    }

    func cycleSpeed() {
        guard let engine else { return }
        let speeds: [Double] = [1.0, 2.0, 4.0]
        let next = speeds[((speeds.firstIndex(of: currentSpeed) ?? 0) + 1) % speeds.count]
        currentSpeed = next
        engine.setSpeed(next)
        audio.play(.uiTap)
    }

    func toggleBlockTargeting() { isTaxiBookingMode = false; isBlockTargetingMode.toggle(); audio.play(.uiTap) }
    func toggleTaxiBooking() { isBlockTargetingMode = false; isTaxiBookingMode.toggle(); audio.play(.uiTap) }

    func cancelActiveTaxi() {
        guard let engine else { return }
        if engine.cancelTaxiAndDetour(to: nil) {
            audio.play(.bluffCancel, haptic: .medium)
            showToast("배차 취소! 30만 포기, 70만 잠금 해제")
            refreshHUDFromEngine()
        }
    }

    func handleNodeTap(_ nodeId: Int) {
        guard let engine else { return }
        if isTaxiBookingMode && engine.playerRole == .thief {
            if engine.bookTaxi(to: nodeId) {
                isTaxiBookingMode = false
                audio.play(.taxiDispatch, haptic: .medium)
                let name = engine.chapter.node(id: nodeId)?.name ?? ""
                showToast("택시 예약 완료 (\(name)) · 1초 뒤 배차 노출")
            }
            refreshHUDFromEngine()
            return
        }
        handleOrder(unitId: selectedUnitId, targetNodeId: nodeId)
    }

    func setSelectedTransport(_ mode: TransportMode) {
        selectedTransport = mode
        if ftueStep == 1 { ftueStep = 2 }
        if mode == .metro {
            audio.playMetroDepart(volumeScale: 0.58, haptic: .light)
        } else if mode.isRoadVehicle {
            audio.playEngineSurge(volumeScale: 0.55, haptic: .light)
        } else {
            audio.play(.uiTap, volumeScale: 0.65)
        }
        refreshHUDFromEngine()
    }

    func handleOrder(unitId: Int, targetNodeId: Int) {
        guard let engine else { return }
        if engine.orderUnit(unitId: unitId, to: targetNodeId, transport: selectedTransport, isManual: true) {
            if ftueStep == 0 { ftueStep = 1 }
            audio.playOrderWhoosh(volumeScale: 0.72, haptic: .medium)
            scene.triggerUnitOrderPop(unitId: unitId, targetNodeId: targetNodeId, isPolice: engine.playerRole == .police)
            drainEngineEvents(engine)
        }
        refreshHUDFromEngine()
    }

    func triggerUTurn() {
        guard let engine else { return }
        if ftueStep == 1 { ftueStep = 2 }
        if engine.executeUTurn(unitId: selectedUnitId) {
            drainEngineEvents(engine)
        } else {
            drainEngineEvents(engine)
        }
        refreshHUDFromEngine()
    }

    func triggerClutchSurge() {
        guard let engine else { return }
        if engine.triggerClutchSurge() {
            drainEngineEvents(engine)
            refreshHUDFromEngine()
        }
    }

    func handleBlockEdge(unitId: Int, edgeId: Int) {
        guard let engine else { return }
        if engine.orderBlock(officerId: unitId, edgeId: edgeId) {
            isBlockTargetingMode = false
            audio.play(.sirenPulse, haptic: .medium)
            showToast("경광등 봉쇄 시작! 2초 뒤 도둑 시야에 예고됩니다")
        }
        refreshHUDFromEngine()
    }

    func handleSlowMo(_ active: Bool) {
        guard let engine else { return }
        if progressSnapshot.pauseOnCommand {
            engine.setSpeed(active ? 0.0 : currentSpeed)
            isSlowMoActive = active
            audio.setSlowMoHeartbeat(false)
        } else {
            engine.setTacticalSlowMo(active)
            isSlowMoActive = active
            audio.setSlowMoHeartbeat(active)
        }
    }

    func useEquipment(_ kind: EquipmentKind) {
        guard let engine else { return }
        if ftueStep == 2 { dismissFTUE() }
        switch kind {
        case .waitTaxi:
            toggleTaxiBooking()
        case .verifyBoarding:
            if engine.startVerifyBoarding(officerId: selectedUnitId) {
                audio.play(.radioSquelch, haptic: .medium)
                showToast("현장 승차 대조 시작 (2초)")
            }
        case .roadblock:
            toggleBlockTargeting()
        case .silentSiren:
            if engine.useEquipment(.silentSiren, unitId: selectedUnitId) {
                audio.play(.radioSquelch, haptic: .light)
                showToast("무전 침묵 발동! 5초간 예고 은폐")
            }
        case .droneRecon:
            if engine.useEquipment(.droneRecon, unitId: selectedUnitId) {
                audio.play(.droneScan, haptic: .medium)
                showToast("드론 정찰 가동! 3초간 주변 수색")
            }
        case .undercoverTaxi:
            if engine.useEquipment(.undercoverTaxi, unitId: selectedUnitId) {
                audio.play(.radioSquelch, haptic: .light)
                showToast("위장 잠복택시 대기! 다음 배차 자동 판독")
            }
        case .citywideAlert:
            if engine.useEquipment(.citywideAlert, unitId: selectedUnitId) {
                audio.play(.sirenPulse, haptic: .medium)
                showToast("광역 수배령! 시민 제보 간격 단축")
            }
        case .decoyBag:
            if engine.useEquipment(.decoyBag, unitId: selectedUnitId) {
                audio.play(.uiConfirm, haptic: .medium)
                showToast("가짜 가방 투하! 경찰 시선 유인")
            }
        case .stationBike:
            if engine.useEquipment(.stationBike, unitId: selectedUnitId) {
                audio.play(.uiConfirm, haptic: .light)
                showToast("보관함 자전거 탑승! 즉시 가속!")
            }
        case .treasureBait:
            if engine.useEquipment(.treasureBait, unitId: selectedUnitId) {
                audio.play(.radarHot, haptic: .medium)
                showToast("보물 미끼 신호 발신! 상대를 유인합니다")
            }
        case .metroExpress:
            if engine.useEquipment(.metroExpress, unitId: selectedUnitId) {
                audio.play(.uiConfirm, haptic: .medium)
                showToast("지하철 급행패스 발동! 2배 가속!")
            }
        case .cctvLoop:
            if engine.useEquipment(.cctvLoop, unitId: selectedUnitId) {
                audio.play(.bluffCancel, haptic: .light)
                showToast("CCTV 루프 가동! 8초간 감지 무효화")
            }
        }
        refreshHUDFromEngine()
    }

    func triggerDisguise() {
        guard let engine else { return }
        if engine.triggerDisguise() {
            audio.play(.bluffCancel, haptic: .medium)
            showToast("변장 완료! 일반 목격 잔상 삭제")
            refreshHUDFromEngine()
        }
    }

    func triggerUrgentSprint() {
        guard let engine else { return }
        if engine.triggerUrgentSprint(unitId: selectedUnitId) {
            drainEngineEvents(engine)
            refreshHUDFromEngine()
        }
    }

    func useHeldFieldItem() {
        guard let engine else { return }
        if engine.useFieldItem(role: engine.playerRole, unitId: selectedUnitId) {
            drainEngineEvents(engine)
            refreshHUDFromEngine()
        }
    }

    func executeMediatorQDeal(_ deal: MediatorQDeal) {
        guard let engine else { return }
        if engine.executeMediatorQDeal(deal, role: engine.playerRole) {
            showMediatorQDrawer = false
            drainEngineEvents(engine)
            refreshHUDFromEngine()
        }
    }

    func searchTreasureNow() {
        guard let engine else { return }
        if isCriticalDigOpen {
            if engine.triggerCriticalDig(unitId: selectedUnitId) {
                audio.play(.critDig, haptic: .heavy)
                showToast("완벽한 은밀 발굴! +100만 보너스!")
                refreshHUDFromEngine()
                return
            }
        }
        if engine.beginSearchTreasure(unitId: selectedUnitId) {
            audio.play(.radarHot, haptic: .medium)
            showToast("보물 탐색 시작! 황금 타이밍에 탭하면 은밀 발굴!")
            refreshHUDFromEngine()
        }
    }

    // MARK: - Cutscene & Banners

    func presentCutscene(_ beats: [CutsceneBeat], onComplete: @escaping () -> Void) {
        cutsceneQueue = beats
        cutsceneIndex = 0
        cutsceneCompletionAction = onComplete
        if let first = beats.first, first.triggerBlackAndWhiteSlash {
            audio.play(.revealStinger, haptic: .heavy)
        }
    }

    func advanceCutscene() {
        audio.playUITap(volumeScale: 0.5)
        let next = cutsceneIndex + 1
        if next < cutsceneQueue.count {
            cutsceneIndex = next
            if cutsceneQueue[next].triggerBlackAndWhiteSlash { audio.play(.revealStinger, haptic: .heavy) }
        } else {
            let done = cutsceneCompletionAction
            cutsceneQueue = []; cutsceneIndex = 0; cutsceneCompletionAction = nil
            done?()
        }
    }

    func skipCutscene() {
        let done = cutsceneCompletionAction
        cutsceneQueue = []; cutsceneIndex = 0; cutsceneCompletionAction = nil
        done?()
    }

    private func triggerSlashFlash(title: String) {
        audio.play(.revealStinger, haptic: .heavy)
        slashFlashTitle = title
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.3))
            if self.slashFlashTitle == title { self.slashFlashTitle = nil }
        }
    }

    private func showToast(_ text: String) {
        toastMessage = text
        toastDismissTask?.cancel()
        toastDismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.6))
            if self.toastMessage == text { self.toastMessage = nil }
        }
    }

    private func showNearMiss(_ text: String) {
        nearMissBanner = text
        nearMissDismissTask?.cancel()
        nearMissDismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.0))
            if self.nearMissBanner == text { self.nearMissBanner = nil }
        }
    }

    private func showCutIn(_ banner: MindGameCutInBanner) {
        activeCutIn = banner
        cutInDismissTask?.cancel()
        cutInDismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.2))
            if self.activeCutIn?.id == banner.id { self.activeCutIn = nil }
        }
    }

    private func showRadioClash(_ banner: RadioClashBanner) {
        activeRadioClash = banner
        radioClashDismissTask?.cancel()
        radioClashDismissTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(3.6))
            if self.activeRadioClash?.id == banner.id { self.activeRadioClash = nil }
        }
    }

    private func showMediatorQBanner(headline: String, detail: String) {
        mediatorQBanner = (headline, detail)
        mediatorQBannerTask?.cancel()
        mediatorQBannerTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(3.8))
            if self.mediatorQBanner?.headline == headline { self.mediatorQBanner = nil }
        }
    }

    private func refreshHUDFromEngine() {
        guard let engine else { return }
        elapsedSeconds = engine.elapsedTime
        raidRemainingSeconds = engine.raidRemainingSeconds
        let ledger = engine.ledger(for: engine.playerRole)
        availableCash = ledger.available
        lockedCash = ledger.lockedBalance
        surroundPercent = engine.surroundPercent
        activeTaxiBooking = engine.activeTaxiBooking
        taxiCooldown = engine.taxiCancelCooldown
        equipCooldown = engine.equipmentCooldown(for: engine.playerRole)
        activeLoadout = engine.activeLoadout
        heldFieldItem = engine.heldFieldItem(for: engine.playerRole)
        empSlowActive = engine.empSlowTimer > 0
        chopperSpotActive = engine.chopperSpotTimer > 0
        mediatorQCooldown = engine.mediatorQCooldown
        mediatorQBrokerShiftUsed = engine.mediatorQBrokerShiftUsedBy.contains(engine.playerRole)
        thiefAllyTier = engine.difficultyProfile.allyTier
        policeCountInMatch = engine.policeUnits.count
        brokerArrived = engine.brokerArrived
        treasuresClaimedCount = engine.treasureSpots.filter { $0.claimedBy != nil }.count
        treasuresTotalCount = engine.treasureSpots.count
        unitsSnapshot = engine.units.filter { $0.role == engine.playerRole }

        currentAct = engine.currentAct
        currentActLabel = engine.currentActLabel
        comboMultiplier = engine.comboMultiplier
        wantedStars = engine.wantedStars
        isFeverTime = engine.isFeverTime
        chaseTension = engine.chaseTension
        secondsUntilBroker = engine.secondsUntilBroker
        sprintCooldown = engine.sprintCooldown(for: selectedUnitId)
        isPincerLocked = engine.isPincerLocked
        isHotPursuitActive = engine.isHotPursuitActive
        hotPursuitRemaining = engine.hotPursuitTimer
        clutchWindowRemaining = engine.clutchWindowRemaining
        isClutchWindowOpen = engine.isClutchWindowOpen
        uTurnTickets = engine.uTurnTickets(for: engine.playerRole)
        canExecuteUTurn = engine.canExecuteUTurn(unitId: selectedUnitId)
        activeCityEvent = engine.activeCityEvent
        activeMissions = engine.missionStatuses
        if let u = engine.unit(id: selectedUnitId) {
            isSelectedUnitMoving = u.isMoving
            isSelectedUnitMetroUTurnPending = u.pendingMetroUTurn
            selectedUnitActiveTransport = u.transport
        }

        if surroundPercent < 20 {
            lastSurroundMilestone = 0
        } else if surroundPercent >= 80 && !isPincerLocked && lastSurroundMilestone < 80 {
            lastSurroundMilestone = 80
            scene.spawnFloatingPop(text: "80% 상한!", subtext: "다른 길목 협공!", colorHex: "#F59E0B", at: engine.unitPosition(engine.thiefUnit), scale: 1.08)
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        } else if surroundPercent >= 50 && lastSurroundMilestone < 50 {
            lastSurroundMilestone = 50
            scene.spawnFloatingPop(text: "포위 50%!", subtext: "결정타 찬스!", colorHex: "#EF4444", at: engine.unitPosition(engine.thiefUnit), scale: 1.05)
            lightSnapHaptic.impactOccurred()
        }
        let prevBridgeOpen = bridgeOpen
        bridgeOpen = engine.bridgeOpen
        if prevBridgeOpen && !bridgeOpen && engine.chapter.gimmick == .bridgeLift {
            audio.playBridgeHorn()
        }

        let obs = engine.makeObservation(for: engine.playerRole)
        qAdvice = LocalQAdvisor.advise(observation: obs, chapter: engine.chapter)
        radarReading = engine.radarReading(for: engine.playerRole, unitId: selectedUnitId)
        isCriticalDigOpen = engine.isCriticalDigWindowOpen(unitId: selectedUnitId)

        if let selUnit = engine.unit(id: selectedUnitId) {
            let spotAtNode = engine.treasureSpots.first(where: { $0.claimedBy == nil && $0.nodeId == selUnit.currentNodeId })
            canSearchHere = (spotAtNode != nil && !selUnit.isMoving)
            activeSearchProgress = spotAtNode?.searchProgress
            if selUnit.role == .thief {
                disguiseCharges = selUnit.disguiseCharges
                canDisguise = selUnit.disguiseCharges > 0 && selUnit.disguiseTimer <= 0
            } else {
                canDisguise = false
            }
        }

        if isFeverTime || brokerArrived || surroundPercent >= 65 || isHotPursuitActive {
            audio.setBGMState(.climax)
        } else if surroundPercent > 0 || currentAct >= 2 || engine.mode == .treasureRaid {
            audio.setBGMState(.chase)
        } else {
            audio.setBGMState(.calm)
        }
    }

    func updateSettings(music: Double, sfx: Double, pauseOnCommand: Bool) {
        persistence.updateSettings(musicVolume: music, sfxVolume: sfx, pauseOnCommand: pauseOnCommand)
        progressSnapshot = persistence.progress
        audio.setVolumes(music: music, sfx: sfx)
    }

    // MARK: - QA Launch Routing (#if DEBUG)

    func applyQALaunchArgumentIfPresent() {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        guard let flagIdx = args.firstIndex(of: "--qa-screen"), flagIdx + 1 < args.count else { return }
        let target = args[flagIdx + 1]
        switch target {
        case "home", "menu_simple": route = .home
        case "campaign", "campaign_difficulty":
            selectedProvinceId = "daegu"
            selectedRole = .thief
            selectedDifficulty = .extreme
            route = .campaign
        case "campaign_act2":
            selectedProvinceId = "gyeongbuk"
            selectedRole = .police
            selectedDifficulty = .standard
            route = .campaign
        case "campaign_act4_seoul":
            selectedProvinceId = "seoul"
            selectedRole = .police
            selectedDifficulty = .standard
            route = .campaign
        case "paywall_v17":
            route = .home
            showPaywall = true
        case "vault_story_v17":
            persistence.setFullGameUnlocked(true)
            let sampleOutcome = MatchOutcome(won: true, winner: .police, reason: "검거 완료", elapsedSeconds: 90, scoreCash: 500, treasuresFound: 1, bluffsSucceeded: 1)
            for ch in NationalScenarios.allChapters {
                persistence.recordOutcome(chapterId: ch.id, role: .police, mode: .campaign, outcome: sampleOutcome, relicIdsClaimed: [])
            }
            progressSnapshot = persistence.progress
            vaultInitialTab = 2
            route = .vault
        case "cutscene_seoul_reveal_v17":
            persistence.setFullGameUnlocked(true)
            progressSnapshot = persistence.progress
            let seoulFinale = NationalScenarios.chapter(id: "seoul_finale")
            launchEngine(chapter: seoulFinale, role: .police, mode: .campaign, skipIntro: true)
            presentCutscene(seoulFinale.policeOpeningCutscene, onComplete: {})
            if seoulFinale.policeOpeningCutscene.count > 1 {
                cutsceneIndex = 1
            }
        case "ingame_act3_ulleung":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            launchEngine(chapter: NationalScenarios.chapter(id: "ulleung_dokdo"), role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 8.0); refreshHUDFromEngine()
        case "ingame_act4_seoul":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            launchEngine(chapter: NationalScenarios.chapter(id: "seoul_finale"), role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 8.0); refreshHUDFromEngine()
        case "juice_pursuit_v18":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            selectedRole = .police
            selectedDifficulty = .standard
            let seoul = NationalScenarios.chapter(id: "seoul_finale")
            launchEngine(chapter: seoul, role: .police, mode: .campaign, skipIntro: true)
            if let eng = engine {
                eng.step(rawDelta: 6.0)
                eng.openClutchWindowForTesting()
                comboMultiplier = 2.0
                isHotPursuitActive = true
                hotPursuitRemaining = 2.6
                surroundPercent = 62
                refreshHUDFromEngine()
                comboMultiplier = 2.0
                isHotPursuitActive = true
                hotPursuitRemaining = 2.6
                surroundPercent = 62
                isClutchWindowOpen = true
                clutchWindowRemaining = 1.9
                scene.syncState(engine: eng, selectedUnitId: selectedUnitId, highlightedNodeId: qAdvice.highlightedNodeId, blockMode: false, taxiMode: false)
                scene.triggerSpeedLines(colorHex: "#38BDF8", duration: 6.0)
                scene.spawnFloatingPop(text: "⚡ 결정타! +18%!", subtext: "COMBO ×2.0", colorHex: "#38BDF8", at: eng.unitPosition(eng.thiefUnit), scale: 1.25)
            }
        case "juice_day_v18":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            selectedRole = .thief
            selectedDifficulty = .standard
            let haeundae = NationalScenarios.chapter(id: "busan_haeundae")
            launchEngine(chapter: haeundae, role: .thief, mode: .campaign, skipIntro: true)
            if let eng = engine {
                eng.step(rawDelta: 5.0)
                _ = eng.triggerUrgentSprint(unitId: eng.thiefUnit.id)
                eng.step(rawDelta: 1.2)
                eng.openClutchWindowForTesting()
                refreshHUDFromEngine()
                comboMultiplier = 1.5
                isClutchWindowOpen = true
                clutchWindowRemaining = 2.0
                scene.syncState(engine: eng, selectedUnitId: selectedUnitId, highlightedNodeId: qAdvice.highlightedNodeId, blockMode: false, taxiMode: false)
                scene.triggerSpeedLines(colorHex: "#FACC15", duration: 6.0)
                scene.spawnFloatingPop(text: "+150만 블러핑!", subtext: "COMBO ×1.5", colorHex: "#FACC15", at: eng.unitPosition(eng.thiefUnit), scale: 1.18)
            }
        case "v19_police_moto_uturn":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            selectedRole = .police
            selectedDifficulty = .standard
            let seoul = NationalScenarios.chapter(id: "seoul_finale")
            launchEngine(chapter: seoul, role: .police, mode: .campaign, skipIntro: true)
            selectedTransport = .moto
            if let eng = engine, let officer = eng.policeUnits.first {
                if let neighbor = seoul.edges.first(where: { $0.from == officer.currentNodeId || $0.to == officer.currentNodeId })?.otherNode(from: officer.currentNodeId) {
                    _ = eng.orderUnit(unitId: officer.id, to: neighbor, transport: .moto, isManual: true)
                    eng.step(rawDelta: 1.6)
                    _ = eng.executeUTurn(unitId: officer.id)
                }
                drainEngineEvents(eng)
                refreshHUDFromEngine()
                scene.syncState(engine: eng, selectedUnitId: selectedUnitId, highlightedNodeId: qAdvice.highlightedNodeId, blockMode: false, taxiMode: false)
            }
        case "v19_thief_allycar_metro":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            selectedRole = .thief
            selectedDifficulty = .standard
            let ch = DaeguScenarios.ch01Junggu
            launchEngine(chapter: ch, role: .thief, mode: .campaign, skipIntro: true)
            selectedTransport = .allyCar
            if let eng = engine {
                let thief = eng.thiefUnit
                if let neighbor = ch.edges.first(where: { $0.from == thief.currentNodeId || $0.to == thief.currentNodeId })?.otherNode(from: thief.currentNodeId) {
                    _ = eng.orderUnit(unitId: thief.id, to: neighbor, transport: .allyCar, isManual: true)
                    eng.step(rawDelta: 1.6)
                }
                drainEngineEvents(eng)
                refreshHUDFromEngine()
                scene.syncState(engine: eng, selectedUnitId: selectedUnitId, highlightedNodeId: qAdvice.highlightedNodeId, blockMode: false, taxiMode: false)
            }
        case "v20_title":
            persistence.setFullGameUnlocked(true)
            let sample = MatchOutcome(won: true, winner: .police, reason: "검거 완료", elapsedSeconds: 74, scoreCash: 620, treasuresFound: 2, bluffsSucceeded: 1)
            for ch in NationalScenarios.allChapters.prefix(18) {
                persistence.recordSummary(
                    ReplaySummary(
                        chapterId: ch.id, chapterTitle: ch.title, districtName: ch.districtName,
                        outcome: sample, topHighlights: [], surroundPeakPercent: 100,
                        totalBluffsSucceeded: 1, totalTreasuresFound: 2, snapshotCount: 10,
                        shareHeadline: "S", rank: .s, earnedStars: 3
                    ),
                    role: .police, mode: .campaign, relicIdsClaimed: ch.treasureSpots.compactMap(\.relicId)
                )
            }
            progressSnapshot = persistence.progress
            route = .home
        case "v20_event_blackout":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            selectedRole = .police
            selectedDifficulty = .standard
            let seoul = NationalScenarios.chapter(id: "seoul_finale")
            launchEngine(chapter: seoul, role: .police, mode: .campaign, skipIntro: true)
            ftueStep = 1
            if let eng = engine {
                eng.step(rawDelta: 4.0)
                eng.triggerCityEventForTesting(.cityBlackout)
                drainEngineEvents(eng)
                refreshHUDFromEngine()
                scene.syncState(engine: eng, selectedUnitId: selectedUnitId, highlightedNodeId: qAdvice.highlightedNodeId, blockMode: false, taxiMode: false)
            }
        case "v20_replay_stars":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            selectedChapter = DaeguScenarios.ch01Junggu
            selectedRole = .police
            let outcome = MatchOutcome(won: true, winner: .police, reason: "양방향 협공 검거 성공!", elapsedSeconds: 82.4, scoreCash: 780, treasuresFound: 2, bluffsSucceeded: 2)
            let missions = [
                MatchMissionStatus(id: "win", title: "용의자 검거 완료", completed: true),
                MatchMissionStatus(id: "tactic", title: "유턴 · 검문 · 결정타 전술 성공", completed: true),
                MatchMissionStatus(id: "master", title: "보물 확보 또는 콤보 ×1.5 달성", completed: true)
            ]
            replayChapter = selectedChapter
            lastReplaySummary = ReplaySummary(
                chapterId: selectedChapter.id,
                chapterTitle: selectedChapter.title,
                districtName: selectedChapter.districtName,
                outcome: outcome,
                topHighlights: [
                    HighlightEvent(id: "h1", timestamp: 24.5, kind: .mindGameWin, title: "⚡ 결정타! 포위 급가속!", detail: "콤보 ×2.0 달성 · 용의자 둔화", nodeId: 1),
                    HighlightEvent(id: "h2", timestamp: 52.0, kind: .nearMiss, title: "간발의 차 0.6초", detail: "광화문 교차로 급유턴으로 차단!", nodeId: 3),
                    HighlightEvent(id: "h3", timestamp: 82.4, kind: .pinchArrest, title: "양방향 협공 검거", detail: "한태수 · 윤해진 완벽 포위", nodeId: 2)
                ],
                surroundPeakPercent: 100,
                totalBluffsSucceeded: 2,
                totalTreasuresFound: 2,
                snapshotCount: 12,
                shareHeadline: "대구 중구 S등급!",
                rank: .s,
                comboPeak: 2.5,
                nearMissCount: 2,
                criticalDigCount: 1,
                earnedStars: 3,
                missions: missions
            )
            replaySnapshots = [
                ReplaySnapshot(
                    time: 82.4,
                    policePositions: [0: NormPoint(x: 0.48, y: 0.50), 1: NormPoint(x: 0.54, y: 0.54)],
                    thiefPosition: NormPoint(x: 0.51, y: 0.52),
                    thiefVisibleToPolice: true,
                    surroundPercent: 100,
                    activeDispatchNodeId: nil,
                    blockedEdgeIds: [],
                    treasureClaimedIds: []
                )
            ]
            replayCursor = 0
            replayShowTruth = true
            route = .replay
            updateReplayFrame()
        case "police_q_separation":
            selectedRole = .police
            selectedDifficulty = .story
            let ch = DaeguScenarios.ch01Junggu
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            if let eng = engine {
                eng.step(rawDelta: 4.0)
                refreshHUDFromEngine()
                scene.syncState(engine: eng, selectedUnitId: selectedUnitId, highlightedNodeId: qAdvice.highlightedNodeId, blockMode: false, taxiMode: false)
                showMediatorQDrawer = true
            }
        case "campaign_seoul":
            selectedProvinceId = "seoul"
            route = .campaign
        case "campaign_provinces":
            selectedProvinceId = "gyeongnam"
            route = .campaign
        case "vault":
            vaultInitialTab = 0
            route = .vault
        case "story_dossier":
            vaultInitialTab = 2
            route = .vault
        case "vault_relics":
            persistence.setFullGameUnlocked(true)
            let dummy = MatchOutcome(won: true, winner: .police, reason: "qa", elapsedSeconds: 90, scoreCash: 400, treasuresFound: 3, bluffsSucceeded: 0)
            persistence.recordOutcome(chapterId: "ch01_junggu", role: .police, mode: .campaign, outcome: dummy, relicIdsClaimed: NationalScenarios.allRelics.map(\.id))
            progressSnapshot = persistence.progress
            vaultInitialTab = 0
            route = .vault
        case "vault_story_locked":
            persistence.reset()
            progressSnapshot = persistence.progress
            vaultInitialTab = 2
            route = .vault
        case "vault_story_unlocked":
            persistence.setFullGameUnlocked(true)
            let dummy = MatchOutcome(won: true, winner: .police, reason: "qa", elapsedSeconds: 90, scoreCash: 400, treasuresFound: 1, bluffsSucceeded: 0)
            for prov in NationalScenarios.provinces {
                if let first = prov.chapters.first {
                    persistence.recordOutcome(chapterId: first.id, role: .police, mode: .campaign, outcome: dummy, relicIdsClaimed: [])
                }
            }
            progressSnapshot = persistence.progress
            vaultInitialTab = 2
            route = .vault
        case "seoul_cutscene":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "seoul_finale")
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            pauseLoopForCutscene()
            presentCutscene(ch.policeTwistCutscene) {}
        case "jeonnam_chobora":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "jn_yeosu")
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            pauseLoopForCutscene()
            presentCutscene(ch.policeOpeningCutscene) {}
        case "jeju_ep14_cutscene":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "jj_jejusi")
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            pauseLoopForCutscene()
            presentCutscene(ch.policeOpeningCutscene) {}
        case "day_busan_haeundae":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            launchEngine(chapter: NationalScenarios.chapter(id: "busan_haeundae"), role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 12.0); refreshHUDFromEngine()
        case "dawn_gyeongju_rail":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            launchEngine(chapter: NationalScenarios.chapter(id: "gyeongju_hwangridan"), role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 12.0); refreshHUDFromEngine()
        case "night_seoul_finale":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            launchEngine(chapter: NationalScenarios.chapter(id: "seoul_finale"), role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 12.0); refreshHUDFromEngine()
        case "ulsan_map":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            launchEngine(chapter: NationalScenarios.chapter(id: "ulsan_namgu"), role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 12.0); refreshHUDFromEngine()
        case "sejong_brt_map":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            launchEngine(chapter: NationalScenarios.chapter(id: "sejong_hall"), role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 12.0); refreshHUDFromEngine()
        case "ulleungdo_ferry_map":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            launchEngine(chapter: NationalScenarios.chapter(id: "ulleung_dokdo"), role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 12.0); refreshHUDFromEngine()
        case "campaign_18_regions":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            selectedProvinceId = "ulleungdo"
            route = .campaign
        case "paywall": route = .home; showPaywall = true
        case "cutscene":
            selectedChapter = DaeguScenarios.ch01Junggu
            launchEngine(chapter: DaeguScenarios.ch01Junggu, role: .police, mode: .campaign, skipIntro: true)
            pauseLoopForCutscene()
            presentCutscene(DaeguScenarios.ch01Junggu.policeTwistCutscene) {}
        case "match":
            launchEngine(chapter: DaeguScenarios.ch01Junggu, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 12.0)
            refreshHUDFromEngine()
        case "noir_ch01_opening":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            selectedChapter = DaeguScenarios.ch01Junggu
            launchEngine(chapter: DaeguScenarios.ch01Junggu, role: .police, mode: .campaign, skipIntro: true)
            pauseLoopForCutscene()
            presentCutscene(DaeguScenarios.ch01Junggu.policeOpeningCutscene) {}
        case "intense_chase_demo":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = DaeguScenarios.ch01Junggu
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            if let eng = engine {
                eng.orderUnit(unitId: eng.thiefUnit.id, to: 1, transport: .walk)
                for _ in 0..<24 { eng.step(rawDelta: 0.1) }
                let tNode = eng.thiefUnit.currentNodeId
                eng.orderUnit(unitId: 0, to: tNode, transport: .car)
                eng.orderUnit(unitId: 1, to: tNode, transport: .car)
                eng.triggerUrgentSprint(unitId: 0)
                for _ in 0..<18 { eng.step(rawDelta: 0.1) }
                drainEngineEvents(eng)
                refreshHUDFromEngine()
                activeRadioClash = RadioClashBanner(
                    speaker: .donggu,
                    line: "사이렌 소리 코앞이네. 2초 뒤에 여기서 증발한다.",
                    isTaunt: true
                )
                chaseTension = max(chaseTension, 0.82)
                isPincerLocked = true
            }
        case "national_map":
            selectedProvinceId = "daegu"
            selectedRole = .police
            route = .campaign
        case "zoom_into_daegu":
            selectedProvinceId = "daegu"
            selectedRole = .police
            zoomTransitionProvinceId = "daegu"
            zoomTransitionTarget = DaeguScenarios.ch01Junggu
            zoomTransitionProgress = 0.52
            route = .campaign
        case "item_warfare_demo":
            selectedRole = .thief
            let ch = DaeguScenarios.ch01Junggu
            launchEngine(chapter: ch, role: .thief, mode: .campaign, skipIntro: true)
            if let eng = engine {
                eng._testGrantFieldItem(role: .thief, item: .smokeBomb)
                eng.orderUnit(unitId: eng.thiefUnit.id, to: 4, transport: .walk)
                for _ in 0..<20 { eng.step(rawDelta: 0.1) }
                refreshHUDFromEngine()
                activeRadioClash = RadioClashBanner(
                    speaker: .taesu,
                    line: "EMP 장전 완료. 도망칠 구석 없다, 백동구!",
                    isTaunt: false
                )
            }
        case "hot_pursuit_demo":
            selectedRole = .police
            let ch = DaeguScenarios.ch01Junggu
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            if let eng = engine {
                // Officer 0 (node 0) and undisguised thief (node 1) head-on along edge 0 (교동길)
                eng.orderUnit(unitId: 0, to: 1, transport: .car, isManual: false)
                eng.orderUnit(unitId: eng.thiefUnit.id, to: 0, transport: .walk, isManual: false)
                for _ in 0..<18 { eng.step(rawDelta: 0.1) }
                drainEngineEvents(eng)
                refreshHUDFromEngine()
                scene.syncState(engine: eng, selectedUnitId: selectedUnitId, highlightedNodeId: qAdvice.highlightedNodeId, blockMode: false, taxiMode: false)
            }
        case "cutin":
            launchEngine(chapter: DaeguScenarios.ch01Junggu, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 10.0)
            comboMultiplier = 2.0
            activeCutIn = MindGameCutInBanner(speaker: .taesu, headline: "네 수 읽었다!", detail: "수사비 환급 · 4초 정밀추적 · 콤보 x2.0", isPlayerWin: true)
            nearMissBanner = "간발의 차! 0.6초 차이로 엇갈렸다!"
            refreshHUDFromEngine()
        case "raid":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            selectedChapter = DaeguScenarios.ch03Suseong
            launchEngine(chapter: DaeguScenarios.ch03Suseong, role: .thief, mode: .treasureRaid, skipIntro: true)
            engine?.step(rawDelta: 8.0)
            wantedStars = 2
            refreshHUDFromEngine()
        case "busan":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            selectedChapter = NationalScenarios.busanYeongdo
            launchEngine(chapter: NationalScenarios.busanYeongdo, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 10.0)
            refreshHUDFromEngine()
        case "gyeongju":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            selectedChapter = NationalScenarios.gyeongjuHwangridan
            launchEngine(chapter: NationalScenarios.gyeongjuHwangridan, role: .thief, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 10.0)
            refreshHUDFromEngine()
        case "daejeon":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "daejeon_yuseong")
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 8.0)
            refreshHUDFromEngine()
        case "gwangju":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "gwangju_donggu")
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 8.0)
            refreshHUDFromEngine()
        case "incheon":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "incheon_finale")
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 8.0)
            refreshHUDFromEngine()
        case "seoul":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "seoul_finale")
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 8.0)
            refreshHUDFromEngine()
        case "yeosu":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "jn_yeosu")
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 8.0)
            refreshHUDFromEngine()
        case "suwon":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "gg_suwon")
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 8.0)
            refreshHUDFromEngine()
        case "gangwon":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "gw_chuncheon")
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 8.0)
            refreshHUDFromEngine()
        case "jeju":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "jj_finale")
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 8.0)
            refreshHUDFromEngine()
        case "day_map":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "busan_haeundae")
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 14.0)
            refreshHUDFromEngine()
        case "dawn_map":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.gyeongjuHwangridan
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 14.0)
            refreshHUDFromEngine()
        case "night_metro":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "seoul_finale")
            launchEngine(chapter: ch, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 14.0)
            refreshHUDFromEngine()
        case "daegu_day":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            launchEngine(chapter: DaeguScenarios.ch02Donggu, role: .police, mode: .campaign, skipIntro: true)
            engine?.step(rawDelta: 12.0)
            refreshHUDFromEngine()
        case "vehicles_demo":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "seoul_finale")
            launchEngine(chapter: ch, role: .thief, mode: .campaign, skipIntro: true)
            selectedTransport = .taxi
            if let eng = engine {
                // Police cars driving along main roads
                eng.orderUnit(unitId: 0, to: 1, transport: .car)
                eng.orderUnit(unitId: 1, to: 9, transport: .car)
                // Thief driving a Yellow Taxi along road 3 -> 4 (or 3 -> 7)
                eng.orderUnit(unitId: eng.thiefUnit.id, to: 7, transport: .taxi)
                // Also book a waiting dispatch taxi for the dashed line + gliding yellow dispatch taxi
                eng.bookTaxi(to: 9)
                for _ in 0..<35 { eng.step(rawDelta: 0.1) }
            }
            refreshHUDFromEngine()
        case "day_vehicles":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "busan_haeundae")
            launchEngine(chapter: ch, role: .thief, mode: .campaign, skipIntro: true)
            selectedTransport = .taxi
            if let eng = engine {
                eng.orderUnit(unitId: 0, to: 2, transport: .car)
                eng.orderUnit(unitId: 1, to: 9, transport: .car)
                eng.orderUnit(unitId: eng.thiefUnit.id, to: 7, transport: .taxi)
                for _ in 0..<35 { eng.step(rawDelta: 0.1) }
            }
            refreshHUDFromEngine()
        case "thief_vanish_secret":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            let ch = NationalScenarios.chapter(id: "seoul_finale")
            launchEngine(chapter: ch, role: .thief, mode: .campaign, skipIntro: true)
            if let eng = engine {
                eng.orderUnit(unitId: 0, to: 1, transport: .car)
                eng.orderUnit(unitId: 1, to: 9, transport: .car)
                // Thief starts at node 3 (광화문); node 2 (N서울타워) connects via .alley secret passage!
                eng.orderUnit(unitId: eng.thiefUnit.id, to: 2, transport: .walk)
                for _ in 0..<14 { eng.step(rawDelta: 0.1) }
                // Pause loop so thief stays mid-passage translucent for visual verification
                stopLoop()
                let vanishPt = eng.unitPosition(eng.thiefUnit)
                Task { @MainActor [weak self] in
                    try? await Task.sleep(for: .milliseconds(19_500))
                    self?.scene.triggerThiefVanishEffect(normPoint: vanishPt, reason: "비밀 통로 · 슉!")
                }
            }
            refreshHUDFromEngine()
        case "replay":
            let demo = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, difficulty: .standard, mode: .campaign, seed: 42)
            let demoAI = TacticalAI(seed: 42)
            for _ in 0..<800 where !demo.isFinished {
                demoAI.stepHumanBaseline(engine: demo, role: .police, dt: 0.1)
                demoAI.step(engine: demo, role: .thief, difficulty: .standard, dt: 0.1)
                demo.step(rawDelta: 0.1)
            }
            let out = demo.outcome ?? MatchOutcome(won: true, winner: .police, reason: "양방향 협공 검거 성공", elapsedSeconds: 128.4, scoreCash: 420, treasuresFound: 2, bluffsSucceeded: 2)
            replayChapter = demo.chapter
            replaySnapshots = demo.replayRecorder.snapshots
            lastReplaySummary = demo.replayRecorder.buildSummary(outcome: out, chapter: demo.chapter)
            replayCursor = Double(max(0, replaySnapshots.count - 1))
            replayShowTruth = true
            route = .replay
            updateReplayFrame()
        case "v21_daegu_25d":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            launchEngine(chapter: DaeguScenarios.ch01Junggu, role: .police, mode: .campaign, skipIntro: true)
            ftueStep = nil
            if let eng = engine {
                eng.orderUnit(unitId: 0, to: 1, transport: .car)
                eng.orderUnit(unitId: eng.thiefUnit.id, to: 9, transport: .taxi)
                eng.bookTaxi(to: 12)
                for _ in 0..<32 { eng.step(rawDelta: 0.1) }
            }
            refreshHUDFromEngine()
        case "v21_suseong_25d":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            launchEngine(chapter: DaeguScenarios.ch03Suseong, role: .thief, mode: .campaign, skipIntro: true)
            ftueStep = nil
            selectedTransport = .allyCar
            if let eng = engine {
                eng.orderUnit(unitId: 0, to: 1, transport: .moto)
                eng.orderUnit(unitId: eng.thiefUnit.id, to: 8, transport: .allyCar)
                for _ in 0..<30 { eng.step(rawDelta: 0.1) }
            }
            refreshHUDFromEngine()
        case "v21_seoul_25d":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            launchEngine(chapter: NationalScenarios.chapter(id: "seoul_finale"), role: .police, mode: .campaign, skipIntro: true)
            ftueStep = nil
            if let eng = engine {
                eng.orderUnit(unitId: 0, to: 7, transport: .car)
                eng.orderUnit(unitId: 1, to: 9, transport: .moto)
                eng.orderUnit(unitId: eng.thiefUnit.id, to: 8, transport: .taxi)
                for _ in 0..<38 { eng.step(rawDelta: 0.1) }
            }
            refreshHUDFromEngine()
        case "v21_incheon_25d":
            persistence.setFullGameUnlocked(true); progressSnapshot = persistence.progress
            launchEngine(chapter: NationalScenarios.chapter(id: "incheon_finale"), role: .police, mode: .campaign, skipIntro: true)
            ftueStep = nil
            if let eng = engine {
                eng.orderUnit(unitId: 0, to: 7, transport: .car)
                eng.orderUnit(unitId: eng.thiefUnit.id, to: 1, transport: .taxi)
                for _ in 0..<34 { eng.step(rawDelta: 0.1) }
            }
            refreshHUDFromEngine()
        default: break
        }
        #endif
    }
}
