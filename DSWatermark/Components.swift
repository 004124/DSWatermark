import SwiftUI
import UIKit

struct GlassCard<Content: View>: View {
    enum Style {
        case glass
        case solid
    }

    var padding: CGFloat
    var corner: CGFloat
    var style: Style
    var shadow: Bool
    let content: Content

    @Environment(\.colorScheme) private var scheme

    init(padding: CGFloat = 18,
         corner: CGFloat = 24,
         style: Style = .glass,
         shadow: Bool = true,
         @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.corner = corner
        self.style = style
        self.shadow = shadow
        self.content = content()
    }

    private var isLight: Bool { scheme == .light }

    var body: some View {
        content
            .padding(padding)
            .background {
                let shape = RoundedRectangle(cornerRadius: corner, style: .continuous)
                ZStack {
                    if style == .glass && !isLight {
                        shape.fill(.ultraThinMaterial)
                    } else if isLight {
                        shape.fill(Color.white.opacity(0.88))
                    } else {
                        shape.fill(Color.primary.opacity(0.055))
                    }

                    shape.fill(
                        LinearGradient(
                            colors: isLight
                                ? [Color.white.opacity(0.95), Color.white.opacity(0.55)]
                                : [Color.primary.opacity(0.10), Color.primary.opacity(0.015)],
                            startPoint: .top, endPoint: .bottom
                        )
                    )

                    shape.strokeBorder(
                        LinearGradient(
                            colors: isLight
                                ? [Color.black.opacity(0.07), Color.black.opacity(0.02)]
                                : [Color.primary.opacity(0.22), Color.primary.opacity(0.04)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                }
            }
            .shadow(color: Color.black.opacity(shadow ? (isLight ? 0.08 : 0.30) : 0),
                    radius: shadow ? (isLight ? 12 : 16) : 0,
                    x: 0,
                    y: shadow ? (isLight ? 6 : 8) : 0)
    }
}

struct GradientButton: View {
    let title: String
    let systemImage: String
    var isLoading: Bool = false
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                if isLoading {
                    ProgressView().progressViewStyle(.circular).tint(.white)
                } else {
                    Image(systemName: systemImage).font(AppFont.s(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                }
                Text(title).font(AppFont.s(size: 17, weight: .bold))
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(DSTheme.systemBlue, in: RoundedRectangle(cornerRadius: 19, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 19, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
            }
            .shadow(color: DSTheme.systemBlue.opacity(enabled ? 0.28 : 0), radius: 12, x: 0, y: 5)
            .opacity(enabled ? 1 : 0.4)
        }
        .buttonStyle(PressableStyle())
        .disabled(!enabled || isLoading)
    }
}

struct ActionChip: View {
    let title: String
    let systemImage: String
    var tint: Color = .primary
    var busy: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 7) {
                if busy {
                    ProgressView().tint(tint).frame(height: 20)
                } else {
                    Image(systemName: systemImage).font(AppFont.s(size: 18, weight: .semibold)).frame(height: 20)
                }
                Text(title).font(AppFont.s(size: 12, weight: .medium)).lineLimit(1)
            }
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
            }
        }
        .buttonStyle(PressableStyle())
        .disabled(busy)
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

struct ToastView: View {
    let text: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(DSTheme.systemBlue)
            Text(text).font(AppFont.s(size: 14, weight: .medium)).foregroundStyle(Color.primary)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay { Capsule().strokeBorder(Color.primary.opacity(0.12), lineWidth: 1) }
        .shadow(color: .black.opacity(0.4), radius: 16, y: 8)
    }
}

struct ToastHost: ViewModifier {
    @EnvironmentObject private var toast: ToastCenter

    func body(content: Content) -> some View {
        content.overlay(alignment: .bottom) {
            if let message = toast.message {
                ToastView(text: message)
                    .padding(.bottom, 120)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }
}

extension View {
    func toastHost() -> some View { modifier(ToastHost()) }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}




/// 与 App 图标一致的品牌图标（蓝底 play.slash）
struct AppMark: View {
    var size: CGFloat = 40
    var cornerRatio: CGFloat = 0.30

    var body: some View {
        Image("AppMark")
            .resizable()
            .interpolation(.high)
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: size * cornerRatio, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: size * cornerRatio, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
            }
            .shadow(color: DSTheme.systemBlue.opacity(0.28), radius: size * 0.22, x: 0, y: size * 0.10)
    }
}


extension View {
    /// 自绘导航栏标题：系统 navigationTitle 用的是 UIKit 字体，维吾尔语自定义字体不生效
    func appNavigationTitle(_ title: String) -> some View {
        self
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title)
                        .font(AppFont.s(size: 17, weight: .semibold))
                        .foregroundStyle(Color.primary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
            }
    }
}
