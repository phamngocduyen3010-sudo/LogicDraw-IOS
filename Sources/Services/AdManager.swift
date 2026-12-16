import Foundation
import SwiftUI
import UIKit
import AppTrackingTransparency
import AdSupport
import GoogleMobileAds

@MainActor
final class LogicAdManager: NSObject, ObservableObject {
    static let shared = LogicAdManager()

    // Production AdMob Ad Unit IDs for Logic Draw
    static let bannerAdUnitID = "ca-app-pub-6673398956846772/3710918673"
    static let rewardedAdUnitID = "ca-app-pub-6673398956846772/5713944682"
    static let interstitialAdUnitID = "ca-app-pub-6673398956846772/5344223681"

    @Published var isSDKInitialized = false
    @Published var isRewardedReady = false

    private var rewardedAd: RewardedAd?
    private var didRequestATT = false

    private var hasValidAppID: Bool {
        guard let appID = Bundle.main.object(forInfoDictionaryKey: "GADApplicationIdentifier") as? String else {
            return false
        }
        return appID.hasPrefix("ca-app-pub-")
            && appID.contains("~")
            && !appID.contains("HERE")
            && !appID.contains("THAY_")
    }

    func start() {
        guard !didRequestATT else { return }
        didRequestATT = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            if #available(iOS 14, *) {
                ATTrackingManager.requestTrackingAuthorization { [weak self] _ in
                    Task { @MainActor in
                        self?.initializeMobileAds()
                    }
                }
            } else {
                self.initializeMobileAds()
            }
        }
    }

    private func initializeMobileAds() {
        guard hasValidAppID else { return }

        MobileAds.shared.start { [weak self] _ in
            Task { @MainActor in
                self?.isSDKInitialized = true
                self?.loadRewardedHintAd()
            }
        }
    }

    func loadRewardedHintAd() {
        guard isSDKInitialized else { return }

        let request = Request()
        RewardedAd.load(with: Self.rewardedAdUnitID, request: request) { [weak self] ad, _ in
            Task { @MainActor in
                self?.rewardedAd = ad
                self?.isRewardedReady = (ad != nil)
            }
        }
    }

    func showRewardedForHint(onReward: @escaping () -> Void) {
        guard let ad = rewardedAd,
              let rootVC = Self.topViewController() else {
            // Fallback: grant hint immediately if ad isn't loaded yet so gameplay never blocks
            onReward()
            loadRewardedHintAd()
            return
        }

        ad.present(from: rootVC) {
            onReward()
        }
        rewardedAd = nil
        isRewardedReady = false
        loadRewardedHintAd()
    }

    static func topViewController(base: UIViewController? = nil) -> UIViewController? {
        let root = base ?? UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?.rootViewController

        if let nav = root as? UINavigationController {
            return topViewController(base: nav.visibleViewController)
        }
        if let tab = root as? UITabBarController, let selected = tab.selectedViewController {
            return topViewController(base: selected)
        }
        if let presented = root?.presentedViewController {
            return topViewController(base: presented)
        }
        return root
    }
}

struct LogicBannerAdView: UIViewRepresentable {
    @ObservedObject private var adManager = LogicAdManager.shared

    final class Coordinator {
        var didLoad = false
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = LogicAdManager.bannerAdUnitID
        banner.rootViewController = LogicAdManager.topViewController()
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {
        if uiView.rootViewController == nil {
            uiView.rootViewController = LogicAdManager.topViewController()
        }
        if adManager.isSDKInitialized && !context.coordinator.didLoad {
            context.coordinator.didLoad = true
            uiView.load(Request())
        }
    }
}
