import Foundation
import BOKKICityData

private extension LocalMatchSave {
    var id: String { state.pub.matchId }
    var key: CareerKey {
        CareerKey(standingsKey: state.pub.standingsKey, side: side, difficultyRaw: difficultyRaw)
    }

    func validate() throws {
        guard schemaVersion == 1 else { throw LocalMatchError.unsupportedVersion(schemaVersion) }
        guard engineVersion == Self.currentEngineVersion else { throw LocalMatchError.incompatibleEngine }
        guard (1...6).contains(difficultyRaw), try SoloCase.preset(journal.initial) == scenario
        else { throw LocalMatchError.invalidMatch }
        let base = try SoloCase.daegu()
        let graph = try journal.initial.pub.terrain?.graph(from: base) ?? base
        guard graph.pack.version == cityPackVersion, state.pub.cityId == graph.pack.cityId,
              journal.initial.pub.cityId == graph.pack.cityId else { throw LocalMatchError.cityMismatch }
        try journal.replay(graph: graph, scenario: scenario, final: state)
    }

    func follows(_ old: LocalMatchSave, allowEqual: Bool = false) throws {
        guard id == old.id, key == old.key, scenario == old.scenario,
              journal.initial == old.journal.initial
        else { throw LocalMatchError.wrongMatch }
        guard revision > old.revision || (allowEqual && revision == old.revision &&
            state == old.state && aiRNGState == old.aiRNGState && journal.actions == old.journal.actions)
        else { throw LocalMatchError.staleRevision }
        guard journal.actions.starts(with: old.journal.actions) else { throw LocalMatchError.invalidJournal }
    }
}

private extension CareerStats {
    static let empty = CareerStats(games: 0, wins: 0, fastestCaptureSlot: nil, escapeWins: 0)

    func adding(_ save: LocalMatchSave, winner: GameWinner) throws -> CareerStats {
        let capture = winner == .detectivesCaptured || winner == .detectivesSurroundedMrX
        let won = capture == (save.side == .detectives)
        guard games < Int.max, winner != .waypointMissed else { throw LocalMatchError.invalidMatch }
        return CareerStats(games: games + 1, wins: wins + (won ? 1 : 0),
            fastestCaptureSlot: won && capture ? min(fastestCaptureSlot ?? Int.max, save.state.pub.slot) : fastestCaptureSlot,
            escapeWins: escapeWins + (won && !capture ? 1 : 0))
    }
}

public actor LocalMatchStore {
    // One file is the commit boundary for the active game, tombstones and career.
    private struct Archive: Codable {
        var schemaVersion = 1
        var active: LocalMatchSave?
        var closed = Set<String>()
        var credited = [String: CareerKey]()
        var career = [CareerKey: CareerStats]()

        // An explicit null means the transaction cleared the game. A missing field is damage.
        func encode(to encoder: Encoder) throws {
            var values = encoder.container(keyedBy: CodingKeys.self)
            try values.encode(schemaVersion, forKey: .schemaVersion)
            try values.encode(active, forKey: .active)
            try values.encode(closed, forKey: .closed)
            try values.encode(credited, forKey: .credited)
            try values.encode(career, forKey: .career)
        }
    }
    private struct Header: Decodable {
        let schemaVersion: Int
        enum CodingKeys: CodingKey { case schemaVersion, active }

        init(from decoder: Decoder) throws {
            let values = try decoder.container(keyedBy: CodingKeys.self)
            schemaVersion = try values.decode(Int.self, forKey: .schemaVersion)
            guard (0...1).contains(schemaVersion) else { throw LocalMatchError.unsupportedVersion(schemaVersion) }
            guard schemaVersion == 0 || values.contains(.active) else { throw LocalMatchError.corruptFile }
            if let active = try values.decodeIfPresent(SaveVersion.self, forKey: .active),
               !(schemaVersion...1).contains(active.schemaVersion) {
                throw LocalMatchError.unsupportedVersion(active.schemaVersion)
            }
        }
        private struct SaveVersion: Decodable { let schemaVersion: Int }
    }
    private let file: URL
    // Separate scenes can have different actors for the same directory.
    private static let lock = NSLock()

    public init(directory: URL) {
        file = directory.appendingPathComponent("solo-matches.json")
    }

    private func read() throws -> Archive {
        let data: Data
        do { data = try Data(contentsOf: file) }
        catch CocoaError.fileReadNoSuchFile { return Archive() }
        do {
            let decoder = JSONDecoder()
            let version = try decoder.decode(Header.self, from: data).schemaVersion
            var archive = try decoder.decode(Archive.self, from: data)
            // v0 used the same fields with a zero-based schema tag. Upgrade in memory only.
            if version == 0 {
                archive.schemaVersion = 1
                if let s = archive.active, s.schemaVersion == 0 {
                    archive.active = LocalMatchSave(revision: s.revision, savedAt: s.savedAt, scenario: s.scenario,
                        side: s.side, difficultyRaw: s.difficultyRaw, cityPackVersion: s.cityPackVersion,
                        engineVersion: s.engineVersion, aiRNGState: s.aiRNGState, journal: s.journal, state: s.state)
                }
            }
            let totals = archive.credited.values.reduce(into: [CareerKey: Int]()) { $0[$1, default: 0] += 1 }
            guard archive.active.map({ !archive.closed.contains($0.id) }) ?? true,
                  archive.credited.allSatisfy({ archive.closed.contains($0.key) && archive.career[$0.value] != nil }),
                  archive.career.allSatisfy({ key, stats in
                      (1...6).contains(key.difficultyRaw) && totals[key] == stats.games &&
                      stats.games >= stats.wins &&
                      stats.wins >= 0 && stats.escapeWins == (key.side == .phantom ? stats.wins : 0) &&
                      (stats.fastestCaptureSlot != nil) == (key.side == .detectives && stats.wins > 0) &&
                      (stats.fastestCaptureSlot.map { (1...24).contains($0) } ?? true)
                  }) else { throw LocalMatchError.corruptFile }
            try archive.active?.validate()
            return archive
        } catch is DecodingError { throw LocalMatchError.corruptFile }
    }

    private func write(_ archive: Archive) throws {
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(archive)
        #if os(iOS) || os(watchOS)
        try data.write(to: file, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: file, options: .atomic)
        #endif
    }

    public func loadActive() throws -> LocalMatchSave? {
        try Self.lock.withLock { try read().active }
    }

    public func stats(for key: CareerKey) throws -> CareerStats? {
        try Self.lock.withLock { try read().career[key] }
    }

    public func saveActive(_ save: LocalMatchSave, replacing matchID: String?) throws {
        guard save.scenario != .tutorial else { return }
        try Self.lock.withLock {
            var archive = try read()
            guard !archive.closed.contains(save.id) else { throw LocalMatchError.closedMatch }
            if let old = archive.active, old.id == save.id {
                guard matchID == nil || matchID == old.id else { throw LocalMatchError.wrongMatch }
                try save.follows(old)
            } else {
                guard matchID == archive.active?.id else { throw LocalMatchError.wrongMatch }
                if let matchID { archive.closed.insert(matchID) }
            }
            try save.validate()
            archive.active = save
            try write(archive)
        }
    }

    public func finish(_ save: LocalMatchSave) throws -> CareerStats? {
        guard save.scenario != .tutorial else { return nil }
        return try Self.lock.withLock {
            var archive = try read()
            guard case .finished(let winner) = save.state.pub.phase, save.state.encounter == nil
            else { throw LocalMatchError.unfinished }
            try save.validate()
            if archive.closed.contains(save.id) {
                if let key = archive.credited[save.id], key == save.key { return archive.career[key] }
                if save.scenario == .lab { return nil }
                throw LocalMatchError.closedMatch
            }
            if let old = archive.active { try save.follows(old, allowEqual: true) }
            archive.active = nil
            archive.closed.insert(save.id)
            if save.scenario != .lab {
                archive.career[save.key] = try (archive.career[save.key] ?? .empty).adding(save, winner: winner)
                archive.credited[save.id] = save.key
            }
            try write(archive)
            return archive.career[save.key]
        }
    }

    public func discard(matchID: String) throws {
        try Self.lock.withLock {
            var archive = try read()
            guard archive.active?.id == matchID else { throw LocalMatchError.wrongMatch }
            archive.active = nil
            archive.closed.insert(matchID)
            try write(archive)
        }
    }
}
