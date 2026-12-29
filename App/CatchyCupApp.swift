import SwiftUI
import CatchyCore

@main
struct CatchyCupApp: App {
    @State private var model = AppModel()
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .onAppear {
                    Sound.setup()
                    Analytics.start()
                    if !AppModel.uiTesting {
                        model.store.start()
                        GameCenter.shared.authenticate()
                    }
                    Analytics.track("app_open", ["level": model.profile.level])
                }
        }
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    var body: some View {
        ZStack {
            switch model.screen {
            case .home: HomeView().transition(.opacity)
            case .modes: ModesView().transition(.move(edge: .trailing))
            case .challenges: ChallengesView().transition(.move(edge: .trailing))
            case .game: GameView(config: model.config).id(model.gameID).transition(.opacity)
            case .collection: CollectionView().transition(.move(edge: .bottom))
            case .shop: ShopView().transition(.move(edge: .bottom))
            case .daily: DailyView().transition(.move(edge: .bottom))
            case .missions: MissionsView().transition(.move(edge: .bottom))
            case .settings: SettingsView().transition(.move(edge: .trailing))
            }
            VStack(spacing: 8) {
                ForEach(model.toasts) { t in ToastView(toast: t).transition(.move(edge: .top).combined(with: .opacity)) }
                Spacer()
            }
            .padding(.top, 50)
            .allowsHitTesting(false)
        }
        .environment(\.layoutDirection, Lang.isArabic ? .rightToLeft : .leftToRight)
        .environment(\.locale, Locale(identifier: Lang.code))
        .id(model.language)
        .preferredColorScheme(.light)
    }
}
