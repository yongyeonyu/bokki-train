import SwiftUI

@main
struct TaptionTrainApp: App {
    @StateObject private var adMob = AdMobService()

    var body: some Scene {
        WindowGroup {
            LaunchContainerView()
                .environmentObject(adMob)
        }
    }
}
