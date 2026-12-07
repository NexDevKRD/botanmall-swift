import SwiftUI

// MARK: Logo (same shapes as the web's SVG, so the B follows light and dark mode)

/// The "B" of the Botan mark, in a 100 × 86 box.
struct LogoB: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: .init(x: 7, y: 1))
        p.addLine(to: .init(x: 69, y: 1))
        p.addCurve(to: .init(x: 97, y: 24), control1: .init(x: 87, y: 1), control2: .init(x: 97, y: 11))
        p.addCurve(to: .init(x: 86, y: 43), control1: .init(x: 97, y: 33), control2: .init(x: 93, y: 39))
        p.addCurve(to: .init(x: 98, y: 62), control1: .init(x: 94, y: 47), control2: .init(x: 98, y: 53))
        p.addCurve(to: .init(x: 69, y: 85), control1: .init(x: 98, y: 76), control2: .init(x: 87, y: 85))
        p.addLine(to: .init(x: 7, y: 85))
        p.addLine(to: .init(x: 28, y: 68))
        p.addLine(to: .init(x: 65, y: 68))
        p.addCurve(to: .init(x: 78, y: 59), control1: .init(x: 74, y: 68), control2: .init(x: 78, y: 65))
        p.addCurve(to: .init(x: 65, y: 50), control1: .init(x: 78, y: 53), control2: .init(x: 74, y: 50))
        p.addLine(to: .init(x: 46, y: 50))
        p.addLine(to: .init(x: 46, y: 35))
        p.addLine(to: .init(x: 66, y: 35))
        p.addCurve(to: .init(x: 78, y: 26), control1: .init(x: 74, y: 35), control2: .init(x: 78, y: 32))
        p.addCurve(to: .init(x: 66, y: 17), control1: .init(x: 78, y: 20), control2: .init(x: 74, y: 17))
        p.addLine(to: .init(x: 28, y: 17))
        p.closeSubpath()
        return p.applying(.init(scaleX: rect.width / 100, y: rect.height / 86))
    }
}

/// The blue "play" triangle of the Botan mark, in the same 100 × 86 box.
struct LogoPlay: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: .init(x: 5, y: 21))
        p.addCurve(to: .init(x: 9, y: 19), control1: .init(x: 5, y: 19), control2: .init(x: 7, y: 18))
        p.addLine(to: .init(x: 43, y: 41))
        p.addCurve(to: .init(x: 43, y: 45), control1: .init(x: 45, y: 42), control2: .init(x: 45, y: 44))
        p.addLine(to: .init(x: 9, y: 67))
        p.addCurve(to: .init(x: 5, y: 65), control1: .init(x: 7, y: 68), control2: .init(x: 5, y: 67))
        p.closeSubpath()
        return p.applying(.init(scaleX: rect.width / 100, y: rect.height / 86))
    }
}

extension Color {
    static let logoBlue = Color(red: 0.196, green: 0.533, blue: 0.788)  // #3288c9, from the web logo
}

/// Mark + "Botan Mall." + بۆتان مۆڵ, like the web header. Plays a short intro the first time it appears.
struct BotanLogo: View {
    var size: CGFloat = 30
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        HStack(spacing: size * 0.3) {
            ZStack {
                LogoB().fill(Color(uiColor: .label))
                    .scaleEffect(shown ? 1 : 0.6)
                    .opacity(shown ? 1 : 0)
                LogoPlay().fill(Color.logoBlue)
                    .offset(x: shown ? 0 : -size * 0.6)
                    .opacity(shown ? 1 : 0)
            }
            .frame(width: size * 1.16, height: size)

            VStack(alignment: .leading, spacing: -2) {
                HStack(spacing: 0) {
                    Text(verbatim: "Botan Mall")
                    Text(verbatim: ".").foregroundStyle(Color.logoBlue)
                }
                .font(.system(size: size * 0.6, weight: .heavy))
                Text(verbatim: "بۆتان مۆڵ")
                    .font(.system(size: size * 0.36, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .environment(\.layoutDirection, .leftToRight)
            .opacity(shown ? 1 : 0)
            .offset(x: shown ? 0 : -8)
        }
        .environment(\.layoutDirection, .leftToRight)
        .fixedSize()
        .onAppear {
            guard !shown else { return }
            if reduceMotion { shown = true } else {
                withAnimation(.spring(duration: 0.7, bounce: 0.45).delay(0.15)) { shown = true }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Botan Mall")
    }
}

// MARK: Appearance

enum Appearance: String, Codable, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var name: String { ["system": "System", "light": "Light", "dark": "Dark"][rawValue]! }
    var symbol: String { ["system": "circle.lefthalf.filled", "light": "sun.max.fill", "dark": "moon.fill"][rawValue]! }
    var scheme: ColorScheme? { self == .light ? .light : self == .dark ? .dark : nil }
}

/// One tap flips between light and dark (from "System" it flips away from what is showing now).
struct ThemeToggle: View {
    @Environment(Store.self) private var store
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let dark = scheme == .dark
        Button {
            withAnimation(.easeInOut(duration: 0.35)) { store.appearance = dark ? .light : .dark }
        } label: {
            Image(systemName: dark ? "sun.max.fill" : "moon.fill")
                .contentTransition(.symbolEffect(.replace.downUp))
                .foregroundStyle(dark ? Color.sun : Color.brand)
        }
        .sensoryFeedback(.selection, trigger: dark)
        .accessibilityLabel(dark ? "Switch to light mode" : "Switch to dark mode")
    }
}
