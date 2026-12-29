import Foundation
import PostHog

/// Privacy-conscious analytics: anonymous ID, no IDFA, no personal data, opt-out in Settings.
/// DAU/MAU, D1/D7/D30 retention, session length, games per day, ad engagement, purchase conversion,
/// ARPU and the most popular cups are all computed in PostHog from these events.
/// Does nothing until a PostHog project key (phc_...) is set as PostHogApiKey in Info.plist.
@MainActor
enum Analytics {
    private static var started = false
    static var enabled: Bool = UserDefaults.standard.object(forKey: "cc.analytics") as? Bool ?? true {
        didSet {
            UserDefaults.standard.set(enabled, forKey: "cc.analytics")
            guard started else { return }
            if enabled { PostHogSDK.shared.optIn() } else { PostHogSDK.shared.optOut() }
        }
    }

    static func start() {
        guard !started, let key = Bundle.main.object(forInfoDictionaryKey: "PostHogApiKey") as? String, key.hasPrefix("phc_") else { return }
        let config = PostHogConfig(apiKey: key, host: "https://us.i.posthog.com")
        config.captureApplicationLifecycleEvents = true
        config.captureScreenViews = false
        config.personProfiles = .identifiedOnly
        PostHogSDK.shared.setup(config)
        started = true
        if !enabled { PostHogSDK.shared.optOut() }
    }

    static func track(_ event: String, _ props: [String: Any] = [:]) {
        guard enabled, started else { return }
        var p = props
        p["app"] = "catchy_cup"
        PostHogSDK.shared.capture(event, properties: p)
    }
}
