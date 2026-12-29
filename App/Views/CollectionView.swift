import SwiftUI
import CatchyCore

struct CollectionView: View {
    @Environment(AppModel.self) private var model
    @State private var tab: CosmeticKind = .cup
    @State private var note: String? = nil

    var body: some View {
        let p = model.profile
        ZStack {
            WorldBackground(id: p.selectedID(.background), dim: 0.1)
            VStack(spacing: 0) {
                ScreenHeader(title: L("col.title", "My Cups"), back: { model.go(.home) }) {
                    CurrencyPill(icon: "icon_coin", value: p.coins)
                }
                preview
                tabs
                ScrollView(showsIndicators: false) {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                        ForEach(Catalog.items(tab)) { c in cell(c) }
                    }
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    HStack(spacing: 6) {
                        Image("icon_gem").resizable().frame(width: 24, height: 24)
                        Text(num(p.gems)).font(Theme.title(18)).foregroundStyle(.white).outlined(1.5)
                    }
                    .padding(.bottom, 20)
                }
            }
            if let note { VStack { Spacer(); ToastView(toast: Toast(icon: "info.circle.fill", text: note)).padding(.bottom, 40) }.transition(.move(edge: .bottom)) }
        }
    }

    private var preview: some View {
        let p = model.profile
        return HStack(spacing: 16) {
            CupCharacter(cup: p.selectedID(.cup), face: p.selectedID(.face), size: 120, showHand: true)
            VStack(alignment: .leading, spacing: 6) {
                let cup = Catalog.item(.cup, p.selectedID(.cup))
                Text(cup.map { Lang.isArabic ? $0.ar : $0.en } ?? "").font(Theme.title(24)).foregroundStyle(Theme.ink).lineLimit(2).minimumScaleFactor(0.7)
                Text(cup.map { Lang.isArabic ? $0.personalityAR : $0.personalityEN } ?? "").font(Theme.body(14, .bold)).foregroundStyle(Theme.ink.opacity(0.7))
                Text(String(format: L("col.count", "%d of %d cups collected"), p.cupsOwned, Catalog.cups.count)).font(Theme.body(13, .heavy)).foregroundStyle(Theme.coralDeep)
            }
            Spacer(minLength: 0)
        }
        .padding(14).panel(26).padding(.horizontal, 16).padding(.top, 10)
    }

    private var tabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(CosmeticKind.allCases, id: \.self) { k in
                    Button { tab = k; Sound.play("tap") } label: {
                        Text(kindTitle(k)).font(Theme.title(17)).foregroundStyle(tab == k ? .white : Theme.ink)
                            .padding(.horizontal, 14).padding(.vertical, 8)
                            .background(Capsule().fill(tab == k ? Theme.coral : .white).overlay(Capsule().stroke(Theme.ink, lineWidth: 2.5)))
                    }
                    .accessibilityIdentifier("tab.\(k.rawValue)")
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
        }
    }

    private func kindTitle(_ k: CosmeticKind) -> String {
        switch k {
        case .cup: return L("kind.cup", "Cups")
        case .face: return L("kind.face", "Faces")
        case .background: return L("kind.bg", "Worlds")
        case .effect: return L("kind.fx", "Effects")
        case .sleeve: return L("kind.sleeve", "Sleeves")
        }
    }

    @ViewBuilder private func art(_ c: Cosmetic) -> some View {
        switch c.kind {
        case .cup: CupCharacter(cup: c.id, face: "smile", size: 78)
        case .face: CupCharacter(cup: model.profile.selectedID(.cup), face: c.id, size: 78)
        case .background: Image("bg_\(c.id)").resizable().scaledToFill().frame(width: 62, height: 78).clipShape(RoundedRectangle(cornerRadius: 12)).overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.ink, lineWidth: 2))
        case .effect:
            ZStack {
                Image("item_gold").resizable().frame(width: 40, height: 40)
                Image(systemName: c.id == "hearts" ? "heart.fill" : c.id == "stars" ? "star.fill" : c.id == "confetti" ? "party.popper.fill" : "sparkles")
                    .font(.system(size: 26, weight: .heavy)).foregroundStyle(c.id == "hearts" ? Theme.coral : Theme.sunDeep).offset(x: 20, y: -20)
            }
            .frame(width: 78, height: 78)
        case .sleeve:
            Capsule().fill(sleeveColor(c.id)).frame(width: 30, height: 70).overlay(Capsule().stroke(Theme.ink, lineWidth: 3)).rotationEffect(.degrees(35))
                .overlay(alignment: .top) { Circle().fill(Color(red: 1, green: 0.82, blue: 0.69)).frame(width: 26, height: 26).overlay(Circle().stroke(Theme.ink, lineWidth: 2.5)).offset(x: 18, y: -4) }
                .frame(width: 78, height: 78)
        }
    }

    private func cell(_ c: Cosmetic) -> some View {
        let p = model.profile
        let owned = p.owns(c)
        let equipped = owned && p.selectedID(c.kind) == c.id
        return Button { tap(c) } label: {
            VStack(spacing: 4) {
                art(c).frame(height: 80).saturation(owned ? 1 : 0.35).opacity(owned ? 1 : 0.85)
                Text(Lang.isArabic ? c.ar : c.en).font(Theme.body(12, .heavy)).foregroundStyle(Theme.ink).lineLimit(2).multilineTextAlignment(.center).minimumScaleFactor(0.7).frame(height: 30)
                priceTag(c, owned: owned, equipped: equipped)
            }
            .padding(8).frame(maxWidth: .infinity)
            .panel(20, fill: equipped ? Color(red: 1, green: 0.96, blue: 0.82) : .white)
            .overlay(alignment: .topTrailing) {
                if c.rarity != .common {
                    Circle().fill(rarityColor(c.rarity)).frame(width: 14, height: 14).overlay(Circle().stroke(Theme.ink, lineWidth: 2)).padding(8)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("item.\(c.key)")
    }

    @ViewBuilder private func priceTag(_ c: Cosmetic, owned: Bool, equipped: Bool) -> some View {
        if equipped {
            Label(L("col.equipped", "Equipped"), systemImage: "checkmark.circle.fill").font(Theme.body(12, .heavy)).foregroundStyle(Theme.mintDeep)
        } else if owned {
            Text(L("col.use", "Use")).font(Theme.title(15)).foregroundStyle(.white).padding(.horizontal, 14).padding(.vertical, 3).background(Capsule().fill(Theme.sky))
        } else {
            switch c.unlock {
            case .coins(let n): HStack(spacing: 3) { Image("icon_coin").resizable().frame(width: 18, height: 18); Text(num(n)).font(Theme.title(15)).foregroundStyle(Theme.ink) }
            case .gems(let n): HStack(spacing: 3) { Image("icon_gem").resizable().frame(width: 18, height: 18); Text(num(n)).font(Theme.title(15)).foregroundStyle(Theme.ink) }
            case .level(let l): Label(String(format: L("common.level", "Lv %d"), l), systemImage: "lock.fill").font(Theme.body(12, .heavy)).foregroundStyle(Theme.grapeDeep)
            case .iap(let s): Text(model.store.price(ProductID.prefix + s)).font(Theme.title(15)).foregroundStyle(.white).padding(.horizontal, 10).padding(.vertical, 3).background(Capsule().fill(Theme.coral))
            case .bundle: Label(L("col.bundle", "Bundle"), systemImage: "gift.fill").font(Theme.body(12, .heavy)).foregroundStyle(Theme.coralDeep)
            case .daily: Label(L("col.day7", "Day 7"), systemImage: "calendar").font(Theme.body(12, .heavy)).foregroundStyle(Theme.sunDeep)
            case .achievement: Label(L("col.goal", "Goal"), systemImage: "rosette").font(Theme.body(12, .heavy)).foregroundStyle(Theme.sunDeep)
            case .free: EmptyView()
            }
        }
    }

    private func tap(_ c: Cosmetic) {
        if model.profile.owns(c) { model.select(c); return }
        switch model.buy(c) {
        case .ok: model.toast("sparkles", L("col.unlocked", "Unlocked!") + " " + (Lang.isArabic ? c.ar : c.en))
        case .notEnough: Haptics.hurt(); show(L("col.need", "Not enough yet. Play more or visit the Shop!"))
        case .needsPurchase:
            if case .iap(let s) = c.unlock { Task { await model.store.buy(ProductID.prefix + s) } } else { model.go(.shop) }
        case .locked:
            switch c.unlock {
            case .level(let l): show(String(format: L("col.level", "Reach level %d to unlock."), l))
            case .daily: show(L("col.daily", "Claim 7 daily rewards to get this cup."))
            case .achievement: show(L("col.ach", "Reach a score of 1,000 to unlock."))
            default: break
            }
            Haptics.hurt()
        case .alreadyOwned: model.select(c)
        }
    }

    private func show(_ s: String) {
        withAnimation { note = s }
        Task { @MainActor in try? await Task.sleep(nanoseconds: 2_200_000_000); withAnimation { note = nil } }
    }
}

func sleeveColor(_ id: String) -> Color {
    switch id {
    case "pink": return Color(red: 1, green: 0.62, blue: 0.78)
    case "denim": return Color(red: 0.36, green: 0.55, blue: 0.85)
    case "stripes": return Color(red: 0.85, green: 0.9, blue: 1)
    case "gold": return Color(red: 1, green: 0.79, blue: 0.24)
    default: return Color(red: 0.49, green: 0.86, blue: 0.77)
    }
}

func rarityColor(_ r: Rarity) -> Color {
    switch r {
    case .common: return .gray
    case .special: return Theme.sky
    case .premium: return Theme.grape
    case .legendary: return Theme.sun
    }
}
