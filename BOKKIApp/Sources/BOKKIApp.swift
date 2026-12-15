import SwiftUI
import BOKKIAudio
import BOKKIPixelRenderer

@main
struct BOKKIApp: App {
    @State private var session = GameSessionViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                switch session.route {
                case .home:
                    HomeView(vm: session)
                case .scenarioSelect:
                    ScenarioSelectView(vm: session)
                case .match:
                    MatchView(vm: session)
                }
            }
            .preferredColorScheme(.dark)
            .sheet(isPresented: $session.showAudioSheet) {
                AudioSettingsSheet(vm: session)
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .inactive || newPhase == .background {
                    session.flushPersistenceForBackground()
                }
            }
            .onAppear {
                BOKKIAudioEngine.shared.configureSessionAndStart()
                #if DEBUG
                let args = ProcessInfo.processInfo.arguments
                if args.contains("--colorblind") {
                    session.selectedLUT = .colorblindSafe
                    session.colorblindSafeLocked = true
                }
                if args.contains("--lv1") {
                    session.difficulty = .rookie
                }
                if args.contains("--autostart-scenarios") {
                    session.openScenarioSelect()
                    return
                } else if args.contains("--autostart-tutorial") {
                    session.startCase0Tutorial()
                    return
                } else if args.contains("--autostart-classic") {
                    Task { @MainActor in
                        await session.reloadStoreSnapshot()
                        session.humanSide = .detectives
                        session.startClassicOrExperimentalMatch(replacingConfirmedMatchID: session.activeSavedMatch?.state.pub.matchId)
                    }
                    return
                } else if args.contains("--autostart-classic-lv1") {
                    Task { @MainActor in
                        await session.reloadStoreSnapshot()
                        session.selectDifficulty(.rookie)
                        session.humanSide = .detectives
                        session.startClassicOrExperimentalMatch(replacingConfirmedMatchID: session.activeSavedMatch?.state.pub.matchId)
                    }
                    return
                } else if args.contains("--autostart-phantom") {
                    Task { @MainActor in
                        await session.reloadStoreSnapshot()
                        session.humanSide = .phantom
                        session.startClassicOrExperimentalMatch(replacingConfirmedMatchID: session.activeSavedMatch?.state.pub.matchId)
                    }
                    return
                } else if args.contains("--run-app-selftest") {
                    Task { @MainActor in
                        await AppRegressionSelfTest.runAndWriteReport()
                    }
                    return
                } else if args.contains("--autostart-demo-save") {
                    session.debugCreateActiveSaveAndReturnHome()
                    return
                } else if args.contains("--autostart-postgame") {
                    session.debugSimulateQuickFinishedMatchForCapture()
                    return
                }
                #endif
                BOKKIAudioEngine.shared.playBGM(.noirTitle)
            }
        }
    }
}
