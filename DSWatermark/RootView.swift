import SwiftUI
import UIKit

enum AppTab: String, CaseIterable, Identifiable {
    case home
    case tools
    case history
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return L("主页")
        case .tools: return L("工具")
        case .history: return L("记录")
        case .settings: return L("设置")
        }
    }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .tools: return "wrench.and.screwdriver.fill"
        case .history: return "clock.arrow.circlepath"
        case .settings: return "gearshape.fill"
        }
    }

    static var visibleTabs: [AppTab] {
        if isAppStoreBuild { return [.tools, .history, .settings] }
        return [.home, .tools, .history, .settings]
    }
}

struct RootView: View {
    @State private var tab: AppTab = isAppStoreBuild ? .tools : .home
    @State private var homeMode: HomeMode = .video
    @State private var keyboardShown = false

    @StateObject private var toast = ToastCenter()
    @StateObject private var download = DownloadHub()

    var body: some View {
        ZStack(alignment: .bottom) {
            AppBackground()

            // 两个页面常驻：切 tab 只切显示，解析结果/输入内容/滚动位置都保留
            ZStack {
                if !isAppStoreBuild {
                    HomeView(mode: $homeMode)
                        .opacity(tab == .home ? 1 : 0)
                        .allowsHitTesting(tab == .home)
                }

                ToolsTabView()
                    .opacity(tab == .tools ? 1 : 0)
                    .allowsHitTesting(tab == .tools)

                HistoryTabView(isActive: tab == .history)
                    .opacity(tab == .history ? 1 : 0)
                    .allowsHitTesting(tab == .history)

                SettingsView()
                    .opacity(tab == .settings ? 1 : 0)
                    .allowsHitTesting(tab == .settings)
            }

            TabBar(selection: $tab)
                .padding(.horizontal, 34)
                .opacity(keyboardShown ? 0 : 1)
                .ignoresSafeArea(.keyboard, edges: .bottom)
        }
        .overlay(alignment: .top) {
            if download.active {
                DynamicIslandHUD(progress: download.progress,
                                 title: download.title,
                                 detail: download.detail)
                    .padding(.top, 8)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .zIndex(10)
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.85), value: download.active)
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in
            withAnimation(.easeOut(duration: 0.18)) { keyboardShown = true }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in
            withAnimation(.easeOut(duration: 0.18)) { keyboardShown = false }
        }
        .toastHost()
        .environmentObject(toast)
        .environmentObject(download)
    }
}

struct TabBar: View {
    @Binding var selection: AppTab
    @Namespace private var lens

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.visibleTabs) { item in
                tabButton(item)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        .background {
            ZStack {
                Capsule().fill(.ultraThinMaterial)
                Capsule().fill(
                    LinearGradient(colors: [Color.white.opacity(0.30), Color.white.opacity(0.04), Color.white.opacity(0.10)],
                                   startPoint: .top, endPoint: .bottom)
                )
                Capsule().fill(
                    RadialGradient(colors: [Color.white.opacity(0.22), Color.clear],
                                   center: .topLeading, startRadius: 2, endRadius: 160)
                )
            }
        }
        .overlay {
            Capsule().strokeBorder(
                LinearGradient(colors: [Color.white.opacity(0.62), Color.white.opacity(0.10), Color.white.opacity(0.32)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                lineWidth: 1
            )
        }
        .overlay(alignment: .top) {
            Capsule()
                .fill(LinearGradient(colors: [.clear, Color.white.opacity(0.70), .clear],
                                     startPoint: .leading, endPoint: .trailing))
                .frame(height: 1)
                .padding(.horizontal, 30)
                .blur(radius: 0.6)
        }
        .shadow(color: Color.black.opacity(0.18), radius: 20, x: 0, y: 10)
        .shadow(color: Color.black.opacity(0.07), radius: 3, x: 0, y: 1)
        .padding(.bottom, 6)
    }

    @ViewBuilder
    private func tabButton(_ item: AppTab) -> some View {
        let isSelected = selection == item
        Button {
            guard !isSelected else { return }
            withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
                selection = item
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: isSelected ? item.icon : item.icon.replacingOccurrences(of: ".fill", with: ""))
                    .font(AppFont.s(size: 17, weight: .semibold))
                    .frame(height: 20)
                Text(item.title)
                    .font(AppFont.s(size: 10.5, weight: isSelected ? .semibold : .medium))
            }
            .foregroundStyle(isSelected ? DSTheme.systemBlue : Color.primary.opacity(0.48))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .background {
                if isSelected {
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .overlay {
                            Capsule().fill(LinearGradient(colors: [Color.white.opacity(0.26), Color.white.opacity(0.06)],
                                                          startPoint: .top, endPoint: .bottom))
                        }
                        .overlay {
                            Capsule().strokeBorder(
                                LinearGradient(colors: [Color.white.opacity(0.75), Color.white.opacity(0.12)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                lineWidth: 0.9
                            )
                        }
                        .shadow(color: Color.black.opacity(0.10), radius: 6, x: 0, y: 3)
                        .matchedGeometryEffect(id: "tabLens", in: lens)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .animation(.easeOut(duration: 0.2), value: isSelected)
    }
}
struct DynamicIslandHUD: View {
    let progress: Double
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.16), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: max(0.02, progress))
                    .stroke(DSTheme.systemBlue,
                            style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.25), value: progress)
                Image(systemName: progress >= 1 ? "checkmark" : "arrow.down")
                    .font(AppFont.s(size: 9, weight: .heavy))
                    .foregroundStyle(.white)
            }
            .frame(width: 28, height: 28)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(AppFont.s(size: 12, weight: .semibold))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(AppFont.s(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.65))
            }

            Spacer(minLength: 0)

            Text("\(Int(progress * 100))%")
                .font(AppFont.s(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.85))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(width: 232)
        .background {
            Capsule().fill(Color.black.opacity(0.88))
        }
        .overlay {
            Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.35), radius: 18, x: 0, y: 8)
    }
}
