import Foundation
import CryptoKit

// MARK: - Declarative AI Rule Mutator DSL (REMOVE / ADD / MODIFY — Zero Arbitrary Code Execution!)
// Strictly isolated to AI Mutator / Custom modes (`FairPlaySeal`: ALWAYS locked OFF in Classic Pure & Human Ranked).

public enum RuleMutationVerb: String, Codable, Sendable, Hashable {
    case remove // ➖ 룰·노선·능력 삭제
    case add    // ➕ 신규 변칙 룰·이벤트 추가
    case modify // ✏️ 기존 규칙 수치·주기 수정
}

/// Safe, declarative rule mutations an AI Director (Gemini / Claude / GPT) can compose into a Case Twist.
public enum RuleMutation: Codable, Sendable, Equatable, Hashable {
    // REMOVE (삭제)
    case removeSubwayLine(line: String)           // e.g. "L1", "L2", "L3" blackout (symmetric)
    case removeRevealSlot(slot: Int)              // Removes a reveal turn (subject to <= 9 dark gap)
    case removeTicketTransfer                     // Spent detective tickets burn instead of transferring to fugitive
    case removeDoubleMove                         // Removes Express 2X from fugitive

    // ADD (추가)
    case addExtraRevealSlot(slot: Int)            // Adds an emergency CCTV reveal slot (e.g. Slot 11)
    case addPhantomDecoyPing                      // Reveal turns ping 1 true + 1 false decoy node
    case addDetectiveCorridorAccess(uses: Int)    // Allows police 1..2 uses of the secret corridor
    case enableNearMissThermalAlert               // Rings directionless thermal ping when police pass 1 hop from fugitive

    // MODIFY (수정)
    case modifyMaxSlots(newMax: Int)              // Short sprint (16~18) or marathon (26~28)
    case modifyRevealSchedule(slots: [Int])       // Replaces reveal slots (e.g. every 4 turns)
    case modifyTicketDelta(detTaxiDelta: Int, detSubwayDelta: Int, fugitiveBlackDelta: Int)

    public var verb: RuleMutationVerb {
        switch self {
        case .removeSubwayLine, .removeRevealSlot, .removeTicketTransfer, .removeDoubleMove:
            return .remove
        case .addExtraRevealSlot, .addPhantomDecoyPing, .addDetectiveCorridorAccess, .enableNearMissThermalAlert:
            return .add
        case .modifyMaxSlots, .modifyRevealSchedule, .modifyTicketDelta:
            return .modify
        }
    }

    /// Canonical effect family key so semantically duplicate mutations (e.g. corridor(1) + corridor(2)) cannot stack!
    public var effectFamilyKey: String {
        switch self {
        case .removeSubwayLine(let line): return "removeSubwayLine:\(line)"
        case .removeRevealSlot(let slot): return "revealSlot:\(slot)"
        case .addExtraRevealSlot(let slot): return "revealSlot:\(slot)"
        case .removeTicketTransfer: return "ticketTransfer"
        case .removeDoubleMove: return "doubleMove"
        case .addPhantomDecoyPing: return "decoyPing"
        case .addDetectiveCorridorAccess: return "detectiveCorridorAccess"
        case .enableNearMissThermalAlert: return "thermalAlert"
        case .modifyMaxSlots: return "maxSlots"
        case .modifyRevealSchedule: return "revealSchedule"
        case .modifyTicketDelta: return "ticketDelta"
        }
    }

    /// Asymmetric fairness weight (`+` favors Detectives, `-` favors Fugitive, `0` symmetric).
    public var balanceDelta: Int {
        switch self {
        case .removeSubwayLine: return 0
        case .removeRevealSlot: return -2
        case .removeTicketTransfer: return 2
        case .removeDoubleMove: return 2
        case .addExtraRevealSlot: return 2
        case .addPhantomDecoyPing: return -2
        case .addDetectiveCorridorAccess(let uses): return min(2, max(1, uses))
        case .enableNearMissThermalAlert: return 1
        case .modifyMaxSlots(let newMax):
            if newMax <= 18 { return -1 }
            if newMax >= 26 { return 1 }
            return 0
        case .modifyRevealSchedule(let slots):
            if slots.count >= 8 { return 3 }
            if slots.count >= 6 { return 1 }
            if slots.count <= 3 { return -1 }
            return 0
        case .modifyTicketDelta(let detTaxi, let detSub, let fugBlack):
            // Strict non-clamped scoring so +999/+999 exploits cannot launder balance!
            let detScore = (detTaxi > 0 ? (detTaxi + 1) / 2 : (detTaxi - 1) / 2) + detSub
            let fugScore = fugBlack * 2
            return detScore - fugScore
        }
    }

    public func localizedSummary(in language: BOKKILanguage) -> String {
        switch (self, language) {
        case (.removeSubwayLine(let line), .ko): return "➖ [삭제] 지하철 \(line) 노선 전력 차단 (운행 중단)"
        case (.removeSubwayLine(let line), .en): return "➖ [REMOVE] Subway \(line) blackout (suspended)"
        case (.removeRevealSlot(let s), .ko): return "➖ [삭제] \(s)턴 위치 공개 삭제 (짙은 심야 안개)"
        case (.removeRevealSlot(let s), .en): return "➖ [REMOVE] Turn \(s) sighting cancelled (dense fog)"
        case (.removeTicketTransfer, .ko): return "➖ [삭제] 티켓 귀속 폐지 (형사 티켓 즉시 소각)"
        case (.removeTicketTransfer, .en): return "➖ [REMOVE] Ticket transfer disabled (burned on spend)"
        case (.removeDoubleMove, .ko): return "➖ [삭제] 괴도 급행 2연속(Express 2X) 봉인"
        case (.removeDoubleMove, .en): return "➖ [REMOVE] Fugitive Express 2X disabled"
        case (.addExtraRevealSlot(let s), .ko): return "➕ [추가] \(s)턴 긴급 CCTV 추가 목격 발동"
        case (.addExtraRevealSlot(let s), .en): return "➕ [ADD] Emergency CCTV reveal added at Turn \(s)"
        case (.addPhantomDecoyPing, .ko): return "➕ [추가] 노출 턴 가짜 미끼 핑 1곳 동시 점등"
        case (.addPhantomDecoyPing, .en): return "➕ [ADD] Decoy ping appears alongside every reveal"
        case (.addDetectiveCorridorAccess(let u), .ko): return "➕ [추가] 수사대 수변 회랑 \(u)회 이용 허가"
        case (.addDetectiveCorridorAccess(let u), .en): return "➕ [ADD] Detectives granted \(u) corridor pass(es)"
        case (.enableNearMissThermalAlert, .ko): return "➕ [추가] 1칸 근접 시 열감지 경고음 발동"
        case (.enableNearMissThermalAlert, .en): return "➕ [ADD] Thermal ping when passing 1 hop from fugitive"
        case (.modifyMaxSlots(let m), .ko): return "✏️ [수정] 총 추적 턴 수 \(m)턴으로 변경"
        case (.modifyMaxSlots(let m), .en): return "✏️ [MODIFY] Total chase length changed to \(m) turns"
        case (.modifyRevealSchedule(let sl), .ko): return "✏️ [수정] 노출 주기 변경 (\(sl.map(String.init).joined(separator: "·"))턴)"
        case (.modifyRevealSchedule(let sl), .en): return "✏️ [MODIFY] Reveal turns changed to \(sl.map(String.init).joined(separator: ","))"
        case (.modifyTicketDelta(let dt, let ds, let fb), .ko): return "✏️ [수정] 초기 티켓 조정 (형사 택시\(dt >= 0 ? "+\(dt)" : "\(dt)")/지하철\(ds >= 0 ? "+\(ds)" : "\(ds)"), 괴도 암행\(fb >= 0 ? "+\(fb)" : "\(fb)"))"
        case (.modifyTicketDelta(let dt, let ds, let fb), .en): return "✏️ [MODIFY] Ticket budget adjusted (Det Taxi \(dt), Sub \(ds) / Fugitive Shadow \(fb))"
        }
    }
}

/// Complete AI-authored Case Twist ruleset (shareable via `caseCode` with friends!).
public struct RuleMutationPatch: Codable, Sendable, Equatable {
    public let caseCode: String
    public let titleKo: String
    public let titleEn: String
    public let narratorLineKo: String
    public let narratorLineEn: String
    public let mutations: [RuleMutation]

    public init(
        caseCode: String,
        titleKo: String,
        titleEn: String,
        narratorLineKo: String,
        narratorLineEn: String,
        mutations: [RuleMutation]
    ) {
        self.caseCode = caseCode
        self.titleKo = titleKo
        self.titleEn = titleEn
        self.narratorLineKo = narratorLineKo
        self.narratorLineEn = narratorLineEn
        self.mutations = mutations
    }
}

public struct EffectiveMutatedRules: Codable, Sendable, Equatable, Hashable {
    public let maxSlots: Int
    public let revealSlots: [Int]
    public let disabledSubwayLines: Set<String>
    public let ticketTransferEnabled: Bool
    public let doubleMoveEnabled: Bool
    public let phantomDecoyPingEnabled: Bool
    public let detectiveCorridorUses: Int
    public let nearMissThermalAlertEnabled: Bool
    public let detectiveTaxiStart: Int
    public let detectiveSubwayStart: Int
    public let fugitiveBlackDelta: Int
    public let netBalanceDelta: Int
    /// Canonical SHA-256 fingerprint locking match execution, AI telemetry, and post-game replay to the exact same rule set.
    public let rulesHash: String

    public init(
        maxSlots: Int,
        revealSlots: [Int],
        disabledSubwayLines: Set<String>,
        ticketTransferEnabled: Bool,
        doubleMoveEnabled: Bool,
        phantomDecoyPingEnabled: Bool,
        detectiveCorridorUses: Int,
        nearMissThermalAlertEnabled: Bool,
        detectiveTaxiStart: Int,
        detectiveSubwayStart: Int,
        fugitiveBlackDelta: Int,
        netBalanceDelta: Int,
        rulesHash: String? = nil
    ) {
        self.maxSlots = maxSlots
        self.revealSlots = revealSlots.sorted()
        self.disabledSubwayLines = disabledSubwayLines
        self.ticketTransferEnabled = ticketTransferEnabled
        self.doubleMoveEnabled = doubleMoveEnabled
        self.phantomDecoyPingEnabled = phantomDecoyPingEnabled
        self.detectiveCorridorUses = detectiveCorridorUses
        self.nearMissThermalAlertEnabled = nearMissThermalAlertEnabled
        self.detectiveTaxiStart = detectiveTaxiStart
        self.detectiveSubwayStart = detectiveSubwayStart
        self.fugitiveBlackDelta = fugitiveBlackDelta
        self.netBalanceDelta = netBalanceDelta
        self.rulesHash = rulesHash ?? Self.computeHash(
            maxSlots: maxSlots,
            revealSlots: revealSlots.sorted(),
            disabledSubwayLines: disabledSubwayLines,
            ticketTransferEnabled: ticketTransferEnabled,
            doubleMoveEnabled: doubleMoveEnabled,
            phantomDecoyPingEnabled: phantomDecoyPingEnabled,
            detectiveCorridorUses: detectiveCorridorUses,
            nearMissThermalAlertEnabled: nearMissThermalAlertEnabled,
            detectiveTaxiStart: detectiveTaxiStart,
            detectiveSubwayStart: detectiveSubwayStart,
            fugitiveBlackDelta: fugitiveBlackDelta
        )
    }

    public static func computeHash(
        maxSlots: Int,
        revealSlots: [Int],
        disabledSubwayLines: Set<String>,
        ticketTransferEnabled: Bool,
        doubleMoveEnabled: Bool,
        phantomDecoyPingEnabled: Bool,
        detectiveCorridorUses: Int,
        nearMissThermalAlertEnabled: Bool,
        detectiveTaxiStart: Int,
        detectiveSubwayStart: Int,
        fugitiveBlackDelta: Int
    ) -> String {
        let canonical = [
            "max=\(maxSlots)",
            "rev=\(revealSlots.sorted().map(String.init).joined(separator: ","))",
            "dis=\(disabledSubwayLines.sorted().joined(separator: ","))",
            "xfer=\(ticketTransferEnabled ? 1 : 0)",
            "2x=\(doubleMoveEnabled ? 1 : 0)",
            "decoy=\(phantomDecoyPingEnabled ? 1 : 0)",
            "corr=\(detectiveCorridorUses)",
            "therm=\(nearMissThermalAlertEnabled ? 1 : 0)",
            "dt=\(detectiveTaxiStart)",
            "ds=\(detectiveSubwayStart)",
            "fb=\(fugitiveBlackDelta)"
        ].joined(separator: "|")
        let digest = SHA256.hash(data: Data(canonical.utf8))
        return digest.prefix(16).map { String(format: "%02x", $0) }.joined()
    }
}

public enum RuleMutationError: Error, Sendable, Equatable {
    case emptyPatch
    case tooManyMutations(maxAllowed: Int)
    case invalidSlotRange
    case invalidSubwayLine(String)
    case darkGapTooLong(gap: Int, maxAllowed: Int)
    case tooManyRevealSlots(count: Int, maxAllowed: Int)
    case tooFewRevealSlots(remaining: Int)
    case contradictoryMutations
    case unsafeTicketFloor
    case balanceOutOfBounds(netDelta: Int, allowedRange: ClosedRange<Int>)
}

/// Mathematical Solvability & Fairness Guard that validates any AI-proposed `RuleMutationPatch`.
/// Canonical order-independent pipeline:
/// 1) Family-key deduplication  2) Length (`modifyMaxSlots`)  3) Schedule (`modifyRevealSchedule`)
/// 4) Individual reveal add/remove & other effects  5) Final end-to-end dark-gap (<=9) & reveal density  6) Per-effect balance scoring.
public enum RuleMutationValidator {
    public static let maxMutationsPerMatch = 3
    public static let maxRevealGapSlots = 9

    public static func validateAndCompile(
        patch: RuleMutationPatch,
        baseMaxSlots: Int = 24,
        baseRevealSlots: [Int] = [3, 8, 13, 18, 24],
        validSubwayLines: Set<String>? = nil,
        allowedBalanceRange: ClosedRange<Int> = -2...2
    ) throws -> EffectiveMutatedRules {
        guard !patch.mutations.isEmpty else { throw RuleMutationError.emptyPatch }
        guard patch.mutations.count <= maxMutationsPerMatch else {
            throw RuleMutationError.tooManyMutations(maxAllowed: maxMutationsPerMatch)
        }

        // Phase 0: Reject duplicate effect families regardless of input permutation!
        var seenFamilies = Set<String>()
        for m in patch.mutations {
            if !seenFamilies.insert(m.effectFamilyKey).inserted {
                throw RuleMutationError.contradictoryMutations
            }
        }

        var maxSlots = baseMaxSlots
        var revealSet = Set(baseRevealSlots)
        var disabledLines = Set<String>()
        var ticketTransfer = true
        var doubleMove = true
        var decoyPing = false
        var detCorridorUses = 0
        var thermalAlert = false
        var detTaxi = 10
        var detSubway = 4
        var fugBlackDelta = 0
        var scoredByEffectKey: [String: Int] = [:]

        // Phase 1: Finalize maxSlots FIRST (so schedule & slot bounds are permutation-invariant!)
        for m in patch.mutations {
            if case .modifyMaxSlots(let newMax) = m {
                guard (12...28).contains(newMax) else { throw RuleMutationError.invalidSlotRange }
                maxSlots = newMax
                revealSet = Set(revealSet.filter { $0 <= maxSlots })
                scoredByEffectKey[m.effectFamilyKey] = m.balanceDelta
            }
        }

        // Phase 2: Apply whole-schedule replacement SECOND (after maxSlots is finalized!)
        for m in patch.mutations {
            if case .modifyRevealSchedule(let slots) = m {
                let cleaned = Array(Set(slots.filter { $0 >= 1 && $0 <= maxSlots })).sorted()
                guard cleaned.count >= 2 && cleaned.count == slots.count else {
                    throw RuleMutationError.invalidSlotRange
                }
                let maxAllowedReveals = max(4, maxSlots / 2)
                if cleaned.count > maxAllowedReveals {
                    throw RuleMutationError.tooManyRevealSlots(count: cleaned.count, maxAllowed: maxAllowedReveals)
                }
                revealSet = Set(cleaned)
                let schedDelta: Int
                if cleaned.count >= 8 { schedDelta = 3 }
                else if cleaned.count >= 6 { schedDelta = 1 }
                else if cleaned.count <= 3 { schedDelta = -1 }
                else { schedDelta = 0 }
                scoredByEffectKey[m.effectFamilyKey] = schedDelta
            }
        }

        // Phase 3: Apply individual mutations deterministically (order-independent across permutations!)
        for m in patch.mutations {
            switch m {
            case .modifyMaxSlots, .modifyRevealSchedule:
                break
            case .removeSubwayLine(let line):
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { throw RuleMutationError.invalidSubwayLine(line) }
                if let validLines = validSubwayLines, !validLines.contains(trimmed) {
                    throw RuleMutationError.invalidSubwayLine(trimmed)
                }
                disabledLines.insert(trimmed)
                if disabledLines.count >= 2 { throw RuleMutationError.contradictoryMutations }
                scoredByEffectKey[m.effectFamilyKey] = m.balanceDelta
            case .removeRevealSlot(let slot):
                guard revealSet.contains(slot) else {
                    throw RuleMutationError.contradictoryMutations
                }
                revealSet.remove(slot)
                scoredByEffectKey[m.effectFamilyKey] = m.balanceDelta
            case .addExtraRevealSlot(let slot):
                guard (1...maxSlots).contains(slot) else { throw RuleMutationError.invalidSlotRange }
                guard !revealSet.contains(slot) else {
                    throw RuleMutationError.contradictoryMutations
                }
                revealSet.insert(slot)
                scoredByEffectKey[m.effectFamilyKey] = m.balanceDelta
            case .removeTicketTransfer:
                ticketTransfer = false
                scoredByEffectKey[m.effectFamilyKey] = m.balanceDelta
            case .removeDoubleMove:
                doubleMove = false
                scoredByEffectKey[m.effectFamilyKey] = m.balanceDelta
            case .addPhantomDecoyPing:
                decoyPing = true
                scoredByEffectKey[m.effectFamilyKey] = m.balanceDelta
            case .addDetectiveCorridorAccess(let uses):
                guard (1...2).contains(uses) else { throw RuleMutationError.invalidSlotRange }
                detCorridorUses = uses
                scoredByEffectKey[m.effectFamilyKey] = m.balanceDelta
            case .enableNearMissThermalAlert:
                thermalAlert = true
                scoredByEffectKey[m.effectFamilyKey] = m.balanceDelta
            case .modifyTicketDelta(let dt, let ds, let fb):
                guard (-4...4).contains(dt), (-2...2).contains(ds), (-2...2).contains(fb) else {
                    throw RuleMutationError.unsafeTicketFloor
                }
                detTaxi += dt
                detSubway += ds
                fugBlackDelta += fb
                scoredByEffectKey[m.effectFamilyKey] = m.balanceDelta
            }
        }

        // Phase 4: Final post-normalization reveal-schedule & dark-gap invariants (catches removeRevealSlot(8) 3->13 gap=10!)
        let sortedReveals = revealSet.filter { $0 >= 1 && $0 <= maxSlots }.sorted()
        guard sortedReveals.count >= 2 else {
            throw RuleMutationError.tooFewRevealSlots(remaining: sortedReveals.count)
        }
        let maxAllowedReveals = max(4, maxSlots / 2)
        if sortedReveals.count > maxAllowedReveals {
            throw RuleMutationError.tooManyRevealSlots(count: sortedReveals.count, maxAllowed: maxAllowedReveals)
        }
        var prev = 0
        for s in sortedReveals {
            let gap = s - prev
            if gap > maxRevealGapSlots {
                throw RuleMutationError.darkGapTooLong(gap: gap, maxAllowed: maxRevealGapSlots)
            }
            prev = s
        }
        let tailGap = maxSlots - prev
        if tailGap > maxRevealGapSlots {
            throw RuleMutationError.darkGapTooLong(gap: tailGap, maxAllowed: maxRevealGapSlots)
        }

        // Phase 5: Enforce ticket safety floors & net fairness window
        guard detTaxi >= 4 && detSubway >= 1 && (-2...2).contains(fugBlackDelta) else {
            throw RuleMutationError.unsafeTicketFloor
        }
        let netDelta = scoredByEffectKey.values.reduce(0, +)
        guard allowedBalanceRange.contains(netDelta) else {
            throw RuleMutationError.balanceOutOfBounds(netDelta: netDelta, allowedRange: allowedBalanceRange)
        }

        return EffectiveMutatedRules(
            maxSlots: maxSlots,
            revealSlots: sortedReveals,
            disabledSubwayLines: disabledLines,
            ticketTransferEnabled: ticketTransfer,
            doubleMoveEnabled: doubleMove,
            phantomDecoyPingEnabled: decoyPing,
            detectiveCorridorUses: detCorridorUses,
            nearMissThermalAlertEnabled: thermalAlert,
            detectiveTaxiStart: detTaxi,
            detectiveSubwayStart: detSubway,
            fugitiveBlackDelta: fugBlackDelta,
            netBalanceDelta: netDelta
        )
    }
}
