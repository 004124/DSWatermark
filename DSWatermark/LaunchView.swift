import SwiftUI
import UIKit

// MARK: - 启动容器：开屏 → 协议 → 主界面

struct LaunchContainer: View {
    private enum Stage {
        case splash
        case terms
        case app
    }

    @AppStorage("didAgreeTerms") private var didAgree = false
    @State private var stage: Stage = .splash

    var body: some View {
        ZStack {
            AppBackground()

            if stage == .app {
                RootView()
                    .transition(.opacity)
            }

            if stage == .terms {
                TermsGateView(onAgree: agree, onDecline: quitApp)
                    .transition(.opacity)
            }

            if stage == .splash {
                SplashView()
                    .transition(.opacity)
            }
        }
        .onAppear {
            migrateAppearanceOnce()
            scheduleSplashEnd()
        }
    }

    private func migrateAppearanceOnce() {
        let key = "didMigrateAppearance142"
        if !UserDefaults.standard.bool(forKey: key) {
            UserDefaults.standard.set("system", forKey: "appearance")
            UserDefaults.standard.set(true, forKey: key)
        }
    }

    private func scheduleSplashEnd() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation(.easeInOut(duration: 0.4)) {
                stage = didAgree ? .app : .terms
            }
        }
    }

    private func agree() {
        didAgree = true
        withAnimation(.easeInOut(duration: 0.35)) {
            stage = .app
        }
    }

    private func quitApp() {
        // 不同意：先挂起让系统动画走完，再退出进程
        UIApplication.shared.perform(#selector(NSXPCConnection.suspend))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            exit(0)
        }
    }
}

// MARK: - 开屏动画

struct SplashView: View {
    @State private var logoScale: CGFloat = 0.72
    @State private var logoOpacity: Double = 0
    @State private var ringScale: CGFloat = 0.86
    @State private var ringOpacity: Double = 0.55
    @State private var titleOpacity: Double = 0
    @State private var glow: Double = 0.15

    var body: some View {
        ZStack {
            AppBackground()

            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .stroke(DSTheme.systemBlue.opacity(0.30), lineWidth: 1.5)
                        .frame(width: 140, height: 140)
                        .scaleEffect(ringScale)
                        .opacity(ringOpacity)

                    AppMark(size: 90)
                        .shadow(color: DSTheme.systemBlue.opacity(glow), radius: 34, x: 0, y: 14)
                        .scaleEffect(logoScale)
                        .opacity(logoOpacity)
                }

                VStack(spacing: 6) {
                    Text("Greasy Tool")
                        .font(.system(size: 27, weight: .bold))
                        .foregroundStyle(Color.primary)

                    Text("轻而巧")
                        .font(.system(size: 12, weight: .medium))
                        .tracking(3.2)
                        .foregroundStyle(Color.primary.opacity(0.42))

                    HStack(spacing: 14) {
                        feature("eye.slash", "无广告")
                        dot
                        feature("wifi.slash", "免联网")
                        dot
                        feature("gift", "纯免费")
                    }
                    .padding(.top, 2)
                }
                .opacity(titleOpacity)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.72, dampingFraction: 0.68)) {
                logoScale = 1
                logoOpacity = 1
            }
            withAnimation(.easeOut(duration: 0.55).delay(0.3)) {
                titleOpacity = 1
            }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                ringScale = 1.14
                ringOpacity = 0.18
                glow = 0.5
            }
        }
    }
}

private func feature(_ icon: String, _ text: String) -> some View {
    HStack(spacing: 4) {
        Image(systemName: icon)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(DSTheme.systemBlue)
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(Color.primary.opacity(0.5))
    }
}

private var dot: some View {
    Circle()
        .fill(Color.primary.opacity(0.18))
        .frame(width: 3, height: 3)
}

// MARK: - 首次启动：隐私协议

struct TermsGateView: View {
    let onAgree: () -> Void
    let onDecline: () -> Void

    @State private var confirmed = false

    var body: some View {
        ZStack {
            AppBackground()

            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    Image(systemName: "hand.raised.fill")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 58, height: 58)
                        .background(DSTheme.systemBlue, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: DSTheme.systemBlue.opacity(0.25), radius: 12, y: 6)

                    Text("用户协议与隐私政策")
                        .font(.system(size: 19, weight: .heavy))
                        .foregroundStyle(Color.primary)
                    Text("第一次使用前，请阅读并同意以下条款")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.primary.opacity(0.45))
                }
                .padding(.top, 18)

                GlassCard(padding: 14, corner: 20, style: .solid, shadow: false) {
                    ScrollView(showsIndicators: true) {
                        TermsContent()
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: .infinity)
                }

                Button {
                    confirmed.toggle()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: confirmed ? "checkmark.square.fill" : "square")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(confirmed ? DSTheme.systemBlue : Color.primary.opacity(0.35))
                        Text("我已阅读并同意《用户协议》与《隐私政策》")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.8))
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                HStack(spacing: 10) {
                    Button(action: onDecline) {
                        Text("不同意")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.primary.opacity(0.7))
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(PressableStyle())

                    Button {
                        guard confirmed else { return }
                        onAgree()
                    } label: {
                        Text("同意并继续")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(confirmed ? DSTheme.systemBlue : Color.primary.opacity(0.18),
                                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(PressableStyle())
                    .disabled(!confirmed)
                }

                Text("不同意将无法使用本软件，点击后自动退出")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.primary.opacity(0.32))
                    .padding(.bottom, 6)
            }
            .padding(.horizontal, 20)
        }
    }
}

// MARK: - 只读查看协议

struct TermsDocView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView(showsIndicators: true) {
                    TermsContent()
                        .padding(18)
                }
            }
            .navigationTitle("用户协议与隐私政策")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                        .foregroundStyle(DSTheme.systemBlue)
                }
            }
        }
    }
}

struct TermsContent: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            block(title: "一、服务说明",
                  body: "Greasy Tool是一款本地运行的视频工具，提供抖音视频无水印地址解析、封面下载、直播间拉流地址提取、本地保存与分享功能。解析服务由第三方接口提供，本软件不对第三方接口的可用性、稳定性作任何承诺。")

            block(title: "二、使用规范",
                  body: "你承诺仅将解析结果用于个人学习、研究与备份自己拥有权利的作品。不得将本软件用于侵犯他人著作权、肖像权、隐私权或其他合法权益的行为，不得用于商业转售、批量抓取或任何违反法律法规的用途。因使用本软件产生的全部法律责任由使用者自行承担。")

            block(title: "三、隐私与数据",
                  body: "本软件不收集、不上传你的个人信息，不申请通讯录、定位、麦克风、相机权限。全部解析记录只保存在本机（应用沙盒内），随卸载一并删除。\n\n使用过程中，你粘贴的分享链接会以查询参数的形式发送给你所选择的第三方解析接口（api.qsy.ink、pan.hlywlkjj.cn），用于换取视频直链；除此之外不会向任何服务器发送数据。\n\n保存视频与封面时，需要「添加到相册」权限，仅在你主动点击保存时使用。打开赞赏页并点击赞赏码时，需要网络访问以加载图片。")

            block(title: "四、内容与版权",
                  body: "软件内不提供、不分发任何视频内容。所有视频版权归原作者所有。你应尊重创作者权益，不得去除他人作品署名、不得二次传播他人作品。")

            block(title: "五、免责声明",
                  body: "本软件按「现状」提供，不对因使用或无法使用本软件造成的任何直接或间接损失负责。第三方接口可能随时变更或停止服务，由此导致解析失败不视为软件缺陷。")

            block(title: "六、协议变更",
                  body: "本协议可能随版本更新调整，更新后会在首次启动时重新提示。继续使用即视为接受变更后的条款。")

            Text("最后更新：v1.12.0")
                .font(.system(size: 11))
                .foregroundStyle(Color.primary.opacity(0.3))
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func block(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(DSTheme.systemBlue)
            Text(body)
                .font(.system(size: 12))
                .lineSpacing(3)
                .foregroundStyle(Color.primary.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
