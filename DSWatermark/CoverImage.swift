import Foundation

/// ATS 默认禁止明文 HTTP：把 http:// 统一升级成 https://（网易云封面等接口会返回 http 链接）
func securedURLString(_ raw: String) -> String {
    let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.lowercased().hasPrefix("http://") {
        return "https://" + trimmed.dropFirst("http://".count)
    }
    return trimmed
}

import SwiftUI
import UIKit
import ImageIO

final class CoverCache {
    static let shared = NSCache<NSString, UIImage>()

    /// 下载 + 降采样（JPEG/HEIC 都走 CGImageSource），避免整张大图解码卡滚动
    static func load(_ urlString: String, maxPixel: CGFloat = 640) async -> UIImage? {
        let safeString = securedURLString(urlString)
        if let cached = shared.object(forKey: safeString as NSString) { return cached }
        guard let url = URL(string: safeString) else { return nil }

        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        request.setValue(DouyinAPI.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("https://www.douyin.com/", forHTTPHeaderField: "Referer")

        guard let (data, _) = try? await URLSession.shared.data(for: request) else { return nil }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel
        ]

        var image: UIImage?
        if let source = CGImageSourceCreateWithData(data as CFData, nil),
           let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) {
            image = UIImage(cgImage: cgImage)
        } else {
            image = UIImage(data: data)
        }

        if let image {
            shared.setObject(image, forKey: safeString as NSString)
        }
        return image
    }
}

struct CoverImage: View {
    let urlString: String?
    var aspect: CGFloat = 3.0 / 4.0
    var corner: CGFloat = 18

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(Color.primary.opacity(0.06))

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "photo")
                    .font(AppFont.s(size: 26, weight: .light))
                    .foregroundStyle(Color.primary.opacity(0.50))
            }
        }
        .aspectRatio(aspect, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
        }
        .task(id: urlString) {
            guard let urlString else {
                image = nil
                return
            }
            image = await CoverCache.load(urlString)
        }
    }
}
