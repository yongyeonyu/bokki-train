import Foundation

public struct ReplaySummary: Codable, Sendable, Equatable {
    public let chapterId: String
    public let chapterTitle: String
    public let districtName: String
    public let outcome: MatchOutcome
    public let topHighlights: [HighlightEvent]
    public let surroundPeakPercent: Double
    public let totalBluffsSucceeded: Int
    public let totalTreasuresFound: Int
    public let snapshotCount: Int
    public let shareHeadline: String
    public let rank: MatchRank
    public let earnedMedalIds: [String]
    public let earnedStampId: String?
    public let peakDramaticTimestamp: Double
    public let peakDramaticCaption: String
    public let peakDramaticNodeId: Int?
    public let comboPeak: Double
    public let nearMissCount: Int
    public let criticalDigCount: Int
    public let earnedStars: Int
    public let missions: [MatchMissionStatus]

    public init(
        chapterId: String,
        chapterTitle: String,
        districtName: String,
        outcome: MatchOutcome,
        topHighlights: [HighlightEvent],
        surroundPeakPercent: Double,
        totalBluffsSucceeded: Int,
        totalTreasuresFound: Int,
        snapshotCount: Int,
        shareHeadline: String,
        rank: MatchRank = .b,
        earnedMedalIds: [String] = [],
        earnedStampId: String? = nil,
        peakDramaticTimestamp: Double = 0,
        peakDramaticCaption: String = "",
        peakDramaticNodeId: Int? = nil,
        comboPeak: Double = 1.0,
        nearMissCount: Int = 0,
        criticalDigCount: Int = 0,
        earnedStars: Int = 0,
        missions: [MatchMissionStatus] = []
    ) {
        self.chapterId = chapterId
        self.chapterTitle = chapterTitle
        self.districtName = districtName
        self.outcome = outcome
        self.topHighlights = topHighlights
        self.surroundPeakPercent = surroundPeakPercent
        self.totalBluffsSucceeded = totalBluffsSucceeded
        self.totalTreasuresFound = totalTreasuresFound
        self.snapshotCount = snapshotCount
        self.shareHeadline = shareHeadline
        self.rank = rank
        self.earnedMedalIds = earnedMedalIds
        self.earnedStampId = earnedStampId
        self.peakDramaticTimestamp = peakDramaticTimestamp
        self.peakDramaticCaption = peakDramaticCaption
        self.peakDramaticNodeId = peakDramaticNodeId
        self.comboPeak = comboPeak
        self.nearMissCount = nearMissCount
        self.criticalDigCount = criticalDigCount
        self.earnedStars = earnedStars
        self.missions = missions
    }
}

public final class ReplayRecorder {
    public static let sampleInterval: Double = 0.5
    public static let maxSnapshots: Int = 1800

    public private(set) var snapshots: [ReplaySnapshot] = []
    public private(set) var highlights: [HighlightEvent] = []
    public private(set) var surroundPeakPercent: Double = 0

    // Peak dramatic moment & dopamine summary metadata
    public private(set) var peakDramaticTimestamp: Double = 0
    public private(set) var peakDramaticCaption: String = ""
    public private(set) var peakDramaticNodeId: Int?
    private var peakDramaticPriority: Int = -1

    public private(set) var lastRank: MatchRank = .b
    public private(set) var lastEarnedMedalIds: [String] = []
    public private(set) var lastEarnedStampId: String?
    public private(set) var lastComboPeak: Double = 1.0
    public private(set) var lastNearMissCount: Int = 0
    public private(set) var lastCriticalDigCount: Int = 0
    public private(set) var lastEarnedStars: Int = 0
    public private(set) var lastMissions: [MatchMissionStatus] = []

    private var nextSampleTime: Double = 0
    private var highlightCounter: Int = 0

    public init() {}

    public func reset() {
        snapshots.removeAll(keepingCapacity: true)
        highlights.removeAll(keepingCapacity: true)
        surroundPeakPercent = 0
        peakDramaticTimestamp = 0
        peakDramaticCaption = ""
        peakDramaticNodeId = nil
        peakDramaticPriority = -1
        lastRank = .b
        lastEarnedMedalIds = []
        lastEarnedStampId = nil
        lastComboPeak = 1.0
        lastNearMissCount = 0
        lastCriticalDigCount = 0
        lastEarnedStars = 0
        lastMissions = []
        nextSampleTime = 0
        highlightCounter = 0
    }

    public func configureMatchMetrics(
        rank: MatchRank,
        earnedMedalIds: [String],
        earnedStampId: String?,
        comboPeak: Double,
        nearMissCount: Int,
        criticalDigCount: Int,
        earnedStars: Int = 0,
        missions: [MatchMissionStatus] = []
    ) {
        self.lastRank = rank
        self.lastEarnedMedalIds = earnedMedalIds
        self.lastEarnedStampId = earnedStampId
        self.lastComboPeak = comboPeak
        self.lastNearMissCount = nearMissCount
        self.lastCriticalDigCount = criticalDigCount
        self.lastEarnedStars = earnedStars
        self.lastMissions = missions
    }

    public func recordSnapshotIfNeeded(_ snapshot: ReplaySnapshot) {
        if snapshot.surroundPercent > surroundPeakPercent {
            surroundPeakPercent = snapshot.surroundPercent
        }
        guard snapshot.time >= nextSampleTime else { return }
        if snapshots.count >= Self.maxSnapshots {
            snapshots.removeFirst()
        }
        snapshots.append(snapshot)
        nextSampleTime = snapshot.time + Self.sampleInterval
    }

    public func forceSnapshot(_ snapshot: ReplaySnapshot) {
        if snapshot.surroundPercent > surroundPeakPercent {
            surroundPeakPercent = snapshot.surroundPercent
        }
        if snapshots.count >= Self.maxSnapshots {
            snapshots.removeFirst()
        }
        snapshots.append(snapshot)
    }

    public func recordHighlight(
        timestamp: Double,
        kind: HighlightKind,
        title: String,
        detail: String,
        nodeId: Int? = nil
    ) {
        highlightCounter += 1
        highlights.append(
            HighlightEvent(
                id: "hl_\(highlightCounter)",
                timestamp: timestamp,
                kind: kind,
                title: title,
                detail: detail,
                nodeId: nodeId
            )
        )
        let prio = Self.priority(kind)
        if prio > peakDramaticPriority {
            peakDramaticPriority = prio
            peakDramaticTimestamp = timestamp
            peakDramaticCaption = "\(title) — \(detail)"
            peakDramaticNodeId = nodeId
        }
    }

    public func buildSummary(
        outcome: MatchOutcome,
        chapter: ChapterDefinition,
        rank: MatchRank? = nil,
        earnedMedalIds: [String]? = nil,
        earnedStampId: String? = nil,
        comboPeak: Double? = nil,
        nearMissCount: Int? = nil,
        criticalDigCount: Int? = nil
    ) -> ReplaySummary {
        let ranked = highlights.sorted { a, b in
            Self.priority(a.kind) > Self.priority(b.kind) ||
            (Self.priority(a.kind) == Self.priority(b.kind) && a.timestamp < b.timestamp)
        }
        let top3 = Array(ranked.prefix(3))
        let resultWord = outcome.won ? "승리" : "패배"
        let mins = Int(outcome.elapsedSeconds) / 60
        let secs = Int(outcome.elapsedSeconds) % 60
        let timeStr = String(format: "%02d:%02d", mins, secs)
        let finalRank = rank ?? lastRank
        let headline = "[가가 가가?] \(chapter.districtName) · \(chapter.title) — \(outcome.winner.displayName) \(resultWord) [\(finalRank.shortLabel)] (\(timeStr))"

        let peakTs = peakDramaticPriority >= 0 ? peakDramaticTimestamp : outcome.elapsedSeconds
        let peakCap = peakDramaticCaption.isEmpty ? outcome.reason : peakDramaticCaption
        let peakNode = peakDramaticNodeId ?? ranked.first?.nodeId

        return ReplaySummary(
            chapterId: chapter.id,
            chapterTitle: chapter.title,
            districtName: chapter.districtName,
            outcome: outcome,
            topHighlights: top3,
            surroundPeakPercent: surroundPeakPercent,
            totalBluffsSucceeded: outcome.bluffsSucceeded,
            totalTreasuresFound: outcome.treasuresFound,
            snapshotCount: snapshots.count,
            shareHeadline: headline,
            rank: finalRank,
            earnedMedalIds: earnedMedalIds ?? lastEarnedMedalIds,
            earnedStampId: earnedStampId ?? lastEarnedStampId,
            peakDramaticTimestamp: peakTs,
            peakDramaticCaption: peakCap,
            peakDramaticNodeId: peakNode,
            comboPeak: comboPeak ?? lastComboPeak,
            nearMissCount: nearMissCount ?? lastNearMissCount,
            criticalDigCount: criticalDigCount ?? lastCriticalDigCount,
            earnedStars: lastEarnedStars,
            missions: lastMissions
        )
    }

    private static func priority(_ kind: HighlightKind) -> Int {
        switch kind {
        case .clutchEscape, .clutchArrest: return 120
        case .pinchArrest, .brokerEscape: return 100
        case .mindGameWin: return 95
        case .bluffSuccess, .bluffCaught: return 88
        case .criticalDig: return 84
        case .treasureClaimed: return 80
        case .disguiseEscape: return 72
        case .gimmickShift: return 65
        case .nearMiss: return 62
        }
    }
}
