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
    @AppStorage("agreedTermsVersion") private var agreedTermsVersion = 0
    @State private var stage: Stage = .splash

    /// 协议版本：新增功能或条款变更时 +1，老用户会重新看到协议页
    private let termsVersion = 2

    private var hasAgreed: Bool {
        didAgree && agreedTermsVersion >= termsVersion
    }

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
                stage = hasAgreed ? .app : .terms
            }
        }
    }

    private func agree() {
        didAgree = true
        agreedTermsVersion = termsVersion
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
    @State private var titleOpacity: Double = 0
    @State private var glow: Double = 0.15

    var body: some View {
        ZStack {
            AppBackground()

            VStack(spacing: 18) {
                AppMark(size: 92)
                    .shadow(color: DSTheme.systemBlue.opacity(glow), radius: 26, x: 0, y: 12)
                    .scaleEffect(logoScale)
                    .opacity(logoOpacity)

                VStack(spacing: 8) {
                    Text(L("轻而巧"))
                        .font(AppFont.s(size: 12, weight: .medium))
                        .tracking(3.2)
                        .foregroundStyle(Color.primary.opacity(0.42))

                    HStack(spacing: 14) {
                        feature("eye.slash", "无广告")
                        dot
                        feature("lock.shield", "本地处理")
                        dot
                        feature("gift", "纯免费")
                    }
                }
                .opacity(titleOpacity)
            }

            VStack {
                Spacer()
                Text("Greasy Tool")
                    .font(AppFont.s(size: 13, weight: .semibold))
                    .tracking(1.0)
                    .foregroundStyle(Color.primary.opacity(0.35))
                    .padding(.bottom, 18)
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
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                glow = 0.42
            }
        }
    }
}

private func feature(_ icon: String, _ text: String) -> some View {
    HStack(spacing: 4) {
        Image(systemName: icon)
            .font(AppFont.s(size: 10, weight: .semibold))
            .foregroundStyle(DSTheme.systemBlue)
        Text(text)
            .font(AppFont.s(size: 11, weight: .medium))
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
                        .font(AppFont.s(size: 24, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 58, height: 58)
                        .background(DSTheme.systemBlue, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: DSTheme.systemBlue.opacity(0.25), radius: 12, y: 6)

                    Text(L("用户协议与隐私政策"))
                        .font(AppFont.s(size: 19, weight: .heavy))
                        .foregroundStyle(Color.primary)
                    Text(L("使用前请阅读并同意以下条款（条款已随新功能更新）"))
                        .font(AppFont.s(size: 12))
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
                            .font(AppFont.s(size: 17, weight: .semibold))
                            .foregroundStyle(confirmed ? DSTheme.systemBlue : Color.primary.opacity(0.35))
                        Text(L("我已阅读并同意《用户协议》与《隐私政策》"))
                            .font(AppFont.s(size: 12.5, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.8))
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                HStack(spacing: 10) {
                    Button(action: onDecline) {
                        Text(L("不同意"))
                            .font(AppFont.s(size: 16, weight: .semibold))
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
                        Text(L("同意并继续"))
                            .font(AppFont.s(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(confirmed ? DSTheme.systemBlue : Color.primary.opacity(0.18),
                                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(PressableStyle())
                    .disabled(!confirmed)
                }

                Text(L("不同意将无法使用本软件，点击后自动退出"))
                    .font(AppFont.s(size: 10.5))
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
            .appNavigationTitle(L("用户协议与隐私政策"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("关闭")) { dismiss() }
                        .font(AppFont.s(size: 15, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)
                }
            }
        }
    }
}

struct TermsContent: View {
    var body: some View {
        if isAppStoreBuild {
            appStoreContent
        } else {
            normalContent
        }
    }

    // MARK: 上架版协议
    private var appStoreContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            block(title: "一、服务说明",
                  body: "Greasy Tool 是一款本地工具箱应用，所有功能均在你的设备本地运行，包括：证件照制作与换底色、图片压缩 / 改尺寸 / 格式转换 / 裁剪 / 加水印 / 模糊 / 旋转翻转 / 扫描件滤镜 / 取色、二维码生成与识别、视频压缩，以及 Base64 编解码、时间戳转换、颜色格式转换、随机密码、人民币大写、字数统计、JSON 格式化、摩斯电码等文本工具。")

            block(title: "二、离线与权限",
                  body: "全部图片与视频处理都在本机离线完成，不会上传你的图片、视频或任何文件，也不会向你请求通讯录、定位、麦克风、相机权限。保存结果时仅在点击保存时申请「添加到相册」权限；从相册选择素材使用系统选择器，不需要授予完整相册读取权限。")

            block(title: "三、隐私与数据",
                  body: "本应用不收集、不上传、不共享你的任何个人信息，不包含广告或第三方统计 SDK，不进行行为追踪。你的设置项、语言选择、工具使用统计（常用与最近使用）仅保存在本机应用沙盒内，随卸载一并删除。")

            block(title: "四、使用规范与免责声明",
                  body: "请勿将本应用用于制作、处理任何违法或侵犯他人合法权益的内容。本应用按「现状」提供，不对因使用或无法使用本应用造成的直接或间接损失承担责任。")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: 开发版协议
    private var normalContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            block(title: "一、服务说明",
                  body: "Greasy Tool 是一款本地运行的视频与工具类应用，提供以下功能：\n\n1. 抖音视频无水印解析、封面下载、保存到相册、复制文案与直链；\n2. 抖音直播间拉流地址提取（HLS / FLV / RTMP），可复制与在线播放；\n3. 视频号、汽水音乐、网易云音乐解析（通过第三方接口），支持在线预览、音频播放器（模糊封面背景、进度条、上一首/下一首）；\n4. 本地工具箱：证件照制作与换底色、图片压缩 / 改尺寸 / 格式转换 / 裁剪 / 加水印 / 模糊 / 旋转翻转 / 扫描件滤镜 / 取色，二维码生成与识别，视频压缩，以及 Base64 编解码、时间戳转换、颜色转换、随机密码、人民币大写、字数统计、JSON 格式化、摩斯电码等文本工具；\n5. 解析历史记录（视频 / 直播 / 音乐 / 工具），支持多选删除与再次预览。\n\n其中解析类功能依赖第三方接口，本软件不对第三方接口的可用性、稳定性作任何承诺。")

            block(title: "二、使用规范",
                  body: "你承诺仅将解析结果用于个人学习、研究与备份自己拥有权利的作品。不得将本软件用于侵犯他人著作权、肖像权、隐私权或其他合法权益的行为，不得用于商业转售、批量抓取或任何违反法律法规的用途。因使用本软件产生的全部法律责任由使用者自行承担。")

            block(title: "三、隐私与数据",
                  body: "1. 本软件不收集、不上传你的个人信息，不申请通讯录、定位、麦克风、相机权限。\n\n2. 解析记录、工具使用统计（常用 / 最近使用）、设置项全部只保存在本机应用沙盒内，随卸载一并删除。\n\n3. 网络访问说明：\n· 使用解析功能时，你粘贴的分享链接会作为查询参数发送给你所选择的第三方接口（api.qsy.ink、pan.hlywlkjj.cn），用于换取视频、直播或音乐地址；\n· 打开赞赏页、加载赞赏码与支付平台图标时，会访问 ab.tizkornews.top 与支付平台图标地址；\n· 除此之外不会向任何服务器发送数据。\n\n4. 图片与视频类工具（压缩、裁剪、水印、换底色、二维码、视频压缩等）全部在你的设备本地离线处理，相关图片、视频不会上传。\n\n5. 权限使用：保存视频、封面、图片与二维码时申请「添加到相册」权限，仅在你主动点击保存时使用；从相册选择图片、视频使用系统选择器，不需要授予完整相册读取权限。\n\n6. 推送、定位、广告追踪：本软件不包含广告 SDK，不进行行为追踪，不发送推送。")

            block(title: "四、内容与版权",
                  body: "软件内不提供、不分发任何视频、音乐内容。所有视频与音乐版权归原作者及版权方所有。你应尊重创作者权益，不得去除他人作品署名、不得二次传播他人作品。")

            block(title: "五、第三方接口",
                  body: "解析结果由第三方接口返回，接口可能随时变更字段、限流或停止服务，由此导致的解析失败不视为软件缺陷。第三方接口的数据处理行为受其自身规则约束。")

            block(title: "六、免责声明",
                  body: "本软件按「现状」提供，不对因使用或无法使用本软件造成的任何直接或间接损失负责。使用本软件即表示你理解并接受上述全部条款。")

            block(title: "七、协议变更",
                  body: "本协议可能随版本更新调整（例如新增功能时同步更新条款），更新后会在启动时重新提示，需你再次阅读并同意后方可继续使用。拒绝接受变更后的条款可点击「不同意」，软件将退出。")

            Text("协议版本 v2 · 最后更新：2026-12-15 · 对应软件版本 v1.25.4")
                .font(AppFont.s(size: 11))
                .foregroundStyle(Color.primary.opacity(0.3))
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func block(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(AppFont.s(size: 13, weight: .semibold))
                .foregroundStyle(DSTheme.systemBlue)
            Text(body)
                .font(AppFont.s(size: 12))
                .lineSpacing(3)
                .foregroundStyle(Color.primary.opacity(0.7))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
