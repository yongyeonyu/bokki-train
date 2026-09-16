import SwiftUI

/// 투어 (tour) mode.
///
/// The screen turns a station into the start of a trip. Everything it shows is
/// either computed from the bundled dataset — lines, transfer complexes,
/// walking-distance neighbours — or an explicitly sourced editorial slot. Where
/// no source has been verified yet, the UI says so instead of inventing text.
struct RailTourView: View {
    @ObservedObject var model: RailFeatureModel
    @StateObject private var store = RailTourStore()
    @State private var searchText = ""
    @State private var selectedThemeID: String?
    @State private var inspectedStation: RailStation?
    @State private var isCoursesPresented = false
    @State private var courseDraft: [RailStation] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    searchField
                    themeSection
                    stationSection
                    dataNotice
                }
                .padding(16)
            }
            .navigationTitle("투어")
            .background(Color(uiColor: .systemGroupedBackground))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isCoursesPresented = true
                    } label: {
                        Label("내 코스", systemImage: "bookmark.fill")
                    }
                    .accessibilityIdentifier("tour.coursesButton")
                }
            }
            .sheet(item: $inspectedStation) { station in
                RailTourStationDetailView(
                    model: model,
                    store: store,
                    station: station,
                    onAddToCourse: { addToCourse(station) }
                )
            }
            .sheet(isPresented: $isCoursesPresented) {
                RailTourCoursesView(model: model, store: store)
            }
        }
    }

    // MARK: - Search

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("역 이름으로 찾기", text: $searchText)
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .accessibilityIdentifier("tour.stationSearch")
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("검색어 지우기")
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 44)
        .background(.background, in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Themes

    private var themeSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("테마")
                .font(.headline)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(themes) { theme in
                        Button {
                            selectedThemeID = selectedThemeID == theme.id ? nil : theme.id
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: theme.systemImage)
                                    .font(.system(size: 12, weight: .semibold))
                                Text(theme.title)
                                    .font(.caption.weight(.semibold))
                            }
                            .foregroundStyle(selectedThemeID == theme.id ? .white : .primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                selectedThemeID == theme.id
                                    ? Color.indigo
                                    : Color(uiColor: .secondarySystemBackground),
                                in: Capsule()
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("tour.theme.\(theme.id)")
                        .accessibilityAddTraits(selectedThemeID == theme.id ? .isSelected : [])
                    }
                }
                .padding(.vertical, 2)
            }

            if let theme = selectedTheme {
                VStack(alignment: .leading, spacing: 3) {
                    Text(theme.subtitle)
                        .font(.subheadline.weight(.semibold))
                    Text("기준: \(theme.rule) · \(theme.stationIDs.count)개 역")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(.background, in: RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    // MARK: - Stations

    /// The most stations the list renders at once. The list is a plain
    /// `VStack`, not a lazy one, so an unbounded theme would build every row
    /// up front.
    static let stationDisplayLimit = 60

    /// How the station count reads. When the display cap bites, both numbers
    /// are shown: reporting only the rendered count would let the screen claim
    /// a theme holds fewer stations than it really does.
    static func stationCountLabel(visible: Int, total: Int) -> String {
        visible == total ? "\(visible)개" : "\(visible) / \(total)개"
    }

    private var stationSection: some View {
        let matches = matchingStations
        let visible = Array(matches.prefix(Self.stationDisplayLimit))
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(sectionTitle)
                    .font(.headline)
                Spacer()
                // When the cap bites, both numbers are shown. Reporting only
                // the rendered count would let the screen claim a theme holds
                // fewer stations than it really does.
                Text(RailTourView.stationCountLabel(visible: visible.count, total: matches.count))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("tour.stationCount")
            }

            if visible.isEmpty {
                Text(emptyMessage)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(.background, in: RoundedRectangle(cornerRadius: 12))
            } else {
                VStack(spacing: 8) {
                    ForEach(visible) { station in
                        stationRow(station)
                    }
                }
                if visible.count < matches.count {
                    Text("목록은 \(Self.stationDisplayLimit)개까지 표시합니다. 검색으로 좁혀 보세요.")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func stationRow(_ station: RailStation) -> some View {
        Button {
            inspectedStation = station
        } label: {
            HStack(spacing: 11) {
                Circle()
                    .fill(Color(uiColor: model.lineColor(station.line)))
                    .frame(width: 11, height: 11)

                VStack(alignment: .leading, spacing: 2) {
                    Text(station.displayName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(subtitle(for: station))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 6)

                if store.isCheckedIn(station.id) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(.green)
                        .accessibilityLabel("방문 기록 있음")
                }
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(12)
            .background(.background, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("tour.station.\(station.id)")
    }

    private func subtitle(for station: RailStation) -> String {
        let lines = model.linesServing(station)
        guard lines.count > 1 else { return station.line }
        return "\(station.line) · 환승 \(lines.count - 1)회 (\(lines.count)개 노선)"
    }

    private var dataNotice: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(RailTourCatalog.contentSourceNote)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("노선·역 좌표: \(RailTourCatalog.datasetSource.license ?? "출처 표시 없음")")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
    }

    // MARK: - Derived data

    private var themes: [RailTourTheme] {
        RailTourCatalog.themes(for: model.dataset)
    }

    private var selectedTheme: RailTourTheme? {
        guard let selectedThemeID else { return nil }
        return themes.first { $0.id == selectedThemeID }
    }

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Every station matching the current search or theme, in editorial order.
    /// The display cap is applied by `stationSection`, which reports the true
    /// total alongside the rendered slice.
    private var matchingStations: [RailStation] {
        let stations: [RailStation]
        if !trimmedSearch.isEmpty {
            stations = model.dataset.stations.filter {
                $0.displayName.localizedCaseInsensitiveContains(trimmedSearch)
            }
        } else if let theme = selectedTheme {
            // Theme order is editorial, so resolve it through the ID list
            // rather than filtering the dataset and losing that order.
            stations = theme.stationIDs.compactMap { model.station(id: $0) }
        } else {
            // The default view stays useful without a theme: the biggest
            // transfer complexes are the stations most worth exploring.
            stations = model.dataset.stations.filter { model.servingLineCount($0) > 1 }
        }
        return stations
    }

    private var sectionTitle: String {
        if !trimmedSearch.isEmpty { return "검색 결과" }
        if let theme = selectedTheme { return theme.title }
        return "환승역에서 시작하기"
    }

    private var emptyMessage: String {
        if !trimmedSearch.isEmpty { return "검색 결과가 없습니다. 다른 역 이름을 입력해 보세요." }
        return "표시할 역이 없습니다."
    }

    private func addToCourse(_ station: RailStation) {
        guard !courseDraft.contains(where: { $0.id == station.id }) else { return }
        courseDraft.append(station)
        if courseDraft.count >= 2 {
            let title = "\(courseDraft.first?.displayName ?? "") 외 \(courseDraft.count - 1)곳"
            if store.saveCourse(title: title, stationIDs: courseDraft.map(\.id)) != nil {
                courseDraft = []
            }
        }
    }
}

/// Station detail. Shows only what the dataset supports, plus the explicit
/// unsourced state for editorial content.
private struct RailTourStationDetailView: View {
    @ObservedObject var model: RailFeatureModel
    @ObservedObject var store: RailTourStore
    let station: RailStation
    let onAddToCourse: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    profileRows
                } header: {
                    Text("역 정보")
                }

                Section {
                    checkInRow
                }

                Section {
                    let places = RailTourCatalog.places(for: station.id)
                    if places.isEmpty {
                        unsourcedRow(
                            title: "주변 장소",
                            detail: RailTourCatalog.contentSourceNote
                        )
                    } else {
                        ForEach(places) { place in
                            placeRow(place)
                        }
                    }
                } header: {
                    Text("주변 장소")
                }

                Section {
                    let neighbours = profile.neighbours
                    if neighbours.isEmpty {
                        Text("1.5km 안에 다른 역이 없습니다.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(neighbours, id: \.station.id) { neighbour in
                            HStack {
                                Circle()
                                    .fill(Color(uiColor: model.lineColor(neighbour.station.line)))
                                    .frame(width: 9, height: 9)
                                Text(neighbour.station.displayName)
                                Spacer()
                                Text(walkingText(neighbour.distanceMeters))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("걸어서 갈 수 있는 역")
                } footer: {
                    Text("직선 거리 기준이며 실제 보행 경로와 다를 수 있습니다.")
                }

                Section {
                    Button {
                        onAddToCourse()
                    } label: {
                        Label("내 코스에 추가", systemImage: "plus.circle.fill")
                    }
                    .accessibilityIdentifier("tour.addToCourse")
                } footer: {
                    Text("역을 두 곳 이상 추가하면 코스로 저장됩니다.")
                }
            }
            .navigationTitle(station.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
        }
    }

    private var profile: RailTourStationProfile {
        RailTourCatalog.profile(for: station, in: model)
    }

    @ViewBuilder
    private var profileRows: some View {
        LabeledContent("노선", value: profile.transferSummary)

        let origin = RailTourCatalog.nameOrigin(for: station.id)
        if origin.isAvailable, let value = origin.value, let source = origin.source {
            VStack(alignment: .leading, spacing: 4) {
                Text("역명 유래")
                    .font(.subheadline.weight(.semibold))
                Text(value)
                    .font(.footnote)
                Text("출처 \(source.name) · \(source.updatedAt)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        } else {
            unsourcedRow(title: "역명 유래", detail: "출처를 확인한 뒤 제공합니다.")
        }
    }

    private var checkInRow: some View {
        let checkedIn = store.isCheckedIn(station.id)
        return Button {
            store.toggleCheckIn(station.id)
        } label: {
            Label(
                checkedIn ? "방문 기록 지우기" : "이 역 방문 기록하기",
                systemImage: checkedIn ? "checkmark.seal.fill" : "checkmark.seal"
            )
        }
        .accessibilityIdentifier("tour.checkIn")
    }

    private func unsourcedRow(title: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            Text(detail)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func placeRow(_ place: RailTourPlace) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Image(systemName: place.category.systemImage)
                    .font(.caption)
                Text(place.name)
                    .font(.subheadline.weight(.semibold))
                if place.isSponsored {
                    Text("광고")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.16), in: Capsule())
                }
            }
            Text(place.summary)
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("출처 \(place.source.name) · \(place.source.updatedAt)")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    /// A rough walking estimate: 75 m per minute, rounded up, which is a
    /// deliberately conservative pace for a station-to-station walk.
    private func walkingText(_ meters: CLLocationDistance) -> String {
        let minutes = max(1, Int((meters / 75).rounded(.up)))
        return "도보 약 \(minutes)분"
    }
}

/// Saved courses and visits.
private struct RailTourCoursesView: View {
    @ObservedObject var model: RailFeatureModel
    @ObservedObject var store: RailTourStore
    @Environment(\.dismiss) private var dismiss
    @State private var isConfirmingDeleteAll = false

    var body: some View {
        NavigationStack {
            List {
                Section("저장한 코스") {
                    if store.courses.isEmpty {
                        Text("아직 저장한 코스가 없습니다. 역 상세에서 코스에 추가해 보세요.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(store.courses) { course in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(course.title)
                                    .font(.subheadline.weight(.semibold))
                                Text(course.stationIDs.compactMap { id in
                                    model.timetableStation(for: id)?.displayName
                                }.joined(separator: " · "))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            .swipeActions {
                                Button("삭제", role: .destructive) {
                                    store.deleteCourse(id: course.id)
                                }
                            }
                        }
                    }
                }

                Section {
                    let visits = store.recentCheckIns
                    if visits.isEmpty {
                        Text("방문 기록이 없습니다.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(visits, id: \.stationID) { visit in
                            HStack {
                                Text(model.timetableStation(for: visit.stationID)?.displayName
                                    ?? visit.stationID)
                                Spacer()
                                Text(visit.visitedAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                } header: {
                    Text("방문 기록")
                } footer: {
                    Text("방문 기록과 코스는 이 기기에만 저장됩니다.")
                }

                Section {
                    Button("모든 기록 지우기", role: .destructive) {
                        isConfirmingDeleteAll = true
                    }
                    .disabled(store.courses.isEmpty && store.checkIns.isEmpty)
                }
            }
            .navigationTitle("내 코스")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
            .alert("모든 기록을 지울까요?", isPresented: $isConfirmingDeleteAll) {
                Button("지우기", role: .destructive) { store.deleteAll() }
                Button("취소", role: .cancel) {}
            } message: {
                Text("저장한 코스와 방문 기록이 이 기기에서 삭제됩니다.")
            }
        }
    }
}
