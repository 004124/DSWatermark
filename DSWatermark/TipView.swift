import SwiftUI
import UIKit

struct TipSheet: View {
    @Environment(\.dismiss) private var dismiss

    private let qrNames: [(key: String, title: String, subtitle: String, tint: Color)] = [
        ("qr_alipay", "支付宝", "扫一扫 · 请我喝杯咖啡", Color(red: 0.10, green: 0.47, blue: 0.95)),
        ("qr_wechat", "微信赞赏", "扫码支持 · 金额随意", Color(red: 0.13, green: 0.74, blue: 0.35))
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        header

                        ForEach(qrNames, id: \.key) { item in
                            qrCard(key: item.key, title: item.title, subtitle: item.subtitle, tint: item.tint)
                        }

                        Text("为爱发电 · 你的支持是更新的动力")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.45))
                            .padding(.top, 4)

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
                        .padding(.top, 2)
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

    private func qrCard(key: String, title: String, subtitle: String, tint: Color) -> some View {
        GlassCard(padding: 16, corner: 22, style: .solid, shadow: false) {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(tint)
                        .frame(width: 8, height: 8)
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.9))
                    Spacer(minLength: 0)
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.4))
                }

                if let image = loadQR(key) {
                    Image(uiImage: image)
                        .resizable()
                        .interpolation(.high)
                        .scaledToFit()
                        .frame(maxWidth: 240)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                        }
                } else {
                    VStack(spacing: 6) {
                        Image(systemName: "qrcode")
                            .font(.system(size: 34, weight: .light))
                            .foregroundStyle(Color.primary.opacity(0.25))
                        Text("赞赏码未内置，放入图片后重新打包即可显示")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.primary.opacity(0.4))
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 180)
                    .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                Text("长按图片可保存或转发")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.primary.opacity(0.35))
            }
        }
    }

    private func loadQR(_ name: String) -> UIImage? {
        // 1) 资源目录（Assets.xcassets 里的 imageset）
        if let image = UIImage(named: name) { return image }

        // 2) 打进 bundle 根目录的 jpg
        for ext in ["jpg", "jpeg", "png"] {
            if let url = Bundle.main.url(forResource: name, withExtension: ext),
               let image = UIImage(contentsOfFile: url.path) {
                return image
            }
        }

        // 3) Documents 里临时放的图（方便不重装也能看效果）
        if let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            for ext in ["jpg", "jpeg", "png"] {
                let path = docs.appendingPathComponent("\(name).\(ext)").path
                if let image = UIImage(contentsOfFile: path) { return image }
            }
        }
        return nil
    }
}
