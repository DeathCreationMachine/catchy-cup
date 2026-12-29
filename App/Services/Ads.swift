import UIKit
import AppTrackingTransparency
import GoogleMobileAds
import UserMessagingPlatform

/// Google AdMob. Uses Google's public TEST unit IDs until the owner's AdMob IDs are added.
/// - Consent: Google UMP form where required (EEA/UK), then Apple's ATT prompt, only after the first finished run.
/// - Interstitials: only between finished runs, every 3rd game, at least 2 minutes apart, only when already loaded,
///   never during gameplay, never with Remove Ads.
/// - Rewarded ads are always optional (revive, double coins, daily bonus, free gems).
@MainActor
final class Ads: NSObject, FullScreenContentDelegate {
    static let shared = Ads()
    static let interstitialUnit = (Bundle.main.object(forInfoDictionaryKey: "AdMobInterstitialID") as? String) ?? "ca-app-pub-3940256099942544/4411468910"
    static let rewardedUnit = (Bundle.main.object(forInfoDictionaryKey: "AdMobRewardedID") as? String) ?? "ca-app-pub-3940256099942544/1712485313"
    static let everyNGames = 3
    static let minGap: TimeInterval = 120

    private(set) var started = false
    private(set) var rewardedReady = false
    var disabled = false
    private var interstitial: InterstitialAd?
    private var rewarded: RewardedAd?
    private var rewardHandler: ((Bool) -> Void)?
    private var dismissHandler: (() -> Void)?
    private var earned = false
    private var presented = false
    private var watchdog: Task<Void, Never>?
    private var gamesFinished = 0
    private var lastShown = Date.distantPast

    /// Call at a natural break (after the first finished run), never on first launch.
    func startIfNeeded() {
        guard !started, !disabled else { return }
        started = true
        ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters()) { _ in
            Task { @MainActor in
                if let vc = UIApplication.topViewController() { try? await ConsentForm.loadAndPresentIfRequired(from: vc) }
                if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
                    try? await Task.sleep(nanoseconds: 400_000_000)
                    _ = await ATTrackingManager.requestTrackingAuthorization()
                }
                if ConsentInformation.shared.canRequestAds { Ads.shared.startSDK() }
            }
        }
    }

    private var sdkStarted = false
    private func startSDK() {
        guard !sdkStarted else { return }
        sdkStarted = true
        MobileAds.shared.start { _ in
            Task { @MainActor in Ads.shared.loadInterstitial(); Ads.shared.loadRewarded() }
        }
    }

    var privacyOptionsRequired: Bool { ConsentInformation.shared.privacyOptionsRequirementStatus == .required }
    func showPrivacyOptions() {
        guard let vc = UIApplication.topViewController() else { return }
        Task { try? await ConsentForm.presentPrivacyOptionsForm(from: vc) }
    }

    private func loadInterstitial() {
        guard sdkStarted else { return }
        InterstitialAd.load(with: Self.interstitialUnit, request: Request()) { ad, _ in
            Task { @MainActor in
                Ads.shared.interstitial = ad
                ad?.fullScreenContentDelegate = Ads.shared
            }
        }
    }

    private func loadRewarded() {
        guard sdkStarted else { return }
        RewardedAd.load(with: Self.rewardedUnit, request: Request()) { ad, _ in
            Task { @MainActor in
                Ads.shared.rewarded = ad
                ad?.fullScreenContentDelegate = Ads.shared
                Ads.shared.rewardedReady = ad != nil
            }
        }
    }

    /// Counts a finished run. Returns true when an interstitial is allowed now (and loaded).
    func gameFinished() { gamesFinished += 1 }
    func shouldShowInterstitial(removeAds: Bool) -> Bool {
        guard !disabled, !removeAds, interstitial != nil, gamesFinished >= Self.everyNGames,
              gamesFinished % Self.everyNGames == 0, Date().timeIntervalSince(lastShown) > Self.minGap else { return false }
        return true
    }

    /// Shows an interstitial only if one is loaded; always calls completion (also on failure or a 3 s watchdog).
    func showInterstitial(completion: @escaping () -> Void) {
        guard let ad = interstitial, let vc = UIApplication.topViewController() else { completion(); return }
        interstitial = nil
        lastShown = Date()
        dismissHandler = completion
        Analytics.track("ad_impression", ["type": "interstitial"])
        Sound.stopMusic()
        ad.present(from: vc)
        armWatchdog()
    }

    /// Rewarded ad; completion(true) only when the reward was earned.
    func showRewarded(placement: String, completion: @escaping (Bool) -> Void) {
        guard !disabled, let ad = rewarded, let vc = UIApplication.topViewController() else { completion(false); return }
        rewarded = nil; rewardedReady = false
        earned = false
        rewardHandler = completion
        Analytics.track("ad_impression", ["type": "rewarded", "placement": placement])
        Sound.stopMusic()
        ad.present(from: vc) {
            Task { @MainActor in
                Ads.shared.earned = true
                Analytics.track("rewarded_complete", ["placement": placement])
            }
        }
        armWatchdog()
    }

    private func armWatchdog() {
        presented = false
        watchdog?.cancel()
        watchdog = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled, !Ads.shared.presented else { return }
            Ads.shared.finish()
        }
    }

    private func finish() {
        watchdog?.cancel()
        if let h = rewardHandler { rewardHandler = nil; h(earned) }
        if let d = dismissHandler { dismissHandler = nil; d() }
        Sound.refreshMusic()
        loadInterstitial()
        loadRewarded()
    }

    nonisolated func adWillPresentFullScreenContent(_ ad: FullScreenPresentingAd) {
        Task { @MainActor in Ads.shared.presented = true; Ads.shared.watchdog?.cancel() }
    }
    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        Task { @MainActor in Ads.shared.finish() }
    }
    nonisolated func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        Task { @MainActor in Ads.shared.finish() }
    }
}
