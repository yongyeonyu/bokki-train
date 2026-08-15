import GoogleMobileAds
import SwiftUI

struct AdMobBannerSlot: View {
    @EnvironmentObject private var adMob: AdMobService

    var body: some View {
        let adSize = AdSizeBanner

        ZStack {
            Color.white

            Text("광고")
                .font(.caption2)
                .foregroundStyle(.tertiary)

            if adMob.canRequestAds {
                BannerViewContainer(adSize: adSize)
                    .frame(width: adSize.size.width, height: adSize.size.height)
            }
        }
        .frame(height: adSize.size.height + 10)
        .frame(maxWidth: .infinity)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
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
