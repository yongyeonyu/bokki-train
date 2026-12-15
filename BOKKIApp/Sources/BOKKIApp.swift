import SwiftUI
#if DEBUG
import UIKit
#endif
import BOKKIAudio
import BOKKIPixelRenderer

#if DEBUG
final class DebugOrientationAppDelegate: NSObject, UIApplicationDelegate {
    static var forcedMask: UIInterfaceOrientationMask? = nil

    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        Self.forcedMask ?? .all
    }
}
#endif

@main
struct BOKKIApp: App {
    #if DEBUG
    @UIApplicationDelegateAdaptor(DebugOrientationAppDelegate.self) private var debugDelegate
    #endif
    @State private var session = GameSessionViewModel()
    @State private var didBootstrap = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ZStack {
                switch session.route {
                case .home:
                    HomeView(vm: session)
                case .scenarioSelect:
                    ScenarioSelectView(vm: session)
                case .match:
                    MatchView(vm: session)
                case .cafeTable:
                    CafeTableMatchView(vm: session)
                }
            }
            .preferredColorScheme(.dark)
            .sheet(isPresented: $session.showAudioSheet) {
                AudioSettingsSheet(vm: session)
            }
            .sheet(isPresented: $session.showHowToPlay) {
                HowToPlaySheet(vm: session)
            }
            .sheet(isPresented: $session.showCafeTableSetup) {
                CafeTableSetupSheet(vm: session)
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase != .active {
                    // Instant zero-leak privacy remask for Cafe Table Pass-and-Play + save flush for Solo!
                    session.tableRemaskImmediately()
                    session.flushPersistenceForBackground()
                }
            }
            .onAppear {
                guard !didBootstrap else { return }
                didBootstrap = true
                BOKKIAudioEngine.shared.configureSessionAndStart()
                WatchSessionBridge.shared.activate()
                #if DEBUG
                let args = ProcessInfo.processInfo.arguments
                if args.contains(where: { $0.hasPrefix("--autostart-") || $0 == "--run-app-selftest" }) {
                    session.suppressAutoHowToPlay = true
                }
                if args.contains("--force-landscape") {
                    DebugOrientationAppDelegate.forcedMask = .landscapeRight
                    applyDebugOrientation(.landscapeRight)
                } else if args.contains("--force-portrait") {
                    DebugOrientationAppDelegate.forcedMask = .portrait
                    applyDebugOrientation(.portrait)
                }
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
                } else if args.contains("--autostart-table") {
                    session.tablePlayerCount = 4
                    session.startCafeTableSession()
                    return
                } else if args.contains("--autostart-classic") {
                    session.humanSide = .detectives
                    session.startClassicOrExperimentalMatch(replacingConfirmedMatchID: nil)
                    return
                } else if args.contains("--autostart-classic-lv1") {
                    session.selectDifficulty(.rookie)
                    session.humanSide = .detectives
                    session.startClassicOrExperimentalMatch(replacingConfirmedMatchID: nil)
                    return
                } else if args.contains("--autostart-phantom") {
                    session.humanSide = .phantom
                    session.startClassicOrExperimentalMatch(replacingConfirmedMatchID: nil)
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

    #if DEBUG
    @MainActor
    private func applyDebugOrientation(_ mask: UIInterfaceOrientationMask) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(200))
            for scene in UIApplication.shared.connectedScenes {
                if let ws = scene as? UIWindowScene {
                    ws.keyWindow?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
                    ws.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { err in
                        print("BOKKI_ORIENT_ERR: \(err)")
                    }
                }
            }
        }
    }
    #endif
}
