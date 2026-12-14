import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case home
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "主页"
        case .settings: return "设置"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

struct RootView: View {
    @State private var tab: AppTab = .home
    @StateObject private var toast = ToastCenter()

    var body: some View {
        ZStack(alignment: .bottom) {
            AppBackground()

            Group {
                switch tab {
                case .home:
                    HomeView()
                case .settings:
                    SettingsView()
                }
            }
            .transition(.opacity)

            TabBar(selection: $tab)
        }
        .toastHost()
        .environmentObject(toast)
    }
}

struct TabBar: View {
    @Binding var selection: AppTab
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { item in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) {
                        selection = item
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: item.icon)
                            .font(.system(size: 14, weight: .semibold))
                        Text(item.title)
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundStyle(selection == item ? Color.black.opacity(0.88) : Color.white.opacity(0.62))
                    .padding(.horizontal, 22)
                    .padding(.vertical, 12)
                    .background {
                        if selection == item {
                            Capsule()
                                .fill(DSTheme.gradient)
                                .matchedGeometryEffect(id: "tabHighlight", in: namespace)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay {
            Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.45), radius: 24, x: 0, y: 10)
        .padding(.bottom, 6)
    }
}
