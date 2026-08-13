import SwiftUI

struct AppShellView: View {
    @EnvironmentObject private var adMob: AdMobService
    @ObservedObject var railModel: RailFeatureModel
    @State private var selectedTab: TrainRootTab = .home
    @State private var isInfoPresented = false

    var body: some View {
        VStack(spacing: 0) {
            AdMobBannerSlot()
            Divider()
            content
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            TrainBottomNavigationBar(selectedTab: $selectedTab)
        }
        .sheet(isPresented: $isInfoPresented) {
            AppInfoView()
                .environmentObject(adMob)
        }
        .task {
            adMob.prepare()
        }
        .preferredColorScheme(.light)
    }

    @ViewBuilder
    private var content: some View {
        switch selectedTab {
        case .home:
            HomeMapView(model: railModel) {
                isInfoPresented = true
            }
        case .route:
            PlaceholderFeatureView(
                title: "경로",
                message: "출발역과 도착역을 잇는 경로 탐색을 준비하고 있어요.",
                systemImage: "arrow.triangle.turn.up.right.diamond.fill"
            )
        case .watch:
            PlaceholderFeatureView(
                title: "관전",
                message: "열차의 움직임을 편안하게 감상하는 화면이 들어올 자리예요.",
                systemImage: "tram.fill"
            )
        case .tour:
            PlaceholderFeatureView(
                title: "투어",
                message: "역과 주변 지역을 둘러보는 여행 기능을 준비하고 있어요.",
                systemImage: "figure.walk.motion"
            )
        }
    }
}
