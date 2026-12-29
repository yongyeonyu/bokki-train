import Foundation

public protocol KeyValueStoring: AnyObject {
    func data(forKey key: String) -> Data?
    func set(_ value: Data?, forKey key: String)
    func removeObject(forKey key: String)
}

public final class UserDefaultsStore: KeyValueStoring {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func data(forKey key: String) -> Data? {
        defaults.data(forKey: key)
    }

    public func set(_ value: Data?, forKey key: String) {
        if let value {
            defaults.set(value, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }

    public func removeObject(forKey key: String) {
        defaults.removeObject(forKey: key)
    }
}

public final class InMemoryStore: KeyValueStoring {
    private var storage: [String: Data] = [:]

    public init() {}

    public func data(forKey key: String) -> Data? {
        storage[key]
    }

    public func set(_ value: Data?, forKey key: String) {
        storage[key] = value
    }

    public func removeObject(forKey key: String) {
        storage.removeValue(forKey: key)
    }
}

public struct PlayerProgress: Codable, Sendable, Equatable {
    public var unlockedFullGame: Bool
    public var clearedPoliceChapterIds: Set<String>
    public var clearedThiefChapterIds: Set<String>
    public var collectedRelicIds: Set<String>
    public var raidBestSeconds: [String: Double]
    public var raidMedals: [String: String]
    public var bestRankByChapter: [String: String]
    public var bestStarsByChapter: [String: Int]
    public var hasCompletedFTUE: Bool
    public var earnedMedalIds: Set<String>
    public var collectedStampIds: Set<String>
    public var selectedLoadoutPolice: [String]
    public var selectedLoadoutThief: [String]
    public var totalMatchesPlayed: Int
    public var bestScoreCash: Int
    public var musicVolume: Double
    public var sfxVolume: Double
    /// Default false = Tactical 0.15x slow-mo during command drag; true = full pause.
    public var pauseOnCommand: Bool

    public static let defaultPoliceLoadout: [String] = [
        EquipmentKind.roadblock.rawValue,
        EquipmentKind.droneRecon.rawValue,
        EquipmentKind.verifyBoarding.rawValue
    ]

    public static let defaultThiefLoadout: [String] = [
        EquipmentKind.waitTaxi.rawValue,
        EquipmentKind.decoyBag.rawValue,
        EquipmentKind.cctvLoop.rawValue
    ]

    public init(
        unlockedFullGame: Bool = false,
        clearedPoliceChapterIds: Set<String> = [],
        clearedThiefChapterIds: Set<String> = [],
        collectedRelicIds: Set<String> = [],
        raidBestSeconds: [String: Double] = [:],
        raidMedals: [String: String] = [:],
        bestRankByChapter: [String: String] = [:],
        bestStarsByChapter: [String: Int] = [:],
        hasCompletedFTUE: Bool = false,
        earnedMedalIds: Set<String> = [],
        collectedStampIds: Set<String> = [],
        selectedLoadoutPolice: [String] = PlayerProgress.defaultPoliceLoadout,
        selectedLoadoutThief: [String] = PlayerProgress.defaultThiefLoadout,
        totalMatchesPlayed: Int = 0,
        bestScoreCash: Int = 0,
        musicVolume: Double = 0.65,
        sfxVolume: Double = 0.85,
        pauseOnCommand: Bool = false
    ) {
        self.unlockedFullGame = unlockedFullGame
        self.clearedPoliceChapterIds = clearedPoliceChapterIds
        self.clearedThiefChapterIds = clearedThiefChapterIds
        self.collectedRelicIds = collectedRelicIds
        self.raidBestSeconds = raidBestSeconds
        self.raidMedals = raidMedals
        self.bestRankByChapter = bestRankByChapter
        self.bestStarsByChapter = bestStarsByChapter
        self.hasCompletedFTUE = hasCompletedFTUE
        self.earnedMedalIds = earnedMedalIds
        self.collectedStampIds = collectedStampIds
        self.selectedLoadoutPolice = selectedLoadoutPolice
        self.selectedLoadoutThief = selectedLoadoutThief
        self.totalMatchesPlayed = totalMatchesPlayed
        self.bestScoreCash = bestScoreCash
        self.musicVolume = musicVolume
        self.sfxVolume = sfxVolume
        self.pauseOnCommand = pauseOnCommand
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        unlockedFullGame = try c.decodeIfPresent(Bool.self, forKey: .unlockedFullGame) ?? false
        clearedPoliceChapterIds = try c.decodeIfPresent(Set<String>.self, forKey: .clearedPoliceChapterIds) ?? []
        clearedThiefChapterIds = try c.decodeIfPresent(Set<String>.self, forKey: .clearedThiefChapterIds) ?? []
        collectedRelicIds = try c.decodeIfPresent(Set<String>.self, forKey: .collectedRelicIds) ?? []
        raidBestSeconds = try c.decodeIfPresent([String: Double].self, forKey: .raidBestSeconds) ?? [:]
        raidMedals = try c.decodeIfPresent([String: String].self, forKey: .raidMedals) ?? [:]
        bestRankByChapter = try c.decodeIfPresent([String: String].self, forKey: .bestRankByChapter) ?? [:]
        bestStarsByChapter = try c.decodeIfPresent([String: Int].self, forKey: .bestStarsByChapter) ?? [:]
        hasCompletedFTUE = try c.decodeIfPresent(Bool.self, forKey: .hasCompletedFTUE) ?? false
        earnedMedalIds = try c.decodeIfPresent(Set<String>.self, forKey: .earnedMedalIds) ?? []
        collectedStampIds = try c.decodeIfPresent(Set<String>.self, forKey: .collectedStampIds) ?? []
        selectedLoadoutPolice = try c.decodeIfPresent([String].self, forKey: .selectedLoadoutPolice) ?? Self.defaultPoliceLoadout
        selectedLoadoutThief = try c.decodeIfPresent([String].self, forKey: .selectedLoadoutThief) ?? Self.defaultThiefLoadout
        totalMatchesPlayed = try c.decodeIfPresent(Int.self, forKey: .totalMatchesPlayed) ?? 0
        bestScoreCash = try c.decodeIfPresent(Int.self, forKey: .bestScoreCash) ?? 0
        musicVolume = try c.decodeIfPresent(Double.self, forKey: .musicVolume) ?? 0.65
        sfxVolume = try c.decodeIfPresent(Double.self, forKey: .sfxVolume) ?? 0.85
        pauseOnCommand = try c.decodeIfPresent(Bool.self, forKey: .pauseOnCommand) ?? false
    }

    public var isFullGameUnlocked: Bool { unlockedFullGame }

    /// CH.01 free trial lets players choose BOTH Police and Thief! CH.02+ require full-game unlock.
    public func isChapterPlayable(_ chapter: ChapterDefinition, role: GameRole) -> Bool {
        if chapter.isFreeTrial {
            return true
        }
        return unlockedFullGame
    }

    public func isModePlayable(_ mode: GameMode) -> Bool {
        switch mode {
        case .campaign: return true
        case .treasureRaid, .sandbox: return unlockedFullGame
        }
    }

    public var isTrueEndingUnlocked: Bool {
        collectedRelicIds.count >= 6
    }

    public var clearedDistrictCount: Int {
        clearedPoliceChapterIds.union(clearedThiefChapterIds).count
    }

    public var policeCareerRank: PoliceCareerRank {
        PoliceCareerRank.rank(forClearedCount: clearedPoliceChapterIds.count)
    }

    public var thiefBountyTier: ThiefBountyTier {
        ThiefBountyTier.tier(forClearedCount: clearedThiefChapterIds.count)
    }
}

public final class PersistenceStore {
    public static let defaultKey = "com.gagagaga.player.progress.v1"

    private let store: KeyValueStoring
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public private(set) var progress: PlayerProgress

    public init(store: KeyValueStoring = UserDefaultsStore(), key: String = PersistenceStore.defaultKey) {
        self.store = store
        self.key = key
        if let raw = store.data(forKey: key),
           let decoded = try? decoder.decode(PlayerProgress.self, from: raw) {
            self.progress = decoded
        } else {
            self.progress = PlayerProgress()
        }
    }

    public func save() {
        if let data = try? encoder.encode(progress) {
            store.set(data, forKey: key)
        }
    }

    public func reset() {
        progress = PlayerProgress()
        store.removeObject(forKey: key)
    }

    public func setFullGameUnlocked(_ unlocked: Bool) {
        progress.unlockedFullGame = unlocked
        save()
    }

    public func recordOutcome(
        chapterId: String,
        role: GameRole,
        mode: GameMode,
        outcome: MatchOutcome,
        relicIdsClaimed: [String],
        rank: MatchRank? = nil,
        earnedMedalIds: [String] = [],
        earnedStampId: String? = nil
    ) {
        progress.totalMatchesPlayed += 1
        if outcome.scoreCash > progress.bestScoreCash {
            progress.bestScoreCash = outcome.scoreCash
        }
        for relicId in relicIdsClaimed {
            progress.collectedRelicIds.insert(relicId)
        }
        for medalId in earnedMedalIds {
            progress.earnedMedalIds.insert(medalId)
        }
        if let earnedStampId {
            progress.collectedStampIds.insert(earnedStampId)
        }
        if let rank {
            let prevRank = progress.bestRankByChapter[chapterId].flatMap(MatchRank.init(rawValue:))
            if prevRank == nil || rank > prevRank! {
                progress.bestRankByChapter[chapterId] = rank.rawValue
            }
        }
        if outcome.won {
            switch mode {
            case .campaign:
                if role == .police {
                    progress.clearedPoliceChapterIds.insert(chapterId)
                } else {
                    progress.clearedThiefChapterIds.insert(chapterId)
                }
            case .treasureRaid:
                if let prev = progress.raidBestSeconds[chapterId] {
                    progress.raidBestSeconds[chapterId] = min(prev, outcome.elapsedSeconds)
                } else {
                    progress.raidBestSeconds[chapterId] = outcome.elapsedSeconds
                }
                if let medal = outcome.raidMedal {
                    let existing = progress.raidMedals[chapterId]
                    if Self.medalRank(medal) > Self.medalRank(existing) {
                        progress.raidMedals[chapterId] = medal
                    }
                }
            case .sandbox:
                break
            }
        }
        save()
    }

    public func recordSummary(_ summary: ReplaySummary, role: GameRole, mode: GameMode, relicIdsClaimed: [String]) {
        if summary.earnedStars > 0 {
            let prev = progress.bestStarsByChapter[summary.chapterId] ?? 0
            if summary.earnedStars > prev {
                progress.bestStarsByChapter[summary.chapterId] = min(3, summary.earnedStars)
            }
        }
        recordOutcome(
            chapterId: summary.chapterId,
            role: role,
            mode: mode,
            outcome: summary.outcome,
            relicIdsClaimed: relicIdsClaimed,
            rank: summary.rank,
            earnedMedalIds: summary.earnedMedalIds,
            earnedStampId: summary.earnedStampId
        )
    }

    public func markFTUECompleted() {
        guard !progress.hasCompletedFTUE else { return }
        progress.hasCompletedFTUE = true
        save()
    }

    public var totalEarnedStars: Int {
        progress.bestStarsByChapter.values.reduce(0, +)
    }

    public func bestRank(for chapterId: String) -> MatchRank? {
        progress.bestRankByChapter[chapterId].flatMap(MatchRank.init(rawValue:))
    }

    public func selectedLoadout(for role: GameRole) -> [EquipmentKind] {
        let defaults: [EquipmentKind] = role == .police
            ? [.roadblock, .droneRecon, .verifyBoarding]
            : [.waitTaxi, .decoyBag, .cctvLoop]
        let raw = role == .police ? progress.selectedLoadoutPolice : progress.selectedLoadoutThief
        var parsed: [EquipmentKind] = []
        for item in raw.compactMap(EquipmentKind.init(rawValue:)) where item.ownerRole == role && !parsed.contains(item) {
            parsed.append(item)
            if parsed.count == 3 { break }
        }
        for fallback in defaults where parsed.count < 3 && !parsed.contains(fallback) {
            parsed.append(fallback)
        }
        return parsed
    }

    public func updateLoadout(role: GameRole, equipment: [EquipmentKind]) {
        var unique: [EquipmentKind] = []
        for item in equipment where item.ownerRole == role && !unique.contains(item) {
            unique.append(item)
            if unique.count == 3 { break }
        }
        guard !unique.isEmpty else { return }
        let clean = unique.map(\.rawValue)
        if role == .police {
            progress.selectedLoadoutPolice = clean
        } else {
            progress.selectedLoadoutThief = clean
        }
        save()
    }

    public func updateSettings(musicVolume: Double? = nil, sfxVolume: Double? = nil, pauseOnCommand: Bool? = nil) {
        if let musicVolume { progress.musicVolume = max(0, min(1, musicVolume)) }
        if let sfxVolume { progress.sfxVolume = max(0, min(1, sfxVolume)) }
        if let pauseOnCommand { progress.pauseOnCommand = pauseOnCommand }
        save()
    }

    public func isChapterPlayable(_ chapter: ChapterDefinition, role: GameRole) -> Bool {
        progress.isChapterPlayable(chapter, role: role)
    }

    public var isTrueEndingUnlocked: Bool {
        progress.isTrueEndingUnlocked
    }

    private static func medalRank(_ medal: String?) -> Int {
        switch medal {
        case "Gold", "금메달": return 3
        case "Silver", "은메달": return 2
        case "Bronze", "동메달": return 1
        default: return 0
        }
    }
}
