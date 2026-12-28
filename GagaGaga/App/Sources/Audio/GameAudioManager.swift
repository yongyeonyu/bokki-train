import Foundation
import AVFAudio
import UIKit
import GagaCore

enum BGMState: Equatable {
    case calm
    case chase
    case climax
}

enum AmbientBed: Equatable {
    case none
    case rain
    case cityDawn
    case harborNight
}

enum GagaSFX: String, CaseIterable {
    case radioSquelch     = "sfx_radio_squelch"
    case taxiDispatch     = "sfx_taxi_dispatch"
    case sirenPulse       = "sfx_siren_pulse"
    case cuffArrest       = "sfx_cuff_arrest"
    case escapeCar        = "sfx_escape_car"
    case revealStinger    = "sfx_reveal_stinger_3hit"
    case radarCold        = "sfx_treasure_radar_cold"
    case radarWarm        = "sfx_treasure_radar_warm"
    case radarHot         = "sfx_treasure_radar_hot"
    case treasureFound    = "sfx_treasure_found"
    case heartbeatSlowMo  = "sfx_heartbeat_slowmo"
    case uiTap            = "sfx_ui_tap"
    case uiConfirm        = "sfx_ui_confirm"
    case uiAlert          = "sfx_ui_alert"
    case bluffCancel      = "sfx_bluff_cancel"
    case cameraShutter    = "sfx_camera_shutter"
    case nearMissWhoosh   = "sfx_nearmiss_whoosh"
    case cutInObjection   = "sfx_cutin_objection"
    case critDig          = "sfx_crit_dig"
    case comboUp          = "sfx_combo_up"
    case stampSlam        = "sfx_stamp_slam"
    case droneScan        = "sfx_drone_scan"
    // Character radio/voice blips & tactical/harbor SFX
    case voiceTaesu       = "sfx_voice_taesu"
    case voiceDonggu      = "sfx_voice_donggu"
    case voiceQ           = "sfx_voice_q"
    case voiceFemale      = "sfx_voice_female"
    case orderWhoosh      = "sfx_order_whoosh"
    case bridgeHorn       = "sfx_bridge_horn"
}

@MainActor
final class GameAudioManager: ObservableObject {
    static let shared = GameAudioManager()

    /// Pulses briefly `true` on radio squelch & character voice blips so HUD waveforms can animate live.
    @Published private(set) var isSpeakingPulse: Bool = false

    private let audioQueue = DispatchQueue(label: "com.bokki.gagagaga.audio", qos: .userInitiated)

    // Primary BGM engine with real-time low-pass EQ filter (slow-mo / cut-in sweep)
    private let bgmEngine = AVAudioEngine()
    private let bgmSubmixer = AVAudioMixerNode()
    private let bgmLowPassEQ = AVAudioUnitEQ(numberOfBands: 1)
    private let invNode = AVAudioPlayerNode()
    private let chsNode = AVAudioPlayerNode()
    private let clxNode = AVAudioPlayerNode()
    private var invBuffer: AVAudioPCMBuffer?
    private var chsBuffer: AVAudioPCMBuffer?
    private var clxBuffer: AVAudioPCMBuffer?
    private var isEngineConfigured: Bool = false
    private var useEngineForBGM: Bool = false
    private var configObserver: NSObjectProtocol?

    // Fallback AVAudioPlayers for BGM stems (used only if AVAudioEngine fails to start)
    private var bgmInvestigate: AVAudioPlayer?
    private var bgmChase: AVAudioPlayer?
    private var bgmClimax: AVAudioPlayer?

    // Ambient biome loop beds (always smooth AVAudioPlayer crossfades)
    private var ambRain: AVAudioPlayer?
    private var ambCityDawn: AVAudioPlayer?
    private var ambHarborNight: AVAudioPlayer?

    // Heartbeat & SFX players
    private var heartbeatPlayer: AVAudioPlayer?
    private var sfxPlayers: [GagaSFX: AVAudioPlayer] = [:]
    private var pitchedPools: [GagaSFX: [AVAudioPlayer]] = [:]
    private var pitchedPoolCursor: [GagaSFX: Int] = [:]

    // Dynamic ramp state for AVAudioEngine crossfades & log-frequency filter sweep
    private static let openCutoffHz: Float = 18_000
    private static let slowMoCutoffHz: Float = 900
    private static let pitchVariationRange: ClosedRange<Float> = 0.94...1.06
    private static let voiceBlipCooldown: TimeInterval = 0.055

    private var rampTimer: Timer?
    private var currentInvGain: Float = 0
    private var rampStartInvGain: Float = 0
    private var targetInvGain: Float = 0
    private var currentChsGain: Float = 0
    private var rampStartChsGain: Float = 0
    private var targetChsGain: Float = 0
    private var currentClxGain: Float = 0
    private var rampStartClxGain: Float = 0
    private var targetClxGain: Float = 0
    private var currentCutoffHz: Float = GameAudioManager.openCutoffHz
    private var rampStartCutoffHz: Float = GameAudioManager.openCutoffHz
    private var targetCutoffHz: Float = GameAudioManager.openCutoffHz
    private var gainRampDuration: TimeInterval = 0.25
    private var filterRampDuration: TimeInterval = 0.22
    private var rampElapsed: TimeInterval = 0

    // State
    private var musicVolume: Float = 0.65
    private var sfxVolume: Float = 0.85
    private var bgmState: BGMState = .calm
    private var activeAmbient: AmbientBed = .none
    private var layerRainUnderAmbient: Bool = false
    private var isSlowMoActive: Bool = false
    private var isFilterActive: Bool = false
    private var activeSlowMoCutoffHz: Float = GameAudioManager.slowMoCutoffHz
    private var isPrepared: Bool = false
    private var wantsBGMPlaying: Bool = false
    private var lastVoiceBlipTime: TimeInterval = 0
    private var speakingPulseTask: Task<Void, Never>?

    private init() {
        prepare()
    }

    deinit {
        rampTimer?.invalidate()
        speakingPulseTask?.cancel()
        if let observer = configObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    // MARK: - Setup

    func prepare() {
        guard !isPrepared else { return }
        isPrepared = true

        audioQueue.async { [weak self] in
            do {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.ambient, options: [.mixWithOthers])
                try session.setActive(true)
            } catch {
                // Continue gracefully in silent/headless simulator environments
            }

            let invBuf = Self.loadPCMBuffer(name: "bgm_investigate", ext: "m4a")
            let chsBuf = Self.loadPCMBuffer(name: "bgm_chase", ext: "m4a")
            let clxBuf = Self.loadPCMBuffer(name: "bgm_fever_climax", ext: "m4a")

            let rain = Self.loadPlayer(name: "bgm_rain_ambient", ext: "m4a", loops: -1)
            let dawn = Self.loadPlayer(name: "amb_city_dawn", ext: "m4a", loops: -1)
            let harbor = Self.loadPlayer(name: "amb_harbor_night", ext: "m4a", loops: -1)
            let hb = Self.loadPlayer(name: GagaSFX.heartbeatSlowMo.rawValue, ext: "wav", loops: -1)

            let pooledCases: Set<GagaSFX> = [.uiTap, .voiceTaesu, .voiceDonggu, .voiceQ, .voiceFemale]
            var map: [GagaSFX: AVAudioPlayer] = [:]
            var pools: [GagaSFX: [AVAudioPlayer]] = [:]

            for sfx in GagaSFX.allCases where sfx != .heartbeatSlowMo {
                if pooledCases.contains(sfx) {
                    var pool: [AVAudioPlayer] = []
                    for _ in 0..<3 {
                        if let p = Self.loadPlayer(name: sfx.rawValue, ext: "wav", loops: 0, enableRate: true) {
                            pool.append(p)
                        }
                    }
                    if let first = pool.first {
                        map[sfx] = first
                        pools[sfx] = pool
                    }
                } else if let p = Self.loadPlayer(name: sfx.rawValue, ext: "wav", loops: 0) {
                    map[sfx] = p
                }
            }

            Task { @MainActor [weak self] in
                guard let self else { return }
                self.invBuffer = invBuf
                self.chsBuffer = chsBuf
                self.clxBuffer = clxBuf
                self.ambRain = rain
                self.ambCityDawn = dawn
                self.ambHarborNight = harbor
                self.heartbeatPlayer = hb
                self.sfxPlayers = map
                self.pitchedPools = pools

                if !self.setupBGMEngineIfPossible() {
                    self.setupFallbackBGMPlayers()
                }
                self.observeAudioConfigurationChanges()

                if self.wantsBGMPlaying {
                    self.ensureBGMAndAmbientPlaying()
                }
                self.applyVolumes(fadeDuration: 0.25)
            }
        }
    }

    private func setupBGMEngineIfPossible() -> Bool {
        guard let invBuf = invBuffer, let chsBuf = chsBuffer, let clxBuf = clxBuffer else {
            return false
        }
        guard !isEngineConfigured else { return useEngineForBGM }

        // Configure single low-pass EQ band sweeping 18 kHz <-> 900 Hz
        if let band = bgmLowPassEQ.bands.first {
            band.filterType = .lowPass
            band.frequency = Self.openCutoffHz
            band.bandwidth = 0.7
            band.gain = 0
            band.bypass = false
        }

        bgmEngine.attach(invNode)
        bgmEngine.attach(chsNode)
        bgmEngine.attach(clxNode)
        bgmEngine.attach(bgmSubmixer)
        bgmEngine.attach(bgmLowPassEQ)

        bgmEngine.connect(invNode, to: bgmSubmixer, format: invBuf.format)
        bgmEngine.connect(chsNode, to: bgmSubmixer, format: chsBuf.format)
        bgmEngine.connect(clxNode, to: bgmSubmixer, format: clxBuf.format)
        bgmEngine.connect(bgmSubmixer, to: bgmLowPassEQ, format: nil)
        bgmEngine.connect(bgmLowPassEQ, to: bgmEngine.mainMixerNode, format: nil)

        invNode.volume = 0
        chsNode.volume = 0
        clxNode.volume = 0
        bgmEngine.prepare()
        isEngineConfigured = true

        do {
            try bgmEngine.start()
            scheduleLoopingBuffers()
            useEngineForBGM = true
            return true
        } catch {
            bgmEngine.stop()
            useEngineForBGM = false
            return false
        }
    }

    private func scheduleLoopingBuffers() {
        if let invBuf = invBuffer {
            invNode.stop()
            invNode.scheduleBuffer(invBuf, at: nil, options: .loops, completionHandler: nil)
        }
        if let chsBuf = chsBuffer {
            chsNode.stop()
            chsNode.scheduleBuffer(chsBuf, at: nil, options: .loops, completionHandler: nil)
        }
        if let clxBuf = clxBuffer {
            clxNode.stop()
            clxNode.scheduleBuffer(clxBuf, at: nil, options: .loops, completionHandler: nil)
        }
    }

    private func setupFallbackBGMPlayers() {
        guard bgmInvestigate == nil && bgmChase == nil && bgmClimax == nil else { return }
        bgmInvestigate = Self.loadPlayer(name: "bgm_investigate", ext: "m4a", loops: -1)
        bgmChase = Self.loadPlayer(name: "bgm_chase", ext: "m4a", loops: -1)
        bgmClimax = Self.loadPlayer(name: "bgm_fever_climax", ext: "m4a", loops: -1)
        useEngineForBGM = false
    }

    private func observeAudioConfigurationChanges() {
        guard configObserver == nil else { return }
        configObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange,
            object: bgmEngine,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.useEngineForBGM else { return }
                do {
                    if !self.bgmEngine.isRunning {
                        try self.bgmEngine.start()
                    }
                    self.scheduleLoopingBuffers()
                    if self.wantsBGMPlaying {
                        self.ensureBGMAndAmbientPlaying()
                    }
                    self.applyVolumes(fadeDuration: 0.20)
                } catch {
                    self.useEngineForBGM = false
                    self.setupFallbackBGMPlayers()
                    if self.wantsBGMPlaying {
                        self.ensureBGMAndAmbientPlaying()
                    }
                    self.applyVolumes(fadeDuration: 0.20)
                }
            }
        }
    }

    private nonisolated static func resourceURL(name: String, ext: String) -> URL? {
        Bundle.main.url(forResource: name, withExtension: ext, subdirectory: "Audio")
            ?? Bundle.main.url(forResource: name, withExtension: ext)
    }

    private nonisolated static func loadPCMBuffer(name: String, ext: String) -> AVAudioPCMBuffer? {
        guard let url = resourceURL(name: name, ext: ext),
              let file = try? AVAudioFile(forReading: url) else { return nil }
        let frameCount = AVAudioFrameCount(file.length)
        guard frameCount > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: frameCount) else {
            return nil
        }
        do {
            try file.read(into: buffer)
            return buffer
        } catch {
            return nil
        }
    }

    private nonisolated static func loadPlayer(name: String, ext: String, loops: Int, enableRate: Bool = false) -> AVAudioPlayer? {
        guard let url = resourceURL(name: name, ext: ext),
              let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
        player.numberOfLoops = loops
        player.volume = 0
        player.enableRate = enableRate
        player.prepareToPlay()
        return player
    }

    // MARK: - Volumes & Music State

    func setVolumes(music: Double, sfx: Double) {
        musicVolume = Float(max(0, min(1, music)))
        sfxVolume = Float(max(0, min(1, sfx)))
        applyVolumes(fadeDuration: 0.15)
    }

    func startBGM(rain: Bool, chase: Bool) {
        startBGM(rain: rain, state: chase ? .chase : .calm)
    }

    func startBGM(rain: Bool, state: BGMState) {
        wantsBGMPlaying = true
        activeAmbient = rain ? .rain : .none
        layerRainUnderAmbient = false
        bgmState = state
        ensureBGMAndAmbientPlaying()
        applyVolumes(fadeDuration: 0.65)
    }

    /// Start biome-matched match audio (BGM + seamless ambient bed crossfade).
    func startMatchAudio(biome: BiomeKind, timeOfDay: TimeOfDay, state: BGMState = .calm) {
        startMatchAudio(biomeTag: biome.rawValue, timeOfDay: timeOfDay, state: state)
    }

    /// Start biome-matched match audio from a chapter `biomeTag` string + `TimeOfDay`.
    /// - coastal/harbor/busan -> `amb_harbor_night.m4a`
    /// - dawn/historic/gyeongju -> `amb_city_dawn.m4a`
    /// - rain/noir/default -> `bgm_rain_ambient.m4a`
    func startMatchAudio(biomeTag: String, timeOfDay: TimeOfDay, state: BGMState = .calm) {
        wantsBGMPlaying = true
        bgmState = state

        let tag = biomeTag.lowercased()
        let selected: AmbientBed
        if tag.contains("harbor") || tag.contains("coast") || tag.contains("busan") || tag.contains("port") || tag.contains("sea") {
            selected = .harborNight
        } else if timeOfDay == .dawn
                    || tag.contains("dawn")
                    || tag.contains("historic")
                    || tag.contains("gyeongju")
                    || tag.contains("hanok")
                    || tag.contains("rural") {
            selected = .cityDawn
        } else {
            // rain / noir / default
            selected = .rain
        }

        activeAmbient = selected
        layerRainUnderAmbient = (timeOfDay == .nightRain && selected != .rain)
        ensureBGMAndAmbientPlaying()
        applyVolumes(fadeDuration: 0.75)
    }

    func setBGMState(_ state: BGMState) {
        guard bgmState != state else { return }
        bgmState = state
        applyVolumes(fadeDuration: state == .climax ? 0.55 : 0.70)
    }

    func setChaseIntensity(_ chasing: Bool) {
        setBGMState(chasing ? .chase : .calm)
    }

    // MARK: - Slow-Mo Heartbeat & Real-Time Low-Pass Filter

    func setSlowMoHeartbeat(_ active: Bool) {
        isSlowMoActive = active
        setSlowMoFilter(active, cutoffHz: Self.slowMoCutoffHz, duration: active ? 0.18 : 0.24)
        applyVolumes(fadeDuration: active ? 0.16 : 0.20)
        guard let hb = heartbeatPlayer else { return }
        if active {
            if !hb.isPlaying { hb.currentTime = 0; hb.play() }
            hb.setVolume(sfxVolume * 0.65, fadeDuration: 0.18)
        } else {
            hb.setVolume(0, fadeDuration: 0.22)
        }
    }

    /// Smoothly sweeps the BGM low-pass EQ cutoff (18000 Hz <-> 900 Hz) for slow-mo or cut-ins.
    /// Falls back automatically to gentle BGM volume ducking if `AVAudioEngine` is unavailable.
    func setSlowMoFilter(_ active: Bool, cutoffHz: Float = 900, duration: TimeInterval = 0.20) {
        isFilterActive = active
        activeSlowMoCutoffHz = max(250, min(Self.openCutoffHz, cutoffHz))
        targetCutoffHz = active ? activeSlowMoCutoffHz : Self.openCutoffHz
        filterRampDuration = max(0.05, duration)
        if useEngineForBGM {
            startRampTimerIfNeeded()
        } else {
            applyVolumes(fadeDuration: filterRampDuration)
        }
    }

    func stopAll() {
        wantsBGMPlaying = false
        rampTimer?.invalidate()
        rampTimer = nil
        speakingPulseTask?.cancel()
        isSpeakingPulse = false
        isSlowMoActive = false
        isFilterActive = false
        targetCutoffHz = Self.openCutoffHz
        currentCutoffHz = Self.openCutoffHz
        bgmLowPassEQ.bands.first?.frequency = Self.openCutoffHz

        if useEngineForBGM {
            invNode.pause()
            chsNode.pause()
            clxNode.pause()
        }
        bgmInvestigate?.stop()
        bgmChase?.stop()
        bgmClimax?.stop()
        ambRain?.stop()
        ambCityDawn?.stop()
        ambHarborNight?.stop()
        heartbeatPlayer?.stop()
    }

    // MARK: - Internal Playback & Ramping

    private func ensureBGMAndAmbientPlaying() {
        if useEngineForBGM {
            if !bgmEngine.isRunning {
                do {
                    try bgmEngine.start()
                    scheduleLoopingBuffers()
                } catch {
                    useEngineForBGM = false
                    setupFallbackBGMPlayers()
                }
            }
            if useEngineForBGM {
                if !invNode.isPlaying { invNode.play() }
                if !chsNode.isPlaying { chsNode.play() }
                if !clxNode.isPlaying { clxNode.play() }
            }
        }
        if !useEngineForBGM {
            if bgmInvestigate?.isPlaying == false { bgmInvestigate?.play() }
            if bgmChase?.isPlaying == false { bgmChase?.play() }
            if bgmClimax?.isPlaying == false { bgmClimax?.play() }
        }

        if (activeAmbient == .rain || layerRainUnderAmbient), ambRain?.isPlaying == false {
            ambRain?.play()
        }
        if activeAmbient == .cityDawn, ambCityDawn?.isPlaying == false {
            ambCityDawn?.play()
        }
        if activeAmbient == .harborNight, ambHarborNight?.isPlaying == false {
            ambHarborNight?.play()
        }
    }

    private func applyVolumes(fadeDuration: TimeInterval) {
        // When engine EQ is live, keep music fuller during slow-mo since the 900 Hz LPF carves room naturally;
        // on AVAudioPlayer fallback, duck more deeply so the heartbeat punches clearly.
        let slowMoDuck: Float
        if isSlowMoActive {
            slowMoDuck = useEngineForBGM ? 0.54 : 0.36
        } else if isFilterActive && !useEngineForBGM {
            slowMoDuck = 0.52
        } else {
            slowMoDuck = 1.0
        }

        let invScale: Float
        let chsScale: Float
        let clxScale: Float
        switch bgmState {
        case .calm:
            invScale = 0.72
            chsScale = 0.0
            clxScale = 0.0
        case .chase:
            invScale = 0.18
            chsScale = 0.85
            clxScale = 0.0
        case .climax:
            invScale = 0.0
            chsScale = 0.24
            clxScale = 0.90
        }

        targetInvGain = musicVolume * invScale * slowMoDuck
        targetChsGain = musicVolume * chsScale * slowMoDuck
        targetClxGain = musicVolume * clxScale * slowMoDuck
        gainRampDuration = max(0.04, fadeDuration)

        if useEngineForBGM {
            startRampTimerIfNeeded()
        } else {
            bgmInvestigate?.setVolume(targetInvGain, fadeDuration: fadeDuration)
            bgmChase?.setVolume(targetChsGain, fadeDuration: fadeDuration)
            bgmClimax?.setVolume(targetClxGain, fadeDuration: fadeDuration)
        }

        // Crossfade biome ambient beds cleanly
        let rainTarget: Float
        if activeAmbient == .rain {
            rainTarget = musicVolume * 0.42 * slowMoDuck
        } else if layerRainUnderAmbient {
            rainTarget = musicVolume * 0.24 * slowMoDuck
        } else {
            rainTarget = 0.0
        }
        let dawnTarget: Float = (activeAmbient == .cityDawn) ? musicVolume * 0.44 * slowMoDuck : 0.0
        let harborTarget: Float = (activeAmbient == .harborNight) ? musicVolume * 0.46 * slowMoDuck : 0.0

        ambRain?.setVolume(rainTarget, fadeDuration: fadeDuration)
        ambCityDawn?.setVolume(dawnTarget, fadeDuration: fadeDuration)
        ambHarborNight?.setVolume(harborTarget, fadeDuration: fadeDuration)
    }

    private func startRampTimerIfNeeded() {
        rampStartInvGain = currentInvGain
        rampStartChsGain = currentChsGain
        rampStartClxGain = currentClxGain
        rampStartCutoffHz = currentCutoffHz
        rampElapsed = 0
        guard rampTimer == nil else { return }
        let stepInterval: TimeInterval = 1.0 / 60.0

        let timer = Timer(timeInterval: stepInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.rampElapsed += stepInterval
                let gT = min(1.0, self.rampElapsed / max(0.04, self.gainRampDuration))
                let fT = min(1.0, self.rampElapsed / max(0.05, self.filterRampDuration))

                // Smooth ease-out interpolation for gains
                let gEase = Float(1.0 - pow(1.0 - gT, 2.0))
                self.currentInvGain = self.rampStartInvGain + (self.targetInvGain - self.rampStartInvGain) * gEase
                self.currentChsGain = self.rampStartChsGain + (self.targetChsGain - self.rampStartChsGain) * gEase
                self.currentClxGain = self.rampStartClxGain + (self.targetClxGain - self.rampStartClxGain) * gEase
                self.invNode.volume = self.currentInvGain
                self.chsNode.volume = self.currentChsGain
                self.clxNode.volume = self.currentClxGain

                // Log-frequency interpolation so the 18 kHz <-> 900 Hz sweep sounds musically even
                let fEase = Float(1.0 - pow(1.0 - fT, 2.2))
                let logStart = logf(max(100, self.rampStartCutoffHz))
                let logTarget = logf(max(100, self.targetCutoffHz))
                self.currentCutoffHz = expf(logStart + (logTarget - logStart) * fEase)
                self.bgmLowPassEQ.bands.first?.frequency = self.currentCutoffHz

                if gT >= 1.0 && fT >= 1.0 {
                    self.rampTimer?.invalidate()
                    self.rampTimer = nil
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        rampTimer = timer
    }

    // MARK: - SFX & Voice Playback

    func play(_ sfx: GagaSFX, volumeScale: Float = 1.0, haptic: UIImpactFeedbackGenerator.FeedbackStyle? = nil) {
        if let haptic {
            let gen = UIImpactFeedbackGenerator(style: haptic)
            gen.impactOccurred()
        }
        guard sfxVolume > 0.01 else { return }

        if sfx == .radioSquelch || Self.isVoiceBlip(sfx) {
            triggerSpeakingPulse()
        }

        if let pool = pitchedPools[sfx], !pool.isEmpty {
            let idx = (pitchedPoolCursor[sfx] ?? 0) % pool.count
            pitchedPoolCursor[sfx] = (idx + 1) % pool.count
            let player = pool[idx]
            player.rate = Float.random(in: Self.pitchVariationRange)
            player.volume = min(1.0, sfxVolume * volumeScale)
            player.currentTime = 0
            player.play()
            return
        }

        guard let player = sfxPlayers[sfx] else { return }
        player.volume = min(1.0, sfxVolume * volumeScale)
        player.currentTime = 0
        player.play()
    }

    /// UI tap with subtle organic micro-pitch variation (`0.94...1.06`).
    func playUITap(volumeScale: Float = 1.0, haptic: UIImpactFeedbackGenerator.FeedbackStyle? = nil) {
        play(.uiTap, volumeScale: volumeScale, haptic: haptic)
    }

    /// Character radio/dialogue voice blip with ~55ms anti-buzz cooldown, micro-pitch variation, and HUD pulse.
    func playVoiceBlip(for speaker: CharacterSpeaker, volumeScale: Float = 0.72) {
        let now = ProcessInfo.processInfo.systemUptime
        guard (now - lastVoiceBlipTime) >= Self.voiceBlipCooldown else { return }
        lastVoiceBlipTime = now

        let sfx: GagaSFX
        let speakerGain: Float
        switch speaker {
        case .taesu, .taesik, .taeo, .baeChairman:
            sfx = .voiceTaesu
            speakerGain = 1.0
        case .donggu, .culprit, .pilgu, .mincheol, .professor, .chaDaeri:
            sfx = .voiceDonggu
            speakerGain = 0.95
        case .q:
            sfx = .voiceQ
            speakerGain = 0.86
        case .okbun, .haejin, .myeongja, .sora, .chobora, .miran, .bomi:
            sfx = .voiceFemale
            speakerGain = 0.92
        case .narrator:
            sfx = .voiceQ
            speakerGain = 0.40
        }

        play(sfx, volumeScale: volumeScale * speakerGain)
    }

    /// Crisp tactical air-whip dispatch whoosh when issuing unit movement/orders.
    func playOrderWhoosh(volumeScale: Float = 0.90, haptic: UIImpactFeedbackGenerator.FeedbackStyle? = .light) {
        play(.orderWhoosh, volumeScale: volumeScale, haptic: haptic)
    }

    /// Deep resonant harbor drawbridge warning horn.
    func playBridgeHorn(volumeScale: Float = 0.95, haptic: UIImpactFeedbackGenerator.FeedbackStyle? = .heavy) {
        play(.bridgeHorn, volumeScale: volumeScale, haptic: haptic)
    }

    private static func isVoiceBlip(_ sfx: GagaSFX) -> Bool {
        switch sfx {
        case .voiceTaesu, .voiceDonggu, .voiceQ, .voiceFemale: return true
        default: return false
        }
    }

    private func triggerSpeakingPulse() {
        isSpeakingPulse = true
        speakingPulseTask?.cancel()
        speakingPulseTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(125))
            guard !Task.isCancelled else { return }
            self?.isSpeakingPulse = false
        }
    }
}
