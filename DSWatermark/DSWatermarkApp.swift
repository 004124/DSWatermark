import SwiftUI

@main
struct DSWatermarkApp: App {
    @AppStorage("appearance") private var appearance: String = "system"
    @AppStorage("appLang") private var appLang = "zh"

    init() {
        AppFont.registerFonts()
    }

    var body: some Scene {
        WindowGroup {
            LaunchContainer()
                .preferredColorScheme(colorScheme)
                .tint(DSTheme.systemBlue)
                .environment(\.layoutDirection, language.layoutDirection)
                .environment(\.font, AppFont.s(size: 15, weight: .regular))
                .id(appLang)
        }
    }

    private var language: AppLanguage {
        AppLanguage(rawValue: appLang) ?? .zh
    }

    private var colorScheme: ColorScheme? {
        switch appearance {
        case "dark": return .dark
        case "light": return .light
        default: return nil
        }
    }
}
