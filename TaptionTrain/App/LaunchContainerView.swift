import SwiftUI

struct LaunchContainerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var railModel = RailFeatureModel()
    @State private var realtimeController: RailRealtimePollingController?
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
            if realtimeController == nil {
                let controller = RailRealtimePollingController(model: railModel)
                realtimeController = controller
                controller.start()
            } else {
                realtimeController?.start()
            }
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
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                realtimeController?.start()
            case .background, .inactive:
                realtimeController?.stop()
            @unknown default:
                break
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .railRealtimeCredentialChanged)) { _ in
            realtimeController?.stop()
            realtimeController?.start()
        }
        .onDisappear {
            realtimeController?.stop()
        }
    }
}
