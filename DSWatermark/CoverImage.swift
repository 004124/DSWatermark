import SwiftUI
import UIKit

final class CoverCache {
    static let shared = NSCache<NSString, UIImage>()

    static func load(_ urlString: String) async -> UIImage? {
        if let cached = shared.object(forKey: urlString as NSString) { return cached }
        guard let url = URL(string: urlString) else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        request.setValue(DouyinAPI.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("https://www.douyin.com/", forHTTPHeaderField: "Referer")
        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let image = UIImage(data: data) else { return nil }
        shared.setObject(image, forKey: urlString as NSString)
        return image
    }
}

struct CoverImage: View {
    let urlString: String?
    var aspect: CGFloat = 3.0 / 4.0

    @State private var image: UIImage?

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white.opacity(0.06))

            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(.white.opacity(0.35))
            }
        }
        .aspectRatio(aspect, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        }
        .task(id: urlString) {
            guard let urlString else { image = nil; return }
            image = await CoverCache.load(urlString)
        }
    }
}
