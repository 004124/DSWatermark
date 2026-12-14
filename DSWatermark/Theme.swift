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
        LinearGradient(colors: [accent.opacity(0.9), accent2.opacity(0.9)],
                       startPoint: .leading,
                       endPoint: .trailing)
    }
}

struct AppBackground: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                DSTheme.ink
                Circle()
                    .fill(DSTheme.accent.opacity(0.26))
                    .frame(width: geo.size.width * 0.9)
                    .blur(radius: 110)
                    .offset(x: -geo.size.width * 0.35, y: -geo.size.height * 0.28)
                Circle()
                    .fill(DSTheme.accent2.opacity(0.20))
                    .frame(width: geo.size.width * 0.8)
                    .blur(radius: 120)
                    .offset(x: geo.size.width * 0.38, y: -geo.size.height * 0.04)
            }
        }
        .ignoresSafeArea()
    }
}
