import SwiftUI
import UIKit

struct TipSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        header

                        QRCard(name: "qr_wechat",
                               title: "微信赞赏",
                               subtitle: "扫码支持 · 金额随意",
                               tint: Color(red: 0.13, green: 0.74, blue: 0.35))

                        QRCard(name: "qr_alipay",
                               title: "支付宝",
                               subtitle: "扫一扫 · 请我喝杯咖啡",
                               tint: Color(red: 0.10, green: 0.47, blue: 0.95))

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

struct QRCard: View {
    let name: String
    let title: String
    let subtitle: String
    let tint: Color

    @State private var image: UIImage?

    var body: some View {
        GlassCard(padding: 16, corner: 22, style: .solid, shadow: false) {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Circle().fill(tint).frame(width: 8, height: 8)
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.9))
                    Spacer(minLength: 0)
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.4))
                }

                if let image {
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
                    VStack(spacing: 8) {
                        Image(systemName: "qrcode")
                            .font(.system(size: 34, weight: .light))
                            .foregroundStyle(Color.primary.opacity(0.25))
                        Text("赞赏码加载失败")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.45))
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 168)
                    .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                HStack(spacing: 14) {
                    Text("长按图片可保存或转发")
                        .font(.system(size: 10.5))
                        .foregroundStyle(Color.primary.opacity(0.35))
                    Spacer(minLength: 0)
                }
            }
        }
        .onAppear { image = loadImage() }
    }

    private func loadImage() -> UIImage? {
        if let bundled = UIImage(named: name) { return bundled }

        for ext in ["jpg", "jpeg", "png"] {
            if let url = Bundle.main.url(forResource: name, withExtension: ext),
               let picture = UIImage(contentsOfFile: url.path) {
                return picture
            }
        }

        if let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            for ext in ["jpg", "jpeg", "png"] {
                let path = docs.appendingPathComponent("\(name).\(ext)").path
                if let picture = UIImage(contentsOfFile: path) { return picture }
            }
        }
        return nil
    }
}
