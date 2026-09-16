import Combine
import Foundation

/// A user-built course: an ordered list of stations saved from the tour screen.
struct RailTourCourse: Identifiable, Codable, Hashable, Sendable {
    let id: String
    var title: String
    var stationIDs: [String]
    let createdAt: Date

    init(id: String = UUID().uuidString, title: String, stationIDs: [String], createdAt: Date = Date()) {
        self.id = id
        self.title = title
        self.stationIDs = stationIDs
        self.createdAt = createdAt
    }
}

/// A recorded station visit.
struct RailTourCheckIn: Codable, Hashable, Sendable {
    let stationID: String
    let visitedAt: Date
}

/// Persistence for the two things the tour screen lets a user create: visits and
/// saved courses.
///
/// Both live only on the device. The app collects no analytics and no location
/// history, so the store keeps everything in `UserDefaults` behind an explicit
/// delete, and exposes a single "모두 지우기" action in the UI.
@MainActor
final class RailTourStore: ObservableObject {
    @Published private(set) var checkIns: [String: RailTourCheckIn] = [:]
    @Published private(set) var courses: [RailTourCourse] = []
    @Published private(set) var lastError: String?

    private let defaults: UserDefaults
    private let checkInKey = "TaptionTrain.tour.checkIns"
    private let courseKey = "TaptionTrain.tour.courses"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // UI tests must start from a known state: UserDefaults survives an app
        // relaunch inside the simulator, so a previous run's check-in and saved
        // courses would otherwise leak into the next one.
        if ProcessInfo.processInfo.arguments.contains("-UITestResetTourData") {
            defaults.removeObject(forKey: checkInKey)
            defaults.removeObject(forKey: courseKey)
        }
        load()
    }

    // MARK: - Check-ins

    func isCheckedIn(_ stationID: String) -> Bool {
        checkIns[stationID] != nil
    }

    func toggleCheckIn(_ stationID: String, at date: Date = Date()) {
        if checkIns[stationID] != nil {
            checkIns.removeValue(forKey: stationID)
        } else {
            checkIns[stationID] = RailTourCheckIn(stationID: stationID, visitedAt: date)
        }
        persistCheckIns()
    }

    var visitedStationIDs: Set<String> { Set(checkIns.keys) }

    var recentCheckIns: [RailTourCheckIn] {
        checkIns.values.sorted { $0.visitedAt > $1.visitedAt }
    }

    // MARK: - Courses

    /// Saves a course from an ordered station list. Returns the new course, or
    /// `nil` when the list is too short to be a course or already saved.
    @discardableResult
    func saveCourse(title: String, stationIDs: [String]) -> RailTourCourse? {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty, stationIDs.count >= 2 else {
            lastError = "코스에는 이름과 역 두 곳 이상이 필요합니다."
            return nil
        }
        guard !courses.contains(where: { $0.stationIDs == stationIDs }) else {
            lastError = "이미 저장한 코스입니다."
            return nil
        }
        let course = RailTourCourse(title: trimmedTitle, stationIDs: stationIDs)
        courses.append(course)
        lastError = nil
        persistCourses()
        return course
    }

    func deleteCourse(id: String) {
        courses.removeAll { $0.id == id }
        persistCourses()
    }

    func deleteAll() {
        checkIns.removeAll()
        courses.removeAll()
        lastError = nil
        persistCheckIns()
        persistCourses()
    }

    // MARK: - Persistence

    private func load() {
        let decoder = JSONDecoder()
        if let data = defaults.data(forKey: checkInKey),
           let decoded = try? decoder.decode([RailTourCheckIn].self, from: data) {
            checkIns = Dictionary(uniqueKeysWithValues: decoded.map { ($0.stationID, $0) })
        }
        if let data = defaults.data(forKey: courseKey),
           let decoded = try? decoder.decode([RailTourCourse].self, from: data) {
            courses = decoded.sorted { $0.createdAt > $1.createdAt }
        }
    }

    private func persistCheckIns() {
        let encoder = JSONEncoder()
        let rows = checkIns.values.sorted { $0.visitedAt > $1.visitedAt }
        guard let data = try? encoder.encode(rows) else {
            lastError = "방문 기록을 저장하지 못했습니다."
            return
        }
        defaults.set(data, forKey: checkInKey)
    }

    private func persistCourses() {
        let encoder = JSONEncoder()
        let rows = courses.sorted { $0.createdAt > $1.createdAt }
        guard let data = try? encoder.encode(rows) else {
            lastError = "코스를 저장하지 못했습니다."
            return
        }
        courses = rows
        defaults.set(data, forKey: courseKey)
    }
}
