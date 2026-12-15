import Foundation
@preconcurrency import AVFoundation

// MARK: - Commercial-Safe BGM & 20 Core SFX Catalog (CC-BY 4.0 + CC0 1.0)

public enum BOKKIBGMTrack: String, CaseIterable, Sendable, Codable {
    case noirMain = "bgm_noir_main"           // Kevin MacLeod — Covert Affair (CC-BY 4.0)
    case noirTitle = "bgm_noir_title"         // Kevin MacLeod — Night on the Docks - Sax (CC-BY 4.0)
    case noirTension = "bgm_noir_tension"     // Kevin MacLeod — Spy Glass (CC-BY 4.0)
    case tutorialCalm = "bgm_tutorial_calm"   // Kevin MacLeod — Cool Vibes (CC-BY 4.0)
    case chiptuneRush = "bgm_chiptune_rush"   // Juhani Junkala — Chiptune Loop (CC0 1.0)
    case midnightRain = "amb_midnight_rain"   // Kresiek — Seamless City Rain Ambience (CC0 1.0)

    public var fileExtension: String { "m4a" }

    public func resourceURL() -> URL? {
        Bundle.module.url(forResource: rawValue, withExtension: fileExtension, subdirectory: "BGM")
            ?? Bundle.module.url(forResource: rawValue, withExtension: fileExtension)
    }
}

public enum BOKKISFX: String, CaseIterable, Sendable, Codable {
    case moveTaxi = "sfx_move_taxi"
    case moveBus = "sfx_move_bus"
    case moveSubway = "sfx_move_subway"
    case shadowPass = "sfx_shadow_pass"
    case express2x = "sfx_express_2x"
    case revealSiren = "sfx_reveal_siren"
    case heartbeat = "sfx_heartbeat"
    case nearMiss = "sfx_near_miss"
    case stampArrest = "sfx_stamp_arrest"
    case arrestFanfare = "sfx_arrest_fanfare"
    case escapeFail = "sfx_escape_fail"
    case ticketTransfer = "sfx_ticket_transfer"
    case sketchPin = "sfx_sketch_pin"
    case sketchElim = "sfx_sketch_elim"
    case mindlabConfirm = "sfx_mindlab_confirm"
    case gradeBrilliant = "sfx_grade_brilliant"
    case gradeBlunder = "sfx_grade_blunder"
    case uiClick = "sfx_ui_click"
    case logOpen = "sfx_log_open"
    case rushTick = "sfx_rush_tick"

    public var fileExtension: String { "caf" }

    public func resourceURL() -> URL? {
        Bundle.module.url(forResource: rawValue, withExtension: fileExtension, subdirectory: "SFX")
            ?? Bundle.module.url(forResource: rawValue, withExtension: fileExtension)
    }
}

public struct AudioMixSettings: Codable, Sendable, Equatable {
    public var bgmVolume: Float   // 0.0 ... 1.0
    public var rainVolume: Float  // 0.0 ... 1.0
    public var sfxVolume: Float   // 0.0 ... 1.0
    public var hapticsEnabled: Bool

    public init(bgmVolume: Float = 0.55, rainVolume: Float = 0.35, sfxVolume: Float = 0.85, hapticsEnabled: Bool = true) {
        self.bgmVolume = bgmVolume
        self.rainVolume = rainVolume
        self.sfxVolume = sfxVolume
        self.hapticsEnabled = hapticsEnabled
    }
}

/// Zero-dependency Apple Native `AVAudioEngine` 3-Stem Adaptive Audio Engine (`ISSUE-025` Fixed!):
/// - Audio Graph: `[rainPlayer, musicPlayer, tensionPlayer] -> musicSubmix (3-input mixer!) -> curtainEQ (800Hz LPF) -> mainMixerNode`
/// - Gapless 2-segment streaming loop (`scheduleFile` double-buffered; zero 130MB PCM pre-decode!)
/// - 8-Voice Polyphonic SFX Pool preloaded strictly off `@MainActor` (zero main-thread disk reads!)
/// - Clean `AVAudioEngineConfigurationChange` & `AVAudioSession.InterruptionOptions.shouldResume` recovery
@MainActor
public final class BOKKIAudioEngine {
    public static let shared = BOKKIAudioEngine()

    public var settings = AudioMixSettings() {
        didSet { applyMixLevels() }
    }

    private let engine = AVAudioEngine()
    private let rainPlayer = AVAudioPlayerNode()
    private let musicPlayer = AVAudioPlayerNode()
    private let tensionPlayer = AVAudioPlayerNode()
    /// Dedicated 3-input submix bus so all 3 stems mix simultaneously before `curtainEQ` (`ISSUE-025`)!
    private let musicSubmix = AVAudioMixerNode()
    private let curtainEQ = AVAudioUnitEQ(numberOfBands: 1)
    private let sfxPlayers: [AVAudioPlayerNode] = (0..<8).map { _ in AVAudioPlayerNode() }
    private let sfxFormat = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!

    private var sfxBuffers: [BOKKISFX: AVAudioPCMBuffer] = [:]
    private var nextSFXChannel = 0
    private var isStarted = false
    private var isPreloadingSFX = false
    private var isTensionActive = false
    private var currentBGM: BOKKIBGMTrack?
    private var bgmStreamToken: Int = 0
    private var rainStreamToken: Int = 0
    private var tensionStreamToken: Int = 0
    private var configObserver: NSObjectProtocol?
    #if os(iOS)
    private var interruptionObserver: NSObjectProtocol?
    #endif

    public init() {
        setupAudioGraph()
        registerLifecycleObservers()
    }

    /// Exposes connected input count of `musicSubmix` for automated audio-graph verification tests (`ISSUE-025`).
    public var musicSubmixInputCount: Int {
        [rainPlayer, musicPlayer, tensionPlayer].reduce(0) { count, node in
            let pts = engine.outputConnectionPoints(for: node, outputBus: 0)
            return count + (pts.contains(where: { $0.node === musicSubmix }) ? 1 : 0)
        }
    }

    private func setupAudioGraph() {
        let lpf = curtainEQ.bands[0]
        lpf.filterType = .lowPass
        lpf.frequency = 800
        lpf.bypass = true

        engine.attach(rainPlayer)
        engine.attach(musicPlayer)
        engine.attach(tensionPlayer)
        engine.attach(musicSubmix)
        engine.attach(curtainEQ)

        let mainMixer = engine.mainMixerNode
        // Connect all 3 independent stems to `musicSubmix` -> `curtainEQ` -> `mainMixer` (zero bus overwrite!)
        engine.connect(rainPlayer, to: musicSubmix, format: nil)
        engine.connect(musicPlayer, to: musicSubmix, format: nil)
        engine.connect(tensionPlayer, to: musicSubmix, format: nil)
        engine.connect(musicSubmix, to: curtainEQ, format: nil)
        engine.connect(curtainEQ, to: mainMixer, format: nil)

        for player in sfxPlayers {
            engine.attach(player)
            engine.connect(player, to: mainMixer, format: sfxFormat)
        }
        applyMixLevels()
    }

    private func registerLifecycleObservers() {
        configObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: engine,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.recoverAfterRouteChange()
            }
        }
        #if os(iOS)
        interruptionObserver = NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            let typeVal = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
            let optionsVal = note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0
            let shouldResume = AVAudioSession.InterruptionOptions(rawValue: optionsVal).contains(.shouldResume)
            Task { @MainActor in
                if typeVal == AVAudioSession.InterruptionType.began.rawValue {
                    self?.pauseStreamsForInterruption()
                } else if typeVal == AVAudioSession.InterruptionType.ended.rawValue && shouldResume {
                    self?.recoverAfterRouteChange()
                }
            }
        }
        #endif
    }

    private func pauseStreamsForInterruption() {
        bgmStreamToken += 1
        rainStreamToken += 1
        tensionStreamToken += 1
        musicPlayer.pause()
        rainPlayer.pause()
        tensionPlayer.pause()
    }

    private func recoverAfterRouteChange() {
        guard isStarted else { return }
        bgmStreamToken += 1
        rainStreamToken += 1
        tensionStreamToken += 1
        if !engine.isRunning {
            try? engine.start()
        }
        if let bgm = currentBGM {
            let track = bgm
            currentBGM = nil
            playBGM(track)
        }
        startRainLoop()
        if isTensionActive { setTensionActive(true) }
    }

    public func configureSessionAndStart() {
        #if os(iOS)
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {}
        #endif

        guard !isStarted else { return }
        do {
            try engine.start()
            isStarted = true
            preloadCoreSFXAsync()
            startRainLoop()
        } catch {
            isStarted = false
        }
    }

    public func playBGM(_ track: BOKKIBGMTrack) {
        if !isStarted { configureSessionAndStart() }
        guard isStarted, currentBGM != track, let url = track.resourceURL() else { return }
        currentBGM = track
        bgmStreamToken += 1
        let token = bgmStreamToken
        musicPlayer.stop()
        startGaplessStream(player: musicPlayer, url: url, isStillValid: { [weak self] in self?.bgmStreamToken == token })
        musicPlayer.play()
        applyMixLevels()
    }

    public func setTensionActive(_ active: Bool) {
        isTensionActive = active
        if active {
            if !tensionPlayer.isPlaying, let url = BOKKIBGMTrack.noirTension.resourceURL() {
                if !isStarted { configureSessionAndStart() }
                if isStarted {
                    tensionStreamToken += 1
                    let token = tensionStreamToken
                    startGaplessStream(player: tensionPlayer, url: url, isStillValid: { [weak self] in self?.tensionStreamToken == token && self?.isTensionActive == true })
                    tensionPlayer.play()
                }
            }
        } else {
            tensionStreamToken += 1
            tensionPlayer.stop()
        }
        applyMixLevels()
    }

    public func setCurtainMuffled(_ muffled: Bool) {
        curtainEQ.bands[0].bypass = !muffled
    }

    /// Plays a preloaded SFX strictly without main-thread disk I/O (`ISSUE-025`).
    /// If async preload is still warming up on cold launch, skips gracefully instead of stalling UI frames.
    public func playSFX(_ sfx: BOKKISFX) {
        guard settings.sfxVolume > 0.001 else { return }
        if !isStarted { configureSessionAndStart() }
        guard isStarted, engine.isRunning, let buffer = sfxBuffers[sfx], buffer.frameLength > 0 else { return }

        let player = sfxPlayers[nextSFXChannel % sfxPlayers.count]
        let outFmt = player.outputFormat(forBus: 0)
        guard buffer.format.channelCount == outFmt.channelCount,
              abs(buffer.format.sampleRate - outFmt.sampleRate) < 1.0 else { return }
        nextSFXChannel += 1
        player.stop()
        player.volume = settings.sfxVolume
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        player.play()
    }

    private func startRainLoop() {
        guard let url = BOKKIBGMTrack.midnightRain.resourceURL() else { return }
        rainStreamToken += 1
        let token = rainStreamToken
        rainPlayer.stop()
        startGaplessStream(player: rainPlayer, url: url, isStillValid: { [weak self] in self?.rainStreamToken == token })
        rainPlayer.play()
    }

    private func preloadCoreSFXAsync() {
        guard !isPreloadingSFX else { return }
        isPreloadingSFX = true
        let targetFormat = sfxFormat
        Task.detached(priority: .utility) {
            var loaded: [BOKKISFX: AVAudioPCMBuffer] = [:]
            for sfx in BOKKISFX.allCases {
                guard let url = sfx.resourceURL(),
                      let file = try? AVAudioFile(forReading: url),
                      let srcBuf = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)) else {
                    continue
                }
                do {
                    try file.read(into: srcBuf)
                } catch {
                    continue
                }
                guard srcBuf.frameLength > 0 else { continue }
                if srcBuf.format.channelCount == targetFormat.channelCount &&
                    abs(srcBuf.format.sampleRate - targetFormat.sampleRate) < 1.0 &&
                    srcBuf.format.commonFormat == targetFormat.commonFormat &&
                    srcBuf.format.isInterleaved == targetFormat.isInterleaved {
                    loaded[sfx] = srcBuf
                } else if let converter = AVAudioConverter(from: srcBuf.format, to: targetFormat) {
                    let ratio = targetFormat.sampleRate / max(1.0, srcBuf.format.sampleRate)
                    let outCap = AVAudioFrameCount(ceil(Double(srcBuf.frameLength) * ratio)) + 64
                    guard let outBuf = AVAudioPCMBuffer(pcmFormat: targetFormat, frameCapacity: outCap) else { continue }
                    var didProvide = false
                    var convErr: NSError?
                    converter.convert(to: outBuf, error: &convErr) { _, outStatus in
                        if didProvide {
                            outStatus.pointee = .endOfStream
                            return nil
                        }
                        didProvide = true
                        outStatus.pointee = .haveData
                        return srcBuf
                    }
                    if convErr == nil && outBuf.frameLength > 0 {
                        loaded[sfx] = outBuf
                    }
                }
            }
            await MainActor.run { [loaded] in
                for (k, v) in loaded { self.sfxBuffers[k] = v }
                self.isPreloadingSFX = false
            }
        }
    }

    /// Pre-schedules 2 back-to-back file passes off the render thread for gapless streaming (`ISSUE-025`),
    /// discarding any completion callback from invalidated generations!
    private func startGaplessStream(player: AVAudioPlayerNode, url: URL, isStillValid: @escaping @MainActor () -> Bool) {
        enqueueNextPass(player: player, url: url, isStillValid: isStillValid)
        enqueueNextPass(player: player, url: url, isStillValid: isStillValid)
    }

    private func enqueueNextPass(player: AVAudioPlayerNode, url: URL, isStillValid: @escaping @MainActor () -> Bool) {
        Task.detached(priority: .utility) { [weak self, weak player] in
            guard let file = try? AVAudioFile(forReading: url) else { return }
            await MainActor.run {
                guard let self, let player, isStillValid(), self.engine.isRunning else { return }
                player.scheduleFile(file, at: nil, completionCallbackType: .dataPlayedBack) { [weak self, weak player] _ in
                    Task { @MainActor in
                        guard let self, let player, isStillValid(), self.engine.isRunning else { return }
                        self.enqueueNextPass(player: player, url: url, isStillValid: isStillValid)
                    }
                }
            }
        }
    }

    private func applyMixLevels() {
        rainPlayer.volume = settings.rainVolume
        musicPlayer.volume = isTensionActive ? settings.bgmVolume * 0.45 : settings.bgmVolume
        tensionPlayer.volume = isTensionActive ? settings.bgmVolume * 0.85 : 0.0
        for p in sfxPlayers {
            p.volume = settings.sfxVolume
        }
    }
}
