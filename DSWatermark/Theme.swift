import SwiftUI

enum DSTheme {
    static let accent = Color(red: 0.36, green: 0.92, blue: 0.94)
    static let accent2 = Color(red: 0.99, green: 0.36, blue: 0.56)
    static let ink = Color(red: 0.03, green: 0.035, blue: 0.06)

    static var gradient: LinearGradient {
        LinearGradient(colors: [accent, accent2],
                       startPoint: .topLeading,
                       endPoint: .bottomTrailing)
    }

    static var softGradient: LinearGradient {
        LinearGradient(colors: [accent.opacity(0.95), accent2.opacity(0.95)],
                       startPoint: .leading,
                       endPoint: .trailing)
    }
}

/// 背景：径向渐变堆叠，替代原来的大半径 blur（避免滚动时反复重算）
struct AppBackground: View {
    var body: some View {
        ZStack {
            DSTheme.ink

            RadialGradient(colors: [DSTheme.accent.opacity(0.24), DSTheme.accent.opacity(0.0)],
                           center: UnitPoint(x: 0.16, y: 0.10),
                           startRadius: 8,
                           endRadius: 520)

            RadialGradient(colors: [DSTheme.accent2.opacity(0.18), DSTheme.accent2.opacity(0.0)],
                           center: UnitPoint(x: 0.92, y: 0.46),
                           startRadius: 6,
                           endRadius: 480)

            LinearGradient(colors: [Color.black.opacity(0.0), Color.black.opacity(0.45)],
                           startPoint: .center,
                           endPoint: .bottom)
        }
        .ignoresSafeArea()
    }
}
