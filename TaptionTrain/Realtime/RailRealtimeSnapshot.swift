import CoreLocation
import Foundation
import Security

extension Notification.Name {
    static let railRealtimeCredentialChanged = Notification.Name("TaptionTrain.railRealtimeCredentialChanged")
}

/// A source-scoped, stable identifier for a physical train.
///
/// A provider's train number is not necessarily unique across providers, so callers
/// must keep the source as part of the identity when retaining annotation objects.
struct RailTrainID: Codable, Hashable, Sendable, Comparable {
    let source: String
    let value: String

    var stableValue: String {
        "\(source)::\(value)"
    }

    static func < (lhs: RailTrainID, rhs: RailTrainID) -> Bool {
        lhs.stableValue < rhs.stableValue
    }
}

enum RailTrainDirection: String, Codable, Hashable, Sendable {
    case up
    case down
    case clockwise
    case counterclockwise
    case unknown

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "up", "상행", "inbound": self = .up
        case "down", "하행", "outbound": self = .down
        case "clockwise", "cw", "내선": self = .clockwise
        case "counterclockwise", "ccw", "외선": self = .counterclockwise
        default: self = .unknown
        }
    }
}

enum RailTrainStatus: String, Codable, Hashable, Sendable {
    case realTime
    case scheduleEstimate
    case stale
    case unavailable

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = try container.decode(String.self)
        switch raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "realtime", "real_time", "real-time", "live": self = .realTime
        case "scheduleestimate", "schedule_estimate", "schedule-estimate", "estimated", "schedule":
            self = .scheduleEstimate
        case "stale": self = .stale
        case "unavailable", "unknown", "none": self = .unavailable
        default: self = .unavailable
        }
    }
}

/// Feed health is separate from an individual train's status. A provider can
/// be live while one train is stale, or unavailable while the last snapshot is
/// still visible as a clearly marked last-known position.
enum RailRealtimeFeedState: String, Codable, Hashable, Sendable {
    case notConfigured
    case connecting
    case live
    case stale
    case unavailable
}

struct RailRealtimePollingPolicy: Equatable, Sendable {
    let foregroundInterval: TimeInterval
    let backgroundInterval: TimeInterval
    let staleAfter: TimeInterval
    let unavailableAfter: TimeInterval

    static let `default` = Self(
        foregroundInterval: 15,
        backgroundInterval: 60,
        staleAfter: 45,
        unavailableAfter: 120
    )

    init(
        foregroundInterval: TimeInterval,
        backgroundInterval: TimeInterval,
        staleAfter: TimeInterval,
        unavailableAfter: TimeInterval
    ) {
        self.foregroundInterval = max(10, foregroundInterval)
        self.backgroundInterval = max(self.foregroundInterval, backgroundInterval)
        self.staleAfter = max(self.foregroundInterval, staleAfter)
        self.unavailableAfter = max(self.staleAfter, unavailableAfter)
    }
}

/// Provider adapters implement this boundary. The map never talks to an
/// operator endpoint directly; it receives one validated, atomic snapshot.
protocol RailRealtimeFeedClient {
    func fetchSnapshot() async throws -> RailTrainFeedSnapshot
}

/// A timetable-backed adapter for lines for which a realtime provider has no
/// current coverage. Its rows remain explicitly labelled `scheduleEstimate`.
/// The app intentionally ships no fabricated default implementation: callers
/// must provide an approved schedule source before estimates are displayed.
protocol RailScheduleEstimateFeedClient {
    func fetchScheduleSnapshot(for lineIDs: Set<String>) async throws -> RailTrainFeedSnapshot
}

enum RailTrainFreshness: String, Codable, Hashable, Sendable {
    case fresh
    case delayed
    case stale
    case unknown
}

struct RailTrainFreshnessPolicy: Equatable, Sendable {
    /// An observation up to this age is suitable for a live marker.
    var freshFor: TimeInterval
    /// At this age a position must no longer be rendered as current.
    var staleAfter: TimeInterval

    static let `default` = Self(freshFor: 30, staleAfter: 120)

    init(freshFor: TimeInterval, staleAfter: TimeInterval) {
        self.freshFor = max(0, freshFor)
        self.staleAfter = max(freshFor, staleAfter)
    }

    func freshness(observedAt: Date, now: Date) -> RailTrainFreshness {
        let age = now.timeIntervalSince(observedAt)
        guard age >= 0 else { return .unknown }
        if age <= freshFor { return .fresh }
        if age <= staleAfter { return .delayed }
        return .stale
    }
}

/// A train's place on a directed service variant. All identifiers are provider
/// identifiers; they intentionally remain strings to avoid tying this model to a
/// specific station catalog or map renderer.
struct RailTrainPosition: Codable, Equatable, Hashable, Sendable {
    let stationID: String?
    let previousStationID: String?
    let nextStationID: String?
    let segmentID: String?
    let segmentProgress: Double?
    let latitude: Double?
    let longitude: Double?

    init(
        stationID: String? = nil,
        previousStationID: String? = nil,
        nextStationID: String? = nil,
        segmentID: String? = nil,
        segmentProgress: Double? = nil,
        latitude: Double? = nil,
        longitude: Double? = nil
    ) {
        self.stationID = Self.clean(stationID)
        self.previousStationID = Self.clean(previousStationID)
        self.nextStationID = Self.clean(nextStationID)
        self.segmentID = Self.clean(segmentID)
        self.segmentProgress = segmentProgress.map { min(1, max(0, $0)) }
        self.latitude = latitude
        self.longitude = longitude
    }

    var coordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude,
              latitude.isFinite, longitude.isFinite,
              (-90...90).contains(latitude), (-180...180).contains(longitude) else {
            return nil
        }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    private static func clean(_ value: String?) -> String? {
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// The time window used by the renderer to interpolate a train between two
/// known operational points.  For live feeds it is optional; timetable rows
/// always carry the departure-to-arrival window used for estimation.
struct RailTrainScheduleWindow: Codable, Equatable, Hashable, Sendable {
    let startAt: Date
    let endAt: Date

    init(startAt: Date, endAt: Date) {
        self.startAt = min(startAt, endAt)
        self.endAt = max(startAt, endAt)
    }
}

/// Renderer-independent, normalized state for one train at one instant.
struct RailTrainObservation: Codable, Equatable, Hashable, Sendable, Identifiable {
    let train: RailTrainID
    let lineID: String
    let variantID: String?
    let direction: RailTrainDirection
    let position: RailTrainPosition
    let observedAt: Date
    let receivedAt: Date
    let nextUpdateAt: Date?
    let scheduleWindow: RailTrainScheduleWindow?
    let freshness: RailTrainFreshness
    let status: RailTrainStatus

    var id: RailTrainID { train }
    var trainID: String { train.value }
    var source: String { train.source }

    init(
        train: RailTrainID,
        lineID: String,
        variantID: String? = nil,
        direction: RailTrainDirection,
        position: RailTrainPosition = .init(),
        observedAt: Date,
        receivedAt: Date,
        nextUpdateAt: Date? = nil,
        scheduleWindow: RailTrainScheduleWindow? = nil,
        freshness: RailTrainFreshness,
        status: RailTrainStatus
    ) {
        self.train = train
        self.lineID = lineID.trimmingCharacters(in: .whitespacesAndNewlines)
        self.variantID = variantID?.trimmingCharacters(in: .whitespacesAndNewlines)
        self.direction = direction
        self.position = position
        self.observedAt = observedAt
        self.receivedAt = receivedAt
        self.nextUpdateAt = nextUpdateAt
        self.scheduleWindow = scheduleWindow
        self.freshness = freshness
        self.status = status
    }

    func refreshed(at now: Date, policy: RailTrainFreshnessPolicy) -> Self {
        let newFreshness = policy.freshness(observedAt: observedAt, now: now)
        let newStatus: RailTrainStatus
        if status == .unavailable {
            newStatus = .unavailable
        } else if newFreshness == .stale {
            newStatus = .stale
        } else {
            newStatus = status == .stale ? .scheduleEstimate : status
        }

        return Self(
            train: train,
            lineID: lineID,
            variantID: variantID,
            direction: direction,
            position: position,
            observedAt: observedAt,
            receivedAt: receivedAt,
            nextUpdateAt: nextUpdateAt,
            scheduleWindow: scheduleWindow,
            freshness: newFreshness,
            status: newStatus
        )
    }
}

/// One atomic provider response. `isComplete` is critical: a partial response
/// must never cause otherwise valid trains to disappear from the renderer.
struct RailTrainFeedSnapshot: Codable, Equatable, Sendable {
    let source: String
    let generatedAt: Date
    let isComplete: Bool
    let trains: [RailTrainObservation]
    /// Lines for which this response was successfully received, including
    /// successful empty responses. This separates an empty line from a failed
    /// request and is what permits safe schedule fallback for failed lines.
    let coveredLineIDs: Set<String>?
    /// Explicit source scopes replaced by this aggregate snapshot. The normal
    /// source-only reconciliation remains the default when this is nil.
    let replacementSources: Set<String>?

    init(
        source: String,
        generatedAt: Date,
        isComplete: Bool,
        trains: [RailTrainObservation],
        coveredLineIDs: Set<String>? = nil,
        replacementSources: Set<String>? = nil
    ) {
        self.source = source
        self.generatedAt = generatedAt
        self.isComplete = isComplete
        self.trains = trains
        self.coveredLineIDs = coveredLineIDs
        self.replacementSources = replacementSources
    }
}

enum RailTrainSnapshotDecodingError: Error, Equatable {
    case emptySource
    case emptyTrainID(index: Int)
    case emptyLineID(index: Int)
    case duplicateTrainID(RailTrainID)
}

/// Decodes the app-owned snapshot wire format, then normalizes casing, timestamps,
/// progress, and freshness. It deliberately knows nothing about MapKit or views.
enum RailTrainSnapshotDecoder {
    static func decode(
        _ data: Data,
        receivedAt: Date = Date(),
        freshnessPolicy: RailTrainFreshnessPolicy = .default
    ) throws -> RailTrainFeedSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { valueDecoder in
            try decodeDate(valueDecoder)
        }
        let payload = try decoder.decode(WireSnapshot.self, from: data)
        let source = cleaned(payload.source)
        guard !source.isEmpty else { throw RailTrainSnapshotDecodingError.emptySource }

        var seen = Set<RailTrainID>()
        let trains = try payload.trains.enumerated().map { index, wire in
            let trainValue = cleaned(wire.trainID)
            guard !trainValue.isEmpty else {
                throw RailTrainSnapshotDecodingError.emptyTrainID(index: index)
            }
            let lineID = cleaned(wire.lineID)
            guard !lineID.isEmpty else {
                throw RailTrainSnapshotDecodingError.emptyLineID(index: index)
            }

            let identity = RailTrainID(source: source, value: trainValue)
            guard seen.insert(identity).inserted else {
                throw RailTrainSnapshotDecodingError.duplicateTrainID(identity)
            }

            let rawStatus = wire.status ?? .unavailable
            let observation = RailTrainObservation(
                train: identity,
                lineID: lineID,
                variantID: wire.variantID,
                direction: wire.direction ?? .unknown,
                position: RailTrainPosition(
                    stationID: wire.stationID,
                    previousStationID: wire.previousStationID,
                    nextStationID: wire.nextStationID,
                    segmentID: wire.segmentID,
                    segmentProgress: wire.segmentProgress,
                    latitude: wire.latitude,
                    longitude: wire.longitude
                ),
                observedAt: wire.observedAt ?? payload.generatedAt ?? receivedAt,
                receivedAt: receivedAt,
                nextUpdateAt: wire.nextUpdateAt,
                scheduleWindow: wire.scheduleStartAt.flatMap { start in
                    guard let end = wire.scheduleEndAt else { return nil }
                    return RailTrainScheduleWindow(startAt: start, endAt: end)
                },
                freshness: .unknown,
                status: rawStatus
            )
            return observation.refreshed(at: receivedAt, policy: freshnessPolicy)
        }

        return RailTrainFeedSnapshot(
            source: source,
            generatedAt: payload.generatedAt ?? receivedAt,
            isComplete: payload.isComplete ?? true,
            trains: trains.sorted { $0.train < $1.train }
        )
    }

    private struct WireSnapshot: Decodable {
        let source: String
        let generatedAt: Date?
        let isComplete: Bool?
        let trains: [WireObservation]
    }

    private struct WireObservation: Decodable {
        let trainID: String
        let lineID: String
        let variantID: String?
        let direction: RailTrainDirection?
        let stationID: String?
        let previousStationID: String?
        let nextStationID: String?
        let segmentID: String?
        let segmentProgress: Double?
        let latitude: Double?
        let longitude: Double?
        let observedAt: Date?
        let nextUpdateAt: Date?
        let scheduleStartAt: Date?
        let scheduleEndAt: Date?
        let status: RailTrainStatus?
    }

    private static func cleaned(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func decodeDate(_ decoder: Decoder) throws -> Date {
        let container = try decoder.singleValueContainer()
        if let seconds = try? container.decode(Double.self) {
            return Date(timeIntervalSince1970: seconds)
        }

        let value = try container.decode(String.self)
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: value) { return date }
        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        if let date = standard.date(from: value) { return date }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Expected ISO-8601 or Unix timestamp")
    }
}

struct RailTrainUpdate: Equatable, Sendable {
    let before: RailTrainObservation
    let after: RailTrainObservation
}

struct RailTrainSnapshotDiff: Equatable, Sendable {
    let added: [RailTrainObservation]
    let updated: [RailTrainUpdate]
    let removed: [RailTrainID]
    let current: [RailTrainID: RailTrainObservation]
}

/// Pure snapshot reconciler. A renderer can apply `added`, `updated`, and
/// `removed` to persistent annotations without rebuilding route overlays.
enum RailTrainDeltaReconciler {
    static func reconcile(
        previous: [RailTrainID: RailTrainObservation],
        snapshot: RailTrainFeedSnapshot,
        now: Date,
        freshnessPolicy: RailTrainFreshnessPolicy = .default
    ) -> RailTrainSnapshotDiff {
        var current = previous.mapValues { $0.refreshed(at: now, policy: freshnessPolicy) }
        var added: [RailTrainObservation] = []
        var updated: [RailTrainUpdate] = []

        for observation in snapshot.trains {
            let normalized = observation.refreshed(at: now, policy: freshnessPolicy)
            if let existing = current[normalized.train] {
                if existing != normalized {
                    updated.append(RailTrainUpdate(before: existing, after: normalized))
                }
            } else {
                added.append(normalized)
            }
            current[normalized.train] = normalized
        }

        var removed: [RailTrainID] = []
        let replacedSources: Set<String>
        if let replacementSources = snapshot.replacementSources {
            replacedSources = replacementSources
        } else if snapshot.isComplete {
            replacedSources = [snapshot.source]
        } else {
            replacedSources = []
        }
        if !replacedSources.isEmpty {
            let received = Set(snapshot.trains.map(\.train))
            removed = current.keys.filter { replacedSources.contains($0.source) && !received.contains($0) }.sorted()
            removed.forEach { current.removeValue(forKey: $0) }
        }

        for (identity, value) in current {
            if let prior = previous[identity], prior != value,
               !updated.contains(where: { $0.after.train == identity }) {
                updated.append(RailTrainUpdate(before: prior, after: value))
            }
        }

        return RailTrainSnapshotDiff(
            added: added.sorted { $0.train < $1.train },
            updated: updated.sorted { $0.after.train < $1.after.train },
            removed: removed,
            current: current
        )
    }
}

/// Combines approved timetable estimates with a line-scoped realtime result.
/// A realtime row always wins; an estimate is admitted only for a line that
/// the realtime adapter explicitly did not cover during this poll.
enum RailHybridSnapshotComposer {
    static let source = "HYBRID"

    static func compose(
        realtime: RailTrainFeedSnapshot,
        schedule: RailTrainFeedSnapshot,
        allLineIDs: Set<String>
    ) -> RailTrainFeedSnapshot {
        let realtimeRows = realtime.trains
        let coveredLineIDs = realtime.coveredLineIDs ?? Set(realtimeRows.map(\.lineID))
        let fallbackLineIDs = allLineIDs.subtracting(coveredLineIDs)
        let protectedLineIDs = Set(realtimeRows.map(\.lineID))
        let estimates = schedule.trains.compactMap { observation -> RailTrainObservation? in
            guard fallbackLineIDs.contains(observation.lineID),
                  !protectedLineIDs.contains(observation.lineID) else { return nil }
            return RailTrainObservation(
                train: observation.train,
                lineID: observation.lineID,
                variantID: observation.variantID,
                direction: observation.direction,
                position: observation.position,
                observedAt: observation.observedAt,
                receivedAt: observation.receivedAt,
                nextUpdateAt: observation.nextUpdateAt,
                scheduleWindow: observation.scheduleWindow,
                freshness: observation.freshness,
                status: .scheduleEstimate
            )
        }

        let scheduleCoveredLineIDs = schedule.coveredLineIDs ?? Set(schedule.trains.map(\.lineID))
        var replacementSources = Set<String>()
        // A partial TOPIS cycle is safe to replace only when the schedule
        // snapshot explicitly covers every missed line. This prevents a stale
        // live marker and its timetable replacement from being shown together.
        if realtime.isComplete || (schedule.isComplete && scheduleCoveredLineIDs.isSuperset(of: fallbackLineIDs)) {
            replacementSources.insert(realtime.source)
        }
        if schedule.isComplete { replacementSources.insert(schedule.source) }
        // With realtime explicitly disabled, the timetable's service clock is
        // the only clock the Unity renderer may use. Keeping a placeholder
        // TOPIS `Date()` here would put a fixed diagnostic schedule outside
        // its own arrival windows and make all trains vanish.
        let generatedAt = realtimeRows.isEmpty && coveredLineIDs.isEmpty
            ? schedule.generatedAt
            : max(realtime.generatedAt, schedule.generatedAt)
        return RailTrainFeedSnapshot(
            source: source,
            generatedAt: generatedAt,
            isComplete: false,
            trains: (realtimeRows + estimates).sorted { $0.train < $1.train },
            coveredLineIDs: coveredLineIDs,
            replacementSources: replacementSources.isEmpty ? nil : replacementSources
        )
    }
}

// MARK: - Seoul TOPIS realtime adapter

/// The Seoul API key is a user credential. It is deliberately never read from
/// the bundle, UserDefaults, or a tracked build setting. A generic-password
/// item keeps the value on the device and survives app updates without making
/// it part of a source archive or an analytics payload.
final class RailRealtimeKeyStore {
    static let shared = RailRealtimeKeyStore()

    private let service = "com.taption.train.realtime"
    private let account = "seoul-topis"

    func read() -> String? {
        var query = baseQuery()
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return nil
        }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    func save(_ value: String) throws {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 16 else { throw RailRealtimeKeyStoreError.invalidKey }
        let data = Data(trimmed.utf8)

        let status = SecItemUpdate(
            baseQuery() as CFDictionary,
            [kSecValueData as String: data] as CFDictionary
        )
        if status == errSecItemNotFound {
            var item = baseQuery()
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            let addStatus = SecItemAdd(item as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw RailRealtimeKeyStoreError.keychain(addStatus)
            }
        } else if status != errSecSuccess {
            throw RailRealtimeKeyStoreError.keychain(status)
        }
        NotificationCenter.default.post(name: .railRealtimeCredentialChanged, object: nil)
    }

    func delete() throws {
        let status = SecItemDelete(baseQuery() as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw RailRealtimeKeyStoreError.keychain(status)
        }
        NotificationCenter.default.post(name: .railRealtimeCredentialChanged, object: nil)
    }

    private func baseQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
}

enum RailRealtimeKeyStoreError: Error, Equatable {
    case invalidKey
    case keychain(OSStatus)
}

enum SeoulSubwayRealtimeFeedError: Error, Equatable {
    case notConfigured
    case invalidResponse
    case provider(code: String, message: String)
    case noSuccessfulLine
}

/// Seoul's open API requires one request per subway name. These are the
/// services covered by the published realtime-position endpoint; local-only
/// lines remain visibly unavailable instead of being fabricated.
enum SeoulSubwayRealtimeCatalog {
    static let lineToAPIName: [String: String] = [
        "1호선": "1호선",
        "2호선": "2호선",
        "3호선": "3호선",
        "4호선": "4호선",
        "5호선": "5호선",
        "6호선": "6호선",
        "7호선": "7호선",
        "8호선": "8호선",
        "9호선": "9호선",
        "경의중앙": "경의중앙선",
        "수인분당선": "수인분당선",
        "신분당선": "신분당선",
        "경춘선": "경춘선",
        "공항철도": "공항철도",
        "우이신설선": "우이신설선",
        "GTX-A": "GTX-A"
    ]

    static let supportedLineIDs = Array(lineToAPIName.keys).sorted()

    static func normalized(_ value: String) -> String {
        value
            .replacingOccurrences(of: "역", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "·", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: "_", with: "")
            .lowercased()
    }

    static func direction(_ raw: String?) -> RailTrainDirection {
        switch (raw ?? "").trimmingCharacters(in: .whitespacesAndNewlines) {
        case "상행", "내선": return .up
        case "하행", "외선": return .down
        default: return .unknown
        }
    }
}

/// A parser kept independent from URLSession so provider fixtures can be
/// tested without a network request or an API credential.
enum SeoulSubwayRealtimePayloadDecoder {
    static func decode(
        _ data: Data,
        lineID: String,
        apiLineName: String,
        receivedAt: Date,
        stationID: (String, String) -> String?,
        adjacentStations: ((String, RailTrainDirection) -> (previous: String?, next: String?))? = nil
    ) throws -> [RailTrainObservation] {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw SeoulSubwayRealtimeFeedError.invalidResponse
        }

        let listRows = object["realtimePositionList"] as? [[String: Any]]
        var payload = (object["realtimePosition"] as? [String: Any]) ?? object
        if let listRows {
            payload["row"] = listRows
        }
        let result = (payload["RESULT"] as? [String: Any]) ?? (object["errorMessage"] as? [String: Any])
        let code = (result?["CODE"] as? String) ?? (result?["code"] as? String)
        let message = (result?["MESSAGE"] as? String) ?? (result?["message"] as? String) ?? ""
        if let code, code != "INFO-000", code != "INFO-200" {
            throw SeoulSubwayRealtimeFeedError.provider(code: code, message: message)
        }
        if object["status"] as? Int == 500 || code == "INFO-200" {
            return []
        }

        guard let rows = payload["row"] as? [[String: Any]] else {
            return []
        }

        let parsed = rows.compactMap { row -> RailTrainObservation? in
            guard let trainNo = string(row["trainNo"]), !trainNo.isEmpty,
                  let stationName = string(row["statnNm"]), !stationName.isEmpty,
                  let resolvedStationID = stationID(lineID, stationName) else {
                return nil
            }
            let observedAt = parseDate(string(row["lastRecptnDt"]) ?? string(row["recptnDt"])) ?? receivedAt
            // TOPIS reports the station at which the train was last observed.
            // It does not provide an adjacent station field (`statnTnm` is
            // the terminal), so the pair is resolved from our verified route
            // ordering and the direction/status values below.
            let trainStatus = string(row["trainSttus"])
            let operation = trainStatus.flatMap { status -> (previous: String?, next: String?, progress: Double?)? in
                guard let endpoints = adjacentStations?(resolvedStationID, SeoulSubwayRealtimeCatalog.direction(string(row["updnLine"]))) else { return nil }
                switch status {
                // 0=진입, 1=도착, 2=출발, 3=전역출발.
                case "0": return (endpoints.previous, resolvedStationID, 0.82)
                case "1": return (endpoints.previous, resolvedStationID, 1)
                case "2": return (resolvedStationID, endpoints.next, 0.04)
                case "3": return (resolvedStationID, endpoints.next, 0.20)
                default: return nil
                }
            }
            let value = "\(apiLineName)::\(trainNo)"
            return RailTrainObservation(
                train: RailTrainID(source: "TOPIS", value: value),
                lineID: lineID,
                direction: SeoulSubwayRealtimeCatalog.direction(string(row["updnLine"])),
                position: RailTrainPosition(
                    stationID: resolvedStationID,
                    previousStationID: operation?.previous,
                    nextStationID: operation?.next,
                    segmentProgress: operation?.progress
                ),
                observedAt: observedAt,
                receivedAt: receivedAt,
                nextUpdateAt: observedAt.addingTimeInterval(30),
                freshness: .unknown,
                status: .realTime
            ).refreshed(at: receivedAt, policy: .default)
        }

        var seen = Set<RailTrainID>()
        return parsed.filter { seen.insert($0.train).inserted }
    }

    private static func string(_ value: Any?) -> String? {
        if let value = value as? String { return value.trimmingCharacters(in: .whitespacesAndNewlines) }
        if let value = value as? NSNumber { return value.stringValue }
        return nil
    }

    /// `DateFormatter` construction is far more expensive than parsing, and a
    /// busy response carries one timestamp per train. The formatter set is
    /// built once and guarded because a provider poll and a fixture test can
    /// decode on different queues.
    private static let formatterLock = NSLock()
    private static let koreanFormatters: [DateFormatter] = {
        ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd HH:mm", "yyyyMMddHHmmss"].map { format in
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "ko_KR")
            formatter.calendar = Calendar(identifier: .gregorian)
            formatter.timeZone = TimeZone(identifier: "Asia/Seoul")
            formatter.dateFormat = format
            return formatter
        }
    }()

    private static func parseDate(_ value: String?) -> Date? {
        guard let value, !value.isEmpty else { return nil }

        formatterLock.lock()
        for formatter in koreanFormatters {
            if let date = formatter.date(from: value) {
                formatterLock.unlock()
                return date
            }
        }
        formatterLock.unlock()

        // Provider payloads occasionally carry a full ISO-8601 instant instead
        // of the documented Korean timestamp.
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: value) { return date }
        iso.formatOptions = [.withInternetDateTime]
        return iso.date(from: value)
    }
}

final class SeoulSubwayRealtimeFeedClient: RailRealtimeFeedClient {
    static let endpoint = "http://swopenAPI.seoul.go.kr/api/subway"

    private let keyStore: RailRealtimeKeyStore
    private let session: URLSession
    private let lines: [(id: String, apiName: String)]
    private let stationLookup: [String: String]
    private let orderedStationIDs: [String: [String]]

    init(
        dataset: RailDataset,
        keyStore: RailRealtimeKeyStore = .shared,
        session: URLSession = .shared
    ) {
        self.keyStore = keyStore
        self.session = session
        self.lines = SeoulSubwayRealtimeCatalog.supportedLineIDs.compactMap { lineID in
            guard let apiName = SeoulSubwayRealtimeCatalog.lineToAPIName[lineID],
                  dataset.lines.contains(where: { $0.id == lineID }) else { return nil }
            return (lineID, apiName)
        }

        var lookup: [String: String] = [:]
        for station in dataset.stations {
            let key = "\(station.line)|\(SeoulSubwayRealtimeCatalog.normalized(station.name))"
            lookup[key] = station.id
        }
        self.stationLookup = lookup
        self.orderedStationIDs = Dictionary(uniqueKeysWithValues: dataset.lines.map { line in
            let lookupForLine = dataset.stations.filter { $0.line == line.id }
            let labels = dataset.routeLabels[line.id] ?? []
            var byName: [String: String] = [:]
            for station in lookupForLine {
                let key = SeoulSubwayRealtimeCatalog.normalized(station.name)
                if byName[key] == nil { byName[key] = station.id }
            }
            let ordered = labels.compactMap { byName[SeoulSubwayRealtimeCatalog.normalized($0)] }
            return (line.id, ordered.isEmpty ? lookupForLine.map(\.id) : ordered)
        })
    }

    func fetchSnapshot() async throws -> RailTrainFeedSnapshot {
        guard let key = keyStore.read() else { throw SeoulSubwayRealtimeFeedError.notConfigured }
        guard !lines.isEmpty else { throw SeoulSubwayRealtimeFeedError.noSuccessfulLine }

        let receivedAt = Date()
        var observations: [RailTrainObservation] = []
        var successfulLineIDs = Set<String>()
        var successfulLines = 0
        var lastError: Error?

        for line in lines {
            do {
                let data = try await fetchLine(apiKey: key, apiLineName: line.apiName)
                let parsed = try SeoulSubwayRealtimePayloadDecoder.decode(
                    data,
                    lineID: line.id,
                    apiLineName: line.apiName,
                    receivedAt: receivedAt
                ) { [stationLookup] lineID, name in
                    stationLookup["\(lineID)|\(SeoulSubwayRealtimeCatalog.normalized(name))"]
                } adjacentStations: { [orderedStationIDs] stationID, direction in
                    guard let stations = orderedStationIDs[line.id],
                          let index = stations.firstIndex(of: stationID),
                          stations.count > 1 else { return (nil, nil) }
                    let forward = direction == .down || direction == .counterclockwise
                    let wraps = line.id == "2호선"
                    func station(at candidate: Int) -> String? {
                        if wraps {
                            let wrapped = (candidate % stations.count + stations.count) % stations.count
                            return stations[wrapped]
                        }
                        return stations.indices.contains(candidate) ? stations[candidate] : nil
                    }
                    let previous = station(at: forward ? index - 1 : index + 1)
                    let next = station(at: forward ? index + 1 : index - 1)
                    return (previous, next)
                }
                observations.append(contentsOf: parsed)
                successfulLineIDs.insert(line.id)
                successfulLines += 1
            } catch {
                lastError = error
            }
        }

        guard successfulLines > 0 else {
            throw lastError ?? SeoulSubwayRealtimeFeedError.noSuccessfulLine
        }
        return RailTrainFeedSnapshot(
            source: "TOPIS",
            generatedAt: receivedAt,
            isComplete: successfulLines == lines.count,
            trains: observations.sorted { $0.train < $1.train },
            coveredLineIDs: successfulLineIDs
        )
    }

    private func fetchLine(apiKey: String, apiLineName: String) async throws -> Data {
        guard let encodedLine = apiLineName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed),
              let url = URL(string: "\(Self.endpoint)/\(apiKey)/json/realtimePosition/1/1000/\(encodedLine)") else {
            throw SeoulSubwayRealtimeFeedError.invalidResponse
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 20
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw SeoulSubwayRealtimeFeedError.invalidResponse
        }
        return data
    }
}

extension RailRealtimePollingPolicy {
    /// The public key page limits ordinary keys to 1,000 calls/day. Sixteen
    /// supported line requests therefore use a conservative 30-minute cadence
    /// (768 calls/day), leaving room for retries and manual refreshes.
    static let seoulOfficialKey = Self(
        foregroundInterval: 1_800,
        backgroundInterval: 3_600,
        staleAfter: 3_900,
        unavailableAfter: 7_200
    )
}

@MainActor
final class RailRealtimePollingController {
    private let model: RailFeatureModel
    private let client: RailRealtimeFeedClient
    private let scheduleClient: RailScheduleEstimateFeedClient
    private let policy: RailRealtimePollingPolicy
    /// Timetable playback is deliberately independent from live polling.
    /// This release keeps network realtime disabled while the complete
    /// operator timetable bundle is being verified; the switch remains an
    /// explicit constructor dependency for a later, audited re-enable.
    private let realtimeEnabled: Bool
    private let scheduleRefreshInterval: TimeInterval
    private var realtimeTask: Task<Void, Never>?
    private var scheduleTask: Task<Void, Never>?
    private var lastRealtimeSnapshot: RailTrainFeedSnapshot?
    /// Separates an in-flight first TOPIS request from a provider failure.
    /// While the first request is pending we avoid briefly replacing a
    /// supported live line with an estimate; once it completes or fails, every
    /// uncovered line is eligible for the timetable fallback.
    private var hasCompletedRealtimeFetch = false
    private var generation = 0

    init(
        model: RailFeatureModel,
        client: RailRealtimeFeedClient? = nil,
        scheduleClient: RailScheduleEstimateFeedClient? = nil,
        policy: RailRealtimePollingPolicy = .seoulOfficialKey,
        realtimeEnabled: Bool = false,
        scheduleRefreshInterval: TimeInterval = 2
    ) {
        self.model = model
        self.client = client ?? SeoulSubwayRealtimeFeedClient(dataset: model.dataset)
        self.scheduleClient = scheduleClient ?? BundledRailScheduleEstimateFeedClient(
            dataset: model.dataset,
            timetableCatalog: model.timetableCatalog,
            // Projection follows the shared playback clock, so the watch
            // screen's speed and pause controls move the timetable markers
            // without the estimator knowing anything about the transport.
            now: { RailPlaybackClock.shared.now() }
        )
        self.policy = policy
        self.realtimeEnabled = realtimeEnabled
        // Unity keeps moving inside the immutable arrival/departure window.
        // A small boundary refresh only advances to the next scheduled hop;
        // it never drives the animation frame rate.
        self.scheduleRefreshInterval = max(1, scheduleRefreshInterval)
    }

    func start() {
        guard realtimeTask == nil, scheduleTask == nil else { return }
        generation &+= 1
        let currentGeneration = generation

        // Schedule rows remain orange `시간표 운행` rows rather than being
        // promoted to realtime. This launch intentionally makes no network
        // realtime request.
        scheduleTask = Task { [weak self] in
            await self?.runSchedule(generation: currentGeneration)
        }

        guard realtimeEnabled, hasRealtimeCredentials else {
            hasCompletedRealtimeFetch = true
            model.setRealtimeFeedState(.notConfigured)
            return
        }
        realtimeTask = Task { [weak self] in
            await self?.runRealtime(generation: currentGeneration)
        }
    }

    func stop() {
        generation &+= 1
        realtimeTask?.cancel()
        scheduleTask?.cancel()
        realtimeTask = nil
        scheduleTask = nil
    }

    private var hasRealtimeCredentials: Bool {
        !(client is SeoulSubwayRealtimeFeedClient) || RailRealtimeKeyStore.shared.read() != nil
    }

    private func runRealtime(generation currentGeneration: Int) async {
        defer {
            if generation == currentGeneration {
                realtimeTask = nil
            }
        }
        while !Task.isCancelled {
            model.setRealtimeFeedState(.connecting)
            do {
                let snapshot = try await client.fetchSnapshot()
                guard !Task.isCancelled, generation == currentGeneration else { return }
                hasCompletedRealtimeFetch = true
                lastRealtimeSnapshot = snapshot
                await refreshHybridSnapshot(generation: currentGeneration)
            } catch is CancellationError {
                return
            } catch SeoulSubwayRealtimeFeedError.notConfigured {
                hasCompletedRealtimeFetch = true
                model.setRealtimeFeedState(.notConfigured)
                await refreshHybridSnapshot(generation: currentGeneration)
            } catch {
                hasCompletedRealtimeFetch = true
                model.setRealtimeFeedState(model.realtimeSnapshot == nil ? .unavailable : .stale)
                // A provider error must not leave its supported lines blank:
                // use clearly labelled timetable estimates until a later poll
                // succeeds, while retaining no invented off-route coordinates.
                await refreshHybridSnapshot(generation: currentGeneration)
            }

            do {
                try await Task.sleep(for: .seconds(policy.foregroundInterval))
            } catch {
                return
            }
        }
    }

    private func runSchedule(generation currentGeneration: Int) async {
        defer {
            if generation == currentGeneration {
                scheduleTask = nil
            }
        }
        while !Task.isCancelled {
            // A frozen watch session cannot change its snapshot, so the
            // refresh is skipped rather than re-deriving thousands of identical
            // observations. The loop still wakes so unpausing is picked up
            // within one interval.
            if !RailPlaybackClock.shared.isPaused {
                await refreshHybridSnapshot(generation: currentGeneration)
            }
            do {
                try await Task.sleep(for: .seconds(scheduleRefreshInterval))
            } catch {
                return
            }
        }
    }

    private func refreshHybridSnapshot(generation currentGeneration: Int) async {
        guard !Task.isCancelled, generation == currentGeneration else { return }
        let generatedAt = Date()
        let realtime = lastRealtimeSnapshot ?? RailTrainFeedSnapshot(
            source: "TOPIS",
            generatedAt: generatedAt,
            isComplete: false,
            trains: [],
            coveredLineIDs: []
        )
        let allLineIDs = Set(model.dataset.lines.map(\.id))
        let coveredLineIDs = realtime.coveredLineIDs ?? Set(realtime.trains.map(\.lineID))
        let fallbackLineIDs: Set<String>
        if realtimeEnabled,
           lastRealtimeSnapshot == nil,
           hasRealtimeCredentials,
           !hasCompletedRealtimeFetch {
            // Avoid briefly presenting a timetable estimate for a line that is
            // about to receive TOPIS data during the initial network request.
            fallbackLineIDs = allLineIDs.subtracting(Set(SeoulSubwayRealtimeCatalog.supportedLineIDs))
        } else {
            fallbackLineIDs = allLineIDs.subtracting(coveredLineIDs)
        }

        do {
            let schedule = try await scheduleClient.fetchScheduleSnapshot(for: fallbackLineIDs)
            guard !Task.isCancelled, generation == currentGeneration else { return }
            let hybrid = RailHybridSnapshotComposer.compose(
                realtime: realtime,
                schedule: schedule,
                allLineIDs: allLineIDs
            )
            model.applyRealtimeSnapshot(
                hybrid,
                // Use the same service instant as the timetable windows. This
                // keeps a fixed diagnostic epoch fresh during device tests and
                // avoids marking an otherwise valid timetable marker stale.
                receivedAt: hybrid.generatedAt,
                freshnessPolicy: .init(freshFor: policy.staleAfter, staleAfter: policy.unavailableAfter)
            )
            if !hasRealtimeCredentials {
                model.setRealtimeFeedState(.notConfigured)
            }
        } catch {
            // Keep the last valid realtime snapshot on screen if schedule
            // projection fails. Do not manufacture positions off the line.
            if realtime.trains.isEmpty {
                model.setRealtimeFeedState(.unavailable)
            }
        }
    }

    deinit {
        realtimeTask?.cancel()
        scheduleTask?.cancel()
    }
}
