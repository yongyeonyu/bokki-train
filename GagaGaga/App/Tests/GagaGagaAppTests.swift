import XCTest
import StoreKitTest
@testable import GagaGaga
import GagaCore
import NationalTileKit

@MainActor
final class GagaGagaAppTests: XCTestCase {
    func testFreeTrialGateAndFullUnlockFlow() {
        let persistence = PersistenceStore(store: InMemoryStore())
        let vm = GameViewModel(persistence: persistence)

        XCTAssertTrue(vm.persistence.isChapterPlayable(DaeguScenarios.ch01Junggu, role: .police))
        XCTAssertTrue(vm.persistence.isChapterPlayable(DaeguScenarios.ch01Junggu, role: .thief))
        XCTAssertFalse(vm.persistence.isChapterPlayable(NationalScenarios.busanYeongdo, role: .police))
        XCTAssertFalse(vm.persistence.progress.isModePlayable(.treasureRaid))

        vm.startCampaignChapter(DaeguScenarios.ch02Donggu, role: .police)
        XCTAssertTrue(vm.showPaywall)
        XCTAssertEqual(vm.route, .home)

        vm.persistence.setFullGameUnlocked(true)
        vm.progressSnapshot = vm.persistence.progress
        for ch in NationalScenarios.allChapters {
            XCTAssertTrue(vm.persistence.isChapterPlayable(ch, role: .police))
            XCTAssertTrue(vm.persistence.isChapterPlayable(ch, role: .thief))
        }
        XCTAssertEqual(NationalScenarios.allChapters.count, 75)
        XCTAssertEqual(NationalScenarios.provinces.count, 18)
    }

    func testStartFreeTrialMatchAndSlowMoToggle() {
        let vm = GameViewModel(persistence: PersistenceStore(store: InMemoryStore()))
        vm.startCampaignChapter(DaeguScenarios.ch01Junggu, role: .police, skipIntro: true)
        XCTAssertEqual(vm.route, .match)
        XCTAssertNotNil(vm.engine)

        vm.handleSlowMo(true)
        XCTAssertTrue(vm.isSlowMoActive)
        XCTAssertEqual(vm.engine?.timeScale ?? -1, 0.15, accuracy: 0.01)

        vm.handleSlowMo(false)
        XCTAssertFalse(vm.isSlowMoActive)
        XCTAssertEqual(vm.engine?.timeScale ?? -1, 1.0, accuracy: 0.01)
    }

    func testLoadoutDeckSwitchingPersistsAcrossRoles() {
        let vm = GameViewModel(persistence: PersistenceStore(store: InMemoryStore()))
        vm.toggleLoadoutItem(.droneRecon, role: .police)
        XCTAssertTrue(vm.selectedLoadout(for: .police).contains(.droneRecon))
        XCTAssertEqual(vm.selectedLoadout(for: .police).count, 3)

        vm.toggleLoadoutItem(.treasureBait, role: .thief)
        XCTAssertTrue(vm.selectedLoadout(for: .thief).contains(.treasureBait))
        XCTAssertEqual(vm.selectedLoadout(for: .thief).count, 3)
    }

    func testStoreKitNonConsumablePurchaseAndRestore() async throws {
        let session = try SKTestSession(configurationFileNamed: "GagaGaga")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true

        let manager = StoreManager(initialUnlocked: false)
        await manager.loadProducts()
        if manager.fullGameProduct == nil {
            try? await Task.sleep(nanoseconds: 500_000_000)
            await manager.loadProducts()
        }
        XCTAssertEqual(manager.fullGameProduct?.id, StoreManager.fullGameProductID, manager.statusMessage)
        XCTAssertFalse(manager.isFullGameUnlocked)

        let bought = await manager.purchaseFullGame()
        XCTAssertTrue(bought, manager.statusMessage)
        XCTAssertTrue(manager.isFullGameUnlocked)

        let restoredManager = StoreManager(initialUnlocked: false)
        await restoredManager.refreshEntitlements()
        XCTAssertTrue(restoredManager.isFullGameUnlocked)
    }

    func testTreasureVaultTrueEndingRequiresSixRelicsAndSupportsTwenty() {
        let persistence = PersistenceStore(store: InMemoryStore())
        for (i, relic) in NationalScenarios.allRelics.enumerated() {
            persistence.recordOutcome(
                chapterId: relic.chapterId,
                role: .police,
                mode: .campaign,
                outcome: MatchOutcome(won: true, winner: .police, reason: "ok", elapsedSeconds: 90, scoreCash: 300, treasuresFound: 1, bluffsSucceeded: 0),
                relicIdsClaimed: [relic.id]
            )
            XCTAssertEqual(persistence.isTrueEndingUnlocked, i >= 5)
        }
        XCTAssertEqual(NationalScenarios.allRelics.count, 23)
        XCTAssertEqual(persistence.progress.collectedRelicIds.count, 23)
    }

    func testBundledAudioArtAndNationalTileKitResolve() throws {
        let appBundle = Bundle(for: GameViewModel.self)

        // All 6 legacy BGM & Biome Ambience stems + 13 v21 thematic K-Noir & Pursuit BGM tracks
        let bgmAssets = [
            "bgm_investigate", "bgm_chase", "bgm_fever_climax", "bgm_rain_ambient", "amb_city_dawn", "amb_harbor_night",
            "bgm_title_noir",
            "bgm_metro_calm", "bgm_metro_chase", "bgm_metro_climax",
            "bgm_harbor_calm", "bgm_harbor_chase", "bgm_harbor_climax",
            "bgm_historic_calm", "bgm_historic_chase", "bgm_historic_climax",
            "bgm_finale_calm", "bgm_finale_chase", "bgm_finale_climax"
        ]
        for bgm in bgmAssets {
            let url = appBundle.url(forResource: bgm, withExtension: "m4a", subdirectory: "Audio")
                ?? appBundle.url(forResource: bgm, withExtension: "m4a")
            XCTAssertNotNil(url, "Missing bundled BGM/Ambience: \(bgm).m4a")
        }

        // All 31 SFX (incl. voice blips, order whoosh, bridge horn, metro depart, tire screech, engine surge)
        for sfx in GagaSFX.allCases {
            let url = appBundle.url(forResource: sfx.rawValue, withExtension: "wav", subdirectory: "Audio")
                ?? appBundle.url(forResource: sfx.rawValue, withExtension: "wav")
            XCTAssertNotNil(url, "Missing bundled SFX: \(sfx.rawValue).wav")
        }
        XCTAssertEqual(GagaSFX.allCases.count, 31)

        // NationalTileKit 44-tile (12 hero landmarks) atlas + 67 lightweight RegionPacks (< 200 KB)
        let manifestURL = try XCTUnwrap(appBundle.url(forResource: "atlas_manifest", withExtension: "json", subdirectory: "TileKit"))
        let manifest = try RegionPackLoader.loadManifest(from: manifestURL)
        XCTAssertEqual(manifest.tiles.count, 44)
        XCTAssertEqual(manifest.tiles.filter(\.isHero).count, 12)
        XCTAssertNotNil(appBundle.url(forResource: "atlas_korea_albedo", withExtension: "png", subdirectory: "TileKit"))
        XCTAssertNotNil(appBundle.url(forResource: "atlas_korea_day_albedo", withExtension: "png", subdirectory: "TileKit"))
        XCTAssertNotNil(appBundle.url(forResource: "atlas_korea_emissive", withExtension: "png", subdirectory: "TileKit"))

        XCTAssertEqual(NationalScenarios.allChapters.count, 75)
        for ch in NationalScenarios.allChapters {
            let url = try XCTUnwrap(
                appBundle.url(forResource: "\(ch.regionPackId).regionpack", withExtension: "json", subdirectory: "TileKit/Regions"),
                "Missing RegionPack for \(ch.regionPackId)"
            )
            let pack = try RegionPackLoader.loadPack(from: url)
            XCTAssertEqual(pack.id, ch.regionPackId)
        }

        // All 56 K-Noir key art assets (20 painterly portraits + 13 cutscenes + 23 unique bespoke relics)
        let requiredArt = [
            "portrait_taesu", "portrait_donggu", "portrait_okbun", "portrait_q", "portrait_haejin", "portrait_culprit",
            "portrait_taesik", "portrait_myeongja", "portrait_taesu_intense", "portrait_donggu_smirk",
            "portrait_bae_chairman", "portrait_professor", "portrait_sora", "portrait_pilgu",
            "portrait_mincheol", "portrait_chobora", "portrait_cha_daeri", "portrait_miran",
            "portrait_bomi", "portrait_q_unmasked",
            "cutscene_ch1_reveal", "cutscene_treasure_found", "cutscene_daegu_finale",
            "cutscene_busan_bridge", "cutscene_gyeongju_hanok",
            "cutscene_daejeon_hanbit", "cutscene_gwangju_acc", "cutscene_incheon_bridge", "cutscene_seoul_namsan",
            "cutscene_yeosu_nightsea", "cutscene_gangwon_coast", "cutscene_suwon_hwaseong", "cutscene_jeju_basalt",
            "relic_silver_bird", "relic_waybill_71", "relic_suseong_key", "relic_vhs_tape",
            "relic_car_key", "relic_rabbit_camera", "relic_busan_envelope", "relic_gyeongju_crown",
            "relic_daejeon_hanbit", "relic_gwangju_acc", "relic_incheon_passport", "relic_seoul_blueprint",
            "relic_gyeongnam_yudeung", "relic_jeonnam_yeosu_log", "relic_jeonbuk_hanji", "relic_chungbuk_lake_key",
            "relic_chungnam_baekje_seal", "relic_gangwon_radio", "relic_gyeonggi_gate_map", "relic_jeju_basalt_compass",
            "relic_ulsan_whale_ledger", "relic_sejong_brt_seal", "relic_ulleung_dokdo_beacon"
        ]
        XCTAssertEqual(requiredArt.count, 56)
        for assetName in requiredArt {
            XCTAssertNotNil(UIImage(named: assetName, in: appBundle, compatibleWith: nil), "Missing image asset: \(assetName)")
        }

        // Verify ALL 18 CharacterSpeaker portrait assets resolve (normal + intense mood)
        for speaker in CharacterSpeaker.allCases {
            XCTAssertNotNil(UIImage(named: speaker.portraitAssetName, in: appBundle, compatibleWith: nil), "Missing portrait for \(speaker.rawValue): \(speaker.portraitAssetName)")
            let intense = speaker.portraitAssetName(for: .twist)
            XCTAssertNotNil(UIImage(named: intense, in: appBundle, compatibleWith: nil), "Missing twist portrait for \(speaker.rawValue): \(intense)")
        }

        // Verify EVERY cutsceneImageName across ALL 67 chapters + trueEndingCutscene exists in bundle!
        var cutsceneAssets = Set<String>()
        for beat in DaeguScenarios.trueEndingCutscene {
            if let img = beat.cutsceneImageName { cutsceneAssets.insert(img) }
        }
        for ch in NationalScenarios.allChapters {
            let allBeats = ch.policeOpeningCutscene + ch.thiefOpeningCutscene +
                ch.policeTwistCutscene + ch.thiefTwistCutscene +
                ch.policeWinCutscene + ch.policeLoseCutscene +
                ch.thiefWinCutscene + ch.thiefLoseCutscene +
                ch.cookieCutscene
            for beat in allBeats {
                if let img = beat.cutsceneImageName, !img.isEmpty {
                    cutsceneAssets.insert(img)
                }
            }
        }
        for imgName in cutsceneAssets.sorted() {
            XCTAssertNotNil(UIImage(named: imgName, in: appBundle, compatibleWith: nil), "Broken cutsceneImageName in bundle: \(imgName)")
        }

        // Verify EVERY chapter across all 4 Story Acts (75/75) resolves a bespoke overhead map asset!
        for ch in NationalScenarios.allChapters {
            XCTAssertFalse(ch.mapBaseAsset.isEmpty, "Chapter \(ch.id) missing mapBaseAsset")
            XCTAssertNotNil(UIImage(named: ch.mapBaseAsset, in: appBundle, compatibleWith: nil), "Missing map asset '\(ch.mapBaseAsset)' for chapter \(ch.id)")
        }
    }
}
