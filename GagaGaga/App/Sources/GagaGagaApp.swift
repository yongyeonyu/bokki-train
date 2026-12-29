import SwiftUI

@main
struct GagaGagaApp: App {
    @StateObject private var vm = GameViewModel()

    var body: some Scene {
        WindowGroup {
            ZStack {
                NoirTheme.abyss.ignoresSafeArea()

                switch vm.route {
                case .home:
                    TitleHomeView(vm: vm)
                case .campaign:
                    DaeguCampaignMapView(vm: vm)
                case .match:
                    MatchHUDView(vm: vm)
                case .replay:
                    TruthReplayView(vm: vm)
                case .vault:
                    TreasureVaultView(vm: vm)
                }

                // Visual Novel & Signature B&W Slash Drama Overlay
                if !vm.cutsceneQueue.isEmpty {
                    DramaCutsceneOverlay(vm: vm)
                        .transition(.opacity)
                }

                // Cinematic National Korea Map -> District Zoom-In Transition
                if let targetChapter = vm.zoomTransitionTarget {
                    NationalMapZoomOverlay(
                        provinceId: vm.zoomTransitionProvinceId,
                        chapter: targetChapter,
                        role: vm.selectedRole,
                        progress: vm.zoomTransitionProgress
                    )
                    .transition(.opacity)
                    .zIndex(90)
                }
            }
            .preferredColorScheme(.dark)
            .statusBarHidden(true)
            .sheet(isPresented: $vm.showPaywall) {
                PaywallUnlockSheet(vm: vm)
            }
            .sheet(isPresented: $vm.showSettingsSheet) {
                SettingsModalView(vm: vm)
            }
            .onAppear {
                vm.applyQALaunchArgumentIfPresent()
            }
        }
    }
}
