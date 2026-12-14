import SwiftUI
import UIKit

enum DSTheme {
    /// 深色模式用亮青，浅色模式自动换成深青，白底上也够清楚
    static let accent = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.36, green: 0.92, blue: 0.94, alpha: 1.0)
            : UIColor(red: 0.00, green: 0.50, blue: 0.56, alpha: 1.0)
    })

    static let accent2 = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.99, green: 0.36, blue: 0.56, alpha: 1.0)
            : UIColor(red: 0.80, green: 0.10, blue: 0.34, alpha: 1.0)
    })
    static let ink = Color(red: 0.03, green: 0.035, blue: 0.06)

    /// 品牌色：固定亮青→亮粉，不随深浅色变化，图标牌在两种模式下长得一样
    static let brand = Color(red: 0.36, green: 0.92, blue: 0.94)
    static let brand2 = Color(red: 0.99, green: 0.36, blue: 0.56)
    static let brandInk = Color(red: 0.04, green: 0.06, blue: 0.10)

    static var brandGradient: LinearGradient {
        LinearGradient(colors: [brand, brand2],
                       startPoint: .topLeading,
                       endPoint: .bottomTrailing)
    }

    /// iOS App Store 那种蓝
    static let systemBlue = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.04, green: 0.52, blue: 1.00, alpha: 1.0)
            : UIColor(red: 0.00, green: 0.478, blue: 1.00, alpha: 1.0)
    })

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

/// 背景：蓝调径向光，深浅两套（不含粉/青霓虹）
struct AppBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            if scheme == .light {
                Color(red: 0.972, green: 0.976, blue: 0.984)

                RadialGradient(colors: [DSTheme.systemBlue.opacity(0.12), DSTheme.systemBlue.opacity(0.0)],
                               center: UnitPoint(x: 0.10, y: 0.02),
                               startRadius: 6,
                               endRadius: 480)

                RadialGradient(colors: [DSTheme.systemBlue.opacity(0.06), DSTheme.systemBlue.opacity(0.0)],
                               center: UnitPoint(x: 0.95, y: 0.30),
                               startRadius: 6,
                               endRadius: 420)

                RadialGradient(colors: [Color.black.opacity(0.05), Color.black.opacity(0.0)],
                               center: UnitPoint(x: 0.5, y: 1.05),
                               startRadius: 20,
                               endRadius: 620)
            } else {
                Color(red: 0.03, green: 0.035, blue: 0.06)

                RadialGradient(colors: [DSTheme.systemBlue.opacity(0.20), DSTheme.systemBlue.opacity(0.0)],
                               center: UnitPoint(x: 0.16, y: 0.06),
                               startRadius: 8,
                               endRadius: 520)

                RadialGradient(colors: [DSTheme.systemBlue.opacity(0.10), DSTheme.systemBlue.opacity(0.0)],
                               center: UnitPoint(x: 0.92, y: 0.42),
                               startRadius: 6,
                               endRadius: 460)

                LinearGradient(colors: [Color.black.opacity(0.0), Color.black.opacity(0.40)],
                               startPoint: .center,
                               endPoint: .bottom)
            }
        }
        .ignoresSafeArea()
    }
}
