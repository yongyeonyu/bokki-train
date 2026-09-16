import Foundation

/// The service-day buckets used by operator timetable files. `holiday` is kept
/// separate from Sunday because many operators publish a distinct holiday row.
enum RailTimetableServiceDay: String, Codable, CaseIterable, Hashable, Sendable {
    case weekday
    case saturday
    case sunday
    case holiday

    static func resolve(
        date: Date,
        calendar: Calendar = Self.koreanCalendar,
        holidays: Set<Date> = []
    ) -> Self {
        let day = calendar.startOfDay(for: date)
        if holidays.contains(day) { return .holiday }
        switch calendar.component(.weekday, from: day) {
        case 7: return .saturday
        case 1: return .sunday
        default: return .weekday
        }
    }

    static var koreanCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "ko_KR")
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul") ?? .current
        return calendar
    }
}

/// The bundled KRIC workbook records a 2026-06-25 reference date and the app's schedule
/// selector is deliberately bounded to its Aug–Dec 2026 validity window.
/// Keep the public-holiday list explicit instead of silently treating a
/// weekday as a holiday timetable outside that verified range.
enum RailKoreanHolidayCalendar {
    private static let dates2026: Set<String> = [
        "2026-08-15", // 광복절
        "2026-08-17", // 광복절 대체공휴일
        "2026-09-24", "2026-09-25", "2026-09-26", // 추석 연휴
        "2026-10-03", // 개천절
        "2026-10-05", // 개천절 대체공휴일
        "2026-10-09", // 한글날
        "2026-12-25"  // 성탄절
    ]

    static var supportedYears: ClosedRange<Int> { 2026...2026 }

    static func contains(
        _ date: Date,
        calendar: Calendar = RailTimetableServiceDay.koreanCalendar
    ) -> Bool {
        guard supportedYears.contains(calendar.component(.year, from: date)) else { return false }
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        guard let year = components.year, let month = components.month, let day = components.day else { return false }
        return dates2026.contains(String(format: "%04d-%02d-%02d", year, month, day))
    }

    static func serviceDay(
        for date: Date,
        calendar: Calendar = RailTimetableServiceDay.koreanCalendar
    ) -> RailTimetableServiceDay {
        let normalized = calendar.startOfDay(for: date)
        return RailTimetableServiceDay.resolve(
            date: normalized,
            calendar: calendar,
            holidays: contains(normalized, calendar: calendar) ? [normalized] : []
        )
    }

    static func dates(
        for date: Date,
        calendar: Calendar = RailTimetableServiceDay.koreanCalendar
    ) -> Set<Date> {
        let normalized = calendar.startOfDay(for: date)
        return contains(normalized, calendar: calendar) ? [normalized] : []
    }
}

/// A single clock shared by timetable compilation, the SwiftUI schedule sheet,
/// and the Unity payload. `-RailScheduleEpoch <unix-seconds>` is test-only and
/// advances from that chosen instant; it is never a frozen timestamp.
enum RailTimetableSimulationClock {
    private static let diagnosticEpoch: TimeInterval? = {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-RailScheduleEpoch"),
              arguments.indices.contains(index + 1) else {
            return nil
        }
        return TimeInterval(arguments[index + 1])
    }()
    private static let diagnosticStartUptime = ProcessInfo.processInfo.systemUptime

    static func now() -> Date {
        guard let diagnosticEpoch else { return Date() }
        return Date(
            timeIntervalSince1970: diagnosticEpoch
                + max(0, ProcessInfo.processInfo.systemUptime - diagnosticStartUptime)
        )
    }
}

/// A clock value relative to the service day. Values such as `24:18` are
/// valid in Korean railway data and intentionally remain on the following
/// calendar date when converted to a Date.
struct RailTimetableClockTime: Codable, Comparable, Hashable, Sendable {
    /// Keep seconds because KRIC's station times include values such as
    /// `05:32:30`.  Rounding those rows to a minute makes short station hops
    /// visibly drift and can move a marker before its published departure.
    let secondsFromServiceDayStart: Int

    var minutesFromServiceDayStart: Int {
        secondsFromServiceDayStart / 60
    }

    init(minutesFromServiceDayStart: Int) {
        self.secondsFromServiceDayStart = max(0, minutesFromServiceDayStart) * 60
    }

    init(secondsFromServiceDayStart: Int) {
        self.secondsFromServiceDayStart = max(0, secondsFromServiceDayStart)
    }

    init(_ text: String) throws {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = value.split(separator: ":", omittingEmptySubsequences: false)
        guard (parts.count == 2 || parts.count == 3),
              let hour = Int(parts[0]),
              let minute = Int(parts[1]),
              let second = parts.count == 3 ? Int(parts[2]) : 0,
              hour >= 0, hour <= 47,
              minute >= 0, minute < 60,
              second >= 0, second < 60 else {
            throw RailTimetableCatalogError.invalidClockTime(text)
        }
        self.init(secondsFromServiceDayStart: hour * 60 * 60 + minute * 60 + second)
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let text = try? container.decode(String.self) {
            try self.init(text)
            return
        }
        if let minutes = try? container.decode(Int.self) {
            self.init(minutesFromServiceDayStart: minutes)
            return
        }
        throw RailTimetableCatalogError.invalidClockValue
    }

    var text: String {
        let hour = secondsFromServiceDayStart / 3_600
        let minute = (secondsFromServiceDayStart % 3_600) / 60
        let second = secondsFromServiceDayStart % 60
        return second == 0
            ? String(format: "%02d:%02d", hour, minute)
            : String(format: "%02d:%02d:%02d", hour, minute, second)
    }

    func date(on serviceDate: Date, calendar: Calendar = RailTimetableServiceDay.koreanCalendar) -> Date {
        let day = calendar.startOfDay(for: serviceDate)
        return calendar.date(byAdding: .second, value: secondsFromServiceDayStart, to: day) ?? day
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.secondsFromServiceDayStart < rhs.secondsFromServiceDayStart
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }
}

struct RailTimetableRawStopTime: Codable, Hashable, Sendable {
    let trainID: String
    let lineID: String
    let direction: RailTrainDirection
    let serviceDay: RailTimetableServiceDay
    let stationID: String
    let stationSequence: Int
    let arrival: RailTimetableClockTime
    let departure: RailTimetableClockTime

    init(
        trainID: String,
        lineID: String,
        direction: RailTrainDirection,
        serviceDay: RailTimetableServiceDay,
        stationID: String,
        stationSequence: Int,
        arrival: RailTimetableClockTime,
        departure: RailTimetableClockTime? = nil
    ) {
        self.trainID = trainID.trimmingCharacters(in: .whitespacesAndNewlines)
        self.lineID = lineID.trimmingCharacters(in: .whitespacesAndNewlines)
        self.direction = direction
        self.serviceDay = serviceDay
        self.stationID = stationID.trimmingCharacters(in: .whitespacesAndNewlines)
        self.stationSequence = stationSequence
        self.arrival = arrival
        self.departure = departure ?? arrival
    }

    private enum CodingKeys: String, CodingKey {
        case trainID, trainId, trainNo, trainNumber
        case lineID, lineId, line
        case direction, serviceDay, dayType, day
        case stationID, stationId, station
        case stationSequence, sequence, order
        case arrival, arrivalTime, arrive
        case departure, departureTime, depart
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        func string(_ keys: CodingKeys...) -> String? {
            for key in keys where container.contains(key) {
                if let value = try? container.decode(String.self, forKey: key) { return value }
            }
            return nil
        }
        guard let trainID = string(.trainID, .trainId, .trainNo, .trainNumber),
              let lineID = string(.lineID, .lineId, .line),
              let stationID = string(.stationID, .stationId, .station),
              let directionText = string(.direction),
              let direction = Self.direction(from: directionText),
              let dayText = string(.serviceDay, .dayType, .day),
              let serviceDay = Self.serviceDay(from: dayText),
              let arrivalText = string(.arrival, .arrivalTime, .arrive),
              let arrival = try? RailTimetableClockTime(arrivalText) else {
            throw RailTimetableCatalogError.invalidRawStopTime
        }
        let departureText = string(.departure, .departureTime, .depart)
        let departure = try departureText.map(RailTimetableClockTime.init) ?? arrival
        let sequence = (try? container.decode(Int.self, forKey: .stationSequence))
            ?? (try? container.decode(Int.self, forKey: .sequence))
            ?? (try? container.decode(Int.self, forKey: .order))
            ?? 0
        self.init(
            trainID: trainID, lineID: lineID, direction: direction,
            serviceDay: serviceDay, stationID: stationID,
            stationSequence: sequence, arrival: arrival, departure: departure
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(trainID, forKey: .trainID)
        try container.encode(lineID, forKey: .lineID)
        try container.encode(direction.rawValue, forKey: .direction)
        try container.encode(serviceDay.rawValue, forKey: .serviceDay)
        try container.encode(stationID, forKey: .stationID)
        try container.encode(stationSequence, forKey: .stationSequence)
        try container.encode(arrival, forKey: .arrival)
        try container.encode(departure, forKey: .departure)
    }

    private static func direction(from text: String) -> RailTrainDirection? {
        switch text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "up", "상행", "inbound": return .up
        case "down", "하행", "outbound": return .down
        case "clockwise", "cw", "내선": return .clockwise
        case "counterclockwise", "ccw", "외선": return .counterclockwise
        default: return nil
        }
    }

    private static func serviceDay(from text: String) -> RailTimetableServiceDay? {
        switch text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "weekday", "weekdays", "평일": return .weekday
        case "8": return .weekday // KRIC dayCd
        case "saturday", "토요일", "sat", "7": return .saturday
        case "sunday", "일요일", "sun": return .sunday
        case "holiday", "holidays", "공휴일", "9": return .holiday
        default: return nil
        }
    }
}

struct RailTimetableRawCatalog: Codable, Sendable {
    let schema: String?
    let source: String?
    let generatedAt: Date?
    let rows: [RailTimetableRawStopTime]

    init(schema: String? = nil, source: String? = nil, generatedAt: Date? = nil, rows: [RailTimetableRawStopTime]) {
        self.schema = schema
        self.source = source
        self.generatedAt = generatedAt
        self.rows = rows
    }

    private enum CodingKeys: String, CodingKey { case schema, source, generatedAt, rows, stopTimes, timetable }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schema = try container.decodeIfPresent(String.self, forKey: .schema)
        source = try container.decodeIfPresent(String.self, forKey: .source)
        generatedAt = try container.decodeIfPresent(Date.self, forKey: .generatedAt)
        rows = try container.decodeIfPresent([RailTimetableRawStopTime].self, forKey: .rows)
            ?? container.decodeIfPresent([RailTimetableRawStopTime].self, forKey: .stopTimes)
            ?? container.decodeIfPresent([RailTimetableRawStopTime].self, forKey: .timetable)
            ?? []
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(schema, forKey: .schema)
        try container.encodeIfPresent(source, forKey: .source)
        try container.encodeIfPresent(generatedAt, forKey: .generatedAt)
        try container.encode(rows, forKey: .rows)
    }
}

struct RailTimetableCatalogStop: Codable, Hashable, Sendable {
    let stationID: String
    let stationSequence: Int
    let arrival: RailTimetableClockTime
    let departure: RailTimetableClockTime
}

struct RailTimetableCatalogJourney: Codable, Hashable, Sendable {
    let trainID: String
    let lineID: String
    let direction: RailTrainDirection
    let serviceDay: RailTimetableServiceDay
    let stops: [RailTimetableCatalogStop]

    func scheduledJourney(on date: Date, calendar: Calendar = RailTimetableServiceDay.koreanCalendar) -> RailScheduledTrainEstimator.TimetableJourney {
        RailScheduledTrainEstimator.TimetableJourney(
            trainID: trainID,
            lineID: lineID,
            direction: direction,
            stops: stops.map {
                .init(
                    stationID: $0.stationID,
                    arrivalAt: $0.arrival.date(on: date, calendar: calendar),
                    departureAt: $0.departure.date(on: date, calendar: calendar)
                )
            }
        )
    }
}

struct RailTimetableServiceBoundary: Hashable, Sendable {
    let lineID: String
    let direction: RailTrainDirection
    let serviceDay: RailTimetableServiceDay
    let firstTrainID: String
    let firstDepartureStationID: String
    let firstDeparture: RailTimetableClockTime
    let lastTrainID: String
    let lastArrivalStationID: String
    let lastArrival: RailTimetableClockTime
}

enum RailTimetableCatalogError: Error, Equatable {
    case invalidClockTime(String)
    case invalidClockValue
    case invalidRawStopTime
    case emptyCatalog
    case invalidJourney(String)
    case invalidBinaryCatalog
}

enum RailTimetableCatalogCompiler {
    static func compile(_ raw: RailTimetableRawCatalog) throws -> RailTimetableCatalog {
        guard !raw.rows.isEmpty else { throw RailTimetableCatalogError.emptyCatalog }
        var grouped: [String: [RailTimetableRawStopTime]] = [:]
        for row in raw.rows {
            guard !row.trainID.isEmpty, !row.lineID.isEmpty, !row.stationID.isEmpty,
                  row.direction != .unknown,
                  row.departure >= row.arrival else {
                throw RailTimetableCatalogError.invalidJourney(row.trainID)
            }
            let key = "\(row.lineID)\u{001F}\(row.direction.rawValue)\u{001F}\(row.serviceDay.rawValue)\u{001F}\(row.trainID)"
            grouped[key, default: []].append(row)
        }

        let journeys = try grouped.values.map { rows -> RailTimetableCatalogJourney in
            let sorted = rows.sorted {
                if $0.stationSequence != $1.stationSequence { return $0.stationSequence < $1.stationSequence }
                return $0.arrival < $1.arrival
            }
            guard sorted.count >= 2,
                  Set(sorted.map(\.stationSequence)).count == sorted.count else {
                throw RailTimetableCatalogError.invalidJourney(sorted.first?.trainID ?? "")
            }
            for pair in zip(sorted, sorted.dropFirst()) where pair.1.arrival < pair.0.departure {
                throw RailTimetableCatalogError.invalidJourney(sorted[0].trainID)
            }
            return RailTimetableCatalogJourney(
                trainID: sorted[0].trainID,
                lineID: sorted[0].lineID,
                direction: sorted[0].direction,
                serviceDay: sorted[0].serviceDay,
                stops: sorted.map {
                    .init(stationID: $0.stationID, stationSequence: $0.stationSequence,
                         arrival: $0.arrival, departure: $0.departure)
                }
            )
        }
        .sorted {
            if $0.lineID != $1.lineID { return $0.lineID < $1.lineID }
            if $0.serviceDay.rawValue != $1.serviceDay.rawValue { return $0.serviceDay.rawValue < $1.serviceDay.rawValue }
            if $0.direction.rawValue != $1.direction.rawValue { return $0.direction.rawValue < $1.direction.rawValue }
            return $0.trainID < $1.trainID
        }
        return RailTimetableCatalog(schema: raw.schema ?? "rail-timetable.v1", source: raw.source, generatedAt: raw.generatedAt, journeys: journeys)
    }
}

struct RailTimetableCatalog: Codable, Sendable {
    let schema: String
    let source: String?
    let generatedAt: Date?
    let journeys: [RailTimetableCatalogJourney]

    init(schema: String = "rail-timetable.v1", source: String? = nil, generatedAt: Date? = nil, journeys: [RailTimetableCatalogJourney]) {
        self.schema = schema
        self.source = source
        self.generatedAt = generatedAt
        self.journeys = journeys
    }

    func journeys(
        for lineID: String,
        direction: RailTrainDirection? = nil,
        on date: Date,
        calendar: Calendar = RailTimetableServiceDay.koreanCalendar,
        holidays: Set<Date> = []
    ) -> [RailTimetableCatalogJourney] {
        let day = RailTimetableServiceDay.resolve(date: date, calendar: calendar, holidays: holidays)
        let exact = journeys.filter { $0.lineID == lineID && $0.serviceDay == day && (direction == nil || $0.direction == direction) }
        // KRIC's dayCd=9 represents Sunday and public holidays together. Some
        // files therefore contain Sunday rows only; use them on a holiday
        // when the operator did not publish a separate holiday bucket.
        if (day == .holiday || day == .sunday) && exact.isEmpty {
            let fallback: RailTimetableServiceDay = day == .holiday ? .sunday : .holiday
            return journeys.filter { $0.lineID == lineID && $0.serviceDay == fallback && (direction == nil || $0.direction == direction) }
        }
        return exact
    }

    func scheduledJourneys(
        for lineID: String,
        direction: RailTrainDirection? = nil,
        on date: Date,
        calendar: Calendar = RailTimetableServiceDay.koreanCalendar,
        holidays: Set<Date> = []
    ) -> [RailScheduledTrainEstimator.TimetableJourney] {
        journeys(for: lineID, direction: direction, on: date, calendar: calendar, holidays: holidays)
            .map { $0.scheduledJourney(on: date, calendar: calendar) }
    }

    func serviceBoundaries(
        for lineID: String,
        on date: Date,
        calendar: Calendar = RailTimetableServiceDay.koreanCalendar,
        holidays: Set<Date> = []
    ) -> [RailTimetableServiceBoundary] {
        let day = RailTimetableServiceDay.resolve(date: date, calendar: calendar, holidays: holidays)
        let rowsForDay = journeys(for: lineID, on: date, calendar: calendar, holidays: holidays)
        return Set(rowsForDay.map(\.direction))
            .sorted { $0.rawValue < $1.rawValue }
            .compactMap { direction in
                let rows = rowsForDay.filter { $0.direction == direction }
                guard let first = rows.min(by: { $0.stops[0].departure < $1.stops[0].departure }),
                      let last = rows.max(by: { $0.stops.last!.arrival < $1.stops.last!.arrival }),
                      let firstStop = first.stops.first,
                      let lastStop = last.stops.last else { return nil }
                return RailTimetableServiceBoundary(
                    lineID: lineID, direction: direction, serviceDay: rows.first?.serviceDay ?? day,
                    firstTrainID: first.trainID, firstDepartureStationID: firstStop.stationID,
                    firstDeparture: firstStop.departure, lastTrainID: last.trainID,
                    lastArrivalStationID: lastStop.stationID, lastArrival: lastStop.arrival
                )
            }
    }
}

enum RailTimetableCatalogLoader {
    static func load(data: Data, decoder: JSONDecoder = JSONDecoder()) throws -> RailTimetableCatalog {
        let raw = try decoder.decode(RailTimetableRawCatalog.self, from: data)
        return try RailTimetableCatalogCompiler.compile(raw)
    }

    static func load(resource name: String, bundle: Bundle = .main, decoder: JSONDecoder = JSONDecoder()) throws -> RailTimetableCatalog {
        guard let url = bundle.url(forResource: name, withExtension: "json") else {
            throw RailTimetableCatalogError.invalidJourney("missing-resource:\(name)")
        }
        return try load(data: Data(contentsOf: url), decoder: decoder)
    }

    /// The production KRIC bundle. Decoding is expensive — the binary holds
    /// tens of thousands of journeys — and the result is immutable, so it is
    /// decoded at most once per process.
    ///
    /// Unit-test bundles are separate from the application bundle, so the
    /// search walks the production locations first and then every loaded
    /// bundle. This exercises the exact same binary decoder on-device without
    /// changing normal app resource lookup.
    static func loadBundledCatalog(resource name: String = bundledResourceName) -> RailTimetableCatalog? {
        cacheLock.lock()
        defer { cacheLock.unlock() }
        if let cachedCatalog { return cachedCatalog }

        let candidates = [Bundle.main, Bundle(for: RailFeatureModel.self)]
            + Bundle.allBundles
            + Bundle.allFrameworks
        for bundle in candidates {
            if let catalog = try? loadBinary(resource: name, bundle: bundle) {
                cachedCatalog = catalog
                return catalog
            }
        }
        return nil
    }

    static let bundledResourceName = "metropolitan-timetable-kric-20260630"

    private static let cacheLock = NSLock()
    private static var cachedCatalog: RailTimetableCatalog?

    /// Loads the production KRIC bundle from raw bytes.  The binary string
    /// table avoids retaining a large raw JSON document and then compiling it
    /// into a second in-memory timetable at app launch.
    static func loadBinary(resource name: String, bundle: Bundle = .main) throws -> RailTimetableCatalog {
        guard let url = bundle.url(forResource: name, withExtension: "bin") else {
            throw RailTimetableCatalogError.invalidJourney("missing-resource:\(name)")
        }
        return try loadBinary(data: Data(contentsOf: url))
    }

    static func loadBinary(data: Data) throws -> RailTimetableCatalog {
        var reader = RailTimetableBinaryReader(data: data)
        guard try reader.readBytes(count: 8) == Array("TPTTBL01".utf8),
              try reader.readUInt16() == 1 else {
            throw RailTimetableCatalogError.invalidBinaryCatalog
        }
        let sourceLength = Int(try reader.readUInt16())
        let source = try reader.readString(byteCount: sourceLength)
        let stringCount = Int(try reader.readUInt32())
        guard stringCount <= 1_000_000 else { throw RailTimetableCatalogError.invalidBinaryCatalog }
        var strings: [String] = []
        strings.reserveCapacity(stringCount)
        for _ in 0..<stringCount {
            strings.append(try reader.readString(byteCount: Int(try reader.readUInt16())))
        }

        let journeyCount = Int(try reader.readUInt32())
        guard journeyCount <= 100_000 else { throw RailTimetableCatalogError.invalidBinaryCatalog }
        var journeys: [RailTimetableCatalogJourney] = []
        journeys.reserveCapacity(journeyCount)
        for _ in 0..<journeyCount {
            let trainIndex = Int(try reader.readUInt32())
            let lineIndex = Int(try reader.readUInt32())
            let directionCode = try reader.readUInt8()
            let serviceDayCode = try reader.readUInt8()
            let stopCount = Int(try reader.readUInt16())
            guard strings.indices.contains(trainIndex), strings.indices.contains(lineIndex),
                  let direction = RailTimetableBinaryReader.direction(for: directionCode),
                  let serviceDay = RailTimetableBinaryReader.serviceDay(for: serviceDayCode),
                  stopCount >= 2, stopCount <= 1_000 else {
                throw RailTimetableCatalogError.invalidBinaryCatalog
            }
            var stops: [RailTimetableCatalogStop] = []
            stops.reserveCapacity(stopCount)
            for sequence in 0..<stopCount {
                let stationIndex = Int(try reader.readUInt32())
                let arrival = Int(try reader.readUInt32())
                let departure = Int(try reader.readUInt32())
                guard strings.indices.contains(stationIndex), departure >= arrival,
                      arrival <= 47 * 60 * 60 + 59 * 60 + 59 else {
                    throw RailTimetableCatalogError.invalidBinaryCatalog
                }
                stops.append(
                    .init(
                        stationID: strings[stationIndex], stationSequence: sequence,
                        arrival: .init(secondsFromServiceDayStart: arrival),
                        departure: .init(secondsFromServiceDayStart: departure)
                    )
                )
            }
            guard zip(stops, stops.dropFirst()).allSatisfy({ $0.1.arrival >= $0.0.departure }) else {
                throw RailTimetableCatalogError.invalidBinaryCatalog
            }
            journeys.append(
                .init(
                    trainID: strings[trainIndex], lineID: strings[lineIndex], direction: direction,
                    serviceDay: serviceDay, stops: stops
                )
            )
        }
        guard reader.isAtEnd else { throw RailTimetableCatalogError.invalidBinaryCatalog }
        return .init(schema: "rail-timetable.binary.v1", source: source, journeys: journeys)
    }
}

private struct RailTimetableBinaryReader {
    private let bytes: [UInt8]
    private(set) var offset = 0

    init(data: Data) {
        bytes = Array(data)
    }

    var isAtEnd: Bool { offset == bytes.count }

    mutating func readBytes(count: Int) throws -> [UInt8] {
        guard count >= 0, offset <= bytes.count - count else {
            throw RailTimetableCatalogError.invalidBinaryCatalog
        }
        defer { offset += count }
        return Array(bytes[offset..<(offset + count)])
    }

    mutating func readUInt8() throws -> UInt8 {
        guard let value = try readBytes(count: 1).first else {
            throw RailTimetableCatalogError.invalidBinaryCatalog
        }
        return value
    }

    mutating func readUInt16() throws -> UInt16 {
        let bytes = try readBytes(count: 2)
        return UInt16(bytes[0]) | (UInt16(bytes[1]) << 8)
    }

    mutating func readUInt32() throws -> UInt32 {
        let bytes = try readBytes(count: 4)
        return UInt32(bytes[0])
            | (UInt32(bytes[1]) << 8)
            | (UInt32(bytes[2]) << 16)
            | (UInt32(bytes[3]) << 24)
    }

    mutating func readString(byteCount: Int) throws -> String {
        guard let value = String(bytes: try readBytes(count: byteCount), encoding: .utf8) else {
            throw RailTimetableCatalogError.invalidBinaryCatalog
        }
        return value
    }

    static func direction(for code: UInt8) -> RailTrainDirection? {
        switch code {
        case 0: return .up
        case 1: return .down
        case 2: return .clockwise
        case 3: return .counterclockwise
        default: return nil
        }
    }

    static func serviceDay(for code: UInt8) -> RailTimetableServiceDay? {
        switch code {
        case 0: return .weekday
        case 1: return .saturday
        case 2: return .sunday
        case 3: return .holiday
        default: return nil
        }
    }
}

enum RailTimetableRunState: Equatable, Sendable {
    case beforeStart
    case enRoute
    case atStation
    case completed
}

struct RailTimetableMappedPosition: Equatable, Sendable {
    let state: RailTimetableRunState
    let previousStationID: String
    let nextStationID: String?
    let progress: Double
    let startAt: Date
    let endAt: Date
}

/// Pure time-to-segment mapping. A caller can feed the returned station pair
/// and progress into its vector route snapper; no polling state or wall clock
/// is retained here, so a train never jumps when a snapshot is refreshed.
enum RailTimetablePositionCalculator {
    static func position(
        for journey: RailScheduledTrainEstimator.TimetableJourney,
        at date: Date
    ) -> RailTimetableMappedPosition? {
        guard let first = journey.stops.first, let last = journey.stops.last, journey.stops.count > 1 else { return nil }
        if date < first.departureAt {
            return .init(state: .beforeStart, previousStationID: first.stationID, nextStationID: journey.stops.dropFirst().first?.stationID, progress: 0, startAt: first.arrivalAt, endAt: first.departureAt)
        }
        for pair in zip(journey.stops, journey.stops.dropFirst()) {
            let from = pair.0
            let to = pair.1
            if date < from.departureAt { continue }
            if date < to.arrivalAt {
                let duration = max(0.001, to.arrivalAt.timeIntervalSince(from.departureAt))
                return .init(state: .enRoute, previousStationID: from.stationID, nextStationID: to.stationID, progress: min(1, max(0, date.timeIntervalSince(from.departureAt) / duration)), startAt: from.departureAt, endAt: to.arrivalAt)
            }
            if date <= to.departureAt {
                return .init(state: .atStation, previousStationID: to.stationID, nextStationID: to.stationID, progress: 0, startAt: to.arrivalAt, endAt: to.departureAt)
            }
        }
        return .init(state: .completed, previousStationID: last.stationID, nextStationID: nil, progress: 1, startAt: last.arrivalAt, endAt: last.departureAt)
    }
}
