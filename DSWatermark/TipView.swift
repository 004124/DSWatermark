import SwiftUI
import UIKit
import ImageIO

struct QRTarget: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let urlString: String
    let tint: Color
}

/// 赞赏码图片加载（带降采样，避免整张大图解码）
enum QRImageLoader {
    static let cache = NSCache<NSString, UIImage>()

    static func load(_ urlString: String, maxPixel: CGFloat = 1600) async -> UIImage? {
        guard let url = URL(string: urlString) else { return nil }
        if let hit = cache.object(forKey: urlString as NSString) { return hit }

        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        request.cachePolicy = .returnCacheDataElseLoad
        request.setValue(DouyinAPI.userAgent, forHTTPHeaderField: "User-Agent")

        guard let (data, response) = try? await URLSession.shared.data(for: request) else { return nil }
        if let http = response as? HTTPURLResponse, http.statusCode >= 400 { return nil }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]

        var image: UIImage?
        if let source = CGImageSourceCreateWithData(data as CFData, nil),
           let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) {
            image = UIImage(cgImage: cg)
        } else {
            image = UIImage(data: data)
        }

        if let image { cache.setObject(image, forKey: urlString as NSString) }
        return image
    }
}

struct TipSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewer: QRTarget?

    private let items: [QRTarget] = [
        QRTarget(title: "微信赞赏",
                 subtitle: "扫码支持 · 金额随意",
                 urlString: "https://ab.tizkornews.top/WeChat.JPG",
                 tint: Color(red: 0.13, green: 0.74, blue: 0.35)),
        QRTarget(title: "支付宝",
                 subtitle: "扫一扫 · 请我喝杯咖啡",
                 urlString: "https://ab.tizkornews.top/zfb.jpg",
                 tint: Color(red: 0.10, green: 0.47, blue: 0.95))
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 14) {
                        header

                        GlassCard(padding: 10, corner: 22, style: .solid, shadow: false) {
                            VStack(spacing: 8) {
                                ForEach(items) { item in
                                    QRTipRow(item: item) { viewer = item }
                                }
                            }
                        }

                        Text("点一下查看赞赏码，长按可保存图片")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.primary.opacity(0.38))

                        Text("为爱发电 · 你的支持是更新的动力")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.45))
                            .padding(.top, 2)

                        Button {
                            dismiss()
                        } label: {
                            Text("知道了")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(DSTheme.systemBlue, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(PressableStyle())
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("赞赏作者")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                        .foregroundStyle(DSTheme.systemBlue)
                }
            }
            .sheet(item: $viewer) { target in
                QRViewerSheet(title: target.title, urlString: target.urlString)
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "heart.fill")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 62, height: 62)
                .background(DSTheme.systemBlue, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: DSTheme.systemBlue.opacity(0.25), radius: 12, y: 6)

            Text("赞赏 Greasy助手")
                .font(.system(size: 18, weight: .heavy))
                .foregroundStyle(Color.primary)
            Text("如果这个 App 对你有用，欢迎扫码支持")
                .font(.system(size: 12))
                .foregroundStyle(Color.primary.opacity(0.45))
        }
        .padding(.top, 6)
    }
}

struct QRTipRow: View {
    let item: QRTarget
    let action: () -> Void

    @State private var thumb: UIImage?

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(item.tint.opacity(0.12))
                    if let thumb {
                        Image(uiImage: thumb)
                            .resizable()
                            .scaledToFill()
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    } else {
                        Image(systemName: "qrcode")
                            .font(.system(size: 20, weight: .regular))
                            .foregroundStyle(item.tint)
                    }
                }
                .frame(width: 54, height: 54)
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.9))
                    Text(item.subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.4))
                }

                Spacer(minLength: 6)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.primary.opacity(0.25))
            }
            .padding(10)
            .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .task(id: item.urlString) {
            thumb = await QRImageLoader.load(item.urlString, maxPixel: 180)
        }
    }
}

struct QRViewerSheet: View {
    let title: String
    let urlString: String

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var toast: ToastCenter

    @State private var image: UIImage?
    @State private var isLoading = false
    @State private var failed = false
    @State private var scale: CGFloat = 1
    @State private var baseScale: CGFloat = 1

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                if let image {
                    ScrollView([.horizontal, .vertical], showsIndicators: false) {
                        Image(uiImage: image)
                            .resizable()
                            .interpolation(.high)
                            .scaledToFit()
                            .scaleEffect(scale)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .gesture(
                                MagnificationGesture()
                                    .onChanged { value in
                                        scale = min(5, max(1, baseScale * value))
                                    }
                                    .onEnded { _ in
                                        baseScale = scale
                                    }
                            )
                    }
                } else if isLoading {
                    VStack(spacing: 12) {
                        ProgressView().tint(.white)
                        Text("正在加载赞赏码…")
                            .font(.system(size: 12))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                } else if failed {
                    VStack(spacing: 14) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.system(size: 30, weight: .light))
                            .foregroundStyle(.white.opacity(0.5))
                        Text("图片加载失败，检查网络后重试")
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.7))
                        Button {
                            Task { await load() }
                        } label: {
                            Text("重试")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 22)
                                .padding(.vertical, 9)
                                .background(DSTheme.systemBlue, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("关闭") { dismiss() }
                        .foregroundStyle(.white)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        guard let image else { return }
                        Task {
                            do {
                                try await MediaSaver.saveImage(image)
                                await MainActor.run { toast.show("赞赏码已保存到相册") }
                            } catch {
                                await MainActor.run { toast.show(error.localizedDescription) }
                            }
                        }
                    }
                    .foregroundStyle(.white)
                    .disabled(image == nil)
                }
            }
        }
        .task { await load() }
    }

    private func load() async {
        isLoading = true
        failed = false
        let loaded = await QRImageLoader.load(urlString, maxPixel: 2000)
        await MainActor.run {
            image = loaded
            failed = loaded == nil
            isLoading = false
        }
    }
}
