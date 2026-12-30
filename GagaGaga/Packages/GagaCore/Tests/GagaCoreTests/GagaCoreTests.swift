import XCTest
@testable import GagaCore

final class GagaCoreTests: XCTestCase {

    // MARK: - 1. Graph Connectivity & Scenario Sanity (All 6 Daegu Chapters)

    func testAllSixChaptersGraphConnectivityAndTreasureCount() {
        XCTAssertEqual(DaeguScenarios.allChapters.count, 6)
        XCTAssertEqual(DaeguScenarios.allRelics.count, 6)

        for chapter in DaeguScenarios.allChapters {
            let engine = ChaseEngine(chapter: chapter, playerRole: .police, seed: 101)
            XCTAssertTrue(
                engine.isGraphFullyConnected(from: chapter.policeStartNode),
                "Police start unreachable in \(chapter.id)"
            )
            XCTAssertTrue(
                engine.isGraphFullyConnected(from: chapter.thiefStartNode),
                "Thief start unreachable in \(chapter.id)"
            )
            XCTAssertEqual(chapter.treasureSpots.count, 3, "\(chapter.id) must have 3 treasure spots")
            XCTAssertEqual(chapter.treasureSpots.filter(\.isMajorRelic).count, 1)
            XCTAssertFalse(chapter.policeOpeningCutscene.isEmpty)
            XCTAssertFalse(chapter.thiefOpeningCutscene.isEmpty)
            XCTAssertFalse(chapter.cookieCutscene.isEmpty)

            // Verify all normalized coordinates stay in [0, 1]
            for node in chapter.nodes {
                XCTAssertTrue((0.0...1.0).contains(node.x), "Node \(node.name) x out of bounds")
                XCTAssertTrue((0.0...1.0).contains(node.y), "Node \(node.name) y out of bounds")
            }
        }
        // Only CH.01 is free trial
        XCTAssertTrue(DaeguScenarios.ch01Junggu.isFreeTrial)
        for ch in DaeguScenarios.allChapters.dropFirst() {
            XCTAssertFalse(ch.isFreeTrial)
        }
    }

    // MARK: - 2. Taxi Bluff Deposit / Reserve / Cancel / Cooldown / Double-Charge Prevention

    func testTaxiBluffAccountingAndCooldown() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .thief, seed: 7)
        let startAvail = engine.thiefLedger.available
        XCTAssertEqual(startAvail, 260)

        // Book taxi to node 7
        XCTAssertTrue(engine.bookTaxi(to: 7))
        XCTAssertEqual(engine.thiefLedger.confirmedSpent, 30)
        XCTAssertEqual(engine.thiefLedger.lockedBalance, 70)
        XCTAssertEqual(engine.thiefLedger.available, 160)
        XCTAssertTrue(engine.thiefLedger.isValid)

        // Double booking blocked
        XCTAssertFalse(engine.bookTaxi(to: 13))
        XCTAssertEqual(engine.thiefLedger.confirmedSpent, 30, "Must never double-charge!")

        // Before 1.0s dispatch delay, police observation has NO dispatch alert
        XCTAssertNil(engine.makeObservation(for: .police).activeDispatch)

        // Advance past 1.0s delay -> dispatch alert appears for police
        for _ in 0..<12 { engine.step(rawDelta: 0.1) }
        XCTAssertNotNil(engine.makeObservation(for: .police).activeDispatch)
        XCTAssertEqual(engine.makeObservation(for: .police).activeDispatch?.toNodeId, 7)

        // Police moves toward booked destination -> bluff triggers on cancel
        engine.orderUnit(unitId: 0, to: 7, transport: .car)
        XCTAssertTrue(engine.cancelTaxiAndDetour(to: 12))
        XCTAssertEqual(engine.thiefLedger.confirmedSpent, 30, "Deposit forfeited, no double-charge")
        XCTAssertEqual(engine.thiefLedger.lockedBalance, 0, "Remainder unlocked cleanly")
        XCTAssertEqual(engine.thiefLedger.available, 380, "260 - 30 deposit + 150 mind-game bluff bonus")
        XCTAssertEqual(engine.bluffsSucceeded, 1)
        XCTAssertGreaterThan(engine.comboMultiplier, 1.0)
        XCTAssertGreaterThan(engine.taxiCancelCooldown, 14.0)
        XCTAssertTrue(engine.thiefLedger.isValid)

        // Re-booking immediately blocked by 15s cooldown
        XCTAssertFalse(engine.bookTaxi(to: 13))
    }

    // MARK: - 3. Visible Siren Roadblock & Silent Siren Suppression

    func testVisibleSirenPrepAndSilentSirenSuppression() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, seed: 11)
        XCTAssertTrue(engine.orderBlock(officerId: 0, edgeId: 0))
        XCTAssertTrue(engine.isEdgePreparingBlock(0))
        XCTAssertFalse(engine.isEdgeBlocked(0), "Block must have 2s visible siren prep before active")

        for _ in 0..<25 { engine.step(rawDelta: 0.1) }
        XCTAssertTrue(engine.isEdgeBlocked(0))

        // Changing block cancels old block and enforces 3s cooldown
        XCTAssertFalse(engine.orderBlock(officerId: 0, edgeId: 3))
        XCTAssertFalse(engine.isEdgeBlocked(0))
        XCTAssertGreaterThan(engine.policeUnits[0].blockCooldown, 2.0)

        // Silent siren hides police node locations from thief observation
        XCTAssertFalse(engine.makeObservation(for: .thief).visiblePoliceNodes.isEmpty)
        XCTAssertTrue(engine.useEquipment(.silentSiren, unitId: 0))
        XCTAssertTrue(engine.makeObservation(for: .thief).visiblePoliceNodes.isEmpty)
    }

    // MARK: - 4. Directional Surround Capture (80% Cap vs 100% Pinch vs Dead-End)

    func testSingleDirectionSurroundCapsAt80Percent() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, seed: 22)
        // Put thief & officer 0 on non-dead-end node 5, keep officer 1 far away on node 14
        engine.orderUnit(unitId: 2, to: 5, transport: .walk)
        engine.orderUnit(unitId: 0, to: 5, transport: .car)
        engine.orderUnit(unitId: 1, to: 14, transport: .car)

        var reached80 = false
        for _ in 0..<400 {
            engine.step(rawDelta: 0.1)
            if engine.thiefUnit.currentNodeId == 5 && !engine.thiefUnit.isMoving &&
               engine.policeUnits[0].currentNodeId == 5 && !engine.policeUnits[0].isMoving &&
               engine.policeUnits[1].currentNodeId == 14 && !engine.policeUnits[1].isMoving {
                XCTAssertLessThanOrEqual(engine.surroundPercent, 80.001, "Single direction must cap at 80%!")
                if engine.surroundPercent >= 79.9 { reached80 = true }
            }
        }
        XCTAssertTrue(reached80)
        XCTAssertFalse(engine.isFinished, "Solo chase on open node must NOT arrest funded thief")
    }

    func testTwoOfficerPinchArrestsWithGraceWindow() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, seed: 33)
        // Move thief and both officers to node 5
        engine.orderUnit(unitId: 2, to: 5, transport: .walk)
        engine.orderUnit(unitId: 0, to: 5, transport: .car)
        engine.orderUnit(unitId: 1, to: 5, transport: .car)

        var sawGraceCap = false
        for _ in 0..<350 {
            if engine.isFinished { break }
            engine.step(rawDelta: 0.1)
            if abs(engine.surroundPercent - 99.0) < 0.01 {
                sawGraceCap = true
            }
        }
        XCTAssertTrue(sawGraceCap, "Should pause at 99% during 2s grace window")
        XCTAssertTrue(engine.isFinished)
        XCTAssertEqual(engine.outcome?.winner, .police)
    }

    func testDeadEndAllowsSoloArrest() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, seed: 44)
        // Node 6 (2X모텔) is a dead end
        engine.orderUnit(unitId: 2, to: 6, transport: .walk)
        engine.orderUnit(unitId: 0, to: 6, transport: .car)
        engine.orderUnit(unitId: 1, to: 14, transport: .car)

        for _ in 0..<600 {
            if engine.isFinished { break }
            engine.step(rawDelta: 0.1)
        }
        XCTAssertTrue(engine.isFinished)
        XCTAssertEqual(engine.outcome?.winner, .police)
    }

    // MARK: - 5. Strict Fog-of-War Isolation

    func testFogOfWarDoesNotLeakHiddenThiefDestination() {
        let ch = DaeguScenarios.ch01Junggu
        let e1 = ChaseEngine(chapter: ch, playerRole: .police, difficulty: .standard, seed: 555)
        let e2 = ChaseEngine(chapter: ch, playerRole: .police, difficulty: .standard, seed: 555)

        e1.orderUnit(unitId: e1.thiefUnit.id, to: 3, transport: .walk)
        e2.orderUnit(unitId: e2.thiefUnit.id, to: 10, transport: .walk)

        XCTAssertEqual(
            e1.makeObservation(for: .police),
            e2.makeObservation(for: .police),
            "Altering thief's hidden destination must yield identical police PublicObservation!"
        )
    }

    // MARK: - 6. Disguise Clears Sightings But Preserves CCTV

    func testDisguiseClearsSightingButKeepsCCTV() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .thief, seed: 66)
        // Move along CCTV edge to generate CCTV ping (교동->대구역 edge 1 has CCTV)
        engine.orderUnit(unitId: 2, to: 2, transport: .walk)
        for _ in 0..<100 { engine.step(rawDelta: 0.1) }

        let beforeCCTV = engine.pings.filter { $0.kind == .cctv }.count
        XCTAssertGreaterThan(beforeCCTV, 0, "Expected CCTV ping along 태평로")

        XCTAssertTrue(engine.triggerDisguise())
        let afterSightings = engine.pings.filter { $0.kind == .sighting || $0.kind == .delayedFootage }.count
        let afterCCTV = engine.pings.filter { $0.kind == .cctv }.count
        XCTAssertEqual(afterSightings, 0, "Disguise must clear sighting/trail pings")
        XCTAssertEqual(afterCCTV, beforeCCTV, "Disguise must keep existing CCTV pings intact")
    }

    // MARK: - 7. Treasure Hunt Radar Monotonicity, Rewards & 3-Min Raid

    func testTreasureRadarMonotonicityAndClaimRewards() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .thief, seed: 77)
        // Thief starts at node 1 (교동), stash ch01_spot_a is at node 3 (번개시장)
        let farReading = engine.radarReading(for: .thief)
        engine.orderUnit(unitId: 2, to: 3, transport: .walk)
        for _ in 0..<45 { engine.step(rawDelta: 0.1) }
        let closerReading = engine.radarReading(for: .thief)
        XCTAssertGreaterThan(closerReading.heat, farReading.heat, "Closer to treasure must be hotter!")

        // Arrive & finish 2.5s channel
        let cashBefore = engine.thiefLedger.balance
        let disguiseBefore = engine.thiefUnit.disguiseCharges
        for _ in 0..<120 { engine.step(rawDelta: 0.1) }

        XCTAssertEqual(engine.thiefTreasuresClaimed, 1)
        XCTAssertEqual(engine.thiefLedger.balance, cashBefore + 500)
        XCTAssertEqual(engine.thiefUnit.disguiseCharges, disguiseBefore + 1)
        XCTAssertTrue(engine.pings.contains(where: { $0.kind == .treasurePulse }))
    }

    func testTreasureRaidTimeoutResolution() {
        let engine = ChaseEngine(
            chapter: DaeguScenarios.ch01Junggu,
            playerRole: .thief,
            difficulty: .story,
            mode: .treasureRaid,
            seed: 88
        )
        // Keep thief away from police and treasures until 180s expires
        for _ in 0..<1850 {
            if engine.isFinished { break }
            engine.step(rawDelta: 0.1)
        }
        XCTAssertTrue(engine.isFinished)
        XCTAssertEqual(engine.outcome?.winner, .police)
        XCTAssertEqual(engine.raidRemainingSeconds, 0)
    }

    // MARK: - 8. Tactical Slow-Mo Toggle & Ledger Invariant Across Full Match

    func testSlowMoAndFullMatchLedgerInvariant() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch02Donggu, playerRole: .police, difficulty: .standard, seed: 2026)
        engine.setTacticalSlowMo(true)
        XCTAssertEqual(engine.timeScale, 0.15, accuracy: 0.001)
        engine.setTacticalSlowMo(false)
        XCTAssertEqual(engine.timeScale, 1.0, accuracy: 0.001)

        let ai = TacticalAI(seed: 2026)
        for _ in 0..<4400 {
            if engine.isFinished { break }
            ai.step(engine: engine, role: .police, difficulty: .standard, dt: 0.1)
            ai.step(engine: engine, role: .thief, difficulty: .standard, dt: 0.1)
            engine.step(rawDelta: 0.1)
            XCTAssertTrue(engine.policeLedger.isValid)
            XCTAssertTrue(engine.thiefLedger.isValid)
        }
        XCTAssertTrue(engine.isFinished)
        let summary = engine.replayRecorder.buildSummary(outcome: engine.outcome!, chapter: engine.chapter)
        XCTAssertFalse(summary.shareHeadline.isEmpty)
        XCTAssertGreaterThan(summary.snapshotCount, 10)
    }

    // MARK: - 9. PersistenceStore Free-Trial Gate & 6/6 Relic True Ending Unlock

    func testPersistenceFreeTrialGateAndTrueEndingUnlock() {
        let mock = InMemoryStore()
        let store = PersistenceStore(store: mock)

        // Default free-trial: CH.01 is playable as BOTH Police and Thief! CH.02+ require full-game unlock.
        XCTAssertTrue(store.isChapterPlayable(DaeguScenarios.ch01Junggu, role: .police))
        XCTAssertTrue(store.isChapterPlayable(DaeguScenarios.ch01Junggu, role: .thief))
        XCTAssertFalse(store.isChapterPlayable(DaeguScenarios.ch02Donggu, role: .police))
        XCTAssertFalse(store.isTrueEndingUnlocked)

        // Unlock full game
        store.setFullGameUnlocked(true)
        XCTAssertTrue(store.isChapterPlayable(DaeguScenarios.ch01Junggu, role: .thief))
        XCTAssertTrue(store.isChapterPlayable(DaeguScenarios.ch06Finale, role: .police))

        // Collect 5 relics -> not unlocked yet; 6th relic unlocks True Ending
        let outcome = MatchOutcome(
            won: true, winner: .police, reason: "test",
            elapsedSeconds: 95, scoreCash: 500, treasuresFound: 1, bluffsSucceeded: 0, raidMedal: "금메달"
        )
        store.recordOutcome(
            chapterId: "ch01_junggu", role: .police, mode: .treasureRaid,
            outcome: outcome,
            relicIdsClaimed: DaeguScenarios.allRelics.prefix(5).map(\.id)
        )
        XCTAssertFalse(store.isTrueEndingUnlocked)

        store.recordOutcome(
            chapterId: "ch06_finale", role: .thief, mode: .campaign,
            outcome: outcome,
            relicIdsClaimed: [DaeguScenarios.allRelics[5].id]
        )
        XCTAssertTrue(store.isTrueEndingUnlocked)

        // Reload from backing store to verify JSON persistence
        let reloaded = PersistenceStore(store: mock)
        XCTAssertTrue(reloaded.progress.unlockedFullGame)
        XCTAssertTrue(reloaded.isTrueEndingUnlocked)
        XCTAssertEqual(reloaded.progress.raidMedals["ch01_junggu"], "금메달")
    }

    // MARK: - 10. LocalQAdvisor

    func testLocalQAdvisorProducesContextualKoreanAdvice() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, seed: 303)
        let advice = LocalQAdvisor.advise(observation: engine.makeObservation(for: .police), chapter: engine.chapter)
        XCTAssertFalse(advice.message.isEmpty)
        XCTAssertNotNil(advice.highlightedNodeId)
    }

    // MARK: - 11. National Chapters, Stamps, Medals, Provinces & 12 Equipment

    func testNationalScenariosAndCatalogs() {
        XCTAssertEqual(NationalScenarios.allChapters.count, 75)
        XCTAssertEqual(NationalScenarios.allRelics.count, 23)
        XCTAssertEqual(NationalScenarios.allStamps.count, 75)
        XCTAssertEqual(NationalScenarios.allMedals.count, 27)
        XCTAssertEqual(NationalScenarios.provinces.count, 18)
        XCTAssertEqual(EquipmentKind.policeLoadoutOptions.count, 6)
        XCTAssertEqual(EquipmentKind.thiefLoadoutOptions.count, 6)
        XCTAssertEqual(EquipmentKind.allCases.count, 12)

        // Verify unique IDs and indices across all 75 chapters & stamps & relics & medals
        XCTAssertEqual(Set(NationalScenarios.allChapters.map(\.id)).count, 75)
        XCTAssertEqual(Set(NationalScenarios.allChapters.map(\.index)), Set(0..<75))
        XCTAssertEqual(Set(NationalScenarios.allRelics.map(\.id)).count, 23)
        XCTAssertEqual(Set(NationalScenarios.allRelics.map(\.order)), Set(1...23))
        XCTAssertEqual(Set(NationalScenarios.allStamps.map(\.id)).count, 75)
        XCTAssertEqual(Set(NationalScenarios.allStamps.map(\.chapterId)).count, 75)
        XCTAssertEqual(Set(NationalScenarios.allMedals.map(\.id)).count, 27)

        // Verify exact chronological EP.01-EP.18 province order and chapter counts
        let expectedProvinces: [(String, Int)] = [
            ("daegu", 7), ("busan", 5), ("ulsan", 3), ("daejeon", 5), ("gwangju", 5), ("incheon", 5),
            ("gyeongbuk", 4), ("gyeongnam", 4), ("jeonbuk", 3), ("jeonnam", 4), ("sejong", 2),
            ("chungbuk", 3), ("chungnam", 4), ("gangwon", 4), ("gyeonggi", 5), ("jeju", 3),
            ("ulleungdo", 3), ("seoul", 6)
        ]
        XCTAssertEqual(NationalScenarios.provinces.map(\.id), expectedProvinces.map(\.0))
        XCTAssertEqual(NationalScenarios.provinces.map(\.chapters.count), expectedProvinces.map(\.1))

        let generatedIds = Set(MetroScenarios.allNewChapters.map(\.id) + ProvinceScenarios.allNewChapters.map(\.id) + ExpandedNationalScenarios.allNewChapters.map(\.id))
        let relicIdSet = Set(NationalScenarios.allRelics.map(\.id))

        for chapter in NationalScenarios.allChapters {
            let e = ChaseEngine(chapter: chapter, playerRole: .police, seed: 777)
            XCTAssertTrue(e.isGraphFullyConnected(from: chapter.policeStartNode), "Police disconnected in \(chapter.id)")
            XCTAssertTrue(e.isGraphFullyConnected(from: chapter.thiefStartNode), "Thief disconnected in \(chapter.id)")
            XCTAssertEqual(chapter.treasureSpots.count, 3, "\(chapter.id) must have 3 treasure spots")
            let majorSpots = chapter.treasureSpots.filter(\.isMajorRelic)
            XCTAssertEqual(majorSpots.count, 1, "\(chapter.id) must have exactly 1 major relic spot")
            XCTAssertTrue(relicIdSet.contains(majorSpots[0].relicId ?? ""), "Invalid relicId in \(chapter.id)")
            XCTAssertNotNil(NationalScenarios.stamp(for: chapter.id), "Missing stamp for \(chapter.id)")
            XCTAssertFalse(chapter.regionPackId.isEmpty, "Empty regionPackId in \(chapter.id)")
            XCTAssertEqual(chapter.regionPackId, chapter.id, "regionPackId mismatch in \(chapter.id)")

            if generatedIds.contains(chapter.id) {
                XCTAssertTrue(chapter.mapBaseAsset.hasPrefix("map_"), "\(chapter.id) should have a bespoke map_*_base asset")
                XCTAssertEqual(chapter.mapGlowAsset, "", "\(chapter.id) should use NationalTileKit lighting")
                XCTAssertNotEqual(chapter.gimmick, .bridgeLift, "\(chapter.id) must not use .bridgeLift")
                XCTAssertGreaterThanOrEqual(chapter.nodes.count, 12)
                XCTAssertGreaterThanOrEqual(chapter.edges.count, 18)
                for node in chapter.nodes {
                    XCTAssertTrue((0.08...0.92).contains(node.x), "Node \(node.name) x=\(node.x) out of safe bounds in \(chapter.id)")
                    XCTAssertTrue((0.08...0.92).contains(node.y), "Node \(node.name) y=\(node.y) out of safe bounds in \(chapter.id)")
                }
            }
        }

        // Busan Yeongdo & Gyeongju Hwangridan now use bespoke diorama map plates + NationalTileKit overlays
        XCTAssertEqual(NationalScenarios.busanYeongdo.mapBaseAsset, "map_busan_base")
        XCTAssertEqual(NationalScenarios.busanYeongdo.mapGlowAsset, "")
        XCTAssertEqual(NationalScenarios.gyeongjuHwangridan.mapBaseAsset, "map_gyeongbuk_base")
        XCTAssertEqual(NationalScenarios.gyeongjuHwangridan.mapGlowAsset, "")
    }

    // MARK: - 12. Mind-Game Cut-In, Stun, Combo Scaling & Fake Taxi Exposed

    func testMindGameCutInStunAndCombo() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .thief, seed: 901)
        XCTAssertTrue(engine.bookTaxi(to: 7))
        for _ in 0..<12 { engine.step(rawDelta: 0.1) }
        engine.orderUnit(unitId: 0, to: 7, transport: .car)
        XCTAssertTrue(engine.cancelTaxiAndDetour(to: 12))

        XCTAssertEqual(engine.comboMultiplier, 1.5, accuracy: 0.001)
        XCTAssertEqual(engine.comboPeak, 1.5, accuracy: 0.001)
        XCTAssertGreaterThan(engine.stunnedUnitTimers[0] ?? 0, 0.8, "Baited officer must be stunned for 0.9s")

        let events = engine.consumeEvents()
        XCTAssertTrue(events.contains {
            if case .mindGameCutIn(_, _, _, let isPlayerWin) = $0 { return isPlayerWin }
            return false
        })

        // Police exposes fake taxi via undercoverTaxi -> refund + 4s sight reveal + combo up
        let pEngine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, seed: 902)
        XCTAssertTrue(pEngine.useEquipment(.undercoverTaxi, unitId: 0))
        XCTAssertTrue(pEngine.undercoverTaxiArmed)
        let cashBefore = pEngine.policeLedger.balance
        XCTAssertTrue(pEngine.bookTaxi(to: 7)) // thief is at node 1 -> fake to 7 if moved away
        pEngine.orderUnit(unitId: pEngine.thiefUnit.id, to: 10, transport: .walk)
        for _ in 0..<120 { pEngine.step(rawDelta: 0.1) }
        // At least undercover taxi fired cleanly and ledger remains valid
        XCTAssertFalse(pEngine.undercoverTaxiArmed)
        XCTAssertTrue(pEngine.policeLedger.isValid)
        XCTAssertGreaterThanOrEqual(pEngine.policeLedger.balance, cashBefore)
    }

    // MARK: - 13. Critical Dig Stealth Window

    func testCriticalDigInstantStealthCompletion() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .thief, seed: 404)
        // Thief starts at node 1; move to node 3 (ch01_spot_a)
        engine.orderUnit(unitId: 2, to: 3, transport: .walk)
        var triggered = false
        var cashBeforeDig = 0
        for _ in 0..<200 {
            engine.step(rawDelta: 0.1)
            if engine.isCriticalDigWindowOpen(unitId: 2) {
                cashBeforeDig = engine.thiefLedger.balance
                triggered = engine.triggerCriticalDig(unitId: 2)
                break
            }
        }
        XCTAssertTrue(triggered, "Should enter critical dig window 0.62...0.92")
        XCTAssertEqual(engine.criticalDigCount, 1)
        XCTAssertEqual(engine.thiefTreasuresClaimed, 1)
        XCTAssertEqual(engine.thiefLedger.balance, cashBeforeDig + 600, "500 base + 100 critical dig bonus")
        XCTAssertFalse(engine.pings.contains(where: { $0.kind == .treasurePulse }), "Critical dig must NOT emit public flash ping!")
    }

    // MARK: - 14. Near-Miss, 3-Act Escalation, Wanted Stars & Fever Time

    func testThreeActWantedStarsAndFever() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .thief, mode: .treasureRaid, seed: 505)
        XCTAssertEqual(engine.currentAct, 1)
        XCTAssertEqual(engine.wantedStars, 1)
        XCTAssertFalse(engine.isFeverTime)

        engine._testForceElapsed(76.0)
        engine.step(rawDelta: 0.1)
        XCTAssertEqual(engine.currentAct, 2)
        XCTAssertEqual(engine.currentActLabel, "2막 · 반전과 공방")

        engine._testForceElapsed(166.0)
        engine.step(rawDelta: 0.1)
        XCTAssertEqual(engine.currentAct, 3)

        // Advance raid timer past 135s so remaining <= 45s triggers Fever Time
        for _ in 0..<1400 {
            if engine.isFeverTime { break }
            engine.step(rawDelta: 0.1)
        }
        XCTAssertTrue(engine.isFeverTime, "Raid under 45s remaining must activate Fever Time")
        let events = engine.consumeEvents()
        XCTAssertTrue(events.contains(.feverActivated))

        // Claim 1 treasure in raid -> wantedStars escalates to 2
        engine.orderUnit(unitId: 2, to: 3, transport: .walk)
        for _ in 0..<200 {
            engine.step(rawDelta: 0.1)
            if engine.thiefTreasuresClaimed >= 1 { break }
        }
        XCTAssertEqual(engine.wantedStars, 2)
    }

    // MARK: - 15. All 6 New Equipment Options

    func testSixNewEquipmentOptions() {
        // Police: droneRecon, undercoverTaxi, citywideAlert
        let pEngine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, seed: 601, loadout: [.droneRecon, .citywideAlert])
        XCTAssertEqual(pEngine.activeLoadout, [.droneRecon, .citywideAlert])
        XCTAssertTrue(pEngine.useEquipment(.droneRecon, unitId: 0))
        XCTAssertGreaterThan(pEngine.droneReconTimer, 2.5)
        for _ in 0..<35 { pEngine.step(rawDelta: 0.1) }
        XCTAssertTrue(pEngine.useEquipment(.citywideAlert, unitId: 0))
        XCTAssertGreaterThan(pEngine.citywideAlertTimer, 5.5)

        // Thief: treasureBait, metroExpress (FREE!), cctvLoop
        let tEngine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .thief, seed: 602, loadout: [.metroExpress, .cctvLoop])
        let startBalance = tEngine.thiefLedger.balance
        XCTAssertTrue(tEngine.useEquipment(.metroExpress, unitId: 2))
        XCTAssertEqual(tEngine.thiefLedger.balance, startBalance, "metroExpress must be free!")
        XCTAssertGreaterThan(tEngine.thiefUnit.speedBoostTimer, 7.0)
        for _ in 0..<35 { tEngine.step(rawDelta: 0.1) }
        XCTAssertTrue(tEngine.useEquipment(.cctvLoop, unitId: 2))
        XCTAssertGreaterThan(tEngine.cctvJamTimer, 7.5)
        for _ in 0..<35 { tEngine.step(rawDelta: 0.1) }
        XCTAssertTrue(tEngine.useEquipment(.treasureBait, unitId: 2))
        XCTAssertTrue(tEngine.pings.contains(where: { $0.kind == .treasurePulse }))
    }

    // MARK: - 16. Busan Bridge Lift & Gyeongju Hanok Crowd Gimmicks

    func testBusanBridgeLiftAndGyeongjuCrowd() {
        let busan = ChaseEngine(chapter: NationalScenarios.busanYeongdo, playerRole: .police, seed: 701)
        XCTAssertTrue(busan.bridgeOpen)
        for _ in 0..<170 { busan.step(rawDelta: 0.1) }
        XCTAssertFalse(busan.bridgeOpen, "Yeongdo bridge should lift after 16s")

        let gyeongju = ChaseEngine(chapter: NationalScenarios.gyeongjuHwangridan, playerRole: .police, seed: 702)
        for _ in 0..<360 { gyeongju.step(rawDelta: 0.1) }
        XCTAssertTrue(gyeongju.gimmickTriggered, "Hwangridan crowd gimmick should trigger")
    }

    // MARK: - 17. Rank, Medals, Stamps, Peak Highlight & Persistence Loadout

    func testRankMedalsStampsAndLoadoutPersistence() {
        let engine = ChaseEngine(chapter: NationalScenarios.busanYeongdo, playerRole: .thief, seed: 801)
        let ai = TacticalAI(seed: 801)
        for _ in 0..<4400 {
            if engine.isFinished { break }
            ai.step(engine: engine, role: .police, difficulty: .story, dt: 0.1)
            ai.stepHumanBaseline(engine: engine, role: .thief, dt: 0.1)
            engine.step(rawDelta: 0.1)
        }
        XCTAssertTrue(engine.isFinished)
        let summary = engine.replayRecorder.buildSummary(outcome: engine.outcome!, chapter: engine.chapter)
        XCTAssertFalse(summary.peakDramaticCaption.isEmpty)
        XCTAssertTrue(MatchRank.allCases.contains(summary.rank))

        let store = PersistenceStore(store: InMemoryStore())
        store.updateLoadout(role: .police, equipment: [.droneRecon, .undercoverTaxi])
        XCTAssertEqual(store.selectedLoadout(for: .police), [.droneRecon, .undercoverTaxi, .roadblock])
        store.recordSummary(summary, role: .thief, mode: .campaign, relicIdsClaimed: engine.claimedRelicIds)
        XCTAssertEqual(store.bestRank(for: engine.chapter.id), summary.rank)
        XCTAssertTrue(store.progress.totalMatchesPlayed == 1)
    }

    // MARK: - 18. Province Mastery Medals (All 9 Provinces)

    func testProvinceMasteryMedalsAwardByPrefix() {
        let cases: [(String, String)] = [
            ("gb_andong", "medal_gyeongju_clear"),
            ("gyeongju_hwangridan", "medal_gyeongju_clear"),
            ("gn_geoje", "medal_gyeongnam_clear"),
            ("jn_yeosu", "medal_jeonnam_clear"),
            ("jb_jeonju", "medal_jeonbuk_clear"),
            ("cb_cheongju", "medal_chungbuk_clear"),
            ("cn_taean", "medal_chungnam_clear"),
            ("gw_wonju", "medal_gangwon_clear"),
            ("gg_paju", "medal_gyeonggi_clear"),
            ("jj_finale", "medal_jeju_clear")
        ]
        for (chapterId, expectedMedalId) in cases {
            XCTAssertNotNil(NationalScenarios.medal(id: expectedMedalId), "Missing medal \(expectedMedalId)")
            let ch = NationalScenarios.chapter(id: chapterId)
            XCTAssertEqual(ch.id, chapterId)
            let pEngine = ChaseEngine(chapter: ch, playerRole: .police, mode: .treasureRaid, seed: 999)
            for _ in 0..<1850 {
                if pEngine.isFinished { break }
                pEngine.step(rawDelta: 0.1)
            }
            XCTAssertTrue(pEngine.isFinished, "Raid should end in \(chapterId)")
            XCTAssertEqual(pEngine.outcome?.won, true, "Police should win timeout in \(chapterId)")
            XCTAssertTrue(pEngine.lastEarnedMedalIds.contains(expectedMedalId), "Expected \(expectedMedalId) for \(chapterId), got \(pEngine.lastEarnedMedalIds)")
        }
    }

    // MARK: - 19. All 20 Relics & 9 Province Finales

    func testProvinceRelicsAndFinales() {
        XCTAssertEqual(ProvinceScenarios.provinceRelics.count, 8)
        let chapterMap = Dictionary(uniqueKeysWithValues: NationalScenarios.allChapters.map { ($0.id, $0) })
        for relic in NationalScenarios.allRelics {
            let owner = chapterMap[relic.chapterId]
            XCTAssertNotNil(owner, "Relic \(relic.id) references missing chapter \(relic.chapterId)")
            XCTAssertEqual(owner?.majorRelic.id, relic.id, "Chapter \(relic.chapterId) majorRelic mismatch for \(relic.id)")
        }

        let expectedFinales = ["gb_gumi", "gn_geoje", "jn_damyang", "jb_iksan", "cb_jecheon", "cn_taean", "gw_wonju", "gg_paju", "jj_finale"]
        for fid in expectedFinales {
            let ch = NationalScenarios.chapter(id: fid)
            XCTAssertEqual(ch.gimmick, .finaleConvoy, "\(fid) must use .finaleConvoy")
            XCTAssertTrue(ch.code.hasSuffix("FINAL"), "\(fid) code should end with FINAL")
        }
    }

    // MARK: - 20. All 33 New Province Chapters Cutscenes & Stamps Integrity

    func testProvinceChaptersCutscenesAndStamps() {
        XCTAssertEqual(ProvinceScenarios.allNewChapters.count, 33)
        XCTAssertEqual(ProvinceScenarios.provinceStamps.count, 33)
        XCTAssertEqual(ProvinceScenarios.provinceMedals.count, 8)

        for chapter in ProvinceScenarios.allNewChapters {
            XCTAssertFalse(chapter.policeOpeningCutscene.isEmpty)
            XCTAssertFalse(chapter.thiefOpeningCutscene.isEmpty)
            XCTAssertFalse(chapter.policeTwistCutscene.isEmpty)
            XCTAssertFalse(chapter.thiefTwistCutscene.isEmpty)
            XCTAssertFalse(chapter.policeWinCutscene.isEmpty)
            XCTAssertFalse(chapter.thiefWinCutscene.isEmpty)
            XCTAssertFalse(chapter.cookieCutscene.isEmpty)
            XCTAssertNotNil(chapter.stampId)
            let stamp = NationalScenarios.stamp(for: chapter.id)
            XCTAssertEqual(stamp?.id, chapter.stampId)
            XCTAssertFalse(stamp?.iconSymbol.isEmpty ?? true)
            XCTAssertFalse(stamp?.flavorText.isEmpty ?? true)
            // Verify node 11 is a dead end matching MetroScenarios.makeChapter edge layout
            XCTAssertTrue(chapter.nodes[11].isDeadEnd, "Node 11 should be deadEnd in \(chapter.id)")
            // Verify distinct treasure spot node IDs
            XCTAssertEqual(Set(chapter.treasureSpots.map(\.nodeId)).count, 3, "Duplicate treasure spot node in \(chapter.id)")
        }
    }

    // MARK: - 21. Dual-Perspective Story Catalog, Career Ranks, Bounty Tiers & Canonical Cast

    func testStoryCatalogCareerRanksAndCanonicalCast() {
        XCTAssertEqual(CharacterSpeaker.allCases.count, 19)
        XCTAssertEqual(CharacterSpeaker.taesu.displayName, "한태수")

        let provinceIds = Set(NationalScenarios.provinces.map(\.id))
        let dossierIds = Set(StoryCatalog.allEpisodeDossiers.map(\.provinceId))
        XCTAssertEqual(provinceIds, dossierIds)
        XCTAssertEqual(StoryCatalog.allEpisodeDossiers.count, 18)
        XCTAssertEqual(StoryCatalog.allForeshadowThreads.count, 18)

        for ch in NationalScenarios.allChapters {
            let suspect = StoryCatalog.thiefIdentity(for: ch.id)
            XCTAssertFalse(suspect.label.isEmpty)
            let engine = ChaseEngine(chapter: ch, playerRole: .police, seed: 42)
            XCTAssertEqual(engine.policeUnits[0].label, "한태수")
            XCTAssertEqual(engine.thiefUnit.speaker, suspect.speaker)
        }

        XCTAssertEqual(PoliceCareerRank.allCases.count, 11)
        XCTAssertEqual(PoliceCareerRank.rank(forClearedCount: 0), .sunGyeong)
        XCTAssertEqual(PoliceCareerRank.rank(forClearedCount: 67), .chiAnChongGam)
        for i in 1...67 {
            XCTAssertGreaterThanOrEqual(
                PoliceCareerRank.rank(forClearedCount: i),
                PoliceCareerRank.rank(forClearedCount: i - 1)
            )
        }

        XCTAssertEqual(ThiefBountyTier.allCases.count, 8)
        XCTAssertEqual(ThiefBountyTier.tier(forClearedCount: 0), .rookie)
        XCTAssertEqual(ThiefBountyTier.tier(forClearedCount: 67), .vanishedLegend)
        for i in 1...67 {
            XCTAssertGreaterThanOrEqual(
                ThiefBountyTier.tier(forClearedCount: i),
                ThiefBountyTier.tier(forClearedCount: i - 1)
            )
        }
    }

    // MARK: - 22. Articulated Multi-Car Metro Loop Sampling

    func testMetroCarSamplesReturnsThreeOrderedCarsAlongLoop() {
        let chapters = [DaeguScenarios.ch01Junggu, NationalScenarios.chapter(id: "seoul_finale")]
        for chapter in chapters {
            let engine = ChaseEngine(chapter: chapter, playerRole: .police, seed: 123)
            let initial = engine.metroCarSamples(carCount: 3)
            XCTAssertEqual(initial.count, 3, "Expected 3 cars in \(chapter.id)")
            for sample in initial {
                XCTAssertTrue(sample.point.x.isFinite && sample.point.y.isFinite)
                XCTAssertTrue(sample.tangentX.isFinite && sample.tangentY.isFinite)
                XCTAssertEqual(hypot(sample.tangentX, sample.tangentY), 1.0, accuracy: 0.01)
            }
            XCTAssertGreaterThan(hypot(initial[0].point.x - initial[1].point.x, initial[0].point.y - initial[1].point.y), 0.01)
            XCTAssertGreaterThan(hypot(initial[1].point.x - initial[2].point.x, initial[1].point.y - initial[2].point.y), 0.01)

            for _ in 0..<150 { engine.step(rawDelta: 0.1) }
            let moved = engine.metroCarSamples(carCount: 3)
            XCTAssertEqual(moved.count, 3)
            XCTAssertGreaterThan(hypot(moved[0].point.x - initial[0].point.x, moved[0].point.y - initial[0].point.y), 0.01)
            XCTAssertGreaterThan(hypot(moved[0].point.x - moved[1].point.x, moved[0].point.y - moved[1].point.y), 0.01)
            XCTAssertGreaterThan(hypot(moved[1].point.x - moved[2].point.x, moved[1].point.y - moved[2].point.y), 0.01)
        }
    }

    // MARK: - 23. Thief-Only Secret Passages, Vanish Events & Unit Heading

    func testThiefOnlySecretPassagesAndVanishEvents() {
        for chapter in [DaeguScenarios.ch01Junggu, NationalScenarios.chapter(id: "seoul_finale")] {
            let engine = ChaseEngine(chapter: chapter, playerRole: .police, seed: 321)
            XCTAssertFalse(engine.thiefOnlySecretEdgeIds.isEmpty, "Expected thief-only secret edges in \(chapter.id)")
            for node in chapter.nodes where node.id != chapter.policeStartNode {
                let path = engine.shortestPath(from: chapter.policeStartNode, to: node.id, for: .police, transport: .car)
                XCTAssertFalse(path.isEmpty, "Police should reach node \(node.id) in \(chapter.id)")
                var cur = chapter.policeStartNode
                for next in path {
                    let edge = chapter.edge(between: cur, and: next)
                    XCTAssertNotNil(edge)
                    XCTAssertFalse(engine.thiefOnlySecretEdgeIds.contains(edge!.id), "Police traversed thief-only edge \(edge!.id) in \(chapter.id)")
                    cur = next
                }
            }
        }

        // Verify vanish on decoyBag & disguise
        let dEngine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .thief, seed: 444)
        XCTAssertTrue(dEngine.useEquipment(.decoyBag, unitId: dEngine.thiefUnit.id))
        XCTAssertTrue(dEngine.isThiefVanished)
        let dEvents = dEngine.consumeEvents()
        XCTAssertTrue(dEvents.contains {
            if case .thiefVanished = $0 { return true }
            return false
        })

        // Verify vanish on entering secret alley & unitHeading while moving
        let sEngine = ChaseEngine(chapter: NationalScenarios.chapter(id: "seoul_finale"), playerRole: .thief, seed: 555)
        // Thief starts at node 3 (광화문); node 2 (N서울타워) connects via .alley edge 5
        XCTAssertTrue(sEngine.orderUnit(unitId: sEngine.thiefUnit.id, to: 2, transport: .taxi))
        sEngine.step(rawDelta: 0.1)
        XCTAssertTrue(sEngine.isThiefInSecretPassage)
        XCTAssertTrue(sEngine.isThiefVanished)
        XCTAssertEqual(sEngine.thiefUnit.transport, .walk, "Thief must leave taxi before entering secret alley")
        let heading = sEngine.unitHeading(for: sEngine.thiefUnit)
        XCTAssertNotNil(heading)
        XCTAssertEqual(hypot(heading!.x, heading!.y), 1.0, accuracy: 0.01)
        let sEvents = sEngine.consumeEvents()
        XCTAssertTrue(sEvents.contains {
            if case .thiefVanished(_, let reason) = $0 { return reason.contains("비밀 통로") }
            return false
        })
    }

    // MARK: - 24. Strict 67-Chapter Story Integrity (Zero Dup Codes, Zero Early Spoilers, 20 Unique Relics)

    func testAllSixtySevenChapterCodesUniqueAndNoEarlySpoilers() {
        let codes = NationalScenarios.allChapters.map(\.code)
        XCTAssertEqual(Set(codes).count, 75, "Duplicate chapter codes found!")
        XCTAssertTrue(codes.contains("EP.01-6"))
        XCTAssertTrue(codes.contains("EP.03-FINAL"))
        XCTAssertTrue(codes.contains("EP.11-FINAL"))
        XCTAssertTrue(codes.contains("EP.16-FINAL"))
        XCTAssertTrue(codes.contains("EP.17-FINAL"))
        XCTAssertTrue(codes.contains("EP.18-FINAL"))

        // Transit-kind accuracy: non-subway cities/islands must NOT claim .subway!
        for nonSubwayId in ["gyeongju_hwangridan", "gb_andong", "jn_yeosu", "jn_damyang", "gw_gangneung", "jj_jejusi", "jj_finale", "ulleung_dodong", "ulleung_nari", "ulleung_dokdo", "sejong_hall", "sejong_jochiwon"] {
            XCTAssertNotEqual(NationalScenarios.chapter(id: nonSubwayId).transitKind, .subway, "\(nonSubwayId) should not be .subway!")
        }
        // Real compass sanity checks
        let seoul = NationalScenarios.chapter(id: "seoul_finale")
        XCTAssertLessThan(seoul.node(id: 10)!.x, seoul.node(id: 9)!.x, "김포공항 must be west of 잠실역!")
        XCTAssertLessThan(seoul.node(id: 11)!.y, seoul.node(id: 8)!.y, "남산 팔각정 must be north of 강남역!")
        let haeundae = NationalScenarios.chapter(id: "busan_haeundae")
        XCTAssertLessThan(haeundae.node(id: 5)!.x, haeundae.node(id: 11)!.x, "센텀시티역 must be west of 청사포 등대!")
        let dokdo = NationalScenarios.chapter(id: "ulleung_dokdo")
        XCTAssertLessThan(dokdo.node(id: 1)!.x, dokdo.node(id: 11)!.x, "사동항 must be west of 독도 등대!")

        // Zero early spoiler of Q's real name inside Daegu EP.01 finale or 6/6 epilogue
        let daeguFinaleText = (DaeguScenarios.ch06Finale.policeOpeningCutscene
            + DaeguScenarios.ch06Finale.thiefOpeningCutscene
            + DaeguScenarios.ch06Finale.policeTwistCutscene
            + DaeguScenarios.ch06Finale.thiefTwistCutscene
            + DaeguScenarios.ch06Finale.policeWinCutscene
            + DaeguScenarios.ch06Finale.policeLoseCutscene
            + DaeguScenarios.ch06Finale.thiefWinCutscene
            + DaeguScenarios.ch06Finale.thiefLoseCutscene
            + DaeguScenarios.ch06Finale.cookieCutscene
            + DaeguScenarios.trueEndingCutscene).map(\.text).joined(separator: " ")
        XCTAssertFalse(daeguFinaleText.contains("구영희"), "Daegu EP.01 must NOT prematurely reveal Q's full name!")

        // 2nd-pass drama continuity guards: Jeju EP.14 chronological wording & Jeonnam .chobora separation
        let jejuOpeningText = ([ProvinceScenarios.jjJejusi.subtitle]
            + ProvinceScenarios.jjJejusi.policeOpeningCutscene.map(\.text)).joined(separator: " ")
        XCTAssertFalse(jejuOpeningText.contains("미래 특별편"), "Jeju EP.14 must not say '미래 특별편'!")
        XCTAssertFalse(jejuOpeningText.contains("십여 년 뒤"), "Jeju EP.14 must not say '십여 년 뒤'!")
        XCTAssertFalse(jejuOpeningText.contains("전국 15번째"), "Jeju EP.14 must not say '전국 15번째'!")

        for ch in ProvinceScenarios.jeonnamChapters {
            var chunks: [String] = [ch.subtitle, ch.gimmickSummary]
            chunks.append(contentsOf: ch.policeOpeningCutscene.map(\.text))
            chunks.append(contentsOf: ch.thiefOpeningCutscene.map(\.text))
            chunks.append(contentsOf: ch.policeTwistCutscene.map(\.text))
            chunks.append(contentsOf: ch.thiefTwistCutscene.map(\.text))
            chunks.append(contentsOf: ch.policeWinCutscene.map(\.text))
            chunks.append(contentsOf: ch.policeLoseCutscene.map(\.text))
            chunks.append(contentsOf: ch.thiefWinCutscene.map(\.text))
            chunks.append(contentsOf: ch.thiefLoseCutscene.map(\.text))
            chunks.append(contentsOf: ch.cookieCutscene.map(\.text))
            let text = chunks.joined(separator: " ")
            XCTAssertFalse(text.contains("소라"), "Jeonnam chapter \(ch.id) must not collide with EP.04 Sora!")
            XCTAssertEqual(StoryCatalog.thiefIdentity(for: ch.id).speaker, .chobora)
        }
        XCTAssertEqual(StoryCatalog.thiefIdentity(for: "jn_yeosu").speaker, .chobora)

        // All 23 relics must use unique bespoke `relic_*` icons
        let relicIcons = NationalScenarios.allRelics.map(\.imageAssetName)
        XCTAssertEqual(Set(relicIcons).count, 23, "Relic icons must all be unique!")
        for icon in relicIcons {
            XCTAssertTrue(icon.hasPrefix("relic_"), "Expected bespoke relic_* asset, got \(icon)")
        }

        // Every single chapter across all 67 must have non-empty beats in all 9 cutscene slots
        for ch in NationalScenarios.allChapters {
            XCTAssertFalse(ch.policeOpeningCutscene.isEmpty, "Missing policeOpening in \(ch.id)")
            XCTAssertFalse(ch.thiefOpeningCutscene.isEmpty, "Missing thiefOpening in \(ch.id)")
            XCTAssertFalse(ch.policeTwistCutscene.isEmpty, "Missing policeTwist in \(ch.id)")
            XCTAssertFalse(ch.thiefTwistCutscene.isEmpty, "Missing thiefTwist in \(ch.id)")
            XCTAssertFalse(ch.policeWinCutscene.isEmpty, "Missing policeWin in \(ch.id)")
            XCTAssertFalse(ch.policeLoseCutscene.isEmpty, "Missing policeLose in \(ch.id)")
            XCTAssertFalse(ch.thiefWinCutscene.isEmpty, "Missing thiefWin in \(ch.id)")
            XCTAssertFalse(ch.thiefLoseCutscene.isEmpty, "Missing thiefLose in \(ch.id)")
            XCTAssertFalse(ch.cookieCutscene.isEmpty, "Missing cookie in \(ch.id)")
        }
    }

    // MARK: - 25. Urgent Sprint, Heat Trail, Chase Tension & Radio Clash

    func testUrgentSprintHeatTrailAndChaseTension() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, seed: 2027)
        let startTension = engine.chaseTension

        // Police urgent sprint activates speed boost & 9s cooldown + radioClash + sprintActivated
        XCTAssertEqual(engine.sprintCooldown(for: 0), 0, accuracy: 0.001)
        XCTAssertTrue(engine.triggerUrgentSprint(unitId: 0))
        XCTAssertEqual(engine.sprintCooldown(for: 0), ChaseEngine.sprintCooldownDuration, accuracy: 0.001)
        XCTAssertGreaterThanOrEqual(engine.policeUnits[0].speedBoostTimer, ChaseEngine.sprintBoostDuration - 0.01)
        XCTAssertFalse(engine.triggerUrgentSprint(unitId: 0), "Immediate second sprint must be blocked by cooldown")

        let sprintEvents = engine.consumeEvents()
        XCTAssertTrue(sprintEvents.contains {
            if case .sprintActivated(let uid, _) = $0 { return uid == 0 }
            return false
        }, "Must emit .sprintActivated")
        XCTAssertTrue(sprintEvents.contains {
            if case .radioClash = $0 { return true }
            return false
        }, "Must emit .radioClash")

        // Move thief unvanished/undisguised/off-metro -> heatTrail drops footprints
        engine.orderUnit(unitId: engine.thiefUnit.id, to: 5, transport: .walk)
        for _ in 0..<22 { engine.step(rawDelta: 0.1) }
        XCTAssertFalse(engine.heatTrail.isEmpty, "Moving unvanished thief must drop heatTrail footprints")

        // Close distance between police and thief -> chaseTension rises sharply
        engine.orderUnit(unitId: 0, to: engine.thiefUnit.currentNodeId, transport: .car)
        for _ in 0..<18 { engine.step(rawDelta: 0.1) }
        XCTAssertGreaterThan(engine.chaseTension, startTension, "Closer pursuit must elevate chaseTension")

        // Disguise clears heatTrail immediately
        XCTAssertTrue(engine.triggerDisguise())
        XCTAssertTrue(engine.heatTrail.isEmpty, "Disguise must wipe active heatTrail footprints")
    }

    // MARK: - 26. Symmetrical Field Item Drops, 3-Slot Loadout & EMP/Smoke Warfare

    func testFieldItemDropsAndSymmetricalItemWarfare() {
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, seed: 2028)
        XCTAssertEqual(engine.activeLoadout.count, 3, "Default loadout must have 3 slots")
        XCTAssertEqual(engine.fieldItemDrops.count, 2, "Should spawn 2 initial field item drops")

        // Move police unit directly onto first drop node -> grants +35 cash & police field item
        let dropNode = engine.fieldItemDrops[0].nodeId
        let startCash = engine.policeLedger.balance
        XCTAssertTrue(engine.orderUnit(unitId: 0, to: dropNode, transport: .car))
        for _ in 0..<180 {
            if engine.heldPoliceFieldItem != nil { break }
            engine.step(rawDelta: 0.1)
        }
        XCTAssertNotNil(engine.heldPoliceFieldItem, "Police should pick up field item drop")
        XCTAssertEqual(engine.policeLedger.balance, startCash + 35)

        // EMP pulse slows thief, strips disguise/vanish, and emits .fieldItemActivated
        engine._testGrantFieldItem(role: .police, item: .empPulse)
        XCTAssertTrue(engine.triggerDisguise())
        XCTAssertTrue(engine.useFieldItem(role: .police, unitId: 0))
        XCTAssertGreaterThan(engine.empSlowTimer, 4.0)
        XCTAssertEqual(engine.thiefUnit.disguiseTimer, 0)
        XCTAssertNil(engine.heldPoliceFieldItem)

        // Thief smoke bomb wipes heatTrail, vanishes thief, and stuns nearby police
        engine._testGrantFieldItem(role: .thief, item: .smokeBomb)
        XCTAssertTrue(engine.useFieldItem(role: .thief, unitId: engine.thiefUnit.id))
        XCTAssertTrue(engine.heatTrail.isEmpty)
        XCTAssertTrue(engine.isThiefVanished)
        XCTAssertNil(engine.heldThiefFieldItem)
    }

    // MARK: - 27. Face-to-Face Instant Hot Pursuit & Disguise Slip-Past

    func testFaceToFaceHotPursuitAndDisguiseSlipPast() {
        // 1) Undisguised head-on encounter on edge 0 (교동길) triggers instant Hot Pursuit
        let engine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, seed: 2029)
        XCTAssertFalse(engine.isHotPursuitActive)
        XCTAssertTrue(engine.orderUnit(unitId: 0, to: 1, transport: .car, isManual: false))
        XCTAssertTrue(engine.orderUnit(unitId: engine.thiefUnit.id, to: 0, transport: .walk, isManual: false))

        var pursuitStarted = false
        for _ in 0..<25 {
            engine.step(rawDelta: 0.1)
            let evs = engine.consumeEvents()
            if evs.contains(where: {
                if case .hotPursuitStarted = $0 { return true }
                return false
            }) {
                pursuitStarted = true
                break
            }
        }
        XCTAssertTrue(pursuitStarted, "Undisguised head-on encounter must emit .hotPursuitStarted")
        XCTAssertTrue(engine.isHotPursuitActive, "Hot Pursuit must become active immediately")
        XCTAssertTrue(engine.hotPursuitOfficerIds.contains(0), "Spotting officer 0 must lock onto thief")
        XCTAssertGreaterThanOrEqual(engine.chaseTension, 0.78, "Hot Pursuit must floor chaseTension at >= 0.78")

        // 2) Activating disguise ends Hot Pursuit immediately
        XCTAssertTrue(engine.triggerDisguise())
        XCTAssertFalse(engine.isHotPursuitActive, "Disguise must break active Hot Pursuit")
        let escapeEvents = engine.consumeEvents()
        XCTAssertTrue(escapeEvents.contains {
            if case .hotPursuitEnded(let escaped) = $0 { return escaped }
            return false
        }, "Breaking pursuit with disguise must emit .hotPursuitEnded(escaped: true)")

        // 3) Disguised face-to-face encounter slips past without triggering Hot Pursuit
        let slipEngine = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .thief, seed: 2030)
        XCTAssertTrue(slipEngine.triggerDisguise())
        _ = slipEngine.consumeEvents()
        XCTAssertTrue(slipEngine.orderUnit(unitId: 0, to: 1, transport: .car, isManual: false))
        XCTAssertTrue(slipEngine.orderUnit(unitId: slipEngine.thiefUnit.id, to: 0, transport: .walk, isManual: false))

        var slippedPast = false
        for _ in 0..<45 {
            slipEngine.step(rawDelta: 0.1)
            let evs = slipEngine.consumeEvents()
            if evs.contains(where: {
                if case .disguiseSlipPast = $0 { return true }
                return false
            }) {
                slippedPast = true
                break
            }
        }
        XCTAssertFalse(slipEngine.isHotPursuitActive, "Disguised thief must NEVER trigger Hot Pursuit")
        XCTAssertTrue(slippedPast, "Disguised close encounter must emit .disguiseSlipPast")
    }

    // MARK: - 28. Role-Aware Difficulty (Police Count, Thief Cash, Allies), Police 2 Visuals & Neutral Mediator Q

    func testRoleAwareDifficultyPoliceCountCashAlliesAndMediatorQ() {
        // Thief difficulty scaling: Story (1 cop, 340 cash, syndicate, 2 disguise) -> Standard (2, 260, local, 1) -> Extreme (3, 180, none, 0)
        let tStory = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .thief, difficulty: .story, seed: 3001)
        XCTAssertEqual(tStory.policeUnits.count, 1)
        XCTAssertEqual(tStory.thiefLedger.startCash, 340)
        XCTAssertEqual(tStory.difficultyProfile.allyTier, .syndicate)
        XCTAssertEqual(tStory.thiefUnit.disguiseCharges, 2)

        let tStd = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .thief, difficulty: .standard, seed: 3002)
        XCTAssertEqual(tStd.policeUnits.count, 2)
        XCTAssertEqual(tStd.thiefLedger.startCash, 260)
        XCTAssertEqual(tStd.difficultyProfile.allyTier, .localAlly)
        XCTAssertEqual(tStd.thiefUnit.disguiseCharges, 1)

        let tExt = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .thief, difficulty: .extreme, seed: 3003)
        XCTAssertEqual(tExt.policeUnits.count, 3)
        XCTAssertEqual(tExt.thiefLedger.startCash, 180)
        XCTAssertEqual(tExt.difficultyProfile.allyTier, .none)
        XCTAssertEqual(tExt.thiefUnit.disguiseCharges, 0)

        // Police difficulty scaling: Story (3 cops, 180 cash, none) -> Standard (2, 260, local) -> Extreme (1, 340, syndicate)
        let pStory = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, difficulty: .story, seed: 3004)
        XCTAssertEqual(pStory.policeUnits.count, 3)
        XCTAssertEqual(pStory.thiefLedger.startCash, 180)
        XCTAssertEqual(pStory.difficultyProfile.allyTier, .none)

        let pStd = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, difficulty: .standard, seed: 3005)
        XCTAssertEqual(pStd.policeUnits.count, 2)
        XCTAssertEqual(pStd.thiefLedger.startCash, 260)
        XCTAssertEqual(pStd.difficultyProfile.allyTier, .localAlly)

        let pExt = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, difficulty: .extreme, seed: 3006)
        XCTAssertEqual(pExt.policeUnits.count, 1)
        XCTAssertEqual(pExt.thiefLedger.startCash, 340)
        XCTAssertEqual(pExt.difficultyProfile.allyTier, .syndicate)

        // Police 2 must NEVER use .narrator or portrait_q across all chapters
        for ch in NationalScenarios.allChapters {
            let eng = ChaseEngine(chapter: ch, playerRole: .police, difficulty: .standard, seed: 3010)
            let off2 = eng.policeUnits[1]
            XCTAssertNotEqual(off2.speaker, .narrator, "Police 2 must not use .narrator in \(ch.id)")
            XCTAssertNotEqual(off2.speaker, .q, "Police 2 must not use .q in \(ch.id)")
            XCTAssertNotEqual(off2.resolvedPortraitAssetName, "portrait_q", "Police 2 must not show portrait_q in \(ch.id)")
        }

        // Neutral Mediator Q deals work symmetrically, enforce cooldown, preserve ledger, emit .mediatorQBroadcast
        let qEng = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, difficulty: .standard, seed: 3020)
        let startPolCash = qEng.policeLedger.available
        XCTAssertTrue(qEng.executeMediatorQDeal(.intelScan, role: .police))
        XCTAssertEqual(qEng.policeLedger.available, startPolCash - MediatorQDeal.intelScan.cost)
        XCTAssertGreaterThan(qEng.mediatorQCooldown, 17.0)
        XCTAssertFalse(qEng.executeMediatorQDeal(.supplyDrop, role: .police), "Cooldown must block immediate second Q deal")
        let qEvents = qEng.consumeEvents()
        XCTAssertTrue(qEvents.contains {
            if case .mediatorQBroadcast = $0 { return true }
            return false
        })

        // Advance cooldown, verify .supplyDrop and .brokerShift
        for _ in 0..<200 { qEng.step(rawDelta: 0.1) }
        XCTAssertTrue(qEng.executeMediatorQDeal(.supplyDrop, role: .thief))
        for _ in 0..<200 { qEng.step(rawDelta: 0.1) }
        let beforeBroker = qEng.brokerArrivalTime
        XCTAssertTrue(qEng.executeMediatorQDeal(.brokerShift, role: .police))
        XCTAssertEqual(qEng.brokerArrivalTime, beforeBroker + 15.0, accuracy: 0.01)
        XCTAssertTrue(qEng.policeLedger.isValid && qEng.thiefLedger.isValid)
    }

    // MARK: - 29. Four-Act Story Partition & All 75 Chapters Bespoke Map Assets

    func testAllSeventyFiveChaptersHaveMapBaseAssetsAndFourStoryActs() {
        XCTAssertEqual(StoryAct.allCases.count, 4)
        XCTAssertEqual(StoryAct.act1.provinceIds.count, 6)
        XCTAssertEqual(StoryAct.act2.provinceIds.count, 6)
        XCTAssertEqual(StoryAct.act3.provinceIds.count, 5)
        XCTAssertEqual(StoryAct.act4.provinceIds.count, 1)

        let partitioned = StoryCatalog.orderedStoryProvinceIds
        XCTAssertEqual(partitioned.count, 18)
        XCTAssertEqual(Set(partitioned), Set(NationalScenarios.provinces.map(\.id)))
        XCTAssertEqual(partitioned.first, "daegu")
        XCTAssertEqual(partitioned.last, "seoul")

        XCTAssertEqual(NationalScenarios.allChapters.count, 75)
        for ch in NationalScenarios.allChapters {
            XCTAssertFalse(ch.mapBaseAsset.isEmpty, "Missing mapBaseAsset in \(ch.id)")
            XCTAssertTrue(ch.mapBaseAsset.hasPrefix("map_"), "Unexpected mapBaseAsset '\(ch.mapBaseAsset)' in \(ch.id)")
        }
    }

    // MARK: - 30. Full Cast Portraits, Q Unmasking Spoiler Guard & Zero Sitcom Leftovers

    func testFullCastPortraitsAndZeroSitcomLeftovers() {
        let distinctCast: [CharacterSpeaker: String] = [
            .baeChairman: "portrait_bae_chairman",
            .professor: "portrait_professor",
            .sora: "portrait_sora",
            .pilgu: "portrait_pilgu",
            .mincheol: "portrait_mincheol",
            .chobora: "portrait_chobora",
            .chaDaeri: "portrait_cha_daeri",
            .miran: "portrait_miran",
            .bomi: "portrait_bomi"
        ]
        for (speaker, expectedAsset) in distinctCast {
            XCTAssertEqual(speaker.portraitAssetName, expectedAsset)
        }
        // Identical twin Taeo keeps Taesu's portrait
        XCTAssertEqual(CharacterSpeaker.taeo.portraitAssetName, "portrait_taesu")

        // Verify distinct non-narrator, non-twin speakers all map uniquely
        let uniqueSpeakers = CharacterSpeaker.allCases.filter { $0 != .narrator && $0 != .taeo }
        let uniqueAssets = uniqueSpeakers.map(\.portraitAssetName)
        XCTAssertEqual(Set(uniqueAssets).count, uniqueSpeakers.count, "Every distinct speaker must have a unique portrait!")

        // Verify spoiler-safe Q unmasking ONLY in seoul_finale
        var seoulUnmaskedCount = 0
        for ch in NationalScenarios.allChapters {
            let beats = ch.policeOpeningCutscene + ch.thiefOpeningCutscene +
                ch.policeTwistCutscene + ch.thiefTwistCutscene +
                ch.policeWinCutscene + ch.policeLoseCutscene +
                ch.thiefWinCutscene + ch.thiefLoseCutscene +
                ch.cookieCutscene
            let unmasked = beats.filter { $0.portraitOverride == "portrait_q_unmasked" }
            if ch.id == "seoul_finale" {
                seoulUnmaskedCount += unmasked.count
            } else {
                XCTAssertTrue(unmasked.isEmpty, "Spoiler leak: portrait_q_unmasked used in \(ch.id)!")
            }
        }
        XCTAssertGreaterThanOrEqual(seoulUnmaskedCount, 2, "Expected portrait_q_unmasked on seoul_finale reveal beats!")

        // Verify ZERO banned sitcom/wedding/pork/cycling leftovers across all 75 chapters + dossiers + threads
        let banned = ["결혼식", "축의금", "식권", "자전거 모임", "자전거 협찬", "성장 동영상", "제육", "신부 측", "폐백", "돌잔치", "상견례", "학부모", "바자회", "김치", "ㅎㅎ"]
        for ch in NationalScenarios.allChapters {
            let beats = ch.policeOpeningCutscene + ch.thiefOpeningCutscene +
                ch.policeTwistCutscene + ch.thiefTwistCutscene +
                ch.policeWinCutscene + ch.policeLoseCutscene +
                ch.thiefWinCutscene + ch.thiefLoseCutscene +
                ch.cookieCutscene
            let text = ([ch.subtitle, ch.gimmickSummary] + beats.map(\.text)).joined(separator: " ")
            for word in banned {
                XCTAssertFalse(text.contains(word), "Banned sitcom phrase '\(word)' found in chapter \(ch.id)")
            }
        }
        for d in StoryCatalog.allEpisodeDossiers {
            let text = [d.title, d.tagline, d.policePerspectiveSummary, d.thiefPerspectiveSummary, d.twistSummary, d.keyQuote, d.lifeStageNote].joined(separator: " ")
            for word in banned {
                XCTAssertFalse(text.contains(word), "Banned sitcom phrase '\(word)' found in dossier \(d.id)")
            }
        }
        for t in StoryCatalog.allForeshadowThreads {
            let text = [t.clueTitle, t.setupDetail, t.payoffDetail].joined(separator: " ")
            for word in banned {
                XCTAssertFalse(text.contains(word), "Banned sitcom phrase '\(word)' found in thread \(t.id)")
            }
        }
    }

    // MARK: - 31. Real-Time Clutch Surge Window & Surround Cap Invariant

    func testClutchSurgeWindowMechanicsAndSurroundCap() {
        // Police side: window opens cleanly, triggers once, respects 80% solo cap, increments combo, emits event
        let pEng = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .police, difficulty: .story, seed: 2028)
        XCTAssertFalse(pEng.isClutchWindowOpen)
        XCTAssertFalse(pEng.triggerClutchSurge())

        pEng.openClutchWindowForTesting()
        XCTAssertTrue(pEng.isClutchWindowOpen)
        let beforeCombo = pEng.comboMultiplier
        XCTAssertTrue(pEng.triggerClutchSurge())
        XCTAssertFalse(pEng.isClutchWindowOpen)
        XCTAssertEqual(pEng.clutchCooldown, ChaseEngine.clutchCooldownDuration, accuracy: 0.01)
        XCTAssertGreaterThan(pEng.comboMultiplier, beforeCombo)
        XCTAssertLessThanOrEqual(pEng.surroundPercent, ChaseEngine.surroundSingleCap, "Solo police clutch surge must not exceed 80% cap!")

        let pEvents = pEng.consumeEvents()
        XCTAssertTrue(pEvents.contains {
            if case .clutchSurgeTriggered(role: .police, _, _, _) = $0 { return true }
            return false
        }, "Expected .clutchSurgeTriggered(.police) event!")

        // Second tap during cooldown must fail
        XCTAssertFalse(pEng.triggerClutchSurge())

        // Thief side: breaks surround by 22% & grants 1.8s speed boost
        let tEng = ChaseEngine(chapter: DaeguScenarios.ch01Junggu, playerRole: .thief, difficulty: .standard, seed: 2029)
        tEng.openClutchWindowForTesting()
        XCTAssertTrue(tEng.triggerClutchSurge())
        XCTAssertGreaterThanOrEqual(tEng.thiefUnit.speedBoostTimer, 1.79)
        let tEvents = tEng.consumeEvents()
        XCTAssertTrue(tEvents.contains {
            if case .clutchSurgeTriggered(role: .thief, _, _, _) = $0 { return true }
            return false
        }, "Expected .clutchSurgeTriggered(.thief) event!")
    }

    // MARK: - 32. 4-Mode Role Transport, Vehicle U-Turn Tickets & Metro Next-Station U-Turn

    func testFourTransportModesVehicleUTurnTicketsAndMetroNextStationUTurn() {
        XCTAssertEqual(TransportMode.policeSelectable, [.car, .moto, .metro, .walk])
        XCTAssertEqual(TransportMode.thiefSelectable, [.walk, .taxi, .metro, .allyCar])

        let ch = DaeguScenarios.ch01Junggu
        // 1) Police can freely pick .moto / .metro / .walk / .car and U-turn with tickets
        let pEng = ChaseEngine(chapter: ch, playerRole: .police, difficulty: .standard, seed: 3001)
        let officer = pEng.policeUnits[0]
        let origin = officer.currentNodeId
        let neighbor = ch.edges.first(where: { $0.from == origin || $0.to == origin })!.otherNode(from: origin)!
        XCTAssertTrue(pEng.orderUnit(unitId: officer.id, to: neighbor, transport: .moto, isManual: true))
        XCTAssertEqual(pEng.unit(id: officer.id)?.transport, .moto)
        pEng.step(rawDelta: 1.0)
        XCTAssertTrue(pEng.unit(id: officer.id)!.isMoving)
        XCTAssertEqual(pEng.uTurnTickets(for: .police), ChaseEngine.initialUTurnTickets)

        let beforeTo = pEng.unit(id: officer.id)!.toNodeId!
        let beforeFrom = pEng.unit(id: officer.id)!.currentNodeId
        XCTAssertTrue(pEng.executeUTurn(unitId: officer.id))
        XCTAssertEqual(pEng.uTurnTickets(for: .police), ChaseEngine.initialUTurnTickets - 1)
        XCTAssertEqual(pEng.unit(id: officer.id)!.currentNodeId, beforeTo)
        XCTAssertEqual(pEng.unit(id: officer.id)!.toNodeId, beforeFrom)
        let pEvents = pEng.consumeEvents()
        XCTAssertTrue(pEvents.contains {
            if case .uTurnExecuted(_, role: .police, isMetro: false, _, remainingTickets: ChaseEngine.initialUTurnTickets - 1) = $0 { return true }
            return false
        })

        // Exhaust remaining tickets & verify vehicle mid-road U-turn is blocked at 0 tickets
        XCTAssertTrue(pEng.executeUTurn(unitId: officer.id))
        XCTAssertTrue(pEng.executeUTurn(unitId: officer.id))
        XCTAssertEqual(pEng.uTurnTickets(for: .police), 0)
        XCTAssertFalse(pEng.executeUTurn(unitId: officer.id))

        // 2) Thief .allyCar works & pays fare + speed > walk
        let tEng = ChaseEngine(chapter: ch, playerRole: .thief, difficulty: .standard, seed: 3002)
        let thief = tEng.thiefUnit
        let tOrigin = thief.currentNodeId
        let tNeighbor = ch.edges.first(where: { $0.from == tOrigin || $0.to == tOrigin })!.otherNode(from: tOrigin)!
        let beforeCash = tEng.thiefLedger.available
        XCTAssertTrue(tEng.orderUnit(unitId: thief.id, to: tNeighbor, transport: .allyCar, isManual: true))
        XCTAssertEqual(tEng.unit(id: thief.id)?.transport, .allyCar)
        XCTAssertEqual(tEng.thiefLedger.available, beforeCash - tEng.transportCost(for: .allyCar, role: .thief))
        XCTAssertGreaterThan(TransportMode.allyCar.speedMultiplier, TransportMode.walk.speedMultiplier)

        // 3) Metro next-station U-turn costs 0 tickets and reverses on arrival!
        let mEng = ChaseEngine(chapter: ch, playerRole: .police, difficulty: .standard, seed: 3003)
        let mOff = mEng.policeUnits[0]
        let mOrigin = mOff.currentNodeId
        let mNeighbor = ch.edges.first(where: { $0.from == mOrigin || $0.to == mOrigin })!.otherNode(from: mOrigin)!
        XCTAssertTrue(mEng.orderUnit(unitId: mOff.id, to: mNeighbor, transport: .metro, isManual: true))
        mEng.step(rawDelta: 0.4)
        XCTAssertTrue(mEng.executeUTurn(unitId: mOff.id))
        XCTAssertEqual(mEng.uTurnTickets(for: .police), ChaseEngine.initialUTurnTickets, "Metro U-turn must not consume road vehicle tickets!")
        XCTAssertTrue(mEng.unit(id: mOff.id)!.pendingMetroUTurn)
        XCTAssertTrue(mEng.consumeEvents().contains {
            if case .metroUTurnQueued(unitId: mOff.id, _) = $0 { return true }
            return false
        })

        // Advance until metro arrives at next station & automatically executes return U-turn
        var sawMetroUTurn = false
        for _ in 0..<240 {
            mEng.step(rawDelta: 0.1)
            for ev in mEng.consumeEvents() {
                if case .uTurnExecuted(unitId: mOff.id, role: .police, isMetro: true, _, _) = ev {
                    sawMetroUTurn = true
                }
            }
            if sawMetroUTurn { break }
        }
        XCTAssertTrue(sawMetroUTurn, "Expected automatic .uTurnExecuted(isMetro: true) on arriving at next station!")
        XCTAssertFalse(mEng.unit(id: mOff.id)!.pendingMetroUTurn)
    }

    // MARK: - 33. Dynamic City Events, 3-Star Tactical Missions & FTUE Persistence

    func testDynamicCityEventsThreeStarMissionsAndFTUE() throws {
        let ch = DaeguScenarios.ch01Junggu
        let eng = ChaseEngine(chapter: ch, playerRole: .police, difficulty: .standard, seed: 4001)

        // Downpour slows road vehicles & speeds up metro/alleys
        let surfaceEdge = ch.edges.first(where: { $0.roadKind == .arterial || $0.roadKind == .road })!
        let baseCost = eng.effectiveEdgeCost(edge: surfaceEdge, for: .police, transport: .car)
        eng.triggerCityEventForTesting(.downpourSurge)
        XCTAssertEqual(eng.activeCityEvent?.kind, .downpourSurge)
        let rainCost = eng.effectiveEdgeCost(edge: surfaceEdge, for: .police, transport: .car)
        XCTAssertGreaterThan(rainCost, baseCost)

        // Black market drop spawns bonus crate
        let dropsBefore = eng.fieldItemDrops.count
        eng.triggerCityEventForTesting(.blackMarketDrop)
        XCTAssertGreaterThanOrEqual(eng.fieldItemDrops.count, dropsBefore)

        // Blackout activates suppression flag & expires cleanly emitting .cityEventEnded
        eng.triggerCityEventForTesting(.cityBlackout)
        XCTAssertTrue(eng.isCityBlackoutActive)
        var sawEnded = false
        for _ in 0..<120 {
            eng.step(rawDelta: 0.1)
            for ev in eng.consumeEvents() {
                if case .cityEventEnded(kind: .cityBlackout) = ev { sawEnded = true }
            }
        }
        XCTAssertTrue(sawEnded, "Expected .cityEventEnded(.cityBlackout) after duration expires!")
        XCTAssertFalse(eng.isCityBlackoutActive)

        // 3-Star Tactical Missions & persistence round-trip
        XCTAssertEqual(eng.missionStatuses.count, 3)
        eng.openClutchWindowForTesting()
        XCTAssertTrue(eng.triggerClutchSurge())
        XCTAssertGreaterThanOrEqual(eng.earnedStars, 1)

        let mock = InMemoryStore()
        let store = PersistenceStore(store: mock)
        XCTAssertFalse(store.progress.hasCompletedFTUE)
        store.markFTUECompleted()
        let sampleOutcome = MatchOutcome(won: true, winner: .police, reason: "검거", elapsedSeconds: 60, scoreCash: 500, treasuresFound: 1, bluffsSucceeded: 0)
        store.recordSummary(
            ReplaySummary(
                chapterId: ch.id, chapterTitle: ch.title, districtName: ch.districtName,
                outcome: sampleOutcome, topHighlights: [], surroundPeakPercent: 100,
                totalBluffsSucceeded: 0, totalTreasuresFound: 1, snapshotCount: 5,
                shareHeadline: "OK", rank: .a, earnedStars: 3, missions: eng.missionStatuses
            ),
            role: .police, mode: .campaign, relicIdsClaimed: []
        )
        let reloaded = PersistenceStore(store: mock)
        XCTAssertTrue(reloaded.progress.hasCompletedFTUE)
        XCTAssertEqual(reloaded.progress.bestStarsByChapter[ch.id], 3)
    }

    // MARK: - 34. v21 Map Geography Calibration, Curved 2.5D Splines & Station-to-Station Metro Kinematics

    func testV21GeographyCalibrationCurvedSplinesAndMetroDwell() {
        let all = NationalScenarios.allChapters
        XCTAssertEqual(all.count, 75)

        var bridgeEdgeCount = 0
        for ch in all {
            let prof = MapGeographyCatalog.profile(for: ch.mapBaseAsset)
            let isMaritime = (ch.transitKind == .ferry && ch.id == "ulleung_dokdo")
            for node in ch.nodes {
                XCTAssertGreaterThanOrEqual(node.x, 0.085, "Node \(node.name) in \(ch.id) x too low: \(node.x)")
                XCTAssertLessThanOrEqual(node.x, 0.915, "Node \(node.name) in \(ch.id) x too high: \(node.x)")
                XCTAssertGreaterThanOrEqual(node.y, 0.115, "Node \(node.name) in \(ch.id) y too low: \(node.y)")
                XCTAssertLessThanOrEqual(node.y, 0.825, "Node \(node.name) in \(ch.id) y too high: \(node.y)")
                let isBridgeNode = node.name.contains("대교") || node.name.contains("강교") || node.name.contains("신천교") || node.name.contains("이응다리") || node.name.contains("화랑교")
                if !isMaritime && !isBridgeNode {
                    let pt = NormPoint(x: node.x, y: node.y)
                    for wz in prof.waterZones {
                        XCTAssertFalse(wz.contains(pt), "Terrestrial node \(node.name) in \(ch.id) landed in water at (\(node.x),\(node.y))!")
                    }
                }
            }
            for edge in ch.edges {
                let poly = ch.edgePolyline(for: edge, fromNodeId: edge.from, toNodeId: edge.to, subdivisionsPerSpan: 10)
                guard let nA = ch.node(id: edge.from), let nB = ch.node(id: edge.to),
                      let first = poly.first, let last = poly.last else {
                    XCTFail("Missing edge endpoints in \(ch.id) edge \(edge.id)")
                    continue
                }
                XCTAssertEqual(first.x, nA.x, accuracy: 0.002)
                XCTAssertEqual(first.y, nA.y, accuracy: 0.002)
                XCTAssertEqual(last.x, nB.x, accuracy: 0.002)
                XCTAssertEqual(last.y, nB.y, accuracy: 0.002)
                let mid = ch.sampleEdge(edge: edge, fromNodeId: edge.from, toNodeId: edge.to, progress: 0.5)
                XCTAssertEqual(hypot(mid.tangentX, mid.tangentY), 1.0, accuracy: 0.01)
                if edge.isBridgeOrOverwater {
                    bridgeEdgeCount += 1
                    XCTAssertFalse(edge.waypoints.isEmpty, "Bridge/overwater edge in \(ch.id) should have bridge waypoints")
                }
            }
        }
        XCTAssertGreaterThan(bridgeEdgeCount, 5, "Expected calibrated river/bay bridge edges across national plates")

        // Verify direct static DaeguScenarios chapters are already calibrated
        XCTAssertFalse(DaeguScenarios.ch01Junggu.edges[0].waypoints.isEmpty)
        XCTAssertFalse(DaeguScenarios.ch02Donggu.edges[0].waypoints.isEmpty)
        XCTAssertEqual(DaeguScenarios.ch01Junggu.mapGlowAsset, "")

        // Verify curved unit position/heading + station-to-station metro dwell & 3-car samples
        let seoul = NationalScenarios.chapter(id: "seoul_finale")
        let eng = ChaseEngine(chapter: seoul, playerRole: .police, difficulty: .standard, seed: 2101)
        var sawDwell = false
        var sawMoving = false
        for _ in 0..<180 {
            eng.step(rawDelta: 0.1)
            if eng.isMetroAtStation && eng.metroDwellTimer > 0 { sawDwell = true }
            if !eng.isMetroAtStation && eng.metroSpeedFactor > 0.5 { sawMoving = true }
            let cars = eng.metroCarSamples(carCount: 3, spacingNorm: 0.030)
            XCTAssertEqual(cars.count, 3)
            for c in cars {
                XCTAssertEqual(hypot(c.tangentX, c.tangentY), 1.0, accuracy: 0.02)
            }
        }
        XCTAssertTrue(sawMoving, "Metro must move with dynamic speed curve")
        XCTAssertTrue(sawDwell, "Metro must dwell cleanly at stations with metroDwellTimer > 0")
    }
}
