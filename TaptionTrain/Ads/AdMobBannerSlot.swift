import GoogleMobileAds
import SwiftUI

struct AdMobBannerSlot: View {
    @EnvironmentObject private var adMob: AdMobService

    var body: some View {
        let adSize = AdSizeBanner

        ZStack {
            Color(uiColor: .secondarySystemBackground)

            Text("광고")
                .font(.caption2)
                .foregroundStyle(.tertiary)

            if adMob.canRequestAds {
                BannerViewContainer(adSize: adSize)
                    .frame(width: adSize.size.width, height: adSize.size.height)
            }
        }
        .frame(height: adSize.size.height)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("광고")
        .accessibilityIdentifier("top.admobBanner")
    }
}

private struct BannerViewContainer: UIViewRepresentable {
    let adSize: AdSize

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: adSize)
        banner.adUnitID = AdMobConfiguration.bannerUnitID
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {
        guard uiView.adSize.size != adSize.size else { return }
        uiView.adSize = adSize
    }
}
