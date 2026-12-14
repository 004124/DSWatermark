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
                .padding(.horizontal, 26)
        }
        .toastHost()
        .environmentObject(toast)
    }
}

// MARK: - 液态玻璃 Dock

struct LiquidGlassBar<Content: View>: View {
    var corner: CGFloat = 34
    @ViewBuilder var content: Content

    /// 缓慢流动的高光，让玻璃有"液体"感；用 offset 动画，不重绘模糊层
    @State private var drift: CGFloat = -0.15

    var body: some View {
        content
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .background {
                ZStack {
                    Capsule()
                        .fill(.ultraThinMaterial)

                    // 玻璃体：上亮下暗
                    Capsule()
                        .fill(
                            LinearGradient(colors: [
                                Color.white.opacity(0.20),
                                Color.white.opacity(0.04),
                                Color.white.opacity(0.10)
                            ], startPoint: .top, endPoint: .bottom)
                        )

                    // 液体高光扫光
                    GeometryReader { geo in
                        Capsule()
                            .fill(
                                LinearGradient(colors: [
                                    Color.white.opacity(0.0),
                                    Color.white.opacity(0.30),
                                    Color.white.opacity(0.0)
                                ], startPoint: .leading, endPoint: .trailing)
                            )
                            .frame(width: geo.size.width * 0.55)
                            .offset(x: drift * geo.size.width)
                            .blendMode(.plusLighter)
                    }
                    .allowsHitTesting(false)

                    // 底部折射反光
                    Capsule()
                        .fill(
                            LinearGradient(colors: [
                                Color.white.opacity(0.0),
                                DSTheme.accent.opacity(0.16)
                            ], startPoint: .center, endPoint: .bottom)
                        )
                        .blendMode(.plusLighter)
                        .allowsHitTesting(false)
                }
            }
            .overlay {
                // 内外双描边，模拟玻璃厚度
                Capsule()
                    .strokeBorder(
                        LinearGradient(colors: [
                            Color.white.opacity(0.62),
                            Color.white.opacity(0.10),
                            Color.white.opacity(0.30)
                        ], startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1.1
                    )
            }
            .overlay(alignment: .top) {
                Capsule()
                    .fill(Color.white.opacity(0.65))
                    .frame(height: 1)
                    .padding(.horizontal, 30)
                    .blur(radius: 0.5)
                    .offset(y: 1.5)
                    .allowsHitTesting(false)
            }
            .clipShape(Capsule())
            .shadow(color: Color.black.opacity(0.55), radius: 28, x: 0, y: 14)
            .shadow(color: DSTheme.accent.opacity(0.16), radius: 22, x: 0, y: 4)
            .onAppear {
                withAnimation(.easeInOut(duration: 7.5).repeatForever(autoreverses: true)) {
                    drift = 0.62
                }
            }
    }
}

struct TabBar: View {
    @Binding var selection: AppTab
    @Namespace private var namespace

    var body: some View {
        LiquidGlassBar {
            HStack(spacing: 4) {
                ForEach(AppTab.allCases) { item in
                    tabButton(item)
                }
            }
        }
        .padding(.bottom, 4)
    }

    @ViewBuilder
    private func tabButton(_ item: AppTab) -> some View {
        let isSelected = selection == item
        Button {
            guard !isSelected else { return }
            withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                selection = item
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: item.icon)
                    .font(.system(size: 14, weight: .semibold))
                Text(item.title)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(isSelected ? Color.black.opacity(0.88) : Color.white.opacity(0.66))
            .padding(.horizontal, 20)
            .padding(.vertical, 11)
            .background {
                if isSelected {
                    Capsule()
                        .fill(DSTheme.gradient)
                        .overlay {
                            Capsule()
                                .strokeBorder(Color.white.opacity(0.55), lineWidth: 0.8)
                        }
                        .shadow(color: DSTheme.accent.opacity(0.35), radius: 12, x: 0, y: 4)
                        .matchedGeometryEffect(id: "dockSelection", in: namespace)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
