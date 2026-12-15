import Foundation
import Testing
import BOKKICityData
@testable import BOKKICore

struct ArchiveIntegrityTests {
    typealias Rules = Classic1983RuleSet

    @Test func damagedActiveFieldCannotSilentlyClearGame() async throws {
        let graph = try CityGraph.loadBundledDaegu()
        let state = try Rules.newGame(graph: graph, config: .competitiveFourDetective(seed: 7))
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = LocalMatchStore(directory: directory)
        let save = LocalMatchSave(revision: 1, scenario: .classic4D, side: .detectives, difficultyRaw: 3,
                                  cityPackVersion: graph.pack.version, aiRNGState: 0,
                                  journal: MatchJournal(initial: state), state: state)
        try await store.saveActive(save, replacing: nil)
        let file = directory.appendingPathComponent("solo-matches.json")
        let original = try Data(contentsOf: file)
        var archive = try #require(JSONSerialization.jsonObject(with: original) as? [String: Any])
        for error in [LocalMatchError.corruptFile, .unsupportedVersion(42)] {
            archive["active"] = error == .corruptFile ? nil : ["schemaVersion": 42]
            let damaged = try JSONSerialization.data(withJSONObject: archive)
            try damaged.write(to: file)
            await #expect(throws: error) { try await store.loadActive() }
            await #expect(throws: error) { try await store.saveActive(save, replacing: nil) }
            #expect(try Data(contentsOf: file) == damaged)
        }
    }
}
