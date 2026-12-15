import Foundation
import BOKKICore

/// 6-Tier Fair Deterministic Local Algorithm Ladder (Zero Cheating — 100% Free Local Engine!).
/// Levels 1~5 match calibrated tabletop progression; Level 6 (APEX) unleashes Joint Squad Beam Search,
/// Belief-Space Expectimax/Minimax, and 3-Ply Counter-Tree search for World-Champion offline challenge.
public enum DifficultyLevel: Int, CaseIterable, Codable, Sendable, Comparable {
    case rookie = 1          // 순경 · 루키 (~900 ELO)
    case inspector = 2       // 경위 · 수사관 (~1250 ELO)
    case chiefInspector = 3  // 경감 · 현장반장 (~1550 ELO)
    case superintendent = 4  // 총경 · 광역수사대장 (~1850 ELO)
    case grandmaster = 5     // 그랜드마스터 · 1983 순수 (~2250 ELO)
    case apex = 6            // APEX · 초고난도 마스터마인드 (~2550+ ELO)

    public static func < (lhs: DifficultyLevel, rhs: DifficultyLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    public var titleKo: String {
        switch self {
        case .rookie: return "순경 · 루키"
        case .inspector: return "경위 · 수사관"
        case .chiefInspector: return "경감 · 현장반장"
        case .superintendent: return "총경 · 광역수사대장"
        case .grandmaster: return "그랜드마스터 · 순수전"
        case .apex: return "APEX · 초고난도 마스터마인드"
        }
    }

    public var titleEn: String {
        switch self {
        case .rookie: return "Rookie"
        case .inspector: return "Inspector"
        case .chiefInspector: return "Chief Inspector"
        case .superintendent: return "Superintendent"
        case .grandmaster: return "Grandmaster"
        case .apex: return "APEX Mastermind"
        }
    }

    public var estimatedELO: Int {
        switch self {
        case .rookie: return 900
        case .inspector: return 1250
        case .chiefInspector: return 1550
        case .superintendent: return 1850
        case .grandmaster: return 2250
        case .apex: return 2550
        }
    }

    /// All deterministic local algorithm levels (Lv.1~Lv.6 APEX) are 100% free;
    /// paid AI features unlock real external LLM / Multi-AI Agent integration.
    public var requiresPaidOrFounderUnlock: Bool {
        false
    }
}

public enum RadarAssistMode: String, Codable, Sendable {
    case fullWithHeatmap // T1: Exact BeliefSet + Top-3 HMM Heat Pulse
    case exactRingsOnly  // T2: Exact BeliefSet rings (auto-fades if |B| > 18)
    case off             // T3~T5: Pure deduction + manual Detective Sketchpad
}

public enum CorridorHintMode: String, Codable, Sendable {
    case explicitWave    // T1: Blue wave + eligible dock highlight on Black Ticket
    case subtleShimmer   // T2~T3: Subtle water shimmer on Black Ticket
    case off             // T4~T5: Pure mental tracking
}

public enum WalletHUDMode: String, Codable, Sendable {
    case fullTransferWarnings  // T1: Live Mr. X wallet + Bus/Subway transfer warning
    case subwayWarningOnly     // T2: Live Mr. X wallet + Subway transfer warning
    case silentLiveWallet      // T3~T4: Live public Mr. X wallet, no pre-move warnings
    case tabletopRawLogOnly    // T5: 1983 raw 24-slot logbook only (no auto-tally)
}

/// UI Cognitive Scaffolding knobs per tier (1983 rules & ticket budgets NEVER change!).
public struct DifficultyUIAssists: Codable, Sendable, Equatable {
    public let radar: RadarAssistMode
    public let corridorHint: CorridorHintMode
    public let walletHUD: WalletHUDMode
    public let showTwoHopReachPreview: Bool
    public let defaultSquadStaging: Bool
    public let defaultTurnOrder: DetectiveTurnOrder
    public let isPure1983SealEligible: Bool
    public let soloDRICap: Int

    public static func preset(for level: DifficultyLevel) -> DifficultyUIAssists {
        switch level {
        case .rookie:
            return .init(radar: .fullWithHeatmap, corridorHint: .explicitWave, walletHUD: .fullTransferWarnings,
                         showTwoHopReachPreview: true, defaultSquadStaging: false, defaultTurnOrder: .freeCooperative,
                         isPure1983SealEligible: false, soloDRICap: 1050)
        case .inspector:
            return .init(radar: .exactRingsOnly, corridorHint: .subtleShimmer, walletHUD: .subwayWarningOnly,
                         showTwoHopReachPreview: false, defaultSquadStaging: true, defaultTurnOrder: .freeCooperative,
                         isPure1983SealEligible: false, soloDRICap: 1350)
        case .chiefInspector:
            return .init(radar: .off, corridorHint: .subtleShimmer, walletHUD: .silentLiveWallet,
                         showTwoHopReachPreview: false, defaultSquadStaging: true, defaultTurnOrder: .fixed1983,
                         isPure1983SealEligible: true, soloDRICap: 1650)
        case .superintendent:
            return .init(radar: .off, corridorHint: .off, walletHUD: .silentLiveWallet,
                         showTwoHopReachPreview: false, defaultSquadStaging: true, defaultTurnOrder: .fixed1983,
                         isPure1983SealEligible: true, soloDRICap: 1950)
        case .grandmaster:
            return .init(radar: .off, corridorHint: .off, walletHUD: .tabletopRawLogOnly,
                         showTwoHopReachPreview: false, defaultSquadStaging: false, defaultTurnOrder: .fixed1983,
                         isPure1983SealEligible: true, soloDRICap: 2500)
        case .apex:
            return .init(radar: .off, corridorHint: .off, walletHUD: .tabletopRawLogOnly,
                         showTwoHopReachPreview: false, defaultSquadStaging: false, defaultTurnOrder: .fixed1983,
                         isPure1983SealEligible: true, soloDRICap: 2800)
        }
    }
}

/// Tunable AI Brain Parameters — Detective Squad (reads strictly `PublicGameState`).
public struct DetectiveAIProfile: Sendable, Equatable {
    public let level: DifficultyLevel
    public let usesExactBelief: Bool
    public let evasionBeta: Float
    public let jointCoordinationPasses: Int // 0 = greedy independent, 1..2 = squad beam/coordinate ascent
    public let lookaheadDepth: Int          // 1 = single round, 2 = expectimax over next Mr. X ticket
    public let softmaxTemp: Float
    public let wCapture: Float
    public let wEIG: Float
    public let wProximity: Float
    public let wHub: Float
    public let wCutSet: Float
    public let wClump: Float
    public let wTicket: Float
    public let earlySubwayMultiplier: Float
    public let hardStuckVeto: Bool
    public let avoidRedundantSubway: Bool
    public let useApexJointBeam: Bool       // Lv.6 APEX: Joint Squad Beam Search + Belief-Space Expectimax/Minimax

    public static func `default`(for level: DifficultyLevel) -> DetectiveAIProfile {
        switch level {
        case .rookie:
            return .init(
                level: .rookie, usesExactBelief: false, evasionBeta: 0.0,
                jointCoordinationPasses: 0, lookaheadDepth: 1, softmaxTemp: 0.95,
                wCapture: 4.0, wEIG: 0.0, wProximity: 0.85, wHub: 0.0, wCutSet: 0.0,
                wClump: 0.05, wTicket: 0.55, earlySubwayMultiplier: 1.0,
                hardStuckVeto: true, avoidRedundantSubway: true, useApexJointBeam: false
            )
        case .inspector:
            return .init(
                level: .inspector, usesExactBelief: true, evasionBeta: 0.0,
                jointCoordinationPasses: 1, lookaheadDepth: 1, softmaxTemp: 0.40,
                wCapture: 8.5, wEIG: 0.65, wProximity: 1.35, wHub: 0.25, wCutSet: 0.30,
                wClump: 0.35, wTicket: 0.65, earlySubwayMultiplier: 1.15,
                hardStuckVeto: true, avoidRedundantSubway: true, useApexJointBeam: false
            )
        case .chiefInspector:
            return .init(
                level: .chiefInspector, usesExactBelief: true, evasionBeta: 0.55,
                jointCoordinationPasses: 2, lookaheadDepth: 1, softmaxTemp: 0.30,
                wCapture: 13.0, wEIG: 1.85, wProximity: 1.60, wHub: 0.50, wCutSet: 0.90,
                wClump: 0.55, wTicket: 0.88, earlySubwayMultiplier: 1.25,
                hardStuckVeto: true, avoidRedundantSubway: true, useApexJointBeam: false
            )
        case .superintendent:
            return .init(
                level: .superintendent, usesExactBelief: true, evasionBeta: 0.65,
                jointCoordinationPasses: 2, lookaheadDepth: 2, softmaxTemp: 0.05,
                wCapture: 16.5, wEIG: 2.35, wProximity: 1.85, wHub: 0.65, wCutSet: 1.25,
                wClump: 0.68, wTicket: 1.00, earlySubwayMultiplier: 1.30,
                hardStuckVeto: true, avoidRedundantSubway: true, useApexJointBeam: false
            )
        case .grandmaster:
            return .init(
                level: .grandmaster, usesExactBelief: true, evasionBeta: 0.72,
                jointCoordinationPasses: 3, lookaheadDepth: 2, softmaxTemp: 0.0,
                wCapture: 22.0, wEIG: 3.10, wProximity: 2.15, wHub: 0.75, wCutSet: 1.55,
                wClump: 0.75, wTicket: 1.08, earlySubwayMultiplier: 1.35,
                hardStuckVeto: true, avoidRedundantSubway: true, useApexJointBeam: false
            )
        case .apex:
            return .init(
                level: .apex, usesExactBelief: true, evasionBeta: 0.78,
                jointCoordinationPasses: 3, lookaheadDepth: 3, softmaxTemp: 0.0,
                wCapture: 26.0, wEIG: 3.60, wProximity: 2.40, wHub: 0.85, wCutSet: 2.10,
                wClump: 0.80, wTicket: 1.18, earlySubwayMultiplier: 1.40,
                hardStuckVeto: true, avoidRedundantSubway: true, useApexJointBeam: true
            )
        }
    }
}

/// Tunable AI Brain Parameters — Mr. X (simulates Detectives' Public BeliefSet).
public struct MrXAIProfile: Sendable, Equatable {
    public let level: DifficultyLevel
    public let simulatesPublicBelief: Bool
    public let lookaheadAgainstDet: Bool // 2-ply counter-response simulation
    public let hmmBeta: Float
    public let softmaxTemp: Float
    public let nashDeltaWindow: Float?   // Restricted Nash mixing at Lv.5
    public let wSafety: Float
    public let wMobility: Float
    public let wEntropy: Float
    public let wDeception: Float
    public let wRevisit: Float
    public let baseBlackCost: Float
    public let minBlackEntropyGain: Float
    public let baseDoubleMoveCost: Float
    public let earlyDoubleMoveLockSlot: Int
    public let lethalThreatThreshold: Float
    public let useApexDeepCounter: Bool // Lv.6 APEX: 3-Ply Adversarial Counter-Tree + 2x Counter-Sim + Pre-Reveal Horizon

    public static func `default`(for level: DifficultyLevel) -> MrXAIProfile {
        switch level {
        case .rookie:
            return .init(
                level: .rookie, simulatesPublicBelief: false, lookaheadAgainstDet: false,
                hmmBeta: 0.0, softmaxTemp: 2.80, nashDeltaWindow: nil,
                wSafety: 0.75, wMobility: 0.15, wEntropy: 0.0, wDeception: 0.0, wRevisit: 0.0,
                baseBlackCost: 0.30, minBlackEntropyGain: 0.0,
                baseDoubleMoveCost: 1.2, earlyDoubleMoveLockSlot: 1, lethalThreatThreshold: 0.65,
                useApexDeepCounter: false
            )
        case .inspector:
            return .init(
                level: .inspector, simulatesPublicBelief: true, lookaheadAgainstDet: false,
                hmmBeta: 0.0, softmaxTemp: 1.25, nashDeltaWindow: nil,
                wSafety: 1.35, wMobility: 0.50, wEntropy: 0.35, wDeception: 0.0, wRevisit: 0.10,
                baseBlackCost: 0.90, minBlackEntropyGain: 0.45,
                baseDoubleMoveCost: 2.8, earlyDoubleMoveLockSlot: 4, lethalThreatThreshold: 0.48,
                useApexDeepCounter: false
            )
        case .chiefInspector:
            return .init(
                level: .chiefInspector, simulatesPublicBelief: true, lookaheadAgainstDet: false,
                hmmBeta: 0.55, softmaxTemp: 0.70, nashDeltaWindow: nil,
                wSafety: 1.85, wMobility: 1.00, wEntropy: 1.05, wDeception: 0.45, wRevisit: 0.18,
                baseBlackCost: 1.35, minBlackEntropyGain: 1.00,
                baseDoubleMoveCost: 3.9, earlyDoubleMoveLockSlot: 6, lethalThreatThreshold: 0.38,
                useApexDeepCounter: false
            )
        case .superintendent:
            return .init(
                level: .superintendent, simulatesPublicBelief: true, lookaheadAgainstDet: true,
                hmmBeta: 0.65, softmaxTemp: 0.40, nashDeltaWindow: nil,
                wSafety: 2.25, wMobility: 1.35, wEntropy: 1.40, wDeception: 1.05, wRevisit: 0.22,
                baseBlackCost: 1.75, minBlackEntropyGain: 1.35,
                baseDoubleMoveCost: 4.9, earlyDoubleMoveLockSlot: 7, lethalThreatThreshold: 0.32,
                useApexDeepCounter: false
            )
        case .grandmaster:
            return .init(
                level: .grandmaster, simulatesPublicBelief: true, lookaheadAgainstDet: true,
                hmmBeta: 0.72, softmaxTemp: 0.05, nashDeltaWindow: 0.24,
                wSafety: 2.65, wMobility: 1.65, wEntropy: 1.75, wDeception: 1.55, wRevisit: 0.26,
                baseBlackCost: 1.80, minBlackEntropyGain: 1.55,
                baseDoubleMoveCost: 5.0, earlyDoubleMoveLockSlot: 7, lethalThreatThreshold: 0.28,
                useApexDeepCounter: false
            )
        case .apex:
            return .init(
                level: .apex, simulatesPublicBelief: true, lookaheadAgainstDet: true,
                hmmBeta: 0.78, softmaxTemp: 0.02, nashDeltaWindow: 0.05,
                wSafety: 3.10, wMobility: 1.95, wEntropy: 2.15, wDeception: 1.95, wRevisit: 0.32,
                baseBlackCost: 1.90, minBlackEntropyGain: 1.65,
                baseDoubleMoveCost: 5.2, earlyDoubleMoveLockSlot: 7, lethalThreatThreshold: 0.24,
                useApexDeepCounter: true
            )
        }
    }
}

// MARK: - Post-Game Dynamic Difficulty Graduation (Flow Channel Engine — Zero Silent Rubber-Banding)

public enum PlayerSide: String, Codable, Sendable {
    case detective
    case mrX
}

public struct MatchSummaryForFlow: Sendable, Equatable {
    public let side: PlayerSide
    public let tier: DifficultyLevel
    public let didWin: Bool
    public let endSlot: Int
    public let stuckDetectiveCount: Int
    public let mrXUsedCorridorEscape: Bool
    public let fedSubwayTicketsToMrX: Int

    public init(
        side: PlayerSide,
        tier: DifficultyLevel,
        didWin: Bool,
        endSlot: Int,
        stuckDetectiveCount: Int = 0,
        mrXUsedCorridorEscape: Bool = false,
        fedSubwayTicketsToMrX: Int = 0
    ) {
        self.side = side
        self.tier = tier
        self.didWin = didWin
        self.endSlot = endSlot
        self.stuckDetectiveCount = stuckDetectiveCount
        self.mrXUsedCorridorEscape = mrXUsedCorridorEscape
        self.fedSubwayTicketsToMrX = fedSubwayTicketsToMrX
    }
}

public enum FlowRecommendation: Sendable, Equatable {
    case stayOnCurrentTier
    case promote(to: DifficultyLevel, reasonKo: String)
    case bridgeT2ToT3(reasonKo: String) // Dedicated anti-cliff bridge before removing Radar + jumping to Lv.3 AI
    case diagnosticRescue(tipKo: String, suggestLowerTier: DifficultyLevel?)
}

public enum DifficultyGraduationEngine {
    public static func evaluate(recentSameRoleAndTier history: [MatchSummaryForFlow]) -> FlowRecommendation {
        guard let last = history.last else { return .stayOnCurrentTier }
        let window = Array(history.suffix(4))
        let wins = window.filter(\.didWin).count
        let tier = last.tier

        // 1. Dominant Fast-Track (2 consecutive dominant wins)
        let lastTwo = Array(history.suffix(2))
        if lastTwo.count == 2 && lastTwo.allSatisfy({ $0.didWin }) {
            let dominant = lastTwo.allSatisfy { m in
                m.side == .detective ? (m.endSlot <= 15 && m.stuckDetectiveCount == 0) : (m.endSlot >= 24)
            }
            if dominant, let next = DifficultyLevel(rawValue: tier.rawValue + 1) {
                if tier == .inspector {
                    return .bridgeT2ToT3(reasonKo: "압도적 2연승! 이제 '경감(T3 · 레이더 OFF)' 승진 또는 'Lv.2 레이더 OFF 적응전'을 추천합니다.")
                }
                return .promote(to: next, reasonKo: "최근 2연승 완승! 한 단계 높은 \(next.titleKo) 계급에 도전해 보세요.")
            }
        }

        // 2. Standard Mastery (3 wins in last 4 games)
        if window.count == 4 && wins >= 3, let next = DifficultyLevel(rawValue: tier.rawValue + 1) {
            if tier == .inspector {
                return .bridgeT2ToT3(reasonKo: "최근 4판 중 \(wins)승! 레이더 없이 추리하는 '경감(T3)' 도전을 시작할 때입니다.")
            }
            return .promote(to: next, reasonKo: "최근 4판 중 \(wins)승 달성! \(next.titleKo) 승진을 추천합니다.")
        }

        // 3. Diagnostic Rescue (3 consecutive losses)
        let lastThree = Array(history.suffix(3))
        if lastThree.count == 3 && lastThree.allSatisfy({ !$0.didWin }) {
            if last.side == .detective && lastThree.contains(where: { $0.stuckDetectiveCount >= 1 || $0.fedSubwayTicketsToMrX >= 3 }) {
                return .diagnosticRescue(
                    tipKo: "티켓 고갈·지하철 티켓 과다 귀속이 패인이었습니다. '티켓 귀속 경고 HUD'를 켜고 한 판 더 도전해 보세요!",
                    suggestLowerTier: nil
                )
            }
            if last.side == .detective && lastThree.contains(where: { $0.mrXUsedCorridorEscape }) {
                return .diagnosticRescue(
                    tipKo: "신천대로 수변 회랑 돌파를 놓쳤습니다. '수변 회랑 경고(Corridor Pulse)'를 켜두면 흐름을 잡기 쉬워집니다.",
                    suggestLowerTier: nil
                )
            }
            let lower = DifficultyLevel(rawValue: tier.rawValue - 1)
            return .diagnosticRescue(
                tipKo: "3연패로 템포가 꼬였습니다. 진영을 바꿔 상대 시야로 맵을 익히거나 한 계급 아래에서 포위 감각을 되찾아 보세요.",
                suggestLowerTier: lower
            )
        }

        return .stayOnCurrentTier
    }
}
