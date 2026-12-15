import Foundation
import Observation
import UIKit
import BOKKICityData
import BOKKICore
import BOKKIDeduction
import BOKKIAI
import BOKKIAudio
import BOKKIPixelRenderer

public enum HumanSide: String, CaseIterable, Identifiable, Sendable {
    case detectives
    case phantom
    public var id: String { rawValue }

    public var soloSide: SoloSide {
        self == .detectives ? .detectives : .phantom
    }

    public init(soloSide: SoloSide) {
        self = (soloSide == .detectives) ? .detectives : .phantom
    }
}

public enum SquadPreset: String, CaseIterable, Identifiable, Sendable {
    case fourDetectives
    case fiveDetectives
    case twoPlayerPatrol

    public var id: String { rawValue }

    public func title(in lang: BOKKILanguage) -> String {
        switch self {
        case .fourDetectives: return L10n.text("4형사 표준", "4D Std", in: lang)
        case .fiveDetectives: return L10n.text("5형사 풀", "5D Full", in: lang)
        case .twoPlayerPatrol: return L10n.text("2P 순찰대", "2P Patrol", in: lang)
        }
    }
}

public enum SketchMark: String, CaseIterable, Sendable {
    case suspect
    case eliminated
    case watchRoute
}

public enum ActiveRoute: Equatable {
    case home
    case scenarioSelect
    case match
    case cafeTable
}

public enum PoliceUnitTurnStatus: Equatable, Sendable {
    case active
    case movable
    case completed
    case blocked
    case waiting
}

public enum GameScenario: String, CaseIterable, Identifiable, Sendable {

    public var stage: DaeguCampaignStage? {
        switch self {
        case .case0Tutorial: .tutorial
        case .downtown: .downtown
        case .night: .night
        case .citywide: .citywide
        case .lastTrain: .lastTrain
        default: nil
        }
    }

    public static let campaign: [Self] = [.case0Tutorial, .downtown, .night, .citywide, .lastTrain]
    case case0Tutorial, downtown, night, citywide, lastTrain
    case classicDaegu4D
    case classicDaegu5D
    case classicPatrol2P
    case experimentalCustom

    public var id: String { rawValue }

    public var caseCode: String {
        switch self {
        case .downtown, .night, .citywide, .lastTrain: return "STAGE \(stage!.rawValue)"
        case .case0Tutorial: return "CASE 00"
        case .classicDaegu4D: return "CASE 01"
        case .classicDaegu5D: return "CASE 02"
        case .classicPatrol2P: return "CASE 03"
        case .experimentalCustom: return "CASE 04 · LAB"
        }
    }

    public var isTutorial: Bool { self == .case0Tutorial }
    public var isExperimental: Bool { self == .experimentalCustom }

    public var soloCase: SoloCase? {
        switch self {
        case .downtown, .night, .citywide, .lastTrain: return nil
        case .case0Tutorial: return .tutorial
        case .classicDaegu4D: return .classic4D
        case .classicDaegu5D: return .classic5D
        case .classicPatrol2P: return .patrol
        case .experimentalCustom: return .lab
        }
    }

    public init(soloCase: SoloCase) {
        switch soloCase {
        case .tutorial: self = .case0Tutorial
        case .classic4D: self = .classicDaegu4D
        case .classic5D: self = .classicDaegu5D
        case .patrol: self = .classicPatrol2P
        case .lab: self = .experimentalCustom
        }
    }

    public var portraitCol: Int {
        switch self {
        case .downtown, .night, .citywide, .lastTrain: return stage!.rawValue - 1
        case .case0Tutorial: return 1
        case .classicDaegu4D: return 0
        case .classicDaegu5D: return 4
        case .classicPatrol2P: return 5
        case .experimentalCustom: return 3
        }
    }

    public func title(in lang: BOKKILanguage) -> String {
        switch self {
        case .downtown: return L10n.text("동성로·중구 포위망", "Dongseongno · Jung-gu Dragnet", in: lang)
        case .night: return L10n.text("신천·수성못 야간 추격", "Sincheon · Suseong Lake Night Chase", in: lang)
        case .citywide: return L10n.text("대구 광역 100역 전면전", "Daegu · 100-Station Showdown", in: lang)
        case .lastTrain: return L10n.text("동대구역 막차 탈출 저지 작전", "Dongdaegu · Stop the Last Train Escape", in: lang)
        case .case0Tutorial:
            return L10n.text("반월당 첫 추격 (약 60초 입문)", "Banwoldang First Chase (~60s Intro)", in: lang)
        case .classicDaegu4D:
            return L10n.text("클래식 대구 · 신천 막차 사건", "Classic Daegu · Midnight Express", in: lang)
        case .classicDaegu5D:
            return L10n.text("광역 대포위 · 5형사 총력전", "Metro Dragnet · 5-Detective Full Scale", in: lang)
        case .classicPatrol2P:
            return L10n.text("심야 순찰대 · 2인 공식 규칙(솔로)", "Night Patrol · 2P Official Rules (Solo)", in: lang)
        case .experimentalCustom:
            return L10n.text("대구 지형 실험전 · 앞산/팔공산", "Daegu Terrain Lab · Mountains & Alleys", in: lang)
        }
    }

    public func summary(in lang: BOKKILanguage) -> String {
        switch self {
        case .downtown, .night:
            return L10n.text("탐문은 두 정거장 이내를 확인하고 검문은 두 턴 동안 통과를 알립니다. 각 2회.",
                             "Canvass within two hops or set a two-turn checkpoint. Two uses each.", in: lang)
        case .citywide: return GameScenario.classicDaegu4D.summary(in: lang)
        case .lastTrain:
            return L10n.text("탐문·검문 각 2회. 12턴부터 동대구역과 서대구역 막차 탈출구를 봉쇄하세요.",
                             "Two canvasses and two checkpoints. Guard Dongdaegu and Seodaegu from turn 12.", in: lang)
        case .case0Tutorial:
            return L10n.text(
                "12개 도심 역 · 6슬롯 · 김 반장의 단계별 코칭으로 공개 단서 소거와 첫 검거를 체험합니다.",
                "12 central stations · 6 slots · Guided clue elimination & first arrest with Inspector Kim.",
                in: lang
            )
        case .classicDaegu4D:
            return L10n.text(
                "대구 100역 정규 표준전. 4형사가 24슬롯 안에 괴도 K를 포위 검거합니다 (3·8·13·18·24턴 목격).",
                "Standard 100-station Daegu chase. 4 Detectives vs Phantom K across 24 slots (reveals 3·8·13·18·24).",
                in: lang
            )
        case .classicDaegu5D:
            return L10n.text(
                "5형사가 총동원되는 풀 스케일 추격전. 괴도 K는 암행 패스 5장으로 포위망을 돌파합니다.",
                "Full-scale 5-Detective encirclement. Phantom K counters with 5 Shadow Passes.",
                in: lang
            )
        case .classicPatrol2P:
            return L10n.text(
                "로컬 AI 상대 2인 공식 편성: 3형사 + 2순찰대(지상 택시·버스 무한, 지하철 제한, K 미지급).",
                "Solo vs AI with official 2P squad: 3 Detectives + 2 Patrols (unlimited Taxi/Bus, no Subway, non-transfer).",
                in: lang
            )
        case .experimentalCustom:
            return L10n.text(
                "terrain-v4 실험 전용(앞산/팔공산 케이블카 · 골목 · 야시장 · 동성로 조우). 밸런스 미확정·전적 미기록.",
                "Experimental terrain-v4 (mountains, cable cars, alleys, night market, encounters). Unranked lab.",
                in: lang
            )
        }
    }

    public func specLine(in lang: BOKKILanguage) -> String {
        switch self {
        case .downtown, .night, .citywide, .lastTrain:
            let st = stage!
            return L10n.text("\(st.stations)역 · \(st.slots)턴 · \(st.detectives)형사",
                             "\(st.stations) Stn · \(st.slots)T · \(st.detectives)D", in: lang)
        case .case0Tutorial:
            return L10n.text("12역 · 6턴 · 연습", "12 Stn · 6T · Practice", in: lang)
        case .classicDaegu4D:
            return L10n.text("100역 · 24턴 · 4형사", "100 Stn · 24T · 4D", in: lang)
        case .classicDaegu5D:
            return L10n.text("100역 · 24턴 · 5형사", "100 Stn · 24T · 5D", in: lang)
        case .classicPatrol2P:
            return L10n.text("100역 · 24턴 · 3D+2P", "100 Stn · 24T · 3D+2P", in: lang)
        case .experimentalCustom:
            return L10n.text("112역 · 24턴 · 실험", "112 Stn · 24T · Lab", in: lang)
        }
    }
}

/// P0-1 & P0-C Snapshot pinning popup/inline pickers to the exact match, board scope, revision, unit, input mode, and Phantom K toggles!
public struct InteractionSnapshot: Equatable, Sendable {
    public let matchId: String
    public let isMicro: Bool
    public let revision: UInt64
    public let unitIndex: Int?
    public let sketchMode: SketchMark?
    public let phantomShadowPass: Bool
    public let phantomExpress2X: Bool
}

public struct StationMoveChoice: Identifiable, Equatable {
    public let id: String
    public let targetNodeId: Int
    public let transport: TransportType
    public let policeCommand: PoliceMoveCommand?
    public let phantomCommand: MrXMoveCommand?
    public let triggersBusTransferWarning: Bool
    public let triggersLowSubwayWarning: Bool
}

public struct HubLoupeCandidate: Identifiable, Equatable {
    public let id: Int
    public let node: StationNode
    public let isLegalDestination: Bool
    public let isRecommended: Bool
}

@Observable
@MainActor
public final class GameSessionViewModel {
    // MARK: - Navigation & Global Preferences
    public var route: ActiveRoute = .home
    public var language: BOKKILanguage = .systemDefault
    public var showAudioSheet: Bool = false
    public var showHowToPlay: Bool = false
    public var suppressAutoHowToPlay: Bool = false

    public func openHowToPlay() {
        showHowToPlay = true
        BOKKIAudioEngine.shared.playSFX(.uiClick)
    }

    public func markHowToPlaySeen() {
        UserDefaults.standard.set(true, forKey: "bokki_seen_howto_v1")
        showHowToPlay = false
    }

    // U8: 4-Mode LUT + Colorblind-Safe Priority Lock
    public var selectedLUT: PixelNoirPalette.LUTMode = .midnightRain
    public var colorblindSafeLocked: Bool = false

    // MARK: - Scenario & Operation Selections
    public var selectedScenario: GameScenario = .classicDaegu4D
    public var humanSide: HumanSide = .detectives
    public var difficulty: DifficultyLevel = .inspector
    public var squadPreset: SquadPreset = .fourDetectives
    public var turnOrder: DetectiveTurnOrder = DifficultyUIAssists.preset(for: .inspector).defaultTurnOrder
    public var enableExperimentalCustom: Bool = false

    // MARK: - Active Match State
    public var isTutorial: Bool = false
    public var isExperimentalCustomMatch: Bool = false
    public var graph: CityGraph
    public var fastGraph: FastCityGraph
    public var state: FullGameState
    public var belief: BeliefSnapshot
    public var matchRevision: UInt64 = 0
    struct FieldReport: Identifiable {
        let id = UUID()
        let station: Int
        let pawn: String?
        let text: String
        let dramatic: Bool
        let created = ProcessInfo.processInfo.systemUptime
    }
    private(set) var fieldReports: [FieldReport] = []
    private var handoffReports: [FieldReport] = []

    private func report(_ text: String, at station: Int, pawn: String? = nil, dramatic: Bool = false) {
        let item = FieldReport(station: station, pawn: pawn, text: text, dramatic: dramatic)
        if route == .cafeTable, let session = tableSession, !session.state.pub.isFinished,
           case .maskedHandoff = session.curtain {
            handoffReports.append(item)
        } else {
            fieldReports = Array(fieldReports.suffix(3)) + [item]
        }
    }

    private func reportChanges(from old: PublicGameState, to pub: PublicGameState) {
        func tr(_ ko: String, _ en: String) -> String { L10n.text(ko, en, in: language) }
        func station(_ id: Int) -> String { graph.nodesById[id]?.displayName(in: language) ?? "#\(id)" }
        for (before, unit) in zip(old.policeUnits, pub.policeUnits) where before.node != unit.node {
            let name = DetectivePersona.member(unit.id, language).name
            let place = station(unit.node)
            let line = graph.nodesById[unit.node]?.metroLines.first
            let task = line.map { tr("\($0.dropFirst())호선 경계 중", "guarding Line \($0.dropFirst())") }
                ?? tr("주변 확인 중", "checking the area")
            report(name + " · " + tr("\(place) 도착! \(task)", "At \(place), \(task)"), at: unit.node, pawn: unit.id)
        }
        if pub.travelLog.count > old.travelLog.count, let entry = pub.travelLog.last {
            if let chief = pub.policeUnits.first {
                for clue in FieldCoach.firstClues(in: pub.travelLog, language: language) {
                    report(clue, at: chief.node, pawn: chief.id)
                }
            }
            if let node = entry.revealedNode {
                let alarm = pub.investigation?.radioLog.last == .alarm(slot: entry.slot, node: node)
                report(alarm ? tr("🚨 검문 경보! 괴도 K 포착!", "🚨 Checkpoint! K spotted!")
                             : tr("후후, 벌써 따라온 건가?", "Caught my shadow? Try catching me!"),
                       at: node, dramatic: true)
            }
        }
        if let rules = pub.investigation, rules.radioLog.count > (old.investigation?.radioLog.count ?? 0),
           let event = rules.radioLog.last {
            switch event {
            case let .canvass(_, origin, hit):
                report(hit ? tr("🔍 두 정거장 안에 흔적 포착!", "🔍 Traces within two hops!")
                           : tr("🔍 주변 이상 무!", "🔍 Clear within two hops!"),
                       at: origin, pawn: pub.policeUnits.first { $0.node == origin }?.id)
            case let .checkpoint(_, origin):
                report(tr("🛡️ \(station(origin)) 검문소 설치 완료!", "🛡️ Checkpoint set at \(station(origin))!"),
                       at: origin, pawn: pub.policeUnits.first { $0.node == origin }?.id)
            case .alarm: break
            }
        }
    }

    // MARK: - Interactive Deduction Tools
    public var userRadarEnabled: Bool = true
    public var sketchMode: SketchMark? = nil
    public var sketchMarks: [Int: SketchMark] = [:]
    public var selectedUnitIndex: Int = 0

    // PT-01 & P0-C: Phantom K Shadow Pass & Express 2X controls (auto-invalidate open pickers on toggle!)
    public var phantomUseShadowPass: Bool = false {
        didSet {
            if oldValue != phantomUseShadowPass {
                dismissTransientPickers()
            }
        }
    }
    public var phantomUseExpress2X: Bool = false {
        didSet {
            if oldValue != phantomUseExpress2X {
                dismissTransientPickers()
            }
        }
    }

    // P0-1 Snapshot-Guarded Inline Ring Picker / Transport Sheet / Hub Loupe / Accessible Move List
    public var activePickerSnapshot: InteractionSnapshot? = nil
    public var pendingTransportChoices: [StationMoveChoice] = []
    public var inlinePickerScreenPoint: CGPoint? = nil
    public var showInlineRingPicker: Bool = false
    public var showTransportSheet: Bool = false
    public var hubLoupeCandidates: [HubLoupeCandidate] = []
    public var showHubLoupe: Bool = false
    public var showAccessibleMoveList: Bool = false

    // Camera Focus, Board Fit, Red Sighting Ping & Cross-Rotation Bookmark (P0-01 + P1-04)
    public struct MapCameraBookmark: Equatable, Sendable {
        public var graphKey: String
        public var centerX: Double
        public var centerY: Double
        public var relativeZoom: Double
    }
    public var savedMapCamera: MapCameraBookmark? = nil
    public var focusRequestNodeId: Int? = nil
    public var focusRequestNonce: Int = 0
    public var fitCameraNonce: Int = 0
    public var immediateBoardResetNonce: Int = 0
    public var pingNodeId: Int? = nil
    public var pingNonce: Int = 0

    public func requestFitBoardToView() {
        savedMapCamera = nil
        fitCameraNonce += 1
        BOKKIAudioEngine.shared.playSFX(.uiClick)
    }

    public func recordMapCameraBookmark(graphKey: String, centerX: Double, centerY: Double, relativeZoom: Double) {
        // P0-01: NEVER persist a camera bookmark during Cafe Table Pass-and-Play!
        guard route == .match else { return }
        savedMapCamera = MapCameraBookmark(graphKey: graphKey, centerX: centerX, centerY: centerY, relativeZoom: relativeZoom)
    }

    /// P0-01: Immediately strips all secret camera focus, pending pings, and bookmarks and forces the SpriteKit scene back to full public overview!
    public func resetTableCameraToPublicOverview() {
        focusRequestNodeId = nil
        pingNodeId = nil
        savedMapCamera = nil
        immediateBoardResetNonce += 1
    }

    // AI Turn Processing & Dynamic Localized Banner
    public var isAIThinking: Bool = false
    public var aiHasStalled: Bool = false
    public var statusEvent: StatusBannerEvent? = nil
    public var startFailureMessage: String? = nil
    public var tutorialCoach: TutorialCoachPrompt? = nil

    // Post-Game Full Replay Scrubber (`0 = T0 initial`, `1...N = frames[i-1]`) & Detailed Review (Handoff #06)
    public var replayFrames: [FullPathReplayFrame] = []
    public var isReplayMode: Bool = false
    public var replayStep: Int = 0
    public var showExpandedReview: Bool = false
    public var seedVerified: Bool = false
    public var nearMisses: [NearMissMoment] = []
    public var matchReview: MatchReviewSummary? = nil
    public var isComputingReview: Bool = false

    // U1 Local Save / Resume & Career Stats (Codex LocalMatchStore — P0-B zero silent failures!)
    public var activeSavedMatch: LocalMatchSave? = nil
    public var saveLoadError: String? = nil
    public var persistenceErrorMessage: String? = nil
    public var careerStatsByScenario: [GameScenario: CareerStats] = [:]
    public var showOverwriteConfirm: Bool = false
    private var pendingOverwriteAction: (() -> Void)? = nil
    private var pendingFailedSave: (save: LocalMatchSave, replacing: String?)? = nil
    private var pendingFailedFinish: LocalMatchSave? = nil
    private var isFinishPersistInFlight: Bool = false
    private var pendingFailedDiscardId: String? = nil
    private var userOverrodeTurnOrder: Bool = false
    public var canRetryPersistence: Bool {
        pendingFailedSave != nil || pendingFailedFinish != nil || pendingFailedDiscardId != nil
    }
    public var hasPendingFailedFinish: Bool {
        pendingFailedFinish != nil || isFinishPersistInFlight
    }

    // Phase 1b: Cafe Table Local 2~6P Pass-and-Play & Apple Watch Companion Bridge
    public var tableSession: LocalTableSession? = nil
    public var tablePlayerCount: Int = 2
    public var tableSeatNames: [String] = ["괴도 K", "수사대 1", "수사대 2", "수사대 3", "수사대 4", "수사대 5"]
    public var showCafeTableSetup: Bool = false
    public var watchRoleBinding: WatchRole = .phantom
    private var watchGate = WatchCommandGate()

    // Audio Mix Settings
    public var audioSettings: AudioMixSettings = BOKKIAudioEngine.shared.settings {
        didSet {
            BOKKIAudioEngine.shared.settings = audioSettings
        }
    }

    private let matchStore: LocalMatchStore
    private var currentJournal: MatchJournal? = nil
    private var activeSaveMatchIdOnDisk: String? = nil
    private var lastPersistenceTask: Task<Void, Never>? = nil
    private var didFinishPersistForMatchId: String? = nil
    private var aiTask: Task<Void, Never>? = nil
    private var aiRNG = SeededGenerator(seed: GameConfig.randomOperationalSeed())
    private var cachedDaeguGraph: CityGraph? = nil
    private var cachedDaeguFastGraph: FastCityGraph? = nil

    // MARK: - Initialization

    public init(storeDirectory: URL? = nil) {
        let baseDir = storeDirectory ?? (
            FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
                .appendingPathComponent("BOKKITrain", isDirectory: true)
            ?? FileManager.default.temporaryDirectory.appendingPathComponent("BOKKITrain", isDirectory: true)
        )
        self.matchStore = LocalMatchStore(directory: baseDir)

        let lightGraph = Case0TutorialScenario.makeGraph()
        self.graph = lightGraph
        self.fastGraph = FastCityGraph(graph: lightGraph)
        let initial = Case0TutorialScenario.makeInitialState(graph: lightGraph)
        self.state = initial
        self.belief = DeductionEngine.computeBelief(graph: lightGraph, publicState: initial.pub)

        Task.detached(priority: .userInitiated) {
            guard let bundled = try? CityGraph.loadBundledDaegu() else { return }
            let fast = FastCityGraph(graph: bundled)
            await MainActor.run { [weak self] in
                self?.cachedDaeguGraph = bundled
                self?.cachedDaeguFastGraph = fast
            }
        }

        Task { @MainActor [weak self] in
            await self?.reloadStoreSnapshot()
        }

        WatchSessionBridge.shared.onCommandEnvelopeReceived = { [weak self] envelope in
            guard let self else {
                return WatchCommandAck(accepted: false, reasonKo: "호스트 세션 종료됨", reasonEn: "Host session closed")
            }
            return self.handleIncomingWatchCommand(envelope)
        }
    }

    // MARK: - Effective LUT & Difficulty UI Assists (U2 & U8 Strict Policy!)

    public var activeAssists: DifficultyUIAssists {
        if isTutorial {
            return DifficultyUIAssists.preset(for: .rookie)
        }
        return DifficultyUIAssists.preset(for: difficulty)
    }

    public var isRadarAllowedByDifficulty: Bool {
        isTutorial || activeAssists.radar != .off
    }

    public var effectiveRadarMode: RadarAssistMode {
        guard humanSide == .detectives, !isInMicroEncounter, !isMatchFinished, isRadarAllowedByDifficulty, userRadarEnabled else {
            return .off
        }
        return activeAssists.radar
    }

    public var shouldShowCandidateCountHUD: Bool {
        effectiveRadarMode != .off
    }

    public var shouldShowEntropyHUD: Bool {
        effectiveRadarMode == .fullWithHeatmap
    }

    /// P1-3: Explicit Wallet HUD policy helpers covering all 4 WalletHUDMode tiers (including Lv.5~6 tabletopRawLogOnly!).
    public var shouldShowBusTransferWarning: Bool {
        activeAssists.walletHUD == .fullTransferWarnings
    }

    public var shouldShowSubwayWarning: Bool {
        activeAssists.walletHUD == .fullTransferWarnings || activeAssists.walletHUD == .subwayWarningOnly
    }

    public var shouldShowPhantomLiveWallet: Bool {
        activeAssists.walletHUD != .tabletopRawLogOnly
    }

    public var isViewingPastReplayFrame: Bool {
        isReplayMode && replayStep < replayFrames.count
    }

    /// P1-3 / U2: Apply default turn order when difficulty changes ONLY if user has not manually overridden turn order!
    public func selectDifficulty(_ level: DifficultyLevel) {
        difficulty = level
        if !userOverrodeTurnOrder {
            turnOrder = DifficultyUIAssists.preset(for: level).defaultTurnOrder
        }
        BOKKIAudioEngine.shared.playSFX(.uiClick)
    }

    public func selectTurnOrder(_ order: DetectiveTurnOrder) {
        turnOrder = order
        userOverrodeTurnOrder = true
    }

    public var effectiveLUT: PixelNoirPalette.LUTMode {
        if colorblindSafeLocked { return .colorblindSafe }
        if selectedLUT != .midnightRain { return selectedLUT }
        if !isMatchFinished {
            if activeBoardState.pub.lastRevealedSlot == activeBoardState.pub.slot && activeBoardState.pub.slot > 0 {
                return .crimsonReveal
            }
            if activeBoardState.pub.slot >= max(1, activeBoardState.pub.maxSlots - 5) {
                return .finalFiveTurns
            }
        }
        return .midnightRain
    }

    public var resolvedPalette: NoirResolvedPalette {
        NoirResolvedPalette.palette(for: effectiveLUT)
    }

    public var statusBannerText: String? {
        statusEvent.map { L10n.renderBanner($0, in: language) }
    }

    // MARK: - Navigation & Scenario Selection

    public func openScenarioSelect() {
        cancelAI()
        dismissTransientPickers()
        startFailureMessage = nil
        BOKKIAudioEngine.shared.playSFX(.uiClick)
        route = .scenarioSelect
        Task { @MainActor [weak self] in
            await self?.refreshCareerStats()
        }
    }

    public func selectScenario(_ scenario: GameScenario) {
        selectedScenario = scenario
        startFailureMessage = nil
        switch scenario {
        case .case0Tutorial, .downtown, .night, .citywide, .lastTrain:
            enableExperimentalCustom = false
            humanSide = .detectives
        case .classicDaegu4D:
            enableExperimentalCustom = false
            squadPreset = .fourDetectives
        case .classicDaegu5D:
            enableExperimentalCustom = false
            squadPreset = .fiveDetectives
        case .classicPatrol2P:
            enableExperimentalCustom = false
            squadPreset = .twoPlayerPatrol
        case .experimentalCustom:
            enableExperimentalCustom = true
            squadPreset = .fourDetectives
        }
        BOKKIAudioEngine.shared.playSFX(.uiClick)
    }

    /// Prompts user before overwriting an existing saved live match (CASE 00 Tutorial NEVER prompts or overwrites!).
    public func requestStartSelectedScenario() {
        selectScenario(selectedScenario)
        if let stage = selectedScenario.stage {
            startCampaign(stage)
            return
        }
        if let activeId = activeSavedMatch?.state.pub.matchId {
            pendingOverwriteAction = { [weak self] in
                self?.startClassicOrExperimentalMatch(replacingConfirmedMatchID: activeId)
            }
            showOverwriteConfirm = true
        } else {
            startClassicOrExperimentalMatch(replacingConfirmedMatchID: nil)
        }
    }

    public func requestQuickStartClassic() {
        if let activeId = activeSavedMatch?.state.pub.matchId {
            pendingOverwriteAction = { [weak self] in
                self?.selectScenario(.classicDaegu4D)
                self?.startClassicOrExperimentalMatch(replacingConfirmedMatchID: activeId)
            }
            showOverwriteConfirm = true
        } else {
            quickStartClassic()
        }
    }

    /// P0-A: Guarded jump from Case 0 Tutorial to CASE 01 Classic Daegu — NEVER silently replaces an active saved match!
    public func requestTransitionFromTutorialToClassicCase01() {
        if let activeId = activeSavedMatch?.state.pub.matchId {
            pendingOverwriteAction = { [weak self] in
                self?.transitionFromTutorialToClassicCase01(replacingConfirmedMatchID: activeId)
            }
            showOverwriteConfirm = true
        } else {
            transitionFromTutorialToClassicCase01(replacingConfirmedMatchID: nil)
        }
    }

    /// P0-2 & P0-B: Transactional rematch — blocks starting a new match if an unrecorded finished match failed to persist!
    public func startRematch(swappingSide: Bool = false) {
        if let stage = selectedScenario.stage {
            startCampaign(stage)
            return
        }
        if pendingFailedFinish != nil || isFinishPersistInFlight {
            persistenceErrorMessage = L10n.text(
                "완료된 대국의 전적 기록을 저장 중이거나 실패했습니다. 저장 완료 후 재대결해 주세요.",
                "Finished match stats are saving or failed. Wait or tap Retry before starting a rematch.",
                in: language
            )
            return
        }
        let targetSide: HumanSide = swappingSide ? (humanSide == .detectives ? .phantom : .detectives) : humanSide
        let activeId = activeSavedMatch?.state.pub.matchId
        startClassicOrExperimentalMatch(replacingConfirmedMatchID: activeId, overrideSide: targetSide)
    }

    public func confirmOverwriteAndStart() {
        let action = pendingOverwriteAction
        pendingOverwriteAction = nil
        showOverwriteConfirm = false
        action?()
    }

    public func cancelOverwritePrompt() {
        pendingOverwriteAction = nil
        showOverwriteConfirm = false
    }

    public func startSelectedScenario() {
        selectScenario(selectedScenario)
        if let stage = selectedScenario.stage {
            startCampaign(stage)
        } else {
            startClassicOrExperimentalMatch(replacingConfirmedMatchID: activeSavedMatch?.state.pub.matchId)
        }
    }

    public func quickStartClassic() {
        selectScenario(.classicDaegu4D)
        startClassicOrExperimentalMatch(replacingConfirmedMatchID: activeSavedMatch?.state.pub.matchId)
    }

    /// P1-5: Clean explicit jump from Case 0 Tutorial directly to CASE 01 Classic Daegu (never inherits LAB flags!).
    public func transitionFromTutorialToClassicCase01(replacingConfirmedMatchID: String? = nil) {
        selectedScenario = .classicDaegu4D
        enableExperimentalCustom = false
        squadPreset = .fourDetectives
        startClassicOrExperimentalMatch(replacingConfirmedMatchID: replacingConfirmedMatchID, overrideSide: .detectives)
    }

    public func returnToHome() {
        cancelAI()
        dismissTransientPickers()
        tableRemaskImmediately()
        route = .home
        BOKKIAudioEngine.shared.setTensionActive(false)
        BOKKIAudioEngine.shared.playBGM(.noirTitle)
        Task { @MainActor [weak self] in
            await self?.reloadStoreSnapshot()
        }
    }

    // MARK: - Phase 1b: Cafe Table Local 2~6P Pass-and-Play & Apple Watch Companion

    public func openCafeTableSetup() {
        cancelAI()
        dismissTransientPickers()
        showCafeTableSetup = true
        BOKKIAudioEngine.shared.playSFX(.uiClick)
    }

    public func startCafeTableSession() {
        cancelAI()
        dismissTransientPickers()
        startFailureMessage = nil

        let baseGraph: CityGraph
        if let cached = cachedDaeguGraph {
            baseGraph = cached
        } else if let loaded = try? CityGraph.loadBundledDaegu() {
            cachedDaeguGraph = loaded
            baseGraph = loaded
        } else {
            startFailureMessage = L10n.renderBanner(.startFailed, in: language)
            return
        }

        let names = Array(tableSeatNames.prefix(tablePlayerCount))
        guard let session = try? LocalTableSession.create(
            graph: baseGraph,
            playerCount: tablePlayerCount,
            seatNames: names,
            turnOrder: turnOrder,
            seed: GameConfig.randomOperationalSeed()
        ) else {
            startFailureMessage = L10n.renderBanner(.startFailed, in: language)
            return
        }

        isTutorial = false
        isExperimentalCustomMatch = false
        // P1-01: Strictly isolate Cafe Table from any prior Solo journal or active disk save!
        currentJournal = nil
        activeSaveMatchIdOnDisk = nil
        didFinishPersistForMatchId = nil
        tableSession = session
        watchGate = WatchCommandGate()
        loadBoard(graph: baseGraph, prebuiltFast: cachedDaeguFastGraph, state: session.state, radarDefault: false)
        route = .cafeTable
        resetTableCameraToPublicOverview()
        BOKKIAudioEngine.shared.playBGM(.noirMain)
        broadcastWatchSnapshot()
    }

    public func exitCafeTableToHome() {
        tableRemaskImmediately()
        resetTableCameraToPublicOverview()
        tableSession = nil
        currentJournal = nil
        returnToHome()
    }

    private func monotonicNowMs() -> Int64 {
        Int64(ProcessInfo.processInfo.systemUptime * 1000.0)
    }

    public func tableBeginPeek(seatId: String) {
        guard var session = tableSession else { return }
        try? session.beginPeek(seatId: seatId, nowMs: monotonicNowMs())
        tableSession = session
    }

    public func tableCompletePeek(seatId: String) {
        guard var session = tableSession else { return }
        if (try? session.completePeek(seatId: seatId, nowMs: monotonicNowMs())) != nil {
            tableSession = session
            // Start the reading interval only after the opaque curtain lifts.
            for item in handoffReports {
                report(item.text, at: item.station, pawn: item.pawn, dramatic: item.dramatic)
            }
            handoffReports.removeAll()
            triggerHaptic(.medium)
            BOKKIAudioEngine.shared.playSFX(.uiClick)
            if let kNode = session.visibleProjection().phantomCurrentNode {
                focusOnStation(kNode, withPing: false)
            }
        }
    }

    public func tableRemaskImmediately() {
        // Guard tableSession BEFORE touching camera bookmark so backgrounding during Solo NEVER clears Solo's saved camera!
        guard var session = tableSession else { return }
        // P0-01: Always clear secret camera position/zoom/focus BEFORE & ON remask!
        resetTableCameraToPublicOverview()
        session.remaskImmediately()
        tableSession = session
    }

    public func tableToggleActiveSeatRotation() {
        guard var session = tableSession, let seat = session.activeSeat() else { return }
        session.toggleSeatRotation(seatId: seat.id)
        tableSession = session
        BOKKIAudioEngine.shared.playSFX(.uiClick)
    }

    public func tableActiveDetectiveUnitIndex() -> Int? {
        guard let session = tableSession, let seat = session.activeSeat(),
              case .detectiveSquad(let units) = seat.role else { return nil }
        switch session.state.pub.phase {
        case .policeTurn(let idx):
            return units.contains(idx) ? idx : nil
        case .policeFlexibleTurn(let remaining):
            let movable = Classic1983RuleSet.movablePoliceUnitIndices(graph: graph, state: session.state.pub)
                .filter { remaining.contains($0) && units.contains($0) }
            return movable.first
        default:
            return nil
        }
    }

    public func tableLegalMoveChoices() -> [StationMoveChoice] {
        guard let session = tableSession, let seat = session.activeSeat(),
              session.curtain == .revealed(seatId: seat.id) else { return [] }
        switch seat.role {
        case .phantom:
            let moves = Classic1983RuleSet.legalMrXMoves(graph: graph, state: session.state)
            return moves.sorted { a, b in
                if a.toNode != b.toNode { return a.toNode < b.toNode }
                return transportSortRank(a.actualTransport) < transportSortRank(b.actualTransport)
            }.map { cmd in
                StationMoveChoice(
                    id: "tk_\(cmd.toNode)_\(cmd.actualTransport.rawValue)_\(cmd.useBlackTicket)_\(cmd.activateDoubleMove)",
                    targetNodeId: cmd.toNode,
                    transport: cmd.actualTransport,
                    policeCommand: nil,
                    phantomCommand: cmd,
                    triggersBusTransferWarning: false,
                    triggersLowSubwayWarning: false
                )
            }
        case .detectiveSquad:
            guard let uIdx = tableActiveDetectiveUnitIndex() else { return [] }
            let moves = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: session.state.pub, unitIndex: uIdx)
            return moves.sorted { a, b in
                if a.toNode != b.toNode { return a.toNode < b.toNode }
                return transportSortRank(a.transport) < transportSortRank(b.transport)
            }.map { cmd in
                StationMoveChoice(
                    id: "tp_\(cmd.unitIndex)_\(cmd.toNode)_\(cmd.transport.rawValue)",
                    targetNodeId: cmd.toNode,
                    transport: cmd.transport,
                    policeCommand: cmd,
                    phantomCommand: nil,
                    triggersBusTransferWarning: false,
                    triggersLowSubwayWarning: false
                )
            }
        }
    }

    public func commitTableMoveChoice(_ choice: StationMoveChoice) {
        guard var session = tableSession, let seat = session.activeSeat() else { return }
        do {
            if let cmd = choice.phantomCommand {
                try session.applyPhantomMove(graph: graph, command: cmd, seatId: seat.id, expectedSequence: session.commandSequence)
                playMoveSFX(transport: cmd.actualTransport, shadow: cmd.useBlackTicket, doubleMove: cmd.activateDoubleMove)
            } else if let cmd = choice.policeCommand {
                try session.applyPoliceMove(graph: graph, command: cmd, seatId: seat.id, expectedSequence: session.commandSequence)
                playMoveSFX(transport: cmd.transport, shadow: false, doubleMove: false)
            }
            tableSession = session
            reportChanges(from: state.pub, to: session.state.pub)
            state = session.state
            matchRevision += 1
            // P0-01: Whenever a move hands off to another seat (curtain masked), immediately reset camera to public overview!
            if case .maskedHandoff = session.curtain {
                resetTableCameraToPublicOverview()
            }
            triggerHaptic(.medium)
            refreshDerivedState()
            broadcastWatchSnapshot()
        } catch {
            statusEvent = .illegalMove
        }
    }

    public func broadcastWatchSnapshot() {
        guard route == .match || route == .cafeTable else { return }
        let seq = (route == .cafeTable) ? (tableSession?.commandSequence ?? matchRevision) : matchRevision
        let role: WatchRole = (route == .cafeTable) ? watchRoleBinding : (humanSide == .phantom ? .phantom : .detective)
        let detIdx: Int? = (route == .cafeTable) ? tableActiveDetectiveUnitIndex() : activeDetectiveUnitIndex
        let snapshot = WatchCompanionSnapshot.project(
            graph: activeBoardGraph,
            state: activeBoardState,
            for: role,
            sequence: seq,
            activeDetectiveUnitIndex: detIdx
        )
        WatchSessionBridge.shared.broadcast(snapshot: snapshot)
    }

    @discardableResult
    public func handleIncomingWatchCommand(_ envelope: WatchCommandEnvelope) -> WatchCommandAck {
        if route == .cafeTable, var session = tableSession, let seat = session.activeSeat() {
            // Handoff #07 + P0-01 + P1-03: Require real revealed seat confirmation (never backdate 400ms peek!),
            // immediately re-mask & reset camera after executing Watch move, and return honest host Ack!
            guard session.curtain == .revealed(seatId: seat.id) else {
                return WatchCommandAck(accepted: false, reasonKo: "공유 화면 커튼 해제 필요", reasonEn: "Reveal host curtain first")
            }
            let detIdx = tableActiveDetectiveUnitIndex()
            let expectedRole: WatchRole = (seat.role == .phantom) ? .phantom : .detective
            guard expectedRole == watchRoleBinding else {
                return WatchCommandAck(accepted: false, reasonKo: "Watch 역할 차례가 아닙니다", reasonEn: "Not Watch role's turn")
            }
            guard (try? watchGate.validate(envelope, expectedMatchId: session.state.pub.matchId, expectedSequence: session.commandSequence, expectedRole: expectedRole, activeDetectiveUnitIndex: detIdx)) != nil else {
                return WatchCommandAck(accepted: false, reasonKo: "차례 또는 시퀀스 불일치", reasonEn: "Turn or sequence mismatch")
            }
            if let cmd = envelope.phantomMove {
                if (try? session.applyPhantomMove(graph: graph, command: cmd, seatId: seat.id, expectedSequence: session.commandSequence)) != nil {
                    session.remaskImmediately()
                    resetTableCameraToPublicOverview()
                    tableSession = session
                    reportChanges(from: state.pub, to: session.state.pub)
                    state = session.state
                    matchRevision += 1
                    refreshDerivedState()
                    broadcastWatchSnapshot()
                    return WatchCommandAck(accepted: true, reasonKo: "이동 확정 · 화면 재차폐", reasonEn: "Move confirmed · Re-masked")
                }
            } else if let cmd = envelope.policeMove {
                if (try? session.applyPoliceMove(graph: graph, command: cmd, seatId: seat.id, expectedSequence: session.commandSequence)) != nil {
                    session.remaskImmediately()
                    resetTableCameraToPublicOverview()
                    tableSession = session
                    reportChanges(from: state.pub, to: session.state.pub)
                    state = session.state
                    matchRevision += 1
                    refreshDerivedState()
                    broadcastWatchSnapshot()
                    return WatchCommandAck(accepted: true, reasonKo: "이동 확정 · 화면 재차폐", reasonEn: "Move confirmed · Re-masked")
                }
            }
            return WatchCommandAck(accepted: false, reasonKo: "허용되지 않는 이동입니다", reasonEn: "Illegal move")
        } else if route == .match && isHumanTurn {
            let expectedRole: WatchRole = (humanSide == .phantom) ? .phantom : .detective
            guard (try? watchGate.validate(envelope, expectedMatchId: state.pub.matchId, expectedSequence: matchRevision, expectedRole: expectedRole, activeDetectiveUnitIndex: activeDetectiveUnitIndex)) != nil else {
                return WatchCommandAck(accepted: false, reasonKo: "차례 또는 시퀀스 불일치", reasonEn: "Turn or sequence mismatch")
            }
            let revBefore = matchRevision
            if let cmd = envelope.phantomMove {
                let ch = StationMoveChoice(id: "wk", targetNodeId: cmd.toNode, transport: cmd.actualTransport, policeCommand: nil, phantomCommand: cmd, triggersBusTransferWarning: false, triggersLowSubwayWarning: false)
                commitChoice(ch, expectedSnapshot: currentSnapshot)
            } else if let cmd = envelope.policeMove {
                let ch = StationMoveChoice(id: "wp", targetNodeId: cmd.toNode, transport: cmd.transport, policeCommand: cmd, phantomCommand: nil, triggersBusTransferWarning: false, triggersLowSubwayWarning: false)
                commitChoice(ch, expectedSnapshot: currentSnapshot)
            }
            if matchRevision != revBefore {
                return WatchCommandAck(accepted: true, reasonKo: "이동 확정 완료", reasonEn: "Move confirmed")
            }
            return WatchCommandAck(accepted: false, reasonKo: "허용되지 않는 이동입니다", reasonEn: "Illegal move")
        }
        return WatchCommandAck(accepted: false, reasonKo: "현재 입력 가능한 차례가 아닙니다", reasonEn: "No active turn on host")
    }

    // MARK: - LocalMatchStore Persistence, Resume & Career Stats (Handoff #06)

    public func reloadStoreSnapshot() async {
        await lastPersistenceTask?.value
        do {
            let active = try await matchStore.loadActive()
            activeSavedMatch = active
            activeSaveMatchIdOnDisk = active?.state.pub.matchId
            saveLoadError = nil
        } catch {
            activeSavedMatch = nil
            saveLoadError = describeStoreError(error)
        }
        await refreshCareerStats()
    }

    public func refreshCareerStats() async {
        var next: [GameScenario: CareerStats] = [:]
        let cases: [GameScenario] = [.classicDaegu4D, .classicDaegu5D, .classicPatrol2P]
        for sc in cases {
            guard let sKey = try? sc.soloCase?.standingsKey(turnOrder: turnOrder) else { continue }
            let key = CareerKey(standingsKey: sKey, side: humanSide.soloSide, difficultyRaw: difficulty.rawValue)
            if let st = try? await matchStore.stats(for: key) {
                next[sc] = st
            }
        }
        careerStatsByScenario = next
    }

    public func resumeActiveSavedMatch() {
        guard let save = activeSavedMatch else { return }
        cancelAI()
        dismissTransientPickers()
        startFailureMessage = nil

        let baseGraph: CityGraph
        if let cached = cachedDaeguGraph {
            baseGraph = cached
        } else if let loaded = try? CityGraph.loadBundledDaegu() {
            cachedDaeguGraph = loaded
            baseGraph = loaded
        } else {
            startFailureMessage = L10n.renderBanner(.startFailed, in: language)
            return
        }

        let builtGraph: CityGraph
        if save.scenario == .lab {
            guard let trial = save.state.pub.terrain, let customG = try? trial.graph(from: baseGraph) else {
                startFailureMessage = L10n.renderBanner(.startFailed, in: language)
                return
            }
            builtGraph = customG
        } else {
            builtGraph = baseGraph
        }

        guard builtGraph.pack.version == save.cityPackVersion else {
            saveLoadError = describeStoreError(LocalMatchError.cityMismatch)
            return
        }

        let scenario = GameScenario(soloCase: save.scenario)
        selectedScenario = scenario
        humanSide = HumanSide(soloSide: save.side)
        difficulty = DifficultyLevel(rawValue: save.difficultyRaw) ?? .inspector
        turnOrder = save.state.pub.turnOrder
        switch save.scenario {
        case .classic4D: squadPreset = .fourDetectives; enableExperimentalCustom = false
        case .classic5D: squadPreset = .fiveDetectives; enableExperimentalCustom = false
        case .patrol: squadPreset = .twoPlayerPatrol; enableExperimentalCustom = false
        case .lab: squadPreset = .fourDetectives; enableExperimentalCustom = true
        case .tutorial: squadPreset = .fourDetectives; enableExperimentalCustom = false
        }

        isTutorial = false
        isExperimentalCustomMatch = (save.scenario == .lab)
        aiRNG = SeededGenerator(restoringState: save.aiRNGState)
        currentJournal = save.journal
        activeSaveMatchIdOnDisk = save.state.pub.matchId
        didFinishPersistForMatchId = nil

        let assists = DifficultyUIAssists.preset(for: difficulty)
        let defaultRadar = (humanSide == .detectives) && (assists.radar != .off)
        let reuseFast = (!isExperimentalCustomMatch && builtGraph.pack.cityId == "kr-daegu") ? cachedDaeguFastGraph : nil
        loadBoard(graph: builtGraph, prebuiltFast: reuseFast, state: save.state, radarDefault: defaultRadar, initialRevision: save.revision)

        BOKKIAudioEngine.shared.playBGM(.noirMain)
        route = .match
        broadcastWatchSnapshot()
        statusEvent = (humanSide == .phantom && state.pub.phase == .mrXDoubleMoveSecondStep)
            ? .expressStep2Required
            : (humanSide == .phantom ? .phantomStart : .detectivesStart)

        if isMatchFinished {
            finalizeMatchIfNeeded()
        } else {
            advanceAITurnsIfNeeded()
        }
    }

    public func discardActiveSavedMatch() {
        guard let id = activeSavedMatch?.state.pub.matchId else { return }
        enqueuePersistence { [weak self, matchStore] in
            do {
                try await matchStore.discard(matchID: id)
                await MainActor.run {
                    guard let self else { return }
                    if self.activeSavedMatch?.state.pub.matchId == id {
                        self.activeSavedMatch = nil
                        self.activeSaveMatchIdOnDisk = nil
                    }
                    self.pendingFailedDiscardId = nil
                    self.persistenceErrorMessage = nil
                }
            } catch {
                await MainActor.run {
                    guard let self else { return }
                    self.pendingFailedDiscardId = id
                    self.persistenceErrorMessage = self.describeStoreError(error)
                }
            }
        }
    }

    public func flushPersistenceForBackground() {
        guard route == .match, !isTutorial, !isMatchFinished else { return }
        persistCurrentActiveMatch(replacingMatchID: nil)
    }

    public func retryFailedPersistence() {
        if let finishSave = pendingFailedFinish {
            pendingFailedFinish = nil
            persistenceErrorMessage = nil
            persistFinish(finishSave)
        } else if let failedSave = pendingFailedSave {
            pendingFailedSave = nil
            persistenceErrorMessage = nil
            persistSave(failedSave.save, replacingMatchID: failedSave.replacing)
        } else if let discardId = pendingFailedDiscardId {
            pendingFailedDiscardId = nil
            persistenceErrorMessage = nil
            enqueuePersistence { [weak self, matchStore] in
                do {
                    try await matchStore.discard(matchID: discardId)
                    await MainActor.run {
                        self?.activeSavedMatch = nil
                        self?.activeSaveMatchIdOnDisk = nil
                        self?.persistenceErrorMessage = nil
                    }
                } catch {
                    await MainActor.run {
                        self?.pendingFailedDiscardId = discardId
                        self?.persistenceErrorMessage = self?.describeStoreError(error)
                    }
                }
            }
        }
    }

    public func waitForPendingPersistence() async {
        await lastPersistenceTask?.value
    }

    private func buildLocalMatchSave() -> LocalMatchSave? {
        guard !isTutorial, let solo = selectedScenario.soloCase, let journal = currentJournal else { return nil }
        return LocalMatchSave(
            revision: matchRevision,
            savedAt: Date(),
            scenario: solo,
            side: humanSide.soloSide,
            difficultyRaw: difficulty.rawValue,
            cityPackVersion: graph.pack.version,
            aiRNGState: aiRNG.rawState,
            journal: journal,
            state: state
        )
    }

    private func persistCurrentActiveMatch(replacingMatchID: String?) {
        guard let save = buildLocalMatchSave() else { return }
        persistSave(save, replacingMatchID: replacingMatchID)
    }

    private func persistSave(_ save: LocalMatchSave, replacingMatchID: String?) {
        enqueuePersistence { [weak self, matchStore] in
            do {
                try await matchStore.saveActive(save, replacing: replacingMatchID)
                await MainActor.run {
                    guard let self else { return }
                    self.activeSavedMatch = save
                    self.activeSaveMatchIdOnDisk = save.state.pub.matchId
                    self.pendingFailedSave = nil
                    self.persistenceErrorMessage = nil
                }
            } catch {
                await MainActor.run {
                    guard let self else { return }
                    self.pendingFailedSave = (save, replacingMatchID)
                    self.persistenceErrorMessage = self.describeStoreError(error)
                }
            }
        }
    }

    private func persistFinish(_ finalSave: LocalMatchSave) {
        isFinishPersistInFlight = true
        enqueuePersistence { [weak self, matchStore] in
            do {
                _ = try await matchStore.finish(finalSave)
                await MainActor.run {
                    guard let self else { return }
                    if self.activeSavedMatch?.state.pub.matchId == finalSave.state.pub.matchId {
                        self.activeSavedMatch = nil
                        self.activeSaveMatchIdOnDisk = nil
                    }
                    self.didFinishPersistForMatchId = finalSave.state.pub.matchId
                    self.pendingFailedFinish = nil
                    self.isFinishPersistInFlight = false
                    self.persistenceErrorMessage = nil
                }
                await self?.refreshCareerStats()
            } catch {
                await MainActor.run {
                    guard let self else { return }
                    self.pendingFailedFinish = finalSave
                    self.isFinishPersistInFlight = false
                    self.persistenceErrorMessage = self.describeStoreError(error)
                }
            }
        }
    }

    private func enqueuePersistence(_ work: @escaping @Sendable () async -> Void) {
        let prev = lastPersistenceTask
        lastPersistenceTask = Task {
            await prev?.value
            await work()
        }
    }

    private func describeStoreError(_ error: Error) -> String {
        if let e = error as? LocalMatchError {
            switch e {
            case .unsupportedVersion(let v):
                return L10n.text("저장 파일 버전(v\(v))이 현재 앱보다 높습니다. 원본 파일은 보존되었습니다.", "Saved file version (v\(v)) is newer than this app. Original preserved.", in: language)
            case .incompatibleEngine:
                return L10n.text("이전 엔진 버전의 저장 데이터입니다. 원본 파일은 보존되었습니다.", "Saved file is from an incompatible engine version. Original preserved.", in: language)
            case .cityMismatch:
                return L10n.text("도시 지도 버전이 일치하지 않아 이어하기를 중단했습니다.", "City map version mismatch — resume aborted safely.", in: language)
            default:
                return L10n.text("저장 파일을 검증할 수 없습니다(\(e)). 원본 파일은 보존되었습니다.", "Saved match integrity error (\(e)). Original preserved.", in: language)
            }
        }
        return L10n.text("저장 파일을 불러오는 중 오류가 발생했습니다.", "Failed to load saved match data.", in: language)
    }

    public func toggleLanguage() {
        language = language.toggled
        BOKKIAudioEngine.shared.playSFX(.uiClick)
        refreshDerivedState()
    }

    // MARK: - Transactional Match Launchers (P0-2 Fixed!)

    public func investigate(_ action: InvestigationAction) {
        guard isHumanTurn, humanSide == .detectives, let index = activeDetectiveUnitIndex else { return }
        var updated = state
        do {
            try InvestigationRules.perform(action, unit: index, graph: graph, state: &updated)
        } catch { return }
        dismissTransientPickers()
        reportChanges(from: state.pub, to: updated.pub)
        state = updated
        matchRevision += 1
        broadcastWatchSnapshot()
        BOKKIAudioEngine.shared.playSFX(.uiClick)
    }

    private func startCampaign(_ stage: DaeguCampaignStage) {
        if stage == .tutorial { startCase0Tutorial(); return }
        guard let (board, initial) = try? stage.start() else {
            startFailureMessage = L10n.renderBanner(.startFailed, in: language)
            return
        }
        cancelAI()
        isTutorial = false
        isExperimentalCustomMatch = false
        humanSide = .detectives
        currentJournal = nil
        aiRNG = SeededGenerator(seed: GameConfig.randomOperationalSeed())
        loadBoard(graph: board, state: initial, radarDefault: activeAssists.radar != .off)
        route = .match
        statusEvent = .detectivesStart
        BOKKIAudioEngine.shared.playBGM(.noirMain)
        broadcastWatchSnapshot()
        advanceAITurnsIfNeeded()
    }

    public func startCase0Tutorial() {
        cancelAI()
        dismissTransientPickers()
        startFailureMessage = nil
        let g = Case0TutorialScenario.makeGraph()
        let initial = Case0TutorialScenario.makeInitialState(graph: g)
        selectedScenario = .case0Tutorial
        isTutorial = true
        isExperimentalCustomMatch = false
        humanSide = .detectives
        currentJournal = nil
        loadBoard(graph: g, prebuiltFast: nil, state: initial, radarDefault: true)
        BOKKIAudioEngine.shared.playBGM(.tutorialCalm)
        BOKKIAudioEngine.shared.setTensionActive(false)
        route = .match
        broadcastWatchSnapshot()
        statusEvent = .case0Start
        if !suppressAutoHowToPlay && !UserDefaults.standard.bool(forKey: "bokki_seen_howto_v1") {
            showHowToPlay = true
        }
        advanceAITurnsIfNeeded()
    }

    /// P0-2 & P0-B Transactional Builder: NEVER drops unrecorded `pendingFailedFinish` and NEVER mutates `humanSide` until validation succeeds!
    public func startClassicOrExperimentalMatch(replacingConfirmedMatchID: String? = nil, overrideSide: HumanSide? = nil) {
        if pendingFailedFinish != nil || isFinishPersistInFlight {
            persistenceErrorMessage = L10n.text(
                "완료된 대국의 전적 기록을 저장 중이거나 실패했습니다. 저장 완료 후 새 대국을 시작해 주세요.",
                "Finished match stats are saving or failed. Wait or tap Retry before starting a new match.",
                in: language
            )
            return
        }
        cancelAI()
        dismissTransientPickers()
        startFailureMessage = nil
        let targetSide = overrideSide ?? humanSide

        let baseGraph: CityGraph
        if let cached = cachedDaeguGraph {
            baseGraph = cached
        } else if let loaded = try? CityGraph.loadBundledDaegu() {
            cachedDaeguGraph = loaded
            baseGraph = loaded
        } else {
            startFailureMessage = L10n.renderBanner(.startFailed, in: language)
            statusEvent = .startFailed
            return
        }

        let seed = GameConfig.randomOperationalSeed()
        let nextRNG = SeededGenerator(seed: seed ^ 0xA5A5_1983_DEAD_BEEF)

        let builtGraph: CityGraph
        let builtConfig: GameConfig
        let builtExperimental: Bool

        if enableExperimentalCustom {
            let trial = TerrainTrial(nightStart: 13, mountainLimit: 4, iceDelay: 1, underground: .taxi, cable: .subway, exposeExpress: true)
            guard let customG = try? trial.graph(from: baseGraph) else {
                startFailureMessage = L10n.renderBanner(.startFailed, in: language)
                statusEvent = .startFailed
                return
            }
            builtGraph = customG
            builtConfig = GameConfig.daeguCustom(terrain: trial, seed: seed, order: turnOrder)
            builtExperimental = true
        } else {
            builtGraph = baseGraph
            guard let classicCfg = try? makeClassicConfig(seed: seed) else {
                startFailureMessage = L10n.renderBanner(.startFailed, in: language)
                statusEvent = .startFailed
                return
            }
            builtConfig = classicCfg
            builtExperimental = false
        }

        guard let initial = try? Classic1983RuleSet.newGame(graph: builtGraph, config: builtConfig) else {
            startFailureMessage = L10n.renderBanner(.startFailed, in: language)
            statusEvent = .startFailed
            return
        }

        // All validation passed — swap atomically!
        isTutorial = false
        isExperimentalCustomMatch = builtExperimental
        humanSide = targetSide
        aiRNG = nextRNG
        currentJournal = MatchJournal(initial: initial, actions: [])
        didFinishPersistForMatchId = nil
        pendingFailedSave = nil
        persistenceErrorMessage = nil
        let assists = DifficultyUIAssists.preset(for: difficulty)
        let defaultRadar = (targetSide == .detectives) && (assists.radar != .off)
        let reuseFast = (!builtExperimental && builtGraph.pack.cityId == "kr-daegu") ? cachedDaeguFastGraph : nil
        loadBoard(graph: builtGraph, prebuiltFast: reuseFast, state: initial, radarDefault: defaultRadar)
        persistCurrentActiveMatch(replacingMatchID: replacingConfirmedMatchID)

        BOKKIAudioEngine.shared.playBGM(.noirMain)
        BOKKIAudioEngine.shared.setTensionActive(false)
        route = .match
        broadcastWatchSnapshot()

        if targetSide == .phantom {
            focusOnStation(initial.secret.currentNode, withPing: false)
            statusEvent = .phantomStart
        } else {
            statusEvent = .detectivesStart
        }
        advanceAITurnsIfNeeded()
    }

    private func makeClassicConfig(seed: UInt64) throws -> GameConfig {
        switch squadPreset {
        case .fourDetectives:
            return GameConfig.competitiveFourDetective(turnOrder: turnOrder, seed: seed)
        case .fiveDetectives:
            return try GameConfig.officialPreset(playerCount: 6, turnOrder: turnOrder, seed: seed)
        case .twoPlayerPatrol:
            return try GameConfig.officialPreset(playerCount: 2, turnOrder: turnOrder, seed: seed)
        }
    }

    private func loadBoard(graph: CityGraph, prebuiltFast: FastCityGraph? = nil, state: FullGameState, radarDefault: Bool, initialRevision: UInt64 = 0) {
        self.graph = graph
        self.fastGraph = prebuiltFast ?? FastCityGraph(graph: graph)
        if prebuiltFast == nil && graph.pack.cityId == "kr-daegu" && !isExperimentalCustomMatch {
            self.cachedDaeguFastGraph = self.fastGraph
        }
        fieldReports.removeAll()
        handoffReports.removeAll()
        self.state = state
        self.matchRevision = initialRevision
        self.userRadarEnabled = radarDefault
        self.sketchMode = nil
        self.sketchMarks = [:]
        self.savedMapCamera = nil
        self.phantomUseShadowPass = false
        self.phantomUseExpress2X = false
        self.dismissTransientPickers()
        self.focusRequestNodeId = nil
        self.pingNodeId = nil
        self.aiHasStalled = false
        self.replayFrames = []
        self.nearMisses = []
        self.matchReview = nil
        self.isComputingReview = false
        self.isReplayMode = false
        self.replayStep = 0
        self.showExpandedReview = false
        self.seedVerified = false
        self.selectedUnitIndex = 0
        refreshDerivedState()
    }

    // MARK: - Scoped Active Board & Turn State

    public var isInMicroEncounter: Bool {
        state.encounter != nil
    }

    public var activeBoardState: FullGameState {
        Classic1983RuleSet.scopedBoard(state)
    }

    public var activeBoardGraph: CityGraph {
        if case .micro(let parent, _, _, _) = state.activeScope, let trial = state.pub.terrain {
            return trial.microGraph(zone: parent == 6 ? 0 : 1)
        }
        return graph
    }

    public var isMatchFinished: Bool {
        state.pub.isFinished && state.encounter == nil
    }

    public var isHumanTurnPhase: Bool {
        guard !isMatchFinished else { return false }
        switch activeBoardState.pub.phase {
        case .mrXTurn, .mrXDoubleMoveSecondStep:
            return humanSide == .phantom
        case .policeTurn, .policeFlexibleTurn:
            return humanSide == .detectives
        case .finished:
            return false
        }
    }

    public var isHumanTurn: Bool {
        isHumanTurnPhase && !isAIThinking && !aiHasStalled
    }

    public var currentSnapshot: InteractionSnapshot {
        InteractionSnapshot(
            matchId: state.pub.matchId,
            isMicro: isInMicroEncounter,
            revision: matchRevision,
            unitIndex: activeDetectiveUnitIndex,
            sketchMode: sketchMode,
            phantomShadowPass: phantomUseShadowPass,
            phantomExpress2X: phantomUseExpress2X
        )
    }

    /// P1-2: Unified unit tap handler explaining blocked units cleanly instead of silently failing selection.
    public func selectOrFocusPoliceUnit(_ unit: PoliceUnit) {
        let st = unitTurnStatus(for: unit.index)
        if st == .movable {
            selectedUnitIndex = unit.index
        } else if st == .blocked {
            statusEvent = .unitTemporarilyBlocked(unitId: unit.id)
        }
        focusOnStation(unit.node, withPing: false)
    }

    public var activeDetectiveUnitIndex: Int? {
        switch activeBoardState.pub.phase {
        case .policeTurn(let idx):
            return idx
        case .policeFlexibleTurn(let remaining):
            let movable = Classic1983RuleSet.movablePoliceUnitIndices(graph: activeBoardGraph, state: activeBoardState.pub)
                .filter { remaining.contains($0) }
            if movable.contains(selectedUnitIndex) { return selectedUnitIndex }
            return movable.first
        default:
            return nil
        }
    }

    public var movableFlexibleUnitIndices: [Int] {
        guard case .policeFlexibleTurn(let remaining) = activeBoardState.pub.phase else { return [] }
        return Classic1983RuleSet.movablePoliceUnitIndices(graph: activeBoardGraph, state: activeBoardState.pub)
            .filter { remaining.contains($0) }
    }

    /// P1-2: Explicit `(movable, unmoved)` counts for Free Coop HUD!
    public var flexibleTurnCounts: (movable: Int, unmoved: Int)? {
        guard case .policeFlexibleTurn(let remaining) = activeBoardState.pub.phase else { return nil }
        let movable = movableFlexibleUnitIndices.count
        return (movable, remaining.count)
    }

    /// P1-2: Exact per-unit status distinguishing active / movable / completed / temporarily blocked / fixed waiting!
    public func unitTurnStatus(for unitIndex: Int) -> PoliceUnitTurnStatus {
        guard !isMatchFinished else { return .waiting }
        switch activeBoardState.pub.phase {
        case .policeTurn(let current):
            if unitIndex == current { return .active }
            return unitIndex < current ? .completed : .waiting
        case .policeFlexibleTurn(let remaining):
            if !remaining.contains(unitIndex) { return .completed }
            let movable = movableFlexibleUnitIndices
            if !movable.contains(unitIndex) { return .blocked }
            return (activeDetectiveUnitIndex == unitIndex) ? .active : .movable
        default:
            return .waiting
        }
    }

    // MARK: - PT-01 & P1-1: Express 2X & Shadow Pass Legal-Combo Guards

    public var isInExpressSecondStep: Bool {
        humanSide == .phantom && activeBoardState.pub.phase == .mrXDoubleMoveSecondStep
    }

    public var allLegalPhantomMoves: [MrXMoveCommand] {
        guard humanSide == .phantom, isHumanTurn else { return [] }
        return Classic1983RuleSet.legalMrXMoves(graph: activeBoardGraph, state: activeBoardState)
    }

    public var mustUseShadowPassNow: Bool {
        let all = allLegalPhantomMoves
        return !all.isEmpty && all.allSatisfy(\.useBlackTicket)
    }

    public var canToggleShadowPass: Bool {
        let all = allLegalPhantomMoves
        return !mustUseShadowPassNow && all.contains(where: \.useBlackTicket) && all.contains(where: { !$0.useBlackTicket })
    }

    /// P1-1: Enabled ONLY when real legal 2X combos actually exist!
    public var canToggleExpress2X: Bool {
        guard !isInExpressSecondStep else { return false }
        return allLegalPhantomMoves.contains(where: \.activateDoubleMove)
    }

    public func filteredPhantomLegalMoves() -> [MrXMoveCommand] {
        let all = allLegalPhantomMoves
        let want2X = (!isInExpressSecondStep) && phantomUseExpress2X && canToggleExpress2X
        let wantShadow = mustUseShadowPassNow || (phantomUseShadowPass && canToggleShadowPass)
        let filtered = all.filter { $0.activateDoubleMove == want2X && $0.useBlackTicket == wantShadow }
        if !filtered.isEmpty { return filtered }
        return all.filter { $0.activateDoubleMove == want2X }
    }

    public var currentHumanLegalDestinationSet: Set<Int> {
        guard isHumanTurn else { return [] }
        if humanSide == .phantom {
            return Set(filteredPhantomLegalMoves().map(\.toNode))
        } else if let uIdx = activeDetectiveUnitIndex {
            return Set(Classic1983RuleSet.legalPoliceMoves(graph: activeBoardGraph, state: activeBoardState.pub, unitIndex: uIdx).map(\.toNode))
        }
        return []
    }

    /// U8: Accessible full list of current legal moves (no pinch-zoom required!).
    public func currentAccessibleMoveChoices() -> [StationMoveChoice] {
        guard isHumanTurn else { return [] }
        if humanSide == .detectives, let uIdx = activeDetectiveUnitIndex {
            let allMoves = Classic1983RuleSet.legalPoliceMoves(graph: activeBoardGraph, state: activeBoardState.pub, unitIndex: uIdx)
            let grouped = Dictionary(grouping: allMoves, by: \.toNode)
            return grouped.keys.sorted().flatMap { target in
                buildDetectiveChoices(unitIndex: uIdx, movesForTarget: grouped[target] ?? [])
            }
        } else if humanSide == .phantom {
            let moves = filteredPhantomLegalMoves()
            return moves.sorted { a, b in
                if a.toNode != b.toNode { return a.toNode < b.toNode }
                return transportSortRank(a.actualTransport) < transportSortRank(b.actualTransport)
            }.map { cmd in
                StationMoveChoice(
                    id: "k_\(cmd.toNode)_\(cmd.actualTransport.rawValue)_\(cmd.useBlackTicket)_\(cmd.activateDoubleMove)",
                    targetNodeId: cmd.toNode,
                    transport: cmd.actualTransport,
                    policeCommand: nil,
                    phantomCommand: cmd,
                    triggersBusTransferWarning: false,
                    triggersLowSubwayWarning: false
                )
            }
        }
        return []
    }

    // MARK: - Replay Time-Sync Properties (P1-7!)

    public var displayedSlot: Int {
        guard isReplayMode, !replayFrames.isEmpty else { return activeBoardState.pub.slot }
        if replayStep == 0 { return 0 }
        return replayFrames[min(replayStep - 1, replayFrames.count - 1)].slot
    }

    public var displayedSighting: (slot: Int, nodeId: Int)? {
        if isReplayMode {
            guard replayStep > 0, !replayFrames.isEmpty else { return nil }
            let upto = min(replayStep - 1, replayFrames.count - 1)
            for idx in stride(from: upto, through: 0, by: -1) {
                if replayFrames[idx].wasRevealed {
                    return (replayFrames[idx].slot, replayFrames[idx].mrXToNode)
                }
            }
            return nil
        }
        if let node = activeBoardState.pub.lastRevealedNode,
           let slot = activeBoardState.pub.lastRevealedSlot,
           slot > 0 {
            return (slot, node)
        }
        return nil
    }

    public func jumpReplay(toSlot targetSlot: Int) {
        guard isMatchFinished, !replayFrames.isEmpty else { return }
        isReplayMode = true
        if targetSlot <= 0 {
            replayStep = 0
            focusOnStation(state.secret.startNode, withPing: false)
        } else if let idx = replayFrames.firstIndex(where: { $0.slot == targetSlot }) {
            replayStep = idx + 1
            focusOnStation(replayFrames[idx].mrXToNode, withPing: true)
        }
    }

    // MARK: - User Interactions (P0-1 Snapshot-Guarded!)

    public func dismissTransientPickers() {
        activePickerSnapshot = nil
        pendingTransportChoices = []
        inlinePickerScreenPoint = nil
        showInlineRingPicker = false
        showTransportSheet = false
        hubLoupeCandidates = []
        showHubLoupe = false
        showAccessibleMoveList = false
    }

    public func focusOnStation(_ nodeId: Int, withPing: Bool = true) {
        focusRequestNodeId = nodeId
        focusRequestNonce += 1
        if withPing {
            pingNodeId = nodeId
            pingNonce += 1
        }
        BOKKIAudioEngine.shared.playSFX(.uiClick)
    }

    /// P0-1: Guarded dense tap — never opens during AI thinking, pins exact turn snapshot!
    public func handleDenseStationTap(candidates: [StationNode]) {
        guard !isAIThinking else { return }
        let legal = currentHumanLegalDestinationSet
        let recommended = tutorialCoach?.recommendedTargetNode
        let items = candidates.map { node in
            HubLoupeCandidate(
                id: node.id,
                node: node,
                isLegalDestination: legal.contains(node.id),
                isRecommended: recommended == node.id
            )
        }.sorted { a, b in
            if a.isRecommended != b.isRecommended { return a.isRecommended }
            if a.isLegalDestination != b.isLegalDestination { return a.isLegalDestination }
            return a.id < b.id
        }
        activePickerSnapshot = currentSnapshot
        hubLoupeCandidates = items
        showHubLoupe = true
        BOKKIAudioEngine.shared.playSFX(.uiClick)
    }

    /// P0-1: Selection inside Hub Loupe validates snapshot & NEVER triggers moves for observation-only rows!
    public func selectHubLoupeCandidate(_ item: HubLoupeCandidate) {
        let snap = activePickerSnapshot
        showHubLoupe = false
        hubLoupeCandidates = []
        guard snap == currentSnapshot else {
            activePickerSnapshot = nil
            return
        }
        if !item.isLegalDestination && sketchMode == nil {
            activePickerSnapshot = nil
            focusOnStation(item.id, withPing: false)
            return
        }
        handleStationTap(nodeId: item.id, screenPoint: nil, expectedSnapshot: snap)
    }

    public func handleStationTap(nodeId: Int, screenPoint: CGPoint? = nil, expectedSnapshot: InteractionSnapshot? = nil) {
        if let expectedSnapshot, expectedSnapshot != currentSnapshot {
            dismissTransientPickers()
            return
        }
        if showInlineRingPicker {
            showInlineRingPicker = false
            pendingTransportChoices = []
            inlinePickerScreenPoint = nil
        }

        if route == .cafeTable {
            let matches = tableLegalMoveChoices().filter { $0.targetNodeId == nodeId }
            if matches.count == 1, let only = matches.first {
                commitTableMoveChoice(only)
            } else if matches.count > 1 {
                showAccessibleMoveList = true
            } else {
                focusOnStation(nodeId, withPing: false)
            }
            return
        }

        if isReplayMode {
            focusOnStation(nodeId, withPing: false)
            return
        }

        // P1-6: Never apply macro chalk marks while inside a micro encounter!
        if let mark = sketchMode, !isInMicroEncounter {
            if sketchMarks[nodeId] == mark {
                sketchMarks.removeValue(forKey: nodeId)
                BOKKIAudioEngine.shared.playSFX(.sketchElim)
            } else {
                sketchMarks[nodeId] = mark
                BOKKIAudioEngine.shared.playSFX(mark == .eliminated ? .sketchElim : .sketchPin)
            }
            triggerHaptic(.light)
            return
        }

        guard isHumanTurn else {
            focusOnStation(nodeId, withPing: false)
            return
        }

        if humanSide == .detectives {
            if case .policeFlexibleTurn = activeBoardState.pub.phase,
               let tappedUnit = activeBoardState.pub.policeUnits.first(where: { $0.node == nodeId }),
               movableFlexibleUnitIndices.contains(tappedUnit.index) {
                selectedUnitIndex = tappedUnit.index
                BOKKIAudioEngine.shared.playSFX(.uiClick)
                triggerHaptic(.light)
                return
            }

            guard let uIdx = activeDetectiveUnitIndex else { return }
            let moves = Classic1983RuleSet.legalPoliceMoves(graph: activeBoardGraph, state: activeBoardState.pub, unitIndex: uIdx)
                .filter { $0.toNode == nodeId }
            guard !moves.isEmpty else {
                // P1-4: Explain Patrol surface-only restriction if player tapped an adjacent subway-only station!
                let unit = activeBoardState.pub.policeUnits[uIdx]
                if unit.role == .bobby && state.pub.patrolVariant?.restrictsSubway == true,
                   activeBoardGraph.neighbors(of: unit.node, via: .subway).contains(nodeId),
                   let st = activeBoardGraph.nodesById[nodeId] {
                    statusEvent = .patrolSubwayBlocked(nodeId: nodeId, nameKo: st.nameKo, nameEn: st.nameEn)
                }
                focusOnStation(nodeId, withPing: false)
                return
            }

            let choices = buildDetectiveChoices(unitIndex: uIdx, movesForTarget: moves)
            presentOrCommit(choices: choices, screenPoint: screenPoint)
        } else {
            let moves = filteredPhantomLegalMoves().filter { $0.toNode == nodeId }
            guard !moves.isEmpty else {
                focusOnStation(nodeId, withPing: false)
                return
            }
            let choices = moves.sorted(by: { transportSortRank($0.actualTransport) < transportSortRank($1.actualTransport) }).map { cmd in
                StationMoveChoice(
                    id: "k_\(cmd.toNode)_\(cmd.actualTransport.rawValue)_\(cmd.useBlackTicket)_\(cmd.activateDoubleMove)",
                    targetNodeId: cmd.toNode,
                    transport: cmd.actualTransport,
                    policeCommand: nil,
                    phantomCommand: cmd,
                    triggersBusTransferWarning: false,
                    triggersLowSubwayWarning: false
                )
            }
            presentOrCommit(choices: choices, screenPoint: screenPoint)
        }
    }

    private func buildDetectiveChoices(unitIndex: Int, movesForTarget: [PoliceMoveCommand]) -> [StationMoveChoice] {
        let unit = activeBoardState.pub.policeUnits[unitIndex]
        let allowBusWarn = shouldShowBusTransferWarning
        let allowSubWarn = shouldShowSubwayWarning
        return movesForTarget.sorted(by: { transportSortRank($0.transport) < transportSortRank($1.transport) }).map { cmd in
            let busWarning = allowBusWarn && (cmd.transport == .bus) && unit.role == .detective && movesForTarget.contains(where: { $0.transport == .taxi })
            let lowSubway = allowSubWarn && (cmd.transport == .subway) && unit.role == .detective && unit.wallet.subway <= 1
            return StationMoveChoice(
                id: "p_\(cmd.unitIndex)_\(cmd.toNode)_\(cmd.transport.rawValue)",
                targetNodeId: cmd.toNode,
                transport: cmd.transport,
                policeCommand: cmd,
                phantomCommand: nil,
                triggersBusTransferWarning: busWarning,
                triggersLowSubwayWarning: lowSubway
            )
        }
    }

    /// U3 + P1-4: Single safe choice commits immediately; single low-subway warning or multi-transport uses inline 44pt ring picker (falling back to scrollable sheet for accessibility / edges)!
    private func presentOrCommit(choices: [StationMoveChoice], screenPoint: CGPoint?) {
        let needsConfirm = choices.count > 1 || (choices.first?.triggersLowSubwayWarning == true)
        if !needsConfirm, let only = choices.first {
            commitChoice(only, expectedSnapshot: currentSnapshot)
            return
        }
        activePickerSnapshot = currentSnapshot
        pendingTransportChoices = choices
        let preferSheet = UIAccessibility.isVoiceOverRunning
            || UIApplication.shared.preferredContentSizeCategory.isAccessibilityCategory
            || screenPoint == nil
            || choices.contains(where: { $0.triggersBusTransferWarning || $0.triggersLowSubwayWarning })
        if preferSheet {
            inlinePickerScreenPoint = nil
            showInlineRingPicker = false
            showTransportSheet = true
        } else {
            inlinePickerScreenPoint = screenPoint
            showTransportSheet = false
            showInlineRingPicker = true
        }
        BOKKIAudioEngine.shared.playSFX(.uiClick)
    }

    public func commitChoice(_ choice: StationMoveChoice, expectedSnapshot: InteractionSnapshot? = nil) {
        // P0-C: Strictly REQUIRE a valid matching snapshot (either explicit or activePickerSnapshot); NEVER commit when snapshot is nil or stale!
        guard let guardSnap = expectedSnapshot ?? activePickerSnapshot, guardSnap == currentSnapshot else {
            dismissTransientPickers()
            return
        }
        dismissTransientPickers()

        let wasMicro = isInMicroEncounter
        let boardBefore = activeBoardState
        let graphBefore = activeBoardGraph

        do {
            if let cmd = choice.policeCommand {
                let unitBefore = boardBefore.pub.policeUnits.indices.contains(cmd.unitIndex) ? boardBefore.pub.policeUnits[cmd.unitIndex] : nil
                let nextState: FullGameState
                if wasMicro {
                    nextState = try Classic1983RuleSet.applyEncounter(.police(cmd), state: state, macro: graph)
                } else {
                    nextState = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: cmd)
                }
                if !wasMicro { reportChanges(from: state.pub, to: nextState.pub) }
                state = nextState
                matchRevision += 1
                appendJournalAction(.police(cmd))
                playMoveSFX(transport: cmd.transport, shadow: false, doubleMove: false)
                triggerHaptic(.medium)

                let unitId = unitBefore?.id ?? "D\(cmd.unitIndex + 1)"
                let st = graphBefore.nodesById[cmd.toNode]
                let nameKo = st?.nameKo ?? "#\(cmd.toNode)"
                let nameEn = st?.nameEn ?? "#\(cmd.toNode)"

                if !wasMicro && state.encounter != nil {
                    sketchMode = nil
                    statusEvent = .encounterStarted
                } else if wasMicro && state.encounter == nil && !isMatchFinished {
                    statusEvent = .encounterEscaped
                } else if !wasMicro,
                          let unitAfter = state.pub.policeUnits.indices.contains(cmd.unitIndex) ? state.pub.policeUnits[cmd.unitIndex] : nil,
                          unitBefore?.node == unitAfter.node {
                    statusEvent = .policeEntryDelayed(unitId: unitId, nodeId: cmd.toNode, nameKo: nameKo, nameEn: nameEn)
                } else {
                    statusEvent = .policeMoved(unitId: unitId, nodeId: cmd.toNode, nameKo: nameKo, nameEn: nameEn, transport: cmd.transport)
                }
            } else if let cmd = choice.phantomCommand {
                let nextState: FullGameState
                if wasMicro {
                    nextState = try Classic1983RuleSet.applyEncounter(.phantom(cmd), state: state, macro: graph)
                } else {
                    nextState = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: cmd)
                }
                if !wasMicro { reportChanges(from: state.pub, to: nextState.pub) }
                state = nextState
                matchRevision += 1
                appendJournalAction(.phantom(cmd))
                playMoveSFX(transport: cmd.actualTransport, shadow: cmd.useBlackTicket, doubleMove: cmd.activateDoubleMove)
                triggerHaptic(cmd.activateDoubleMove ? .heavy : .medium)
                phantomUseShadowPass = false
                phantomUseExpress2X = false

                if !wasMicro && state.encounter != nil {
                    sketchMode = nil
                    statusEvent = .encounterStarted
                } else if wasMicro && state.encounter == nil && !isMatchFinished {
                    statusEvent = .encounterEscaped
                } else if state.pub.phase == .mrXDoubleMoveSecondStep {
                    statusEvent = .expressStep2Required
                } else if !isInMicroEncounter {
                    focusOnStation(state.secret.currentNode, withPing: state.pub.lastRevealedSlot == state.pub.slot)
                }
            }
            if !isMatchFinished {
                persistCurrentActiveMatch(replacingMatchID: nil)
            }
            refreshDerivedState()
            advanceAITurnsIfNeeded()
        } catch {
            statusEvent = .illegalMove
        }
    }

    // MARK: - AI Orchestration (P0-3: Zero Spin, Commit-Only SFX, Clean Recovery!)

    public func retryStalledAI() {
        aiHasStalled = false
        advanceAITurnsIfNeeded()
    }

    private func advanceAITurnsIfNeeded() {
        guard !isMatchFinished else {
            finalizeMatchIfNeeded()
            return
        }
        guard !isHumanTurnPhase else {
            isAIThinking = false
            return
        }

        cancelAI()
        isAIThinking = true
        aiHasStalled = false
        aiTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled && !self.isMatchFinished && !self.isHumanTurnPhase {
                try? await Task.sleep(for: .milliseconds(self.isTutorial ? 420 : 320))
                if Task.isCancelled { break }
                if !self.performSingleAIMove() {
                    self.aiHasStalled = true
                    self.statusEvent = .aiStalled
                    break
                }
            }
            self.isAIThinking = false
            if self.isMatchFinished {
                self.finalizeMatchIfNeeded()
            }
        }
    }

    /// P0-3: Returns `true` ONLY when a real state transition committed (SFX plays strictly after commit!).
    private func performSingleAIMove() -> Bool {
        let wasMicro = isInMicroEncounter
        let boardState = activeBoardState
        let boardGraph = activeBoardGraph
        let boardFast = wasMicro ? FastCityGraph(graph: boardGraph) : fastGraph

        switch boardState.pub.phase {
        case .mrXTurn, .mrXDoubleMoveSecondStep:
            let legal = Classic1983RuleSet.legalMrXMoves(graph: boardGraph, state: boardState)
            guard !legal.isEmpty else { return false }
            let preferred: MrXMoveCommand?
            if isTutorial {
                preferred = Case0TutorialScenario.nextMrXCommand(graph: boardGraph, state: boardState)
            } else {
                let prof = MrXAIProfile.default(for: difficulty)
                var rng = aiRNG
                let pub = boardState.pub
                let escape = pub.escapeGateOpenSlot.flatMap { opening in
                    pub.slot + 1 >= opening ? legal.first { pub.escapeGateNodes.contains($0.toNode) } : nil
                }
                preferred = escape ?? MrXAISolver.selectMove(fast: boardFast, state: boardState, profile: prof, rng: &rng)
                aiRNG = rng
            }

            let candidates = [preferred, legal.first].compactMap { $0 }
            let prevRevealedSlot = boardState.pub.lastRevealedSlot
            for move in candidates {
                let applied: FullGameState?
                if wasMicro {
                    applied = try? Classic1983RuleSet.applyEncounter(.phantom(move), state: state, macro: graph)
                } else {
                    applied = try? Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: move)
                }
                guard let next = applied else { continue }
                if !wasMicro { reportChanges(from: state.pub, to: next.pub) }
                state = next
                matchRevision += 1
                appendJournalAction(.phantom(move))
                if !isMatchFinished { persistCurrentActiveMatch(replacingMatchID: nil) }
                let postBoard = activeBoardState
                let revealedNow = !wasMicro && (postBoard.pub.lastRevealedSlot != prevRevealedSlot) && (postBoard.pub.lastRevealedSlot == postBoard.pub.slot)
                if revealedNow, let node = postBoard.pub.lastRevealedNode {
                    BOKKIAudioEngine.shared.playSFX(.revealSiren)
                    triggerHaptic(.heavy)
                    focusOnStation(node, withPing: true)
                    let st = graph.nodesById[node]
                    statusEvent = .phantomSighted(slot: postBoard.pub.slot, nodeId: node, nameKo: st?.nameKo ?? "#\(node)", nameEn: st?.nameEn ?? "#\(node)")
                } else if !wasMicro && state.encounter != nil {
                    sketchMode = nil
                    playMoveSFX(transport: move.actualTransport, shadow: move.useBlackTicket, doubleMove: move.activateDoubleMove)
                    statusEvent = .encounterStarted
                } else {
                    playMoveSFX(transport: move.actualTransport, shadow: move.useBlackTicket, doubleMove: move.activateDoubleMove)
                    if !wasMicro, let pubTicket = state.pub.travelLog.last?.publicTicket {
                        statusEvent = .phantomMoved(slot: state.pub.slot, ticket: pubTicket)
                    }
                }
                refreshDerivedState()
                return true
            }
            return false

        case .policeTurn(let uIdx):
            let legal = Classic1983RuleSet.legalPoliceMoves(graph: boardGraph, state: boardState.pub, unitIndex: uIdx)
            guard !legal.isEmpty else { return false }
            let prof = DetectiveAIProfile.default(for: difficulty)
            var rng = aiRNG
            let preferred = DetectiveAISolver.selectMove(fast: boardFast, publicState: boardState.pub, unitIndex: uIdx, profile: prof, rng: &rng)
            aiRNG = rng
            for move in [preferred, legal.first].compactMap({ $0 }) {
                let applied: FullGameState?
                if wasMicro {
                    applied = try? Classic1983RuleSet.applyEncounter(.police(move), state: state, macro: graph)
                } else {
                    applied = try? Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: move)
                }
                guard let next = applied else { continue }
                let unitBefore = boardState.pub.policeUnits.indices.contains(move.unitIndex) ? boardState.pub.policeUnits[move.unitIndex] : nil
                if !wasMicro { reportChanges(from: state.pub, to: next.pub) }
                state = next
                matchRevision += 1
                appendJournalAction(.police(move))
                if !isMatchFinished { persistCurrentActiveMatch(replacingMatchID: nil) }
                playMoveSFX(transport: move.transport, shadow: false, doubleMove: false)
                updateAIPoliceStatusBanner(wasMicro: wasMicro, move: move, unitBefore: unitBefore, graphBefore: boardGraph)
                refreshDerivedState()
                return true
            }
            return false

        case .policeFlexibleTurn(let remaining):
            let movable = Classic1983RuleSet.movablePoliceUnitIndices(graph: boardGraph, state: boardState.pub)
                .filter { remaining.contains($0) }
            guard let firstUnit = movable.first,
                  let fallbackMove = Classic1983RuleSet.legalPoliceMoves(graph: boardGraph, state: boardState.pub, unitIndex: firstUnit).first else {
                return false
            }
            let prof = DetectiveAIProfile.default(for: difficulty)
            var rng = aiRNG
            let preferred = DetectiveAISolver.selectBestFlexibleMove(fast: boardFast, publicState: boardState.pub, movableIndices: movable, profile: prof, rng: &rng)
            aiRNG = rng
            for move in [preferred, fallbackMove].compactMap({ $0 }) {
                let applied: FullGameState?
                if wasMicro {
                    applied = try? Classic1983RuleSet.applyEncounter(.police(move), state: state, macro: graph)
                } else {
                    applied = try? Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: move)
                }
                guard let next = applied else { continue }
                let unitBefore = boardState.pub.policeUnits.indices.contains(move.unitIndex) ? boardState.pub.policeUnits[move.unitIndex] : nil
                if !wasMicro { reportChanges(from: state.pub, to: next.pub) }
                state = next
                matchRevision += 1
                appendJournalAction(.police(move))
                if !isMatchFinished { persistCurrentActiveMatch(replacingMatchID: nil) }
                playMoveSFX(transport: move.transport, shadow: false, doubleMove: false)
                updateAIPoliceStatusBanner(wasMicro: wasMicro, move: move, unitBefore: unitBefore, graphBefore: boardGraph)
                refreshDerivedState()
                return true
            }
            return false

        case .finished:
            return false
        }
    }

    /// P1-6: Surface AI detective encounter triggers, escapes, and ice/winter entry delays cleanly!
    private func updateAIPoliceStatusBanner(wasMicro: Bool, move: PoliceMoveCommand, unitBefore: PoliceUnit?, graphBefore: CityGraph) {
        let unitId = unitBefore?.id ?? "D\(move.unitIndex + 1)"
        let st = graphBefore.nodesById[move.toNode]
        let nameKo = st?.nameKo ?? "#\(move.toNode)"
        let nameEn = st?.nameEn ?? "#\(move.toNode)"

        if !wasMicro && state.encounter != nil {
            sketchMode = nil
            statusEvent = .encounterStarted
        } else if wasMicro && state.encounter == nil && !isMatchFinished {
            statusEvent = .encounterEscaped
        } else if !wasMicro,
                  let unitAfter = state.pub.policeUnits.indices.contains(move.unitIndex) ? state.pub.policeUnits[move.unitIndex] : nil,
                  unitBefore?.node == unitAfter.node {
            statusEvent = .policeEntryDelayed(unitId: unitId, nodeId: move.toNode, nameKo: nameKo, nameEn: nameEn)
        }
    }

    internal func refreshDerivedState() {
        belief = DeductionEngine.computeBelief(graph: graph, publicState: state.pub)

        if isTutorial {
            tutorialCoach = Case0TutorialScenario.coachPrompt(graph: graph, publicState: state.pub, language: language)
        } else {
            tutorialCoach = nil
        }

        if isInMicroEncounter {
            sketchMode = nil
        }

        // P1-1: Auto-enable Shadow Pass when ALL legal moves require it (e.g., Express 2X Step 2 with only Shadow legal)!
        if humanSide == .phantom && isHumanTurnPhase {
            if mustUseShadowPassNow {
                phantomUseShadowPass = true
            } else if !canToggleShadowPass {
                phantomUseShadowPass = false
            }
            if !canToggleExpress2X {
                phantomUseExpress2X = false
            }
        }

        if case .policeFlexibleTurn(let remaining) = activeBoardState.pub.phase {
            let movable = Classic1983RuleSet.movablePoliceUnitIndices(graph: activeBoardGraph, state: activeBoardState.pub)
                .filter { remaining.contains($0) }
            if !movable.contains(selectedUnitIndex), let first = movable.first {
                selectedUnitIndex = first
            }
        } else if case .policeTurn(let idx) = activeBoardState.pub.phase {
            selectedUnitIndex = idx
        }

        // P1-3 (U2) + P0-01: NEVER leak candidate count <= 3 via tension audio when Radar is OFF or in Cafe Table!
        let finalStretch = state.pub.slot >= max(1, state.pub.maxSlots - 6)
        let radarClose = (route == .match) && (effectiveRadarMode != .off) && (belief.exactCandidates.count <= 3)
        BOKKIAudioEngine.shared.setTensionActive(!isMatchFinished && (finalStretch || radarClose))

        // P1-01: Only Solo matches (.match) run solo persistence / career stats / review finalization!
        if route == .match && isMatchFinished {
            finalizeMatchIfNeeded()
        }
        if route == .match {
            broadcastWatchSnapshot()
        }
    }

    private func appendJournalAction(_ action: RecordedAction) {
        guard let current = currentJournal else { return }
        var nextActions = current.actions
        nextActions.append(action)
        currentJournal = MatchJournal(initial: current.initial, actions: nextActions)
    }

    private func finalizeMatchIfNeeded() {
        guard route == .match, isMatchFinished, replayFrames.isEmpty else { return }
        replayFrames = Classic1983RuleSet.buildPostGameReplay(state: state)
        nearMisses = DeductionEngine.detectNearMissMoments(graph: graph, fullState: state)
        seedVerified = Classic1983RuleSet.verifySeedCommitment(state: state)
        replayStep = replayFrames.count // 1-based frames; 0 = T0 initial!
        BOKKIAudioEngine.shared.setTensionActive(false)

        // P0-B: Commit finish ONLY clearing memory save after disk write succeeds (retryable on error!)
        let matchId = state.pub.matchId
        if !isTutorial && didFinishPersistForMatchId != matchId, let finalSave = buildLocalMatchSave() {
            persistFinish(finalSave)
        }

        // Compute authoritative MatchReviewSummary off-main for CASE 01~03!
        if !isTutorial && !isExperimentalCustomMatch, let journal = currentJournal {
            let graphSnap = graph
            let finalSnap = state
            isComputingReview = true
            Task.detached(priority: .userInitiated) { [weak self] in
                let summary = try? DeductionEngine.review(graph: graphSnap, finalState: finalSnap, journal: journal)
                await MainActor.run {
                    guard let self, self.state.pub.matchId == finalSnap.pub.matchId else { return }
                    self.isComputingReview = false
                    if let summary {
                        self.matchReview = summary
                        self.nearMisses = summary.nearMisses
                    }
                }
            }
        }

        if case .finished(let winner) = state.pub.phase {
            let detWon = (winner == .detectivesCaptured || winner == .detectivesSurroundedMrX || winner == .waypointMissed)
            let playerWon = (humanSide == .detectives && detWon) || (humanSide == .phantom && !detWon)
            BOKKIAudioEngine.shared.playSFX(playerWon ? .arrestFanfare : .escapeFail)
            if detWon { BOKKIAudioEngine.shared.playSFX(.stampArrest) }
            triggerHaptic(.heavy)
            statusEvent = .winner(winner)
            if !isInMicroEncounter {
                focusOnStation(state.secret.currentNode, withPing: true)
            }
        }
    }

    private func cancelAI() {
        aiTask?.cancel()
        aiTask = nil
        isAIThinking = false
    }

    private func transportSortRank(_ t: TransportType) -> Int {
        switch t {
        case .taxi: return 0
        case .bus: return 1
        case .subway: return 2
        case .corridor: return 3
        }
    }

    private func playMoveSFX(transport: TransportType, shadow: Bool, doubleMove: Bool) {
        if doubleMove {
            BOKKIAudioEngine.shared.playSFX(.express2x)
        } else if shadow {
            BOKKIAudioEngine.shared.playSFX(.shadowPass)
        } else {
            switch transport {
            case .taxi: BOKKIAudioEngine.shared.playSFX(.moveTaxi)
            case .bus: BOKKIAudioEngine.shared.playSFX(.moveBus)
            case .subway: BOKKIAudioEngine.shared.playSFX(.moveSubway)
            case .corridor: BOKKIAudioEngine.shared.playSFX(.shadowPass)
            }
        }
    }

    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard audioSettings.hapticsEnabled else { return }
        let gen = UIImpactFeedbackGenerator(style: style)
        gen.impactOccurred()
    }

    #if DEBUG
    /// Debug-only helper to verify `CareerStats` & `MatchReviewSummary` live on Simulators without blocking initial render!
    public func debugSimulateQuickFinishedMatchForCapture() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            await self.reloadStoreSnapshot()
            self.selectScenario(.classicDaegu4D)
            self.humanSide = .detectives
            self.difficulty = .rookie
            self.turnOrder = .fixed1983
            self.startClassicOrExperimentalMatch(replacingConfirmedMatchID: self.activeSavedMatch?.state.pub.matchId)
            self.cancelAI()
            let fast = self.fastGraph
            let macro = self.graph
            var st = self.state
            var actions = self.currentJournal?.actions ?? []
            var rng = self.aiRNG
            let detProf = DetectiveAIProfile.default(for: .rookie)
            let mrxProf = MrXAIProfile.default(for: .rookie)
            let initial = self.currentJournal?.initial ?? st

            let result = await Task.detached(priority: .userInitiated) { () -> (FullGameState, [RecordedAction], SeededGenerator) in
                var steps = 0
                while !st.pub.isFinished && steps < 180 {
                    switch st.pub.phase {
                    case .mrXTurn, .mrXDoubleMoveSecondStep:
                        let legal = Classic1983RuleSet.legalMrXMoves(graph: macro, state: st)
                        let cmd = MrXAISolver.selectMove(fast: fast, state: st, profile: mrxProf, rng: &rng) ?? legal.first
                        guard let move = cmd, let next = try? Classic1983RuleSet.applyMrXMove(graph: macro, state: st, command: move) else { break }
                        st = next; actions.append(.phantom(move))
                    case .policeTurn(let uIdx):
                        let legal = Classic1983RuleSet.legalPoliceMoves(graph: macro, state: st.pub, unitIndex: uIdx)
                        let cmd = DetectiveAISolver.selectMove(fast: fast, publicState: st.pub, unitIndex: uIdx, profile: detProf, rng: &rng) ?? legal.first
                        guard let move = cmd, let next = try? Classic1983RuleSet.applyPoliceMove(graph: macro, state: st, command: move) else { break }
                        st = next; actions.append(.police(move))
                    case .policeFlexibleTurn(let remaining):
                        let movable = Classic1983RuleSet.movablePoliceUnitIndices(graph: macro, state: st.pub).filter { remaining.contains($0) }
                        guard let uIdx = movable.first else { break }
                        let legal = Classic1983RuleSet.legalPoliceMoves(graph: macro, state: st.pub, unitIndex: uIdx)
                        let cmd = DetectiveAISolver.selectBestFlexibleMove(fast: fast, publicState: st.pub, movableIndices: movable, profile: detProf, rng: &rng) ?? legal.first
                        guard let move = cmd, let next = try? Classic1983RuleSet.applyPoliceMove(graph: macro, state: st, command: move) else { break }
                        st = next; actions.append(.police(move))
                    case .finished:
                        break
                    }
                    steps += 1
                }
                return (st, actions, rng)
            }.value

            self.state = result.0
            self.currentJournal = MatchJournal(initial: initial, actions: result.1)
            self.aiRNG = result.2
            self.matchRevision += UInt64(result.1.count)
            self.refreshDerivedState()
            self.isReplayMode = true
            self.showExpandedReview = true
        }
    }

    public func debugCreateActiveSaveAndReturnHome() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            await self.reloadStoreSnapshot()
            self.selectScenario(.classicDaegu4D)
            self.humanSide = .detectives
            self.selectDifficulty(.rookie)
            self.startClassicOrExperimentalMatch(replacingConfirmedMatchID: self.activeSavedMatch?.state.pub.matchId)
            self.cancelAI()
            _ = self.performSingleAIMove()
            self.returnToHome()
        }
    }
    #endif
}
