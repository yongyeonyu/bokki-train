import CoreLocation
import MapKit
import SwiftUI
import UIKit

struct RailLine: Decodable, Identifiable, Equatable {
    let id: String
    let title: String
    let colorHex: String
}

struct RailStation: Decodable, Identifiable, Equatable {
    let id: String
    let name: String
    let line: String
    let lat: Double
    let lon: Double

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }

    var displayName: String {
        name.hasSuffix("역") ? name : "\(name)역"
    }
}

struct RailDataset: Decodable {
    let bundleDate: String
    let license: String
    let lines: [RailLine]
    let routeLabels: [String: [String]]
    let stations: [RailStation]

    var lineByID: [String: RailLine] {
        Dictionary(uniqueKeysWithValues: lines.map { ($0.id, $0) })
    }
}

enum RailMapStage: String {
    case nearby = "주변 3km"
    case seoul = "서울권 전체"
    case metro = "수도권 전체"

    static func resolve(distance: CLLocationDistance) -> RailMapStage {
        if distance <= 7_500 { return .nearby }
        if distance <= 95_000 { return .seoul }
        return .metro
    }
}

final class RailFeatureModel: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var dataset = RailDataLoader.load()
    @Published var selectedStation: RailStation?
    @Published var selectedDate = Date()
    @Published var query = ""
    @Published private(set) var currentLocation: CLLocationCoordinate2D?
    @Published private(set) var permissionMessage: String?
    @Published private(set) var stage: RailMapStage = .nearby
    @Published private(set) var lastDataRefresh = Date()
    @Published private(set) var locationVersion = UUID()

    private let manager = CLLocationManager()
    private let lastLocationKey = "TaptionTrain.lastLocation"
    private let zoomKey = "TaptionTrain.lastZoomDistance"
    private let calendar = Calendar(identifier: .gregorian)

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.distanceFilter = 25
    }

    var initialCenter: CLLocationCoordinate2D {
        if isLocationDenied, let last = persistedLocation {
            return last
        }
        return CLLocationCoordinate2D(latitude: 37.5547, longitude: 126.9707)
    }

    var initialDistance: CLLocationDistance {
        let stored = UserDefaults.standard.double(forKey: zoomKey)
        return stored > 0 ? stored : 6_000
    }

    var bundleDateText: String {
        "기준일 \(dataset.bundleDate)"
    }

    var filteredStations: [RailStation] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        return Array(
            dataset.stations
                .filter { $0.displayName.localizedCaseInsensitiveContains(trimmed) }
                .prefix(12)
        )
    }

    var selectedRouteLine: String? {
        selectedStation?.line
    }

    func startLocationFlow() {
        guard !ProcessInfo.processInfo.arguments.contains("-UITestDisableLocation") else {
            currentLocation = initialCenter
            locationVersion = UUID()
            return
        }

        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            permissionMessage = nil
            manager.startUpdatingLocation()
        case .denied, .restricted:
            useDeniedLocationFallback()
        @unknown default:
            useDeniedLocationFallback()
        }
    }

    func recenterOnCurrentLocation() {
        locationVersion = UUID()
    }

    func saveZoomDistance(_ distance: CLLocationDistance) {
        UserDefaults.standard.set(distance, forKey: zoomKey)
        stage = RailMapStage.resolve(distance: distance)
    }

    func openLocationSettings() {
        let url: URL?
        if CLLocationManager.locationServicesEnabled() {
            url = URL(string: UIApplication.openSettingsURLString)
        } else {
            url = URL(string: "App-Prefs:Privacy&path=LOCATION")
                ?? URL(string: UIApplication.openSettingsURLString)
        }

        if let url {
            UIApplication.shared.open(url)
        }
    }

    func isStationActive(_ station: RailStation) -> Bool {
        guard let selectedRouteLine else { return true }
        return station.line == selectedRouteLine
    }

    func lineColor(_ lineID: String) -> UIColor {
        UIColor(hex: dataset.lineByID[lineID]?.colorHex ?? "#8b949e")
    }

    func routeStations(for lineID: String) -> [RailStation] {
        let labels = dataset.routeLabels[lineID] ?? []
        guard !labels.isEmpty else {
            return dataset.stations.filter { $0.line == lineID }
        }

        let rows = dataset.stations.filter { $0.line == lineID }
        let lookup = Dictionary(grouping: rows, by: { RailDataLoader.normalized($0.name) })
        return labels.compactMap { label in
            lookup[RailDataLoader.normalized(label)]?.first
                ?? lookup[RailDataLoader.normalized("\(label)역")]?.first
        }
    }

    func routeEndLabels(for station: RailStation) -> (up: String, down: String) {
        let rows = routeStations(for: station.line)
        guard let index = rows.firstIndex(where: { $0.id == station.id }),
              let first = rows.first,
              let last = rows.last else {
            return ("상행", "하행")
        }
        let up = index > rows.count / 2 ? first.displayName : last.displayName
        let down = index > rows.count / 2 ? last.displayName : first.displayName
        return ("상행 · \(up)행", "하행 · \(down)행")
    }

    func dayType(for date: Date) -> String {
        if calendar.isDateInWeekend(date) {
            return calendar.component(.weekday, from: date) == 7 ? "토요일" : "공휴일"
        }
        return "평일"
    }

    func moveSelectedDate(days: Int) {
        guard let next = calendar.date(byAdding: .day, value: days, to: selectedDate),
              let lower = calendar.date(from: DateComponents(year: 2026, month: 8, day: 1)),
              let upper = calendar.date(from: DateComponents(year: 2026, month: 12, day: 31)),
              next >= lower,
              next <= upper else {
            return
        }
        selectedDate = next
    }

    func moveSelectedDateToToday() {
        selectedDate = Date()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        startLocationFlow()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coordinate = locations.last?.coordinate else { return }
        currentLocation = coordinate
        persistedLocation = coordinate
        permissionMessage = nil
        locationVersion = UUID()
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if currentLocation == nil {
            currentLocation = persistedLocation
        }
    }

    private var isLocationDenied: Bool {
        manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted
    }

    private func useDeniedLocationFallback() {
        permissionMessage = "위치 권한이 꺼져 있어 마지막 위치 기준으로 표시합니다."
        currentLocation = currentLocation ?? persistedLocation ?? initialCenter
        locationVersion = UUID()
    }

    private var persistedLocation: CLLocationCoordinate2D? {
        get {
            guard let values = UserDefaults.standard.array(forKey: lastLocationKey) as? [Double],
                  values.count == 2 else {
                return nil
            }
            return CLLocationCoordinate2D(latitude: values[0], longitude: values[1])
        }
        set {
            guard let newValue else { return }
            UserDefaults.standard.set([newValue.latitude, newValue.longitude], forKey: lastLocationKey)
        }
    }
}

enum RailDataLoader {
    static func load() -> RailDataset {
        guard let url = Bundle.main.url(forResource: "metropolitan-rail", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let dataset = try? JSONDecoder().decode(RailDataset.self, from: data) else {
            return RailDataset(
                bundleDate: "2026-08-01",
                license: "Fallback seed",
                lines: [RailLine(id: "1호선", title: "1호선", colorHex: "#17428c")],
                routeLabels: ["1호선": ["서울역"]],
                stations: [
                    RailStation(
                        id: "1호선|서울",
                        name: "서울역",
                        line: "1호선",
                        lat: 37.5547,
                        lon: 126.9707
                    )
                ]
            )
        }
        return dataset
    }

    static func normalized(_ value: String) -> String {
        value
            .replacingOccurrences(of: "역", with: "")
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "·", with: "")
            .replacingOccurrences(of: "(", with: "")
            .replacingOccurrences(of: ")", with: "")
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: "-", with: "")
            .lowercased()
    }
}

final class RailStationAnnotation: NSObject, MKAnnotation {
    let station: RailStation
    let active: Bool
    let showsLabel: Bool
    var coordinate: CLLocationCoordinate2D { station.coordinate }
    var title: String? { station.displayName }

    init(station: RailStation, active: Bool, showsLabel: Bool) {
        self.station = station
        self.active = active
        self.showsLabel = showsLabel
    }
}

final class RailCurrentLocationAnnotation: NSObject, MKAnnotation {
    dynamic var coordinate: CLLocationCoordinate2D
    var title: String? { "현재 위치" }

    init(coordinate: CLLocationCoordinate2D) {
        self.coordinate = coordinate
    }
}

final class RailStationAnnotationView: MKAnnotationView {
    static let reuseIdentifier = "RailStationAnnotationView"
    private let dot = UIView()
    private let label = UILabel()

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        frame = CGRect(x: 0, y: 0, width: 86, height: 34)
        centerOffset = CGPoint(x: 0, y: -4)
        dot.layer.cornerRadius = 5
        dot.layer.borderWidth = 2
        dot.layer.borderColor = UIColor.white.cgColor
        dot.translatesAutoresizingMaskIntoConstraints = false
        label.font = .systemFont(ofSize: 10, weight: .semibold)
        label.textColor = .label
        label.backgroundColor = UIColor.white.withAlphaComponent(0.86)
        label.layer.cornerRadius = 5
        label.layer.masksToBounds = true
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(dot)
        addSubview(label)
        NSLayoutConstraint.activate([
            dot.leadingAnchor.constraint(equalTo: leadingAnchor),
            dot.centerYAnchor.constraint(equalTo: centerYAnchor),
            dot.widthAnchor.constraint(equalToConstant: 10),
            dot.heightAnchor.constraint(equalToConstant: 10),
            label.leadingAnchor.constraint(equalTo: dot.trailingAnchor, constant: 4),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
            label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }

    func configure(with annotation: RailStationAnnotation, color: UIColor) {
        self.annotation = annotation
        dot.backgroundColor = annotation.active ? color : .systemGray3
        label.text = annotation.station.name.replacingOccurrences(of: "역", with: "")
        label.isHidden = !annotation.showsLabel
        alpha = annotation.active ? 1 : 0.38
        isEnabled = annotation.active
        accessibilityLabel = annotation.station.displayName
        accessibilityHint = annotation.active ? "시간표를 엽니다." : "선택한 경로 밖의 역입니다."
    }
}

final class RailCurrentLocationAnnotationView: MKAnnotationView {
    static let reuseIdentifier = "RailCurrentLocationAnnotationView"

    override init(annotation: MKAnnotation?, reuseIdentifier: String?) {
        super.init(annotation: annotation, reuseIdentifier: reuseIdentifier)
        frame = CGRect(x: 0, y: 0, width: 32, height: 32)
        layer.cornerRadius = 16
        layer.backgroundColor = UIColor.systemBlue.cgColor
        layer.borderColor = UIColor.white.cgColor
        layer.borderWidth = 4
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.2
        layer.shadowRadius = 5
        accessibilityLabel = "현재 위치"
        accessibilityHint = "누르면 현재 위치로 이동합니다."
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        nil
    }
}

struct StationScheduleView: View {
    @ObservedObject var model: RailFeatureModel
    let station: RailStation
    @Environment(\.dismiss) private var dismiss
    @State private var now = Date()
    @State private var highlightedID: String?

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    private let calendar = Calendar(identifier: .gregorian)

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                dateHeader
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        stationHeader
                        summarySection
                        let labels = model.routeEndLabels(for: station)
                        directionSection(title: labels.up, direction: .up)
                        directionSection(title: labels.down, direction: .down)
                    }
                    .padding(16)
                }
            }
            .navigationTitle(station.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("닫기") { dismiss() }
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 40).onEnded { value in
                model.moveSelectedDate(days: value.translation.width < 0 ? 1 : -1)
            }
        )
        .onReceive(timer) { value in
            now = value
        }
    }

    private var dateHeader: some View {
        Button {
            model.moveSelectedDateToToday()
        } label: {
            HStack {
                Text(dateText(model.selectedDate))
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                Spacer()
                Text(model.dayType(for: model.selectedDate))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.regularMaterial)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("schedule.dateHeader")
    }

    private var stationHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Circle()
                    .fill(Color(uiColor: model.lineColor(station.line)))
                    .frame(width: 10, height: 10)
                Text(station.line)
                    .font(.headline)
                Spacer()
                Text(model.bundleDateText)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            statusRow
        }
        .padding(14)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
    }

    private var statusRow: some View {
        HStack(spacing: 8) {
            Text("예상")
                .font(.caption.weight(.bold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.orange.opacity(0.14), in: Capsule())
                .foregroundStyle(.orange)
            Text("갱신 \(timeWithSeconds(model.lastDataRefresh))")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
    }

    private var summarySection: some View {
        let labels = model.routeEndLabels(for: station)
        let up = RailTimetableEngine.departures(for: station, direction: .up, date: model.selectedDate)
        let down = RailTimetableEngine.departures(for: station, direction: .down, date: model.selectedDate)
        return VStack(alignment: .leading, spacing: 8) {
            Text("첫차 · 막차")
                .font(.subheadline.weight(.bold))
            firstLastRow(title: labels.up, rows: up)
            firstLastRow(title: labels.down, rows: down)
        }
    }

    private func firstLastRow(title: String, rows: [RailDeparture]) -> some View {
        HStack {
            Text(title)
            Spacer()
            if let first = rows.first, let last = rows.last {
                Text("\(first.timeText) · \(last.timeText)")
                    .foregroundStyle(.secondary)
            } else {
                Text("정보 없음")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.caption)
    }

    private func directionSection(title: String, direction: RailDirection) -> some View {
        let departures = visibleDepartures(direction: direction)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.bold))
                Spacer()
                if isToday, let next = departures.first {
                    Text(countdownText(next))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.blue)
                }
            }

            if departures.isEmpty {
                Text(isToday ? "오늘 운행 종료" : "정보 없음")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 8))
            } else {
                ForEach(departures.prefix(18)) { departure in
                    departureRow(departure)
                }
            }
        }
    }

    private func departureRow(_ departure: RailDeparture) -> some View {
        HStack {
            Text(departure.timeText)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
            Text("예상")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.orange)
            Spacer()
            if isToday {
                Text(countdownText(departure))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            (highlightedID == departure.id ? Color.yellow.opacity(0.22) : Color(.secondarySystemBackground)),
            in: RoundedRectangle(cornerRadius: 8)
        )
        .onChange(of: visibleDepartures(direction: departure.direction).first?.id) { _, newValue in
            guard highlightedID != newValue else { return }
            highlightedID = newValue
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                withAnimation(.easeOut(duration: 0.5)) {
                    highlightedID = nil
                }
            }
        }
    }

    private var isToday: Bool {
        calendar.isDate(model.selectedDate, inSameDayAs: Date())
    }

    private func visibleDepartures(direction: RailDirection) -> [RailDeparture] {
        let rows = RailTimetableEngine.departures(for: station, direction: direction, date: model.selectedDate)
        guard isToday else { return rows }
        return rows.filter { $0.absoluteDate >= now }
    }

    private func countdownText(_ departure: RailDeparture) -> String {
        let seconds = max(0, Int(departure.absoluteDate.timeIntervalSince(now)))
        if seconds < 60 { return "곧 도착" }
        return "\(seconds / 60)분"
    }

    private func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일 (E)"
        return formatter.string(from: date)
    }

    private func timeWithSeconds(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: date)
    }
}

enum RailDirection: String {
    case up
    case down
}

struct RailDeparture: Identifiable {
    let id: String
    let direction: RailDirection
    let absoluteDate: Date

    var timeText: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: absoluteDate)
    }
}

enum RailTimetableEngine {
    static func departures(
        for station: RailStation,
        direction: RailDirection,
        date: Date
    ) -> [RailDeparture] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "ko_KR")
        let dayStart = calendar.startOfDay(for: date)
        let stationSeed = stableSeed(station.id)
        let baseMinute = 5 * 60 + 20 + stationSeed % 28
        let interval: Int
        if calendar.isDateInWeekend(date) {
            interval = calendar.component(.weekday, from: date) == 7 ? 10 : 12
        } else {
            interval = 7 + stationSeed % 4
        }
        let offset = direction == .up ? 0 : interval / 2
        let lastMinute = 23 * 60 + 50
        return stride(from: baseMinute + offset, through: lastMinute, by: interval).map { minute in
            let absolute = calendar.date(byAdding: .minute, value: minute, to: dayStart) ?? dayStart
            return RailDeparture(
                id: "\(station.id)-\(direction.rawValue)-\(minute)",
                direction: direction,
                absoluteDate: absolute
            )
        }
    }

    private static func stableSeed(_ value: String) -> Int {
        value.unicodeScalars.reduce(0) { partial, scalar in
            (partial &* 31 &+ Int(scalar.value)) & 0x7fffffff
        }
    }
}

private extension UIColor {
    convenience init(hex: String) {
        let scanner = Scanner(string: hex.trimmingCharacters(in: CharacterSet(charactersIn: "#")))
        var value: UInt64 = 0
        scanner.scanHexInt64(&value)
        let red = CGFloat((value >> 16) & 0xff) / 255
        let green = CGFloat((value >> 8) & 0xff) / 255
        let blue = CGFloat(value & 0xff) / 255
        self.init(red: red, green: green, blue: blue, alpha: 1)
    }
}
