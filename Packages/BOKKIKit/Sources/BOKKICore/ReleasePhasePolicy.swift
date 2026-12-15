import Foundation

/// Revised 4-Stage (5-Band) Commercial Rollout Architecture (Exact iOS `CFBundleVersion` Build Bands!):
/// - Stage 1 (`v1.0`, Build `1000–1999`): **무료 출시** (Pure Free · Zero-Ads · Zero-IAP · Daegu 100 + Case 0 + Lv.1~6 APEX Local AI)
/// - Stage 2a (`v1.5`, Build `2000–2499`): **무료 + 인앱구매** (National Cities, Cosmetics, 8-Bit OST, Multi-AI BYOK/Credits)
/// - Stage 2b (`v1.6`, Build `2500–2999`): **무료 + Brain Lab 선출시** (`pack.brainlab` ₩3,300 / Busan owners upgrade ₩2,200)
/// - Stage 3 (`v2.0`, Build `3000–3999`): **유료 앱 전환 (₩4,400)** (Includes Daegu + Busan + Brain Lab permanently; Early Supporters auto-protected!)
/// - Stage 4 (`v3.0`, Build `4000+`): **월정액 구독 출시** (Base reverts `₩4,400 → ₩0`; Online Pass `₩1,100/mo · ₩9,900/yr`; verified Stage 3 buyers keep offline forever + 90d server pass!)
///
/// NOTE (`ISSUE-007`): On iOS, `AppTransaction.originalAppVersion` returns `CFBundleVersion` (integer build number) in production,
/// and ALWAYS returns `"1.0"` in Sandbox! Never collapse `nil`/unverified or `"1.0"` into a production cohort.
public enum CommercialReleaseStage: Int, Codable, Sendable, Comparable {
    case phase1Free = 1
    case phase2FreeWithIAP = 2
    case phase3PaidApp = 3
    case phase4Subscription = 4

    public static func < (lhs: CommercialReleaseStage, rhs: CommercialReleaseStage) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// Explicit acquisition verification state (`ISSUE-007`) separating verified production builds from Sandbox, pending offline cold-boot, and invalid values.
public enum AppAcquisitionStatus: Codable, Sendable, Equatable {
    case verifiedBuild(Int, stage: CommercialReleaseStage)
    case sandboxEnvironment
    case pendingVerification
    case invalid(raw: String)

    public var resolvedStage: CommercialReleaseStage? {
        if case .verifiedBuild(_, let stage) = self { return stage }
        return nil
    }
}

public enum ProductSKU {
    public static let cityBusan = "com.bokkitrain.city.busan"
    public static let citySeoul72 = "com.bokkitrain.city.seoul72"
    public static let citySeoul199 = "com.bokkitrain.city.seoul199"
    public static let cityGwangju = "com.bokkitrain.city.gwangju"
    public static let cityDaejeon = "com.bokkitrain.city.daejeon"
    public static let passAllKorea = "com.bokkitrain.pass.allkorea"
    public static let passAllKoreaUpgrade = "com.bokkitrain.pass.allkorea.upgrade"
    public static let brainLabPack = "com.bokkitrain.pack.brainlab"
    public static let brainLabUpgrade = "com.bokkitrain.pack.brainlab.upgrade"
    public static let aiBYOKConnector = "com.bokkitrain.ai.byok.connector"
    public static let aiCredits20 = "com.bokkitrain.ai.credits.20"
    public static let aiCredits100 = "com.bokkitrain.ai.credits.100"
    public static let subOnlineMonthly = "com.bokkitrain.sub.online.monthly"
    public static let subOnlineYearly = "com.bokkitrain.sub.online.yearly"

    public static let allNationalCityIds: Set<String> = [
        "kr-daegu", "kr-busan", "kr-seoul-72", "kr-seoul-199", "kr-gwangju", "kr-daejeon"
    ]

    /// Qualifying Stage 1–2 expansion SKUs (alongside Busan) that qualify a user for Early Supporter protection (`ISSUE-008`, `ISSUE-027`).
    /// Explicitly excludes `brainLabPack` / `brainLabUpgrade` themselves so Brain Lab purchase doesn't circularly trigger Supporter status.
    public static let supporterSecondarySKUs: Set<String> = [
        citySeoul72, citySeoul199, cityGwangju, cityDaejeon, aiBYOKConnector
    ]
}

/// Normalized permanent feature set merging base + upgrade SKUs cleanly (`ISSUE-008`).
public struct PermanentFeatureOwnership: Sendable, Equatable {
    public let ownsBusan: Bool
    public let ownsAllKorea: Bool
    public let ownsBrainLab: Bool
    public let ownsBYOK: Bool
    public let ownedIndividualCities: Set<String>
    public let ownsQualifyingSecondaryExpansion: Bool

    public static func normalize(skus: Set<String>) -> PermanentFeatureOwnership {
        var cities: Set<String> = []
        if skus.contains(ProductSKU.cityBusan) { cities.insert("kr-busan") }
        if skus.contains(ProductSKU.citySeoul72) { cities.insert("kr-seoul-72") }
        if skus.contains(ProductSKU.citySeoul199) { cities.insert("kr-seoul-199") }
        if skus.contains(ProductSKU.cityGwangju) { cities.insert("kr-gwangju") }
        if skus.contains(ProductSKU.cityDaejeon) { cities.insert("kr-daejeon") }

        let allKorea = skus.contains(ProductSKU.passAllKorea) || skus.contains(ProductSKU.passAllKoreaUpgrade)
        let brainLab = skus.contains(ProductSKU.brainLabPack) || skus.contains(ProductSKU.brainLabUpgrade)
        let byok = skus.contains(ProductSKU.aiBYOKConnector)
        let secondary = !skus.isDisjoint(with: ProductSKU.supporterSecondarySKUs)

        return PermanentFeatureOwnership(
            ownsBusan: cities.contains("kr-busan"),
            ownsAllKorea: allKorea,
            ownsBrainLab: brainLab,
            ownsBYOK: byok,
            ownedIndividualCities: cities,
            ownsQualifyingSecondaryExpansion: secondary
        )
    }
}

public struct UserPurchaseContext: Sendable, Equatable {
    /// On iOS, pass `AppTransaction.originalAppVersion` (`CFBundleVersion`, e.g. `"1005"`, `"2040"`, `"2510"`, `"3010"`, `"4000"`).
    /// Pass `nil` if `AppTransaction.shared` verification is still pending offline!
    public let originalBuildVersion: String?
    public let ownedNonConsumableSKUs: Set<String>
    public let isOnlinePassActive: Bool
    public let isOnlinePassInGracePeriod: Bool
    public let guestFriendInvitesUsedThisMonth: Int
    /// Server/support verified override for price-flip boundary rescue (e.g. build 2999 bought paid during propagation, or revoked 3000 free download).
    public let verifiedPaidAppLedgerOverride: Bool?
    /// True if server verified the user's supporter purchases occurred BEFORE the Stage 3/4 cutoff (prevents late Stage 4 Busan buyers claiming 30d bonus!).
    public let supporterEligibleBeforeCutoff: Bool

    public init(
        originalBuildVersion: String?,
        ownedNonConsumableSKUs: Set<String> = [],
        isOnlinePassActive: Bool = false,
        isOnlinePassInGracePeriod: Bool = false,
        guestFriendInvitesUsedThisMonth: Int = 0,
        verifiedPaidAppLedgerOverride: Bool? = nil,
        supporterEligibleBeforeCutoff: Bool = true
    ) {
        self.originalBuildVersion = originalBuildVersion
        self.ownedNonConsumableSKUs = ownedNonConsumableSKUs
        self.isOnlinePassActive = isOnlinePassActive
        self.isOnlinePassInGracePeriod = isOnlinePassInGracePeriod
        self.guestFriendInvitesUsedThisMonth = guestFriendInvitesUsedThisMonth
        self.verifiedPaidAppLedgerOverride = verifiedPaidAppLedgerOverride
        self.supporterEligibleBeforeCutoff = supporterEligibleBeforeCutoff
    }
}

public struct ResolvedEntitlements: Sendable, Equatable {
    public let acquisitionStatus: AppAcquisitionStatus
    public let acquiredStage: CommercialReleaseStage
    public let requiresStoreVerificationRetry: Bool
    public let isStage3PaidAppOwner: Bool
    public let isEarlySupporter: Bool
    /// Strictly PERMANENTLY owned offline cities (NEVER polluted by temporary subscription! `ISSUE-027`)
    public let permanentlyOwnedOfflineCityIds: Set<String>
    /// Effective playable offline cities (permanent + active subscription)
    public let unlockedOfflineCityIds: Set<String>
    public let unlockedOnlineCityIds: Set<String>
    /// Strictly PERMANENT Brain Lab ownership (`ISSUE-027`)
    public let permanentlyOwnedBrainLab: Bool
    /// Effective Brain Lab access (permanent OR active subscription)
    public let hasBrainLabAndGameReview: Bool
    /// Strictly PERMANENT BYOK ownership
    public let permanentlyOwnedBYOK: Bool
    /// Effective BYOK access (permanent OR active subscription)
    public let hasMultiAIBYOKConnector: Bool
    public let canPlayOnlineMultiplayer: Bool
    public let canJoinFriendRoomAsGuest: Bool
    public let eligibleForBrainLabUpgradeDiscount: Bool
    public let eligibleForAllKoreaUpgradeDiscount: Bool
    /// Single highest complimentary Online Pass grant (90d Stage 3 Paid / 30d verified Stage 1–2 Early Supporter / 0 otherwise).
    public let complimentaryOnlinePassDays: Int
}

/// Pure, server-and-client-shared Grandfathering & Phased Rollout Entitlement Resolver.
public enum ReleasePhasePolicy {
    public static let stage1MinBuild = 1000
    public static let stage2MinBuild = 2000
    public static let stage2bBrainLabMinBuild = 2500
    public static let stage3PaidMinBuild = 3000
    public static let stage4SubMinBuild = 4000
    public static let maxMonthlyGuestInvites = 3

    /// Strictly parses iOS `CFBundleVersion` build number from `AppTransaction.originalAppVersion` (`ISSUE-007`).
    /// - `nil` / empty -> `.pendingVerification` (never demote silently!)
    /// - `"1.0"` -> `.sandboxEnvironment` (Apple StoreKit Sandbox sentinel!)
    /// - `< 1000` or non-integer -> `.invalid` (blocks negative/malformed strings from becoming Stage 1 founders!)
    /// - `1000..1999` -> Stage 1, `2000..2999` -> Stage 2, `3000..3999` -> Stage 3, `4000+` -> Stage 4.
    public static func parseAcquisitionStatus(_ rawBuild: String?) -> AppAcquisitionStatus {
        guard let raw = rawBuild?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return .pendingVerification
        }
        if raw == "1.0" {
            return .sandboxEnvironment
        }
        guard let buildNum = Int(raw), buildNum >= stage1MinBuild else {
            return .invalid(raw: raw)
        }
        let stage: CommercialReleaseStage
        if buildNum < stage2MinBuild {
            stage = .phase1Free
        } else if buildNum < stage3PaidMinBuild {
            stage = .phase2FreeWithIAP
        } else if buildNum < stage4SubMinBuild {
            stage = .phase3PaidApp
        } else {
            stage = .phase4Subscription
        }
        return .verifiedBuild(buildNum, stage: stage)
    }

    public static func stage(forOriginalBuildVersion rawBuild: String?) -> CommercialReleaseStage {
        parseAcquisitionStatus(rawBuild).resolvedStage ?? .phase4Subscription
    }

    public static func resolve(context: UserPurchaseContext) -> ResolvedEntitlements {
        let status = parseAcquisitionStatus(context.originalBuildVersion)
        let acquiredStage = status.resolvedStage ?? .phase4Subscription
        let needsRetry = (status == .pendingVerification)

        // Price-flip boundary rescue (`ISSUE-007`): server/support ledger override takes precedence over build-band guess!
        let isStage3PaidOwner: Bool
        if let override = context.verifiedPaidAppLedgerOverride {
            isStage3PaidOwner = override
        } else {
            isStage3PaidOwner = (status.resolvedStage == .phase3PaidApp)
        }

        let hasActiveOnlinePass = context.isOnlinePassActive || context.isOnlinePassInGracePeriod
        let owned = PermanentFeatureOwnership.normalize(skus: context.ownedNonConsumableSKUs)

        // Anti-"Sucker Penalty" Protection (STRICTLY Stage 1/2 pre-cutoff cohort — NEVER Stage 4 late buyers! `ISSUE-008`, `ISSUE-027`)
        let isPreStage3Cohort = (status.resolvedStage == .phase1Free || status.resolvedStage == .phase2FreeWithIAP)
        let isEarlySupporter = isPreStage3Cohort
            && context.supporterEligibleBeforeCutoff
            && (owned.ownsAllKorea || (owned.ownsBusan && owned.ownsQualifyingSecondaryExpansion))

        // 1. PERMANENT offline city ownership (NEVER mixed with temporary subscription!)
        var permanentCities: Set<String> = ["kr-daegu"]
        if isStage3PaidOwner || owned.ownsBusan { permanentCities.insert("kr-busan") }
        permanentCities.formUnion(owned.ownedIndividualCities)
        if owned.ownsAllKorea {
            permanentCities.formUnion(ProductSKU.allNationalCityIds)
        }

        // Effective playable cities (permanent + active subscription)
        var effectiveCities = permanentCities
        if hasActiveOnlinePass {
            effectiveCities.formUnion(ProductSKU.allNationalCityIds)
        }

        let onlineCities: Set<String> = hasActiveOnlinePass ? ProductSKU.allNationalCityIds : []

        // 2. PERMANENT vs EFFECTIVE Brain Lab & BYOK ownership (`ISSUE-008`, `ISSUE-027`)
        let permanentBrainLab = isStage3PaidOwner || isEarlySupporter || owned.ownsBrainLab
        let effectiveBrainLab = permanentBrainLab || hasActiveOnlinePass

        let permanentBYOK = owned.ownsBYOK
        let effectiveBYOK = permanentBYOK || hasActiveOnlinePass

        // 3. Upgrade discount eligibility based strictly on PERMANENT ownership (zero re-buy CTA for upgrade owners!)
        let ownsAnySingleCity = !owned.ownedIndividualCities.isEmpty
        let eligibleAllKoreaUpgrade = !owned.ownsAllKorea && (isStage3PaidOwner || ownsAnySingleCity)
        let eligibleBrainLabUpgrade = !permanentBrainLab && owned.ownsBusan

        // 4. Complimentary server-verified Online Pass days on Stage 4 launch (single max grant: 90d S3 Paid, 30d verified S1/S2 Early Supporter, 0 for S4 late buyers!)
        let compDays: Int
        if isStage3PaidOwner {
            compDays = 90
        } else if isEarlySupporter {
            compDays = 30
        } else {
            compDays = 0
        }

        return ResolvedEntitlements(
            acquisitionStatus: status,
            acquiredStage: acquiredStage,
            requiresStoreVerificationRetry: needsRetry,
            isStage3PaidAppOwner: isStage3PaidOwner,
            isEarlySupporter: isEarlySupporter,
            permanentlyOwnedOfflineCityIds: permanentCities,
            unlockedOfflineCityIds: effectiveCities,
            unlockedOnlineCityIds: onlineCities,
            permanentlyOwnedBrainLab: permanentBrainLab,
            hasBrainLabAndGameReview: effectiveBrainLab,
            permanentlyOwnedBYOK: permanentBYOK,
            hasMultiAIBYOKConnector: effectiveBYOK,
            canPlayOnlineMultiplayer: hasActiveOnlinePass,
            canJoinFriendRoomAsGuest: hasActiveOnlinePass || (context.guestFriendInvitesUsedThisMonth < maxMonthlyGuestInvites),
            eligibleForBrainLabUpgradeDiscount: eligibleBrainLabUpgrade,
            eligibleForAllKoreaUpgradeDiscount: eligibleAllKoreaUpgrade,
            complimentaryOnlinePassDays: compDays
        )
    }
}
