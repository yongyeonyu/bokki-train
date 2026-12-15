import Testing
import BOKKICityData
import BOKKICore

@Suite("Original Fan Features & 4-Stage Phased Release Policy")
struct FanFeaturesAndReleaseTests {

    @Test("Flexible Cooperative Detective Turn Order lets D4 move before D1, preserves conservation, and gates post-game replay")
    func testFlexibleCooperativeTurnOrder() throws {
        let graph = try CityGraph.loadBundledDaegu()
        let config = GameConfig.competitiveFourDetective(turnOrder: .freeCooperative, seed: 1983)
        var state = try Classic1983RuleSet.newGame(graph: graph, config: config)

        let initTaxi = Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .taxi)
        let initBus = Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .bus)
        let initSubway = Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .subway)

        let mrxMove = Classic1983RuleSet.legalMrXMoves(graph: graph, state: state).first { !$0.activateDoubleMove }!
        state = try Classic1983RuleSet.applyMrXMove(graph: graph, state: state, command: mrxMove)

        guard case .policeFlexibleTurn(let remaining) = state.pub.phase else {
            Issue.record("Expected policeFlexibleTurn phase")
            return
        }
        #expect(remaining == [0, 1, 2, 3])

        // Post-game replay MUST be blocked while match is still active!
        #expect(Classic1983RuleSet.buildPostGameReplay(state: state).isEmpty)
        #expect(throws: RuleError.postGameReplayUnavailableBeforeFinish) {
            _ = try Classic1983RuleSet.buildAuthoritativePostGameReplay(state: state)
        }

        // Move detectives in reverse order (D4 -> D3 -> D2 -> D1)
        for uIdx in [3, 2, 1, 0] where !state.pub.isFinished {
            let mv = Classic1983RuleSet.legalPoliceMoves(graph: graph, state: state.pub, unitIndex: uIdx)
                .first { $0.toNode != state.secret.currentNode }!
            state = try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: mv)

            if case .policeFlexibleTurn = state.pub.phase {
                #expect(throws: RuleError.invalidUnitIndex) {
                    try Classic1983RuleSet.applyPoliceMove(graph: graph, state: state, command: mv)
                }
            }
        }

        #expect(state.pub.phase == .mrXTurn)
        #expect(Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .taxi) == initTaxi)
        #expect(Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .bus) == initBus)
        #expect(Classic1983RuleSet.totalSystemTickets(state: state.pub, ticket: .subway) == initSubway)

        // Once finished, authoritative post-game replay reveals full secret trajectory!
        var finished = state
        finished.pub.phase = .finished(winner: .detectivesCaptured)
        let replay = try Classic1983RuleSet.buildAuthoritativePostGameReplay(state: finished)
        #expect(replay.count == 1)
        #expect(replay[0].mrXToNode == mrxMove.toNode)
    }

    @Test("ISSUE-007/008/027: 4-Stage Build-Band Rollout, Upgrade Restore, Pending/Sandbox Guards & Subscription Separation")
    func testPhasedReleaseGrandfathering() {
        // 1. Build-band boundary parsing matrix (including nil, Sandbox "1.0", <1000, negative, malformed!)
        #expect(ReleasePhasePolicy.parseAcquisitionStatus(nil) == .pendingVerification)
        #expect(ReleasePhasePolicy.parseAcquisitionStatus("1.0") == .sandboxEnvironment)
        #expect(ReleasePhasePolicy.parseAcquisitionStatus("999") == .invalid(raw: "999"))
        #expect(ReleasePhasePolicy.parseAcquisitionStatus("-5") == .invalid(raw: "-5"))
        #expect(ReleasePhasePolicy.parseAcquisitionStatus("1000") == .verifiedBuild(1000, stage: .phase1Free))
        #expect(ReleasePhasePolicy.parseAcquisitionStatus("1999") == .verifiedBuild(1999, stage: .phase1Free))
        #expect(ReleasePhasePolicy.parseAcquisitionStatus("2000") == .verifiedBuild(2000, stage: .phase2FreeWithIAP))
        #expect(ReleasePhasePolicy.parseAcquisitionStatus("2499") == .verifiedBuild(2499, stage: .phase2FreeWithIAP))
        #expect(ReleasePhasePolicy.parseAcquisitionStatus("2500") == .verifiedBuild(2500, stage: .phase2FreeWithIAP))
        #expect(ReleasePhasePolicy.parseAcquisitionStatus("2999") == .verifiedBuild(2999, stage: .phase2FreeWithIAP))
        #expect(ReleasePhasePolicy.parseAcquisitionStatus("3000") == .verifiedBuild(3000, stage: .phase3PaidApp))
        #expect(ReleasePhasePolicy.parseAcquisitionStatus("3999") == .verifiedBuild(3999, stage: .phase3PaidApp))
        #expect(ReleasePhasePolicy.parseAcquisitionStatus("4000") == .verifiedBuild(4000, stage: .phase4Subscription))

        // Pending cold-boot flags retry cleanly instead of silently pretending verified!
        let pending = ReleasePhasePolicy.resolve(context: UserPurchaseContext(originalBuildVersion: nil, supporterEligibleBeforeCutoff: false))
        #expect(pending.requiresStoreVerificationRetry)
        #expect(!pending.isStage3PaidAppOwner)

        // Price-flip boundary rescue (`ISSUE-007`): build 2999 purchased PAID after price flip gets rescued via ledger override!
        let rescued2999 = ReleasePhasePolicy.resolve(context: UserPurchaseContext(
            originalBuildVersion: "2999",
            verifiedPaidAppLedgerOverride: true, supporterEligibleBeforeCutoff: false
        ))
        #expect(rescued2999.isStage3PaidAppOwner)
        #expect(rescued2999.permanentlyOwnedOfflineCityIds == ["kr-daegu", "kr-busan"])
        #expect(rescued2999.permanentlyOwnedBrainLab)
        #expect(rescued2999.complimentaryOnlinePassDays == 90)

        // 2. Stage 2 Early Supporter (Build "2010") who bought Busan + BYOK -> Brain Lab FREE + 30d server pass
        let stage2Supporter = ReleasePhasePolicy.resolve(context: UserPurchaseContext(
            originalBuildVersion: "2010",
            ownedNonConsumableSKUs: [ProductSKU.cityBusan, ProductSKU.aiBYOKConnector], supporterEligibleBeforeCutoff: true
        ))
        #expect(stage2Supporter.isEarlySupporter)
        #expect(stage2Supporter.permanentlyOwnedBrainLab)
        #expect(stage2Supporter.complimentaryOnlinePassDays == 30)

        // 3. Stage 2 Busan-Only buyer -> eligible for Brain Lab Upgrade (₩2,200), NOT early supporter (0 comp days!)
        let busanOnly = ReleasePhasePolicy.resolve(context: UserPurchaseContext(
            originalBuildVersion: "2050",
            ownedNonConsumableSKUs: [ProductSKU.cityBusan], supporterEligibleBeforeCutoff: false
        ))
        #expect(!busanOnly.permanentlyOwnedBrainLab)
        #expect(busanOnly.eligibleForBrainLabUpgradeDiscount)
        #expect(busanOnly.complimentaryOnlinePassDays == 0)

        // 4. ISSUE-008: Stage 4 (4000+) user restoring Busan + BrainLabUpgrade -> permanent Brain Lab, 0 rebuy CTA, 0 comp days!
        let stage4BrainUpgrade = ReleasePhasePolicy.resolve(context: UserPurchaseContext(
            originalBuildVersion: "4005",
            ownedNonConsumableSKUs: [ProductSKU.cityBusan, ProductSKU.brainLabUpgrade], supporterEligibleBeforeCutoff: false
        ))
        #expect(stage4BrainUpgrade.permanentlyOwnedBrainLab)
        #expect(!stage4BrainUpgrade.eligibleForBrainLabUpgradeDiscount)
        #expect(!stage4BrainUpgrade.isEarlySupporter)
        #expect(stage4BrainUpgrade.complimentaryOnlinePassDays == 0)

        // 5. ISSUE-008: Stage 3 (3000) buyer restoring AllKoreaUpgrade -> ALL cities permanent, 0 rebuy CTA, 90d pass!
        let stage3AllKoreaUp = ReleasePhasePolicy.resolve(context: UserPurchaseContext(
            originalBuildVersion: "3000",
            ownedNonConsumableSKUs: [ProductSKU.passAllKoreaUpgrade], supporterEligibleBeforeCutoff: false
        ))
        #expect(stage3AllKoreaUp.permanentlyOwnedOfflineCityIds == ProductSKU.allNationalCityIds)
        #expect(!stage3AllKoreaUp.eligibleForAllKoreaUpgradeDiscount)
        #expect(stage3AllKoreaUp.complimentaryOnlinePassDays == 90)

        // 6. ISSUE-027: Stage 4 Subscriber -> temporary subscription unlocks playable cities WITHOUT polluting permanent ownership!
        let stage4Sub = ReleasePhasePolicy.resolve(context: UserPurchaseContext(
            originalBuildVersion: "4000",
            isOnlinePassActive: true, supporterEligibleBeforeCutoff: false
        ))
        #expect(stage4Sub.permanentlyOwnedOfflineCityIds == ["kr-daegu"])
        #expect(stage4Sub.unlockedOfflineCityIds == ProductSKU.allNationalCityIds)
        #expect(!stage4Sub.permanentlyOwnedBrainLab)
        #expect(stage4Sub.hasBrainLabAndGameReview)
        #expect(stage4Sub.complimentaryOnlinePassDays == 0)

        // 7. ISSUE-027: Stage 4 late Busan-only buyer NEVER receives 30-day supporter bonus!
        let stage4LateBusan = ReleasePhasePolicy.resolve(context: UserPurchaseContext(
            originalBuildVersion: "4020",
            ownedNonConsumableSKUs: [ProductSKU.cityBusan], supporterEligibleBeforeCutoff: false
        ))
        #expect(stage4LateBusan.complimentaryOnlinePassDays == 0)
        #expect(!stage4LateBusan.isEarlySupporter)
    }
}
