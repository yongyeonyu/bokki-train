import CoreLocation
import Foundation

/// Provenance for anything the tour screen shows. Content without a source and
/// a revision date is never rendered as fact.
struct RailTourSource: Codable, Hashable, Sendable {
    let name: String
    let url: String?
    let license: String?
    let updatedAt: String

    init(name: String, url: String? = nil, license: String? = nil, updatedAt: String) {
        self.name = name
        self.url = url
        self.license = license
        self.updatedAt = updatedAt
    }
}

/// An editorial slot that may not have been sourced yet.
///
/// `value == nil` is a first-class state: the UI must say the content is not
/// available rather than showing an empty or invented description. Station name
/// origins and nearby businesses both need operator or municipal sources, and
/// this app ships none of them yet.
struct RailTourContentSlot: Hashable, Sendable {
    let value: String?
    let source: RailTourSource?

    static let unsourced = RailTourContentSlot(value: nil, source: nil)

    var isAvailable: Bool { value != nil && source != nil }
}

enum RailTourPlaceCategory: String, CaseIterable, Identifiable, Codable, Sendable {
    case food
    case cafe
    case market
    case park
    case museum
    case walk
    case view

    var id: String { rawValue }

    var title: String {
        switch self {
        case .food: return "맛집"
        case .cafe: return "카페"
        case .market: return "시장"
        case .park: return "공원"
        case .museum: return "박물관·전시"
        case .walk: return "산책"
        case .view: return "전망"
        }
    }

    var systemImage: String {
        switch self {
        case .food: return "fork.knife"
        case .cafe: return "cup.and.saucer.fill"
        case .market: return "basket.fill"
        case .park: return "tree.fill"
        case .museum: return "building.columns.fill"
        case .walk: return "figure.walk"
        case .view: return "binoculars.fill"
        }
    }
}

/// A place near a station. Sponsorship is modelled explicitly so an advertised
/// entry can never be presented as an editorial recommendation.
struct RailTourPlace: Identifiable, Codable, Hashable, Sendable {
    let id: String
    let name: String
    let category: RailTourPlaceCategory
    let summary: String
    let source: RailTourSource
    /// Published walking time from the station exit, when the source states it.
    let walkingMinutes: Int?
    let isSponsored: Bool
}

/// A themed set of stations.
///
/// Every theme states the rule that produced it, so the screen can explain why
/// a station belongs instead of asking the user to trust a curated list.
struct RailTourTheme: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let systemImage: String
    let rule: String
    let stationIDs: [String]
}

/// A station's derived tour profile. Everything here is computed from the
/// bundled dataset, so it cannot drift from what the map shows.
struct RailTourStationProfile: Sendable {
    let station: RailStation
    let lines: [RailLine]
    let neighbours: [(station: RailStation, distanceMeters: CLLocationDistance)]

    var isTransferComplex: Bool { lines.count > 1 }

    var transferSummary: String {
        lines.isEmpty
            ? "노선 정보 없음"
            : "\(lines.count)개 노선 · \(lines.map(\.title).joined(separator: ", "))"
    }
}

enum RailTourCatalog {
    /// City Hall, used as the reference point for the downtown theme.
    private static let downtownCenter = CLLocationCoordinate2D(latitude: 37.5663, longitude: 126.9773)
    private static let downtownRadius: CLLocationDistance = 2_500

    private static let seedSource = RailTourSource(
        name: "Taption Train 번들 철도 데이터",
        url: nil,
        license: "노선·역 좌표: © OpenStreetMap contributors, ODbL",
        updatedAt: "2026-08-16"
    )

    // MARK: - Themes

    private static let themeLock = NSLock()
    private static var cachedThemes: [RailTourTheme]?
    private static var cachedThemesKey: String?

    static func themes(for dataset: RailDataset) -> [RailTourTheme] {
        let key = [
            dataset.bundleDate,
            String(dataset.stations.count),
            dataset.lines.map(\.id).joined(separator: ",")
        ].joined(separator: "|")

        themeLock.lock()
        if let cachedThemes, cachedThemesKey == key {
            themeLock.unlock()
            return cachedThemes
        }
        themeLock.unlock()

        let built = buildThemes(for: dataset)
        themeLock.lock()
        cachedThemes = built
        cachedThemesKey = key
        themeLock.unlock()
        return built
    }

    private static func buildThemes(for dataset: RailDataset) -> [RailTourTheme] {
        var themes: [RailTourTheme] = []

        // 1. Transfer hubs: one station complex served by three or more lines.
        let clusterKeys = RailStationComplex.keyByStationID(for: dataset.stations)
        let clusters = Dictionary(grouping: dataset.stations) { station in
            clusterKeys[station.id]
                ?? "\(RailDataLoader.normalized(station.name))#\(station.id)"
        }
        let hubIDs = clusters
            .filter { Set($0.value.map(\.line)).count >= 3 }
            .values
            .compactMap { $0.first?.id }
            .sorted()
        themes.append(
            RailTourTheme(
                id: "hubs",
                title: "환승 거점",
                subtitle: "여러 노선이 만나는 큰 역",
                systemImage: "arrow.triangle.branch",
                rule: "같은 이름·위치에서 3개 이상 노선이 만나는 역 복합체",
                stationIDs: hubIDs
            )
        )

        // 2. Airport railroad, which has a distinct service pattern.
        themes.append(
            RailTourTheme(
                id: "airport",
                title: "공항철도",
                subtitle: "서울역에서 인천공항까지",
                systemImage: "airplane",
                rule: "공항철도 노선에 속한 역",
                stationIDs: stationIDs(onLine: "공항철도", in: dataset)
            )
        )

        // 3. The circular line, useful as a loop tour.
        themes.append(
            RailTourTheme(
                id: "loop2",
                title: "2호선 순환",
                subtitle: "도심을 한 바퀴 도는 노선",
                systemImage: "arrow.triangle.2.circlepath",
                rule: "2호선에 속한 역",
                stationIDs: stationIDs(onLine: "2호선", in: dataset)
            )
        )

        // 4. Light rail systems, which are short and walkable.
        let lightRailLineIDs = dataset.lines
            .map(\.id)
            .filter { lineID in
                lineID.contains("경전철") || lineID.contains("우이")
                    || lineID.contains("신림") || lineID.contains("의정부")
            }
        if !lightRailLineIDs.isEmpty {
            let ids = lightRailLineIDs
                .flatMap { stationIDs(onLine: $0, in: dataset) }
            themes.append(
                RailTourTheme(
                    id: "lightrail",
                    title: "경전철",
                    subtitle: "짧게 잇는 소규모 노선",
                    systemImage: "tram.fill",
                    rule: "이름에 경전철·우이·신림·의정부가 포함된 노선의 역",
                    stationIDs: Array(Set(ids)).sorted()
                )
            )
        }

        // 5. Downtown Seoul, bounded by real distance from City Hall.
        let downtown = dataset.stations
            .filter { station in
                guard station.lat.isFinite, station.lon.isFinite else { return false }
                let distance = CLLocation(latitude: downtownCenter.latitude, longitude: downtownCenter.longitude)
                    .distance(from: CLLocation(latitude: station.lat, longitude: station.lon))
                return distance.isFinite && distance <= downtownRadius
            }
            .map(\.id)
            .sorted()
        themes.append(
            RailTourTheme(
                id: "downtown",
                title: "서울 도심",
                subtitle: "시청 반경 2.5km",
                systemImage: "building.2.fill",
                rule: "시청 좌표에서 2.5km 안에 있는 역",
                stationIDs: downtown
            )
        )

        // 6. The southern 1호선 branch, which is the longest single ride in the
        //    bundled extent and the natural "day trip" theme.
        let seoulStationLatitude = dataset.stations
            .first { $0.line == "1호선" && RailDataLoader.normalized($0.name) == RailDataLoader.normalized("서울역") }?
            .lat
        if let seoulStationLatitude {
            themes.append(
                RailTourTheme(
                    id: "line1-south",
                    title: "1호선 남부",
                    subtitle: "서울역 아래 천안·신창 방면",
                    systemImage: "arrow.down.right",
                    rule: "1호선 중 서울역보다 남쪽에 있는 역",
                    stationIDs: dataset.stations
                        .filter { $0.line == "1호선" && $0.lat < seoulStationLatitude }
                        .map(\.id)
                        .sorted()
                )
            )
        }

        return themes.filter { !$0.stationIDs.isEmpty }
    }

    private static func stationIDs(onLine lineID: String, in dataset: RailDataset) -> [String] {
        dataset.stations.filter { $0.line == lineID }.map(\.id).sorted()
    }

    // MARK: - Station content

    /// Nearby places. Empty in this release: every entry needs a sourced name,
    /// category and revision date, and none has been verified yet.
    static func places(for stationID: String) -> [RailTourPlace] {
        _ = stationID
        return []
    }

    /// The station-name origin. Unsourced in this release, so the screen shows
    /// the explicit "not available" state rather than an invented etymology.
    static func nameOrigin(for stationID: String) -> RailTourContentSlot {
        _ = stationID
        return .unsourced
    }

    static var contentSourceNote: String {
        "역명 유래와 주변 장소는 출처·작성일을 함께 확보한 뒤 표시합니다."
    }

    static var datasetSource: RailTourSource { seedSource }

    static func profile(for station: RailStation, in model: RailFeatureModel) -> RailTourStationProfile {
        RailTourStationProfile(
            station: station,
            lines: model.linesServing(station),
            neighbours: model.nearestStations(to: station)
        )
    }
}
