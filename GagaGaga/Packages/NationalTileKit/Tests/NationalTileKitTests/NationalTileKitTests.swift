import Foundation
import XCTest
@testable import NationalTileKit

final class NationalTileKitTests: XCTestCase {

    // Locate GagaGaga/App/Resources/TileKit relative to this test source file.
    private var tileKitRootURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // NationalTileKitTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // NationalTileKit
            .deletingLastPathComponent() // Packages
            .deletingLastPathComponent() // GagaGaga
            .appendingPathComponent("App/Resources/TileKit", isDirectory: true)
    }

    private func makeSamplePack() -> RegionPack {
        var instances: [TileInstance] = []
        for row in 0..<8 {
            for col in 0..<8 {
                let x = (Double(col) + 0.5) / 8.0
                let y = (Double(row) + 0.5) / 8.0
                let lod: LODLevel = (row + col) % 3 == 0 ? .lod0Macro : ((row + col) % 3 == 1 ? .lod1Tactical : .lod2Detail)
                instances.append(TileInstance(tileKey: "apt_mid", x: x, y: y, scale: 0.8, sortY: y, minLOD: lod))
            }
        }
        let chunks = RegionPackLoader.partitionIntoChunks(instances: instances, cols: 4, rows: 4)
        return RegionPack(
            id: "test_sample",
            province: "테스트",
            district: "샘플구",
            displayName: "테스트 샘플구",
            biome: .metroDowntown,
            timeOfDay: "night",
            boundsMeters: 1200,
            chunkGridCols: 4,
            chunkGridRows: 4,
            odrTag: "region_test",
            credit: "unit test",
            polygons: [],
            roads: [],
            chunks: chunks,
            heroLandmarks: [
                HeroLandmarkInstance(id: "h1", tileKey: "hero_83tower", name: "83타워", x: 0.2, y: 0.2, scale: 1.0, animationKind: .beaconPulse)
            ],
            ambientTrafficPaths: []
        )
    }

    func testLODTransitionsMatchThresholds() {
        XCTAssertEqual(TileChunkStreamer.lodLevel(forZoom: 0.4), .lod0Macro)
        XCTAssertEqual(TileChunkStreamer.lodLevel(forZoom: 0.89), .lod0Macro)
        XCTAssertEqual(TileChunkStreamer.lodLevel(forZoom: 0.9), .lod1Tactical)
        XCTAssertEqual(TileChunkStreamer.lodLevel(forZoom: 1.54), .lod1Tactical)
        XCTAssertEqual(TileChunkStreamer.lodLevel(forZoom: 1.55), .lod2Detail)
        XCTAssertEqual(TileChunkStreamer.lodLevel(forZoom: 2.5), .lod2Detail)
    }

    func testFrustumCullingReducesVisibleChunksOnZoomedViewport() {
        let pack = makeSamplePack()
        let streamer = TileChunkStreamer(pack: pack, cullMargin: 0.02)

        let fullViewport = TileViewport(minX: 0.0, minY: 0.0, maxX: 1.0, maxY: 1.0, zoom: 0.8)
        let zoomedViewport = TileViewport(minX: 0.1, minY: 0.1, maxX: 0.35, maxY: 0.35, zoom: 2.0)

        let fullChunks = streamer.visibleChunks(in: fullViewport)
        let zoomedChunks = streamer.visibleChunks(in: zoomedViewport)

        XCTAssertEqual(fullChunks.count, 16)
        XCTAssertLessThan(zoomedChunks.count, fullChunks.count)
        XCTAssertLessThanOrEqual(zoomedChunks.count, 4)

        let macroCount = streamer.estimatedDrawCount(in: TileViewport(minX: 0.0, minY: 0.0, maxX: 1.0, maxY: 1.0, zoom: 0.6))
        let detailCount = streamer.estimatedDrawCount(in: TileViewport(minX: 0.0, minY: 0.0, maxX: 1.0, maxY: 1.0, zoom: 2.0))
        XCTAssertLessThan(macroCount, detailCount)
    }

    func testSortedInstancesAreMonotonicBySortY() {
        let pack = makeSamplePack()
        let streamer = TileChunkStreamer(pack: pack)
        let instances = streamer.sortedInstances(in: TileViewport(minX: 0, minY: 0, maxX: 1, maxY: 1, zoom: 2.0))
        XCTAssertEqual(instances.count, 64)
        for i in 1..<instances.count {
            XCTAssertLessThanOrEqual(instances[i - 1].sortY, instances[i].sortY)
        }
    }

    func testGeoJSONAdapterConvertsOSMFeaturesToValidPack() throws {
        let sampleGeoJSON = """
        {
          "type": "FeatureCollection",
          "features": [
            {
              "type": "Feature",
              "properties": { "natural": "water" },
              "geometry": {
                "type": "Polygon",
                "coordinates": [[[128.60, 35.86], [128.61, 35.86], [128.61, 35.87], [128.60, 35.87], [128.60, 35.86]]]
              }
            },
            {
              "type": "Feature",
              "properties": { "leisure": "park" },
              "geometry": {
                "type": "Polygon",
                "coordinates": [[[128.615, 35.862], [128.62, 35.862], [128.62, 35.868], [128.615, 35.868], [128.615, 35.862]]]
              }
            },
            {
              "type": "Feature",
              "properties": { "highway": "primary" },
              "geometry": {
                "type": "LineString",
                "coordinates": [[128.595, 35.865], [128.625, 35.865]]
              }
            },
            {
              "type": "Feature",
              "properties": { "amenity": "restaurant" },
              "geometry": {
                "type": "Point",
                "coordinates": [128.608, 35.866]
              }
            },
            {
              "type": "Feature",
              "properties": { "amenity": "police" },
              "geometry": {
                "type": "Point",
                "coordinates": [128.612, 35.864]
              }
            }
          ]
        }
        """.data(using: .utf8)!

        let pack = try RegionPackLoader.adaptGeoJSON(
            sampleGeoJSON,
            id: "osm_daegu_sample",
            province: "대구광역시",
            district: "중구",
            biome: .metroDowntown
        )
        XCTAssertEqual(pack.version, RegionPackLoader.supportedVersion)
        XCTAssertEqual(pack.polygons.count, 2)
        XCTAssertEqual(pack.roads.count, 1)
        XCTAssertEqual(pack.totalInstanceCount, 2)
        XCTAssertGreaterThan(pack.boundsMeters, 500)
        XCTAssertEqual(pack.ambientTrafficPaths.count, 1)
    }

    func testTileRectUVConversion() {
        let rect = TileRect(x: 256, y: 512, w: 256, h: 256)
        let uv = rect.uvRect(atlasWidth: 2048, atlasHeight: 1024)
        XCTAssertEqual(uv.u, 0.125, accuracy: 1e-6)
        XCTAssertEqual(uv.v, 0.5, accuracy: 1e-6)
        XCTAssertEqual(uv.width, 0.125, accuracy: 1e-6)
        XCTAssertEqual(uv.height, 0.25, accuracy: 1e-6)

        let sk = rect.spriteKitRect(atlasWidth: 2048, atlasHeight: 1024)
        XCTAssertEqual(sk.v, 0.25, accuracy: 1e-6) // flipped from top-left y=512..768 -> bottom-left y=256..512
    }

    func testAllSixtySevenGeneratedRegionPacksAndAtlasManifest() throws {
        let manifestURL = tileKitRootURL.appendingPathComponent("atlas_manifest.json")
        let manifest = try RegionPackLoader.loadManifest(from: manifestURL)
        let knownKeys = Set(manifest.tiles.map(\.key))

        XCTAssertEqual(manifest.atlasWidth, 2048)
        XCTAssertEqual(manifest.atlasHeight, 1024)
        XCTAssertEqual(manifest.tiles.count, 44)

        let expectedHeroes = [
            "hero_83tower",
            "hero_suseong_fountain",
            "hero_yeongdo_bridge",
            "hero_cheomseongdae",
            "hero_hanbit_tower",
            "hero_acc_plaza",
            "hero_incheon_bridge",
            "hero_namsan_tower",
            "hero_suwon_hwaseong",
            "hero_dolsan_bridge",
            "hero_seorak_cable",
            "hero_hallasan_seongsan"
        ]
        XCTAssertEqual(expectedHeroes.count, 12)
        for heroKey in expectedHeroes {
            let def = try XCTUnwrap(manifest.tile(key: heroKey), "Missing hero tile \(heroKey) in manifest")
            XCTAssertTrue(def.isHero)
            XCTAssertEqual(def.albedoRect.w, 256)
            XCTAssertEqual(def.albedoRect.h, 256)
        }

        // Verify both night/day albedo + emissive atlas PNG files exist on disk.
        let albedoURL = tileKitRootURL.appendingPathComponent(manifest.albedoFile)
        let dayAlbedoURL = tileKitRootURL.appendingPathComponent("atlas_korea_day_albedo.png")
        let emissiveURL = tileKitRootURL.appendingPathComponent(manifest.emissiveFile)
        XCTAssertTrue(FileManager.default.fileExists(atPath: albedoURL.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: dayAlbedoURL.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: emissiveURL.path))

        let regionsDir = tileKitRootURL.appendingPathComponent("Regions", isDirectory: true)
        let expectedPacks = [
            // Legacy 8 (Daegu 6, Busan 1, Gyeongbuk 1)
            "ch01_junggu",
            "ch02_donggu",
            "ch03_suseong",
            "ch04_bukgu",
            "ch05_dalseo",
            "ch06_finale",
            "busan_yeongdo",
            "gyeongju_hwangridan",
            // Daegu Seo-gu (1)
            "daegu_seogu",
            // Busan (4)
            "busan_junggu",
            "busan_busanjin",
            "busan_haeundae",
            "busan_finale",
            // Daejeon (5)
            "daejeon_junggu",
            "daejeon_donggu",
            "daejeon_seogu",
            "daejeon_yuseong",
            "daejeon_finale",
            // Gwangju (5)
            "gwangju_donggu",
            "gwangju_namgu",
            "gwangju_seogu",
            "gwangju_bukgu",
            "gwangju_finale",
            // Incheon (5)
            "incheon_junggu",
            "incheon_michuhol",
            "incheon_bupyeong",
            "incheon_yeonsu",
            "incheon_finale",
            // Seoul (6)
            "seoul_jongno",
            "seoul_yongsan",
            "seoul_mapo",
            "seoul_gangnam",
            "seoul_songpa",
            "seoul_finale",
            // 경상북도 (3 new, + gyeongju_hwangridan = 4)
            "gb_andong",
            "gb_pohang",
            "gb_gumi",
            // 경상남도 (4)
            "gn_changwon",
            "gn_jinju",
            "gn_tongyeong",
            "gn_geoje",
            // 전라남도 (4)
            "jn_yeosu",
            "jn_suncheon",
            "jn_mokpo",
            "jn_damyang",
            // 전북특별자치도 (3)
            "jb_jeonju",
            "jb_gunsan",
            "jb_iksan",
            // 충청북도 (3)
            "cb_cheongju",
            "cb_chungju",
            "cb_jecheon",
            // 충청남도 (4)
            "cn_cheonan",
            "cn_gongju",
            "cn_boryeong",
            "cn_taean",
            // 강원특별자치도 (4)
            "gw_chuncheon",
            "gw_gangneung",
            "gw_sokcho",
            "gw_wonju",
            // 경기도 (5)
            "gg_suwon",
            "gg_seongnam",
            "gg_goyang",
            "gg_yongin",
            "gg_paju",
            // 제주특별자치도 (3)
            "jj_jejusi",
            "jj_seogwipo",
            "jj_finale",
            // 울산광역시 (3)
            "ulsan_namgu",
            "ulsan_donggu",
            "ulsan_ulju",
            // 세종특별자치시 (2)
            "sejong_hall",
            "sejong_jochiwon",
            // 울릉도·독도 (3)
            "ulleung_dodong",
            "ulleung_nari",
            "ulleung_dokdo"
        ]
        XCTAssertEqual(expectedPacks.count, 75)

        let diskFiles = try FileManager.default.contentsOfDirectory(atPath: regionsDir.path)
            .filter { $0.hasSuffix(".regionpack.json") }
        XCTAssertEqual(diskFiles.count, 75, "Expected exactly 75 .regionpack.json files on disk")

        for id in expectedPacks {
            let url = regionsDir.appendingPathComponent("\(id).regionpack.json")
            XCTAssertTrue(FileManager.default.fileExists(atPath: url.path), "Missing \(id).regionpack.json")

            let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
            let size = (attrs[.size] as? NSNumber)?.intValue ?? .max
            XCTAssertLessThan(size, RegionPackLoader.maxPackBytes, "\(id) exceeds 200 KB budget (\(size) bytes)")

            let pack = try RegionPackLoader.loadPack(from: url)
            XCTAssertEqual(pack.id, id)
            XCTAssertGreaterThan(pack.totalInstanceCount, 10, "\(id) should be populated")
            XCTAssertFalse(pack.roads.isEmpty)
            XCTAssertFalse(pack.polygons.isEmpty)

            // Every tile key and hero key must exist in atlas_manifest.json.
            for chunk in pack.chunks {
                for inst in chunk.instances {
                    XCTAssertTrue(knownKeys.contains(inst.tileKey), "Unknown tileKey '\(inst.tileKey)' in \(id)")
                }
            }
            for hero in pack.heroLandmarks {
                XCTAssertTrue(knownKeys.contains(hero.tileKey), "Unknown hero tileKey '\(hero.tileKey)' in \(id)")
            }

            // Streamer sanity check on every pack.
            let streamer = TileChunkStreamer(pack: pack)
            let sorted = streamer.sortedInstances(in: TileViewport(minX: 0, minY: 0, maxX: 1, maxY: 1, zoom: 2.0))
            for i in 1..<sorted.count {
                XCTAssertLessThanOrEqual(sorted[i - 1].sortY, sorted[i].sortY)
            }
        }
    }
}
