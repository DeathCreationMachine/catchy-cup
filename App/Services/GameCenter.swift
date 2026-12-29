import GameKit
import UIKit
import CatchyCore

/// Game Center: global + weekly leaderboards, friends (shown in Apple's leaderboard UI) and achievements.
/// Optional for the player: the game is fully playable signed out.
@MainActor
final class GameCenter {
    static let shared = GameCenter()
    static let weeklyBoard = "catchycup.classic.weekly"
    private(set) var isAuthenticated = false
    var disabled = false

    func authenticate() {
        guard !disabled else { return }
        GKLocalPlayer.local.authenticateHandler = { vc, _ in
            Task { @MainActor in
                if let vc, let top = UIApplication.topViewController() { top.present(vc, animated: true) }
                GameCenter.shared.isAuthenticated = GKLocalPlayer.local.isAuthenticated
            }
        }
    }

    func submit(_ run: RunSummary) {
        guard GKLocalPlayer.local.isAuthenticated, let board = run.mode.leaderboardID else { return }
        var ids = [board]
        if run.mode == .classic { ids.append(Self.weeklyBoard) }
        GKLeaderboard.submitScore(run.score, context: 0, player: GKLocalPlayer.local, leaderboardIDs: ids) { _ in }
    }

    func report(_ profile: PlayerProfile) {
        guard GKLocalPlayer.local.isAuthenticated else { return }
        let list = Achievement.all.map { a -> GKAchievement in
            let g = GKAchievement(identifier: a.gameCenterID)
            g.percentComplete = min(100, Double(profile.value(a.metric)) / Double(a.target) * 100)
            g.showsCompletionBanner = true
            return g
        }
        GKAchievement.report(list) { _ in }
    }

    func showLeaderboards() {
        guard GKLocalPlayer.local.isAuthenticated else { authenticate(); return }
        let vc = GKGameCenterViewController(state: .leaderboards)
        vc.gameCenterDelegate = GCDismiss.shared
        UIApplication.topViewController()?.present(vc, animated: true)
    }
    func showAchievements() {
        guard GKLocalPlayer.local.isAuthenticated else { authenticate(); return }
        let vc = GKGameCenterViewController(state: .achievements)
        vc.gameCenterDelegate = GCDismiss.shared
        UIApplication.topViewController()?.present(vc, animated: true)
    }
}

final class GCDismiss: NSObject, GKGameCenterControllerDelegate {
    static let shared = GCDismiss()
    func gameCenterViewControllerDidFinish(_ gameCenterViewController: GKGameCenterViewController) {
        gameCenterViewController.dismiss(animated: true)
    }
}

extension UIApplication {
    static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        var vc = scene?.windows.first { $0.isKeyWindow }?.rootViewController ?? scene?.windows.first?.rootViewController
        while let p = vc?.presentedViewController, !p.isBeingDismissed { vc = p }
        return vc
    }
}
