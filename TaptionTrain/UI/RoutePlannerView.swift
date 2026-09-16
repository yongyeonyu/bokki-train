import SwiftUI

struct RoutePlannerView: View {
    @ObservedObject var model: RailFeatureModel
    let openHome: () -> Void
    @State private var searchText = ""
    @State private var selectingEndpoint: RailRouteEndpoint?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    endpointCard

                    if let selectingEndpoint {
                        stationPicker(for: selectingEndpoint)
                    }

                    if model.isSameStationRoute {
                        notice(
                            "출발역과 도착역이 같습니다. 서로 다른 역을 선택해 주세요.",
                            systemImage: "exclamationmark.triangle.fill"
                        )
                    } else if model.isRouteUnavailable {
                        notice(
                            "두 역을 잇는 경로를 찾지 못했습니다. 번들 노선 범위를 벗어난 조합일 수 있습니다.",
                            systemImage: "exclamationmark.triangle.fill"
                        )
                    }

                    if !model.routeOptions.isEmpty {
                        routeOptionsCard
                    }

                    if let result = model.routeResult {
                        resultCard(result)
                    } else if model.routeOrigin != nil, !model.isSameStationRoute, !model.isRouteUnavailable {
                        Text("도착역을 선택하면 경로를 탐색합니다.")
                            .font(.callout.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))
                    } else if model.routeOrigin == nil {
                        Text("역 팝업의 출발·도착 버튼으로 경로를 시작하세요.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(16)
            }
            .navigationTitle("경로")
            .background(Color(uiColor: .systemGroupedBackground))
        }
    }

    private func notice(_ message: String, systemImage: String) -> some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: systemImage)
                .foregroundStyle(.orange)
            Text(message)
                .font(.callout.weight(.medium))
                .foregroundStyle(.primary)
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityIdentifier("route.notice")
    }

    private var endpointCard: some View {
        VStack(spacing: 10) {
            endpointRow(
                title: "출발",
                station: model.routeOrigin,
                color: .indigo,
                action: { selectingEndpoint = .origin }
            )
            endpointRow(
                title: "도착",
                station: model.routeDestination,
                color: .orange,
                action: { selectingEndpoint = .destination }
            )
            if model.routeOrigin != nil || model.routeDestination != nil {
                Button("경로 지우기") {
                    model.clearRoute()
                    selectingEndpoint = nil
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 14))
    }

    private func endpointRow(
        title: String,
        station: RailStation?,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Circle()
                    .fill(color)
                    .frame(width: 10, height: 10)
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.primary)
                    .frame(width: 42, alignment: .leading)
                Text(station?.displayName ?? "역을 선택하세요")
                    .font(.body.weight(station == nil ? .regular : .semibold))
                    .foregroundStyle(station == nil ? .secondary : .primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .frame(height: 48)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("route.\(title == "출발" ? "origin" : "destination")Button")
    }

    private func stationPicker(for endpoint: RailRouteEndpoint) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(endpoint == .origin ? "출발역 선택" : "도착역 선택")
                .font(.headline)
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField("역 검색", text: $searchText)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)
                    .accessibilityIdentifier("route.stationSearch")
            }
            .padding(.horizontal, 12)
            .frame(height: 42)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))

            ForEach(searchResults) { station in
                Button {
                    model.setRouteEndpoint(station, endpoint: endpoint)
                    searchText = ""
                    selectingEndpoint = nil
                } label: {
                    HStack {
                        Circle()
                            .fill(Color(uiColor: model.lineColor(station.line)))
                            .frame(width: 8, height: 8)
                        Text(station.displayName)
                            .foregroundStyle(.primary)
                        Spacer()
                        Text(station.line)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 38)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("route.station.\(station.id)")
            }
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 14))
    }

    private var searchResults: [RailStation] {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        return Array(
            model.dataset.stations
                .filter { $0.displayName.localizedCaseInsensitiveContains(trimmed) }
                .prefix(12)
        )
    }

    private func resultCard(_ result: RailJourneyResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("경로 결과")
                    .font(.headline)
                Spacer()
                Text("\(result.stopCount)개 역 · 환승 \(result.transferCount)회")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Text("\(result.origin.displayName) → \(result.destination.displayName)")
                .font(.subheadline.weight(.bold))

            if result.serviceVariantID == RailVehicleCatalog.airportDirect.id {
                Label("6량 지정좌석 직통열차", systemImage: "airplane")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.orange)
            }

            ForEach(result.legs) { leg in
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 7) {
                        Circle()
                            .fill(Color(uiColor: model.lineColor(leg.line)))
                            .frame(width: 10, height: 10)
                        Text(leg.line)
                            .font(.subheadline.weight(.bold))
                        Text("\(max(0, leg.stations.count - 1))정거장")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Text(leg.stations.map(\.displayName).joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                .padding(10)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 14))
    }

    private var routeOptionsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("경로 선택")
                .font(.headline)

            Text("원하는 기준을 선택하면 홈 지도에서 해당 구간을 바로 표시합니다.")
                .font(.caption)
                .foregroundStyle(.secondary)

            ForEach(model.routeOptions) { option in
                Button {
                    model.selectRouteOption(option)
                    openHome()
                } label: {
                    HStack(spacing: 11) {
                        Image(systemName: option.systemImage)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(model.selectedRouteOptionID == option.id ? .white : .indigo)
                            .frame(width: 28, height: 28)
                            .background(
                                model.selectedRouteOptionID == option.id ? Color.indigo : Color.indigo.opacity(0.12),
                                in: Circle()
                            )

                        VStack(alignment: .leading, spacing: 2) {
                            Text(option.title)
                                .font(.subheadline.weight(.bold))
                            Text(option.subtitle)
                                .font(.caption)
                                .foregroundStyle(model.selectedRouteOptionID == option.id ? .white.opacity(0.86) : .secondary)
                            Text("약 \(option.estimatedMinutes)분 · \(option.result.stopCount)개 역 · 환승 \(option.result.transferCount)회")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(model.selectedRouteOptionID == option.id ? .white.opacity(0.9) : .secondary)
                        }

                        Spacer(minLength: 8)
                        Image(systemName: model.selectedRouteOptionID == option.id ? "checkmark.circle.fill" : "chevron.right")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(model.selectedRouteOptionID == option.id ? .white : .secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(
                        model.selectedRouteOptionID == option.id ? Color.indigo : Color(.secondarySystemBackground),
                        in: RoundedRectangle(cornerRadius: 11)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("route.option.\(option.preference.rawValue).\(option.serviceVariantID ?? "metro")")
            }
        }
        .padding(14)
        .background(.background, in: RoundedRectangle(cornerRadius: 14))
    }
}
