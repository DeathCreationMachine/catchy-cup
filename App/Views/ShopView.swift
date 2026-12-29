import SwiftUI
import CatchyCore

enum Links {
    static let privacy = URL(string: "https://deathcreationmachine.github.io/catchy-cup/privacy.html")!
    static let terms = URL(string: "https://deathcreationmachine.github.io/catchy-cup/terms.html")!
    static let support = URL(string: "https://deathcreationmachine.github.io/catchy-cup/support.html")!
    static let mail = URL(string: "mailto:squidsaifsupport@gmail.com?subject=Catchy%20Cup")!
}

struct ShopView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openURL) private var openURL
    @AppStorage("cc.freeGemsDay") private var freeDay = 0
    @AppStorage("cc.freeGemsCount") private var freeCount = 0

    var body: some View {
        let p = model.profile
        let store = model.store
        ZStack {
            WorldBackground(id: "sunset", dim: 0.05)
            VStack(spacing: 0) {
                ScreenHeader(title: L("shop.title", "Shop"), back: { model.go(.home) }) {
                    CurrencyPill(icon: "icon_gem", value: p.gems)
                }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        if !p.purchased.contains(ProductID.starter) {
                            bundleCard(ProductID.starter, title: L("shop.starter", "Starter Bundle"), cups: ["sunflower"], coins: 250, gems: 50, color: Theme.mint, deep: Theme.mintDeep)
                        }
                        if !p.purchased.contains(ProductID.premium) {
                            bundleCard(ProductID.premium, title: L("shop.premium", "Premium Bundle"), cups: ["cottoncandy", "mintchoco", "peach"], coins: 500, gems: 150, color: Theme.grape, deep: Theme.grapeDeep)
                        }
                        removeAds
                        section(L("shop.gems", "Cup Gems"))
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            gemPack(ProductID.gems100, 100, 1, nil)
                            gemPack(ProductID.gems550, 550, 2, L("shop.popular", "Popular"))
                            gemPack(ProductID.gems1200, 1200, 3, nil)
                            gemPack(ProductID.gems2500, 2500, 4, L("shop.best", "Best value"))
                        }
                        freeGems
                        section(L("shop.cups", "Premium Cups"))
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                            ForEach(Catalog.cups.filter { if case .iap = $0.unlock { return true }; return false }) { c in premiumCup(c) }
                        }
                        Button { Task { await store.restore() } } label: {
                            Label(L("shop.restore", "Restore Purchases"), systemImage: "arrow.clockwise").font(Theme.title(18)).frame(maxWidth: .infinity)
                        }
                        .candy(Theme.sky, Theme.skyDeep).accessibilityIdentifier("restore")
                        HStack(spacing: 18) {
                            Button(L("settings.terms", "Terms of Use")) { openURL(Links.terms) }
                            Button(L("settings.privacy", "Privacy Policy")) { openURL(Links.privacy) }
                        }
                        .font(Theme.body(13, .heavy)).foregroundStyle(.white).shadow(color: Theme.ink, radius: 0, x: 0, y: 1.5)
                        Text(L("shop.note", "All purchases are optional one-time purchases. Gems and coins can't be exchanged for money.")).font(Theme.body(12, .semibold))
                            .foregroundStyle(.white).multilineTextAlignment(.center).shadow(color: Theme.ink, radius: 0, x: 0, y: 1).padding(.bottom, 30)
                    }
                    .padding(.horizontal, 16).padding(.top, 12)
                }
            }
            if store.busy != nil { Color.black.opacity(0.25).ignoresSafeArea(); ProgressView().controlSize(.large).tint(.white) }
        }
        .alert(L("shop.title", "Shop"), isPresented: Binding(get: { store.message != nil }, set: { if !$0 { store.message = nil } })) {
            Button(L("common.ok", "OK")) { store.message = nil }
        } message: { Text(store.message ?? "") }
        .task { await store.loadProducts() }
    }

    private func section(_ t: String) -> some View {
        HStack { Text(t).font(Theme.title(24)).foregroundStyle(.white).outlined(2); Spacer() }
    }

    private func buyButton(_ id: String, _ color: Color = Theme.sun, _ deep: Color = Theme.sunDeep) -> some View {
        Button { Task { await model.store.buy(id) } } label: {
            Text(model.store.price(id)).font(Theme.title(20)).frame(minWidth: 70)
        }
        .candy(color, deep, radius: 18).accessibilityIdentifier("buy.\(id)")
    }

    private func bundleCard(_ id: String, title: String, cups: [String], coins: Int, gems: Int, color: Color, deep: Color) -> some View {
        VStack(spacing: 10) {
            HStack {
                Text(title).font(Theme.title(26)).foregroundStyle(.white).outlined(2)
                Spacer()
                Text(L("shop.once", "One-time offer")).font(Theme.body(12, .heavy)).foregroundStyle(Theme.ink).padding(.horizontal, 10).padding(.vertical, 4).background(Capsule().fill(Theme.sun))
            }
            HStack(spacing: -10) {
                ForEach(cups, id: \.self) { c in CupCharacter(cup: c, face: "happy", size: cups.count > 1 ? 86 : 104) }
                Spacer()
                VStack(alignment: .trailing, spacing: 6) {
                    HStack(spacing: 4) { Image("icon_coin").resizable().frame(width: 26, height: 26); Text(num(coins)).font(Theme.title(22)) }
                    HStack(spacing: 4) { Image("icon_gem").resizable().frame(width: 26, height: 26); Text(num(gems)).font(Theme.title(22)) }
                }
                .foregroundStyle(.white).outlined(1.5)
            }
            HStack {
                Text(cups.count > 1 ? L("shop.3cups", "3 exclusive cups") : L("shop.1cup", "1 exclusive cup")).font(Theme.body(14, .heavy)).foregroundStyle(.white)
                Spacer()
                buyButton(id)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 26).fill(LinearGradient(colors: [color, deep], startPoint: .top, endPoint: .bottom)))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(Theme.ink, lineWidth: 3))
    }

    private var removeAds: some View {
        HStack(spacing: 12) {
            ZStack {
                Image(systemName: "tv").font(.system(size: 34, weight: .heavy)).foregroundStyle(Theme.ink)
                Image(systemName: "nosign").font(.system(size: 44, weight: .heavy)).foregroundStyle(Theme.coral)
            }
            .frame(width: 56)
            VStack(alignment: .leading, spacing: 3) {
                Text(L("shop.noads", "Remove Ads")).font(Theme.title(22)).foregroundStyle(Theme.ink)
                Text(L("shop.noads.d", "No more ads between games. Optional reward videos stay available.")).font(Theme.body(12, .bold)).foregroundStyle(Theme.ink.opacity(0.7))
            }
            Spacer(minLength: 0)
            if model.profile.removeAds {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 30)).foregroundStyle(Theme.mintDeep)
            } else { buyButton(ProductID.removeAds, Theme.coral, Theme.coralDeep) }
        }
        .padding(14).panel(24)
    }

    private func gemPack(_ id: String, _ n: Int, _ size: Int, _ tag: String?) -> some View {
        VStack(spacing: 6) {
            ZStack {
                ForEach(0..<min(size, 4), id: \.self) { i in
                    Image("icon_gem").resizable().frame(width: 44, height: 44).offset(x: CGFloat(i) * 12 - CGFloat(min(size, 4) - 1) * 6, y: CGFloat(i % 2) * -8)
                }
            }
            .frame(height: 56)
            Text(num(n)).font(Theme.title(26)).foregroundStyle(Theme.ink)
            buyButton(id, Theme.mint, Theme.mintDeep)
        }
        .padding(12).frame(maxWidth: .infinity).panel(22)
        .overlay(alignment: .top) {
            if let tag { Text(tag).font(Theme.body(11, .heavy)).foregroundStyle(.white).padding(.horizontal, 8).padding(.vertical, 3).background(Capsule().fill(Theme.coral)).offset(y: -9) }
        }
    }

    private var freeGems: some View {
        let today = model.today
        let left = freeDay == today ? max(0, 3 - freeCount) : 3
        return HStack(spacing: 12) {
            Image(systemName: "play.rectangle.fill").font(.system(size: 30, weight: .heavy)).foregroundStyle(Theme.grape)
            VStack(alignment: .leading, spacing: 2) {
                Text(L("shop.free", "Free Gems")).font(Theme.title(20)).foregroundStyle(Theme.ink)
                Text(String(format: L("shop.free.d", "Watch a short video for 10 gems (%d left today)."), left)).font(Theme.body(12, .bold)).foregroundStyle(Theme.ink.opacity(0.7))
            }
            Spacer(minLength: 0)
            Button {
                Ads.shared.showRewarded(placement: "free_gems") { ok in
                    guard ok else { return }
                    if freeDay != today { freeDay = today; freeCount = 0 }
                    freeCount += 1
                    model.grant(.gems(10))
                }
            } label: { Text("+10").font(Theme.title(20)) }
            .candy(Theme.grape, Theme.grapeDeep, radius: 18).disabled(left == 0).opacity(left == 0 ? 0.5 : 1)
        }
        .padding(14).panel(24)
    }

    private func premiumCup(_ c: Cosmetic) -> some View {
        let owned = model.profile.owns(c)
        return VStack(spacing: 6) {
            CupCharacter(cup: c.id, face: "happy", size: 92)
            Text(Lang.isArabic ? c.ar : c.en).font(Theme.body(13, .heavy)).foregroundStyle(Theme.ink).lineLimit(1).minimumScaleFactor(0.7)
            if owned {
                Label(L("col.owned", "Owned"), systemImage: "checkmark.circle.fill").font(Theme.body(13, .heavy)).foregroundStyle(Theme.mintDeep).frame(height: 44)
            } else if case .iap(let s) = c.unlock { buyButton(ProductID.prefix + s, Theme.coral, Theme.coralDeep) }
        }
        .padding(12).frame(maxWidth: .infinity).panel(22)
        .overlay(alignment: .topTrailing) { Circle().fill(rarityColor(c.rarity)).frame(width: 14, height: 14).overlay(Circle().stroke(Theme.ink, lineWidth: 2)).padding(10) }
    }
}
