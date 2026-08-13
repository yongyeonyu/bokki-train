import Combine
import GoogleMobileAds
import UserMessagingPlatform

@MainActor
final class AdMobService: ObservableObject {
    @Published private(set) var canRequestAds = ConsentInformation.shared.canRequestAds
    @Published private(set) var isPrivacyOptionsRequired =
        ConsentInformation.shared.privacyOptionsRequirementStatus == .required

    private var didPrepare = false
    private var didStartSDK = false

    func prepare() {
        guard !didPrepare else { return }
        didPrepare = true

        if ProcessInfo.processInfo.arguments.contains("-UITestDisableAds") {
            canRequestAds = false
            return
        }

        if ConsentInformation.shared.canRequestAds {
            startSDKIfPossible()
        }

        ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters()) {
            [weak self] requestError in
            Task { @MainActor in
                guard let self else { return }
                if requestError == nil {
                    try? await ConsentForm.loadAndPresentIfRequired(from: nil)
                }
                self.refreshState()
                self.startSDKIfPossible()
            }
        }
    }

    func presentPrivacyOptions() async throws {
        try await ConsentForm.presentPrivacyOptionsForm(from: nil)
        refreshState()
    }

    private func refreshState() {
        canRequestAds = ConsentInformation.shared.canRequestAds
        isPrivacyOptionsRequired =
            ConsentInformation.shared.privacyOptionsRequirementStatus == .required
    }

    private func startSDKIfPossible() {
        guard ConsentInformation.shared.canRequestAds, !didStartSDK else { return }
        didStartSDK = true
        canRequestAds = true
        MobileAds.shared.start()
    }
}
