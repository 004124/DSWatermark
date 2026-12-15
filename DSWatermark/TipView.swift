import SwiftUI
import UIKit
import ImageIO

struct QRTarget: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let urlString: String
    let brand: Brand

    enum Brand {
        case wechat
        case alipay
    }

    var iconURL: String {
        switch brand {
        case .wechat: return "https://ab.tizkornews.top/WeChat.png"
        case .alipay: return "https://ab.tizkornews.top/ZFB.png"
        }
    }
}

/// 赞赏码图片加载（降采样，避免整张原图解码）
enum QRImageLoader {
    static let cache = NSCache<NSString, UIImage>()

    static func load(_ urlString: String, maxPixel: CGFloat = 2400) async -> UIImage? {
        let safeString = securedURLString(urlString)
        guard let url = URL(string: safeString) else { return nil }
        if let hit = cache.object(forKey: safeString as NSString) { return hit }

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

        if let image { cache.setObject(image, forKey: safeString as NSString) }
        return image
    }
}

struct TipSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var toast: ToastCenter

    @State private var savingID: UUID?
    @State private var savedIDs: Set<UUID> = []

    private let items: [QRTarget] = [
        QRTarget(title: L("微信赞赏"),
                 subtitle: L("赞赏请个咖啡"),
                 urlString: "https://ab.tizkornews.top/WeChat.JPG",
                 brand: .wechat),
        QRTarget(title: L("支付宝"),
                 subtitle: L("赞赏请个咖啡"),
                 urlString: "https://ab.tizkornews.top/zfb.jpg",
                 brand: .alipay)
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
                                    TipRow(item: item,
                                           isSaving: savingID == item.id,
                                           isSaved: savedIDs.contains(item.id)) {
                                        save(item)
                                    }
                                }
                            }
                        }

                        Text(L("赞赏码会保存到相册，用微信或支付宝扫一扫即可"))
                            .font(AppFont.s(size: 11))
                            .foregroundStyle(Color.primary.opacity(0.38))
                            .multilineTextAlignment(.center)

                        Text(L("为爱发电 · 你的支持是更新的动力"))
                            .font(AppFont.s(size: 12, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.45))
                            .padding(.top, 2)

                        Button {
                            dismiss()
                        } label: {
                            Text(L("知道了"))
                                .font(AppFont.s(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(DSTheme.systemBlue, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(PressableStyle())
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
                }
            }
            .appNavigationTitle(L("赞赏作者"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("关闭")) { dismiss() }
                        .font(AppFont.s(size: 15, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)
                }
            }
        }
        .toastHost()
    }

    private var header: some View {
        VStack(spacing: 8) {
            AppMark(size: 62)

            Text(L("赞赏 Greasy Tool"))
                .font(AppFont.s(size: 18, weight: .heavy))
                .foregroundStyle(Color.primary)
            Text(L("如果这个 App 对你有用，欢迎扫码支持"))
                .font(AppFont.s(size: 12))
                .foregroundStyle(Color.primary.opacity(0.45))
        }
        .padding(.top, 4)
    }

    private func save(_ item: QRTarget) {
        guard savingID == nil else { return }
        savingID = item.id

        Task {
            do {
                guard let image = await QRImageLoader.load(item.urlString, maxPixel: 2400) else {
                    throw ParseError.server("赞赏码下载失败，请检查网络")
                }
                try await MediaSaver.saveImage(image)
                await MainActor.run {
                    savingID = nil
                    savedIDs.insert(item.id)
                    toast.show("\(item.title)赞赏码已存入相册")
                }
            } catch {
                await MainActor.run {
                    savingID = nil
                    toast.show(error.localizedDescription)
                }
            }
        }
    }
}

struct TipRow: View {
    let item: QRTarget
    let isSaving: Bool
    let isSaved: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                BrandBadge(brand: item.brand)

                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title)
                        .font(AppFont.s(size: 15, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.9))
                    Text(item.subtitle)
                        .font(AppFont.s(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.42))
                }

                Spacer(minLength: 6)

                if isSaving {
                    ProgressView().scaleEffect(0.85)
                }
            }
            .padding(10)
            .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isSaving)
    }
}

/// 微信 / 支付宝 品牌图标（远程图片，加载失败回退代码绘制）
struct BrandBadge: View {
    let brand: QRTarget.Brand

    @State private var icon: UIImage?

    private var fallbackColor: Color {
        switch brand {
        case .wechat: return Color(red: 0.09, green: 0.72, blue: 0.35)
        case .alipay: return Color(red: 0.10, green: 0.47, blue: 0.95)
        }
    }

    private var urlString: String {
        switch brand {
        case .wechat: return "https://ab.tizkornews.top/WeChat.png"
        case .alipay: return "https://ab.tizkornews.top/ZFB.png"
        }
    }

    var body: some View {
        ZStack {
            if let icon {
                Image(uiImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
            } else {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(fallbackColor)
                switch brand {
                case .wechat:
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(AppFont.s(size: 19, weight: .semibold))
                        .foregroundStyle(.white)
                case .alipay:
                    Text(L("支"))
                        .font(AppFont.s(size: 21, weight: .heavy))
                        .foregroundStyle(.white)
                }
            }
        }
        .frame(width: 54, height: 54)
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        }
        .shadow(color: fallbackColor.opacity(0.22), radius: 8, x: 0, y: 4)
        .task(id: urlString) {
            icon = await QRImageLoader.load(urlString, maxPixel: 200)
        }
    }
}
