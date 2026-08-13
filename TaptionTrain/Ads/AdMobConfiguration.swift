import Foundation

enum AdMobConfiguration {
    static let developmentAppID = "ca-app-pub-3940256099942544~1458002511"
    static let developmentBannerUnitID = "ca-app-pub-3940256099942544/2435281174"

    static var bannerUnitID: String {
        guard let configured = Bundle.main.object(
            forInfoDictionaryKey: "TaptionTrainBannerAdUnitID"
        ) as? String,
        configured.hasPrefix("ca-app-pub-") else {
            return developmentBannerUnitID
        }
        return configured
    }
}
