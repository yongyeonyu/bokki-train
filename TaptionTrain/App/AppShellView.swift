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
            } openRoute: {
                selectedTab = .route
            }
        case .route:
            RoutePlannerView(model: railModel) {
                selectedTab = .home
            }
        case .watch:
            RailWatchView(model: railModel)
        case .tour:
            RailTourView(model: railModel)
        }
    }
}
