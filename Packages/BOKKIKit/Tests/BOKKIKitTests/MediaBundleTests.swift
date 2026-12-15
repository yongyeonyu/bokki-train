import Testing
import Foundation
import BOKKIPixelRenderer
import BOKKIAudio

@Suite("Unified 16-Bit Pixel Graphics & Free Commercial-Safe Audio Bundle")
struct MediaBundleTests {

    @Test("All 11 cohesive 16-Bit Pixel Noir sheets exist and are non-empty in BOKKIPixelRenderer")
    func allElevenPixelSheetsBundled() throws {
        #expect(PixelAssetManifest.allBundled.count == 11)
        for sheet in PixelAssetManifest.allBundled {
            let url = try #require(sheet.resourceURL(), "Missing pixel sheet: \(sheet.resourceName).\(sheet.fileExtension)")
            let size = try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int ?? 0
            #expect(size > 100, "Empty pixel sheet: \(sheet.resourceName)")
        }
    }

    @Test("All 6 commercial-safe BGM/Ambience stems and 20 CC0 SFX exist in BOKKIAudio bundle within size budget")
    func allAudioAssetsBundledWithinBudget() throws {
        var totalBytes = 0
        for track in BOKKIBGMTrack.allCases {
            let url = try #require(track.resourceURL(), "Missing BGM track: \(track.rawValue).\(track.fileExtension)")
            let size = try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int ?? 0
            #expect(size > 10_000, "BGM file too small: \(track.rawValue)")
            totalBytes += size
        }
        for sfx in BOKKISFX.allCases {
            let url = try #require(sfx.resourceURL(), "Missing SFX file: \(sfx.rawValue).\(sfx.fileExtension)")
            let size = try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int ?? 0
            #expect(size > 500, "SFX file too small: \(sfx.rawValue)")
            totalBytes += size
        }
        let totalMB = Double(totalBytes) / (1024.0 * 1024.0)
        // Strict app binary audio budget: actual bundle is ~7.25 MiB (7.60 MB), cap <= 8.0 MiB (`ISSUE-026`)
        #expect(BOKKISFX.allCases.count == 20)
        #expect(BOKKIBGMTrack.allCases.count == 6)
        #expect(totalMB <= 8.0, "Audio bundle \(totalMB) MiB exceeded 8.0 MiB budget")
    }

    @Test("ISSUE-025: BOKKIAudioEngine connects all 3 stems independently to musicSubmix before curtainEQ")
    @MainActor
    func audioGraphConnectsAllThreeStems() {
        let audio = BOKKIAudioEngine()
        #expect(audio.musicSubmixInputCount == 3)
    }
}
