import SwiftUI

struct LaunchContainerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var railModel = RailFeatureModel()
    @State private var isShowingLaunch = true

    var body: some View {
        ZStack {
            if isShowingLaunch {
                TrainLaunchView()
                    .transition(.opacity)
            } else {
                AppShellView(railModel: railModel)
                    .transition(.opacity)
            }
        }
        .task {
            railModel.startLocationFlow()
            let delay = ProcessInfo.processInfo.arguments.contains("-UITestHoldSplash")
                ? Duration.seconds(5)
                : Duration.milliseconds(900)
            try? await Task.sleep(for: delay)
            if reduceMotion {
                isShowingLaunch = false
            } else {
                withAnimation(.easeOut(duration: 0.28)) {
                    isShowingLaunch = false
                }
            }
        }
    }
}
