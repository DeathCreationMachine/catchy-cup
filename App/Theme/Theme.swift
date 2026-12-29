import SwiftUI
import UIKit

enum Theme {
    static let ink = Color(red: 0.29, green: 0.18, blue: 0.165)        // cocoa outline
    static let cream = Color(red: 1.0, green: 0.97, blue: 0.91)
    static let sky = Color(red: 0.37, green: 0.78, blue: 1.0)
    static let skyDeep = Color(red: 0.18, green: 0.56, blue: 0.91)
    static let sun = Color(red: 1.0, green: 0.79, blue: 0.24)
    static let sunDeep = Color(red: 0.93, green: 0.55, blue: 0.08)
    static let coral = Color(red: 1.0, green: 0.44, blue: 0.57)
    static let coralDeep = Color(red: 0.85, green: 0.25, blue: 0.40)
    static let mint = Color(red: 0.31, green: 0.82, blue: 0.65)
    static let mintDeep = Color(red: 0.15, green: 0.62, blue: 0.47)
    static let grape = Color(red: 0.55, green: 0.42, blue: 1.0)
    static let grapeDeep = Color(red: 0.38, green: 0.26, blue: 0.82)
    static let panel = Color.white

    static func title(_ size: CGFloat) -> Font { Lang.isArabic ? .custom("Lalezar-Regular", size: size * 1.05) : .custom("LilitaOne", size: size) }
    static func body(_ size: CGFloat, _ w: Font.Weight = .bold) -> Font { .system(size: size, weight: w, design: .rounded) }
}

/// Glossy "candy" button with a 3-D lip that sinks when pressed (plus sound + haptic).
struct CandyButtonStyle: ButtonStyle {
    var color: Color = Theme.sun
    var deep: Color = Theme.sunDeep
    var radius: CGFloat = 22
    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return configuration.label
            .foregroundStyle(.white)
            .shadow(color: Theme.ink.opacity(0.55), radius: 0, x: 0, y: 2)
            .padding(.horizontal, 18).padding(.vertical, 12)
            .frame(minHeight: 50)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: radius).fill(deep).offset(y: pressed ? 1 : 5)
                    RoundedRectangle(cornerRadius: radius).fill(LinearGradient(colors: [color.opacity(0.92), color], startPoint: .top, endPoint: .bottom))
                    RoundedRectangle(cornerRadius: radius - 6).fill(.white.opacity(0.28)).padding(.horizontal, 10).padding(.top, 5).padding(.bottom, 26).blur(radius: 0.5)
                    RoundedRectangle(cornerRadius: radius).stroke(Theme.ink, lineWidth: 3)
                }
            )
            .offset(y: pressed ? 4 : 0)
            .scaleEffect(pressed ? 0.97 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.6), value: pressed)
            .onChange(of: pressed) { _, now in if now { Haptics.tap(); Sound.play("tap") } }
    }
}

extension View {
    func candy(_ color: Color = Theme.sun, _ deep: Color = Theme.sunDeep, radius: CGFloat = 22) -> some View {
        buttonStyle(CandyButtonStyle(color: color, deep: deep, radius: radius))
    }
    /// White rounded panel with the cocoa outline used across the game.
    func panel(_ radius: CGFloat = 26, fill: Color = .white) -> some View {
        background(
            ZStack {
                RoundedRectangle(cornerRadius: radius).fill(Theme.ink.opacity(0.25)).offset(y: 6)
                RoundedRectangle(cornerRadius: radius).fill(fill)
                RoundedRectangle(cornerRadius: radius).stroke(Theme.ink, lineWidth: 3)
            }
        )
    }
    /// Title text with a thick cartoon outline.
    func outlined(_ width: CGFloat = 2.5) -> some View {
        self.shadow(color: Theme.ink, radius: 0, x: width, y: 0).shadow(color: Theme.ink, radius: 0, x: -width, y: 0)
            .shadow(color: Theme.ink, radius: 0, x: 0, y: width).shadow(color: Theme.ink, radius: 0, x: 0, y: -width)
            .shadow(color: Theme.ink, radius: 0, x: 0, y: width + 2)
    }
}

/// Coin / gem balance pill.
struct CurrencyPill: View {
    let icon: String
    let value: Int
    var plus: (() -> Void)? = nil
    var body: some View {
        HStack(spacing: 6) {
            Image(icon).resizable().scaledToFit().frame(width: 30, height: 30)
            Text(num(value)).font(Theme.title(20)).foregroundStyle(Theme.ink).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.6)
            if let plus {
                Button(action: plus) {
                    Image(systemName: "plus").font(.system(size: 13, weight: .black)).foregroundStyle(.white)
                        .frame(width: 24, height: 24).background(Circle().fill(Theme.mint)).overlay(Circle().stroke(Theme.ink, lineWidth: 2))
                }
                .frame(width: 44, height: 44).contentShape(Rectangle())
                .accessibilityLabel(L("shop.title", "Shop"))
            }
        }
        .padding(.leading, 6).padding(.trailing, plus == nil ? 14 : 0).frame(height: 44)
        .background(Capsule().fill(.white.opacity(0.92)).overlay(Capsule().stroke(Theme.ink, lineWidth: 2.5)))
    }
}

/// Round icon button used on the home screen and in screen headers.
struct RoundIconButton: View {
    let system: String
    var color: Color = Theme.sky
    var deep: Color = Theme.skyDeep
    var size: CGFloat = 54
    let label: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: system).font(.system(size: size * 0.42, weight: .heavy)).frame(width: size - 36, height: size - 24)
        }
        .candy(color, deep, radius: size / 2)
        .accessibilityLabel(label)
    }
}

/// Screen header: back button, title, optional trailing content.
struct ScreenHeader<Trailing: View>: View {
    let title: String
    let back: () -> Void
    @ViewBuilder var trailing: Trailing
    var body: some View {
        HStack(spacing: 10) {
            RoundIconButton(system: Lang.isArabic ? "chevron.right" : "chevron.left", color: Theme.coral, deep: Theme.coralDeep, size: 50, label: L("common.back", "Back"), action: back)
                .accessibilityIdentifier("back")
            Text(title).font(Theme.title(30)).foregroundStyle(.white).outlined().lineLimit(1).minimumScaleFactor(0.6)
            Spacer(minLength: 4)
            trailing
        }
        .padding(.horizontal, 16).padding(.top, 6)
    }
}

/// Composite cup character (cup + face) for menus, matching the in-game sprite stack.
struct CupCharacter: View {
    let cup: String
    var face: String = "smile"
    var size: CGFloat = 160
    var showHand = false
    var body: some View {
        ZStack(alignment: .topLeading) {
            if showHand { Image("hand_back").resizable().frame(width: size, height: size * 280 / 260) }
            Image("cup_\(cup)").resizable().frame(width: size, height: size)
            Image("face_\(face)").resizable().frame(width: size, height: size)
            if showHand { Image("hand_front").resizable().frame(width: size, height: size * 280 / 260) }
        }
        .frame(width: size, height: showHand ? size * 280 / 260 : size, alignment: .topLeading)
        .accessibilityHidden(true)
    }
}

/// Full-screen themed background (the selected world art).
struct WorldBackground: View {
    let id: String
    var dim: Double = 0
    var body: some View {
        GeometryReader { g in
            Image("bg_\(id)").resizable().scaledToFill().frame(width: g.size.width, height: g.size.height).clipped()
                .overlay(Color.black.opacity(dim))
        }
        .ignoresSafeArea()
    }
}

struct Toast: Identifiable, Equatable {
    let id = UUID()
    let icon: String
    let text: String
}

struct ToastView: View {
    let toast: Toast
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: toast.icon).font(.system(size: 20, weight: .heavy)).foregroundStyle(Theme.sunDeep)
            Text(toast.text).font(Theme.body(16, .heavy)).foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
        }
        .padding(.horizontal, 18).padding(.vertical, 12)
        .panel(22, fill: Theme.cream)
        .padding(.horizontal, 24)
    }
}
