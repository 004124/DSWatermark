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

            TabBar(selection: $tab)
                .padding(.horizontal, 72)
        }
        .toastHost()
        .environmentObject(toast)
    }
}

struct TabBar: View {
    @Binding var selection: AppTab
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { item in
                tabButton(item)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        .background {
            Capsule().fill(.regularMaterial)
        }
        .overlay {
            Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(scheme == .light ? 0.12 : 0.32),
                radius: 14, x: 0, y: 7)
        .padding(.bottom, 6)
    }

    @ViewBuilder
    private func tabButton(_ item: AppTab) -> some View {
        let isSelected = selection == item
        Button {
            guard !isSelected else { return }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.9)) {
                selection = item
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: isSelected ? item.icon : item.icon.replacingOccurrences(of: ".fill", with: ""))
                    .font(.system(size: 17, weight: .semibold))
                    .frame(height: 20)
                Text(item.title)
                    .font(.system(size: 10.5, weight: isSelected ? .bold : .medium))
            }
            .foregroundStyle(isSelected ? DSTheme.accent : Color.primary.opacity(0.45))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .scaleEffect(isSelected ? 1.04 : 1.0)
        .animation(.spring(response: 0.3, dampingFraction: 0.85), value: isSelected)
    }
}
