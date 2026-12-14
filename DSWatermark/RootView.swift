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
    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(AppTab.allCases) { item in
                tabButton(item)
            }
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 6)
        .background {
            Capsule().fill(.regularMaterial)
        }
        .overlay {
            Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(scheme == .light ? 0.12 : 0.35),
                radius: 14, x: 0, y: 7)
        .padding(.bottom, 6)
    }

    @ViewBuilder
    private func tabButton(_ item: AppTab) -> some View {
        let isSelected = selection == item
        Button {
            guard !isSelected else { return }
            withAnimation(.spring(response: 0.34, dampingFraction: 0.88)) {
                selection = item
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: item.icon)
                    .font(.system(size: 13, weight: .semibold))
                Text(item.title)
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(isSelected ? Color.black.opacity(0.88) : Color.primary.opacity(0.60))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background {
                if isSelected {
                    Capsule()
                        .fill(DSTheme.gradient)
                        .matchedGeometryEffect(id: "dockSelection", in: namespace)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
