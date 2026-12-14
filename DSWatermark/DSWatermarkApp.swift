import SwiftUI

@main
struct DSWatermarkApp: App {
    @AppStorage("appearance") private var appearance: String = "system"

    var body: some Scene {
        WindowGroup {
            LaunchContainer()
                .preferredColorScheme(colorScheme)
                .tint(DSTheme.systemBlue)
        }
    }

    private var colorScheme: ColorScheme? {
        switch appearance {
        case "dark": return .dark
        case "light": return .light
        default: return nil
        }
    }
}
