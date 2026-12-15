import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var toast: ToastCenter

    @AppStorage("apiKey") private var apiKey = DouyinAPI.defaultKey
    @AppStorage("apiBase") private var apiBase = DouyinAPI.defaultBase
    @AppStorage("autoClipboard") private var autoClipboard = true
    @AppStorage("autoSave") private var autoSave = false
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("appLang") private var appLang = "zh"
    @AppStorage(QQMusicService.baseKey) private var qqMusicBase = ""
    @State private var showMusicService = false
    @State private var pendingLanguage: AppLanguage?
    @State private var showLanguageAlert = false
    @AppStorage("sourceMode") private var sourceMode = "auto"
    @AppStorage("liveBase") private var liveBase = LiveAPI.defaultBase

    @State private var showAbout = false
    @State private var historyCount = 0
    @State private var showHistory = false
    @State private var showTip = false
    @State private var showTerms = false

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.3.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "4"
        return "\(v) (\(b))"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 14) {
                profileHeader

                if !isAppStoreBuild {
                section(title: L("解析设置")) {
                    toggleRow(icon: "doc.on.clipboard.fill", tint: DSTheme.systemBlue,
                              title: L("自动读取剪贴板"), subtitle: L("进主页自动填入抖音链接"),
                              value: $autoClipboard)
                    divider
                    toggleRow(icon: "arrow.down.to.line.circle.fill", tint: DSTheme.systemBlue,
                              title: L("解析后自动保存"), subtitle: L("自动把无水印视频存进相册"),
                              value: $autoSave)
                }

                section(title: L("解析线路")) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            iconBadge("arrow.triangle.branch", DSTheme.systemBlue)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L("优先接口"))
                                    .font(AppFont.s(size: 15, weight: .medium))
                                    .foregroundStyle(Color.primary.opacity(0.9))
                                Text(L("自动 = 主接口失败后切备用"))
                                    .font(AppFont.s(size: 11))
                                    .foregroundStyle(Color.primary.opacity(0.50))
                            }
                            Spacer(minLength: 8)
                        }
                        ToolChipPicker(options: [
                            ToolChip(id: 0, title: L("自动"), icon: "gearshape.2.fill", color: Color(red: 0.10, green: 0.47, blue: 0.95)),
                            ToolChip(id: 1, title: L("主接口"), icon: "1.circle.fill", color: Color(red: 0.13, green: 0.72, blue: 0.45)),
                            ToolChip(id: 2, title: L("备用接口"), icon: "2.circle.fill", color: Color(red: 0.95, green: 0.55, blue: 0.15))
                        ], selection: Binding(
                            get: { ["auto": 0, "primary": 1, "backup": 2][sourceMode] ?? 0 },
                            set: { sourceMode = ["auto", "primary", "backup"][$0] }
                        ))
                    }
                    .padding(.vertical, 4)
                    divider
                    row(icon: "externaldrive.connected.to.line.below", tint: DSTheme.systemBlue,
                        title: L("备用接口"), detail: "") {
                        UIPasteboard.general.string = DouyinAPI.backupBase
                        toast.show(L("备用接口地址已复制"))
                    }
                    divider
                    row(icon: "dot.radiowaves.left.and.right", tint: DSTheme.systemBlue,
                        title: L("直播接口"), detail: "") {
                        UIPasteboard.general.string = liveBase
                        toast.show(L("直播接口地址已复制"))
                    }
                }

                }

                section(title: L("语言")) {
                    ToolChipPicker(options: [
                        ToolChip(id: 0, title: "简体中文", icon: "globe", color: DSTheme.systemBlue),
                        ToolChip(id: 1, title: "English", icon: "globe", color: Color(red: 0.13, green: 0.72, blue: 0.45)),
                        ToolChip(id: 2, title: "ئۇيغۇرچە", icon: "globe", color: Color(red: 0.55, green: 0.36, blue: 0.96))
                    ], selection: Binding(
                        get: { AppLanguage.allCases.firstIndex(of: AppLanguage(rawValue: appLang) ?? .zh) ?? 0 },
                        set: { index in
                            let target = AppLanguage.allCases[index]
                            guard target != (AppLanguage(rawValue: appLang) ?? .zh) else { return }
                            pendingLanguage = target
                            showLanguageAlert = true
                        }
                    ))
                }

                if !isAppStoreBuild {
                    section(title: "音乐服务") {
                        row(icon: "music.note.list", tint: DSTheme.systemBlue,
                            title: "QQ 音乐接口", detail: qqMusicBase.isEmpty ? "未设置" : "已设置") {
                            showMusicService = true
                        }
                    }
                }

                section(title: L("外观")) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            iconBadge("circle.lefthalf.filled", DSTheme.systemBlue)
                            Text(L("显示模式"))
                                .font(AppFont.s(size: 15, weight: .medium))
                                .foregroundStyle(Color.primary.opacity(0.9))
                            Spacer(minLength: 8)
                        }
                        ToolChipPicker(options: [
                            ToolChip(id: 0, title: L("浅色"), icon: "sun.max.fill", color: Color(red: 0.95, green: 0.55, blue: 0.15)),
                            ToolChip(id: 1, title: L("深色"), icon: "moon.fill", color: Color(red: 0.36, green: 0.40, blue: 0.90)),
                            ToolChip(id: 2, title: L("跟随系统"), icon: "gearshape.fill", color: Color(red: 0.10, green: 0.47, blue: 0.95))
                        ], selection: Binding(
                            get: { ["light": 0, "dark": 1, "system": 2][appearance] ?? 2 },
                            set: { appearance = ["light", "dark", "system"][$0] }
                        ))
                    }
                    .padding(.vertical, 4)
                }

                section(title: L("通用")) {
                    row(icon: "clock.arrow.circlepath", tint: DSTheme.systemBlue,
                        title: L("解析记录"), detail: "\(historyCount) 条") {
                        showHistory = true
                    }
                    divider
                    row(icon: "arrow.counterclockwise.circle.fill", tint: DSTheme.systemBlue,
                        title: L("重置所有设置"), detail: "") {
                        resetAll()
                    }
                }

                section(title: L("关于")) {
                    row(icon: "info.circle.fill", tint: DSTheme.systemBlue, title: L("关于软件"),
                        detail: version) {
                        showAbout = true
                    }
                    if !isAppStoreBuild {
                        divider
                        row(icon: "person.2.fill", tint: DSTheme.systemBlue, title: L("开发者"),
                            detail: "Greasy") {
                            openDeveloper()
                        }
                        divider
                        row(icon: "heart.fill", tint: Color(red: 0.95, green: 0.30, blue: 0.42),
                            title: L("赞赏作者"), detail: L("为爱发电")) {
                            showTip = true
                        }
                    }
                    divider
                    row(icon: "doc.text.fill", tint: DSTheme.systemBlue,
                        title: L("用户协议与隐私"), detail: "") {
                        showTerms = true
                    }
                }

            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 130)
        }
        .overlay {
            if showLanguageAlert, let target = pendingLanguage {
                LanguageSwitchDialog(target: target,
                                     onCancel: { pendingLanguage = nil; showLanguageAlert = false },
                                     onConfirm: {
                                         showLanguageAlert = false
                                         applyLanguageSwitch()
                                     })
                .zIndex(99)
            }
        }
        .sheet(isPresented: $showMusicService) {
            MusicServiceSettingsView()
        }
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            if historyCount == 0 {
                historyCount = HistoryStore.load().count
            }
        }
        .fullScreenCover(isPresented: $showAbout) {
            AboutSheet(version: version)
        }
        .fullScreenCover(isPresented: $showTerms) {
            TermsDocView()
        }
        .fullScreenCover(isPresented: $showTip) {
            TipSheet()
        }
        .fullScreenCover(isPresented: $showHistory) {
            HistorySheet()
                .onDisappear { historyCount = HistoryStore.load().count }
        }
    }

    private var profileHeader: some View {
        GlassCard(padding: 16, corner: 24, style: .solid, shadow: false) {
            HStack(spacing: 14) {
                AppMark(size: 58)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Greasy Tool")
                        .font(AppFont.s(size: 18, weight: .heavy))
                        .foregroundStyle(Color.primary)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func section<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(AppFont.s(size: 12, weight: .semibold))
                .foregroundStyle(Color.primary.opacity(0.53))
                .padding(.leading, 8)
            GlassCard(padding: 12, corner: 20, style: .solid, shadow: false) {
                VStack(spacing: 2) { content() }
            }
        }
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.primary.opacity(0.06))
            .frame(height: 1)
            .padding(.leading, 42)
    }

    private func iconBadge(_ name: String, _ tint: Color) -> some View {
        Image(systemName: name)
            .font(AppFont.s(size: 14, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: 30, height: 30)
            .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private func row(icon: String, tint: Color, title: String, detail: String,
                     action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                iconBadge(icon, tint)
                Text(title)
                    .font(AppFont.s(size: 15, weight: .medium))
                    .foregroundStyle(Color.primary.opacity(0.9))
                Spacer(minLength: 8)
                if !detail.isEmpty {
                    Text(detail)
                        .font(AppFont.s(size: 13))
                        .foregroundStyle(Color.primary.opacity(0.55))
                        .lineLimit(1)
                }
                Image(systemName: "chevron.right")
                    .font(AppFont.s(size: 11, weight: .bold))
                    .foregroundStyle(Color.primary.opacity(0.50))
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func toggleRow(icon: String, tint: Color, title: String, subtitle: String,
                           value: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            iconBadge(icon, tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppFont.s(size: 15, weight: .medium))
                    .foregroundStyle(Color.primary.opacity(0.9))
                Text(subtitle)
                    .font(AppFont.s(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.50))
            }
            Spacer(minLength: 8)
            Toggle("", isOn: value)
                .labelsHidden()
                .tint(DSTheme.systemBlue)
        }
        .padding(.vertical, 8)
    }

    private func applyLanguageSwitch() {
        guard let target = pendingLanguage else { return }
        pendingLanguage = nil
        LanguageStore.set(target)
    }

    private func openDeveloper() {
        // 优先唤起 QQ 名片页；没有 QQ 则回退到网页版
        let card = "mqqapi://card/show_pslcard?src_type=internal&version=1&uin=1628818830&card_type=person&source=sharecard"
        let web = "https://ti.qq.com/open_qq/index2.html?url=mqqapi%3A%2F%2Fuserprofile%2Ffriend_profile_card%3Fsrc_type%3Dweb%26version%3D1.0%26source%3D2%26uin%3D1628818830"

        if let url = URL(string: card), UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url, options: [:]) { ok in
                if ok { return }
                if let fallback = URL(string: web) { UIApplication.shared.open(fallback) }
            }
            return
        }
        if let url = URL(string: web) {
            UIApplication.shared.open(url, options: [:]) { ok in
                if !ok {
                    UIPasteboard.general.string = "1628818830"
                    toast.show(L("没安装 QQ，QQ 号已复制：1628818830"))
                }
            }
        }
    }

    private func resetAll() {
        apiKey = DouyinAPI.defaultKey
        apiBase = DouyinAPI.defaultBase
        autoClipboard = true
        autoSave = false
        appearance = "system"
        sourceMode = "auto"
        liveBase = LiveAPI.defaultBase
        HistoryStore.clear()
        historyCount = 0
        toast.show(L("已恢复默认设置"))
    }
}

struct AboutSheet: View {
    let version: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    AppMark(size: 78)
                        .padding(.top, 32)

                    Text("Greasy Tool")
                        .font(AppFont.s(size: 22, weight: .heavy))
                        .foregroundStyle(Color.primary)
                    Text("版本 \(version)")
                        .font(AppFont.s(size: 12))
                        .foregroundStyle(Color.primary.opacity(0.55))

                    GlassCard(padding: 16, corner: 22, style: .solid, shadow: false) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(L("软件说明"))
                                .font(AppFont.s(size: 13, weight: .semibold))
                                .foregroundStyle(DSTheme.systemBlue)
                            Text(isAppStoreBuild
                                 ? "Greasy Tool 是一款本地工具箱：证件照制作与换底色、图片压缩 / 改尺寸 / 格式转换 / 裁剪 / 加水印 / 模糊 / 旋转翻转 / 扫描件滤镜 / 取色，二维码生成与识别，视频压缩，以及 Base64、时间戳、颜色、随机密码、人民币大写、字数统计、JSON 格式化、摩斯电码等文本工具。所有处理都在本机离线完成，不上传任何图片或视频。"
                                 : L("粘贴抖音分享文案会自动识别链接，解析无水印视频与封面，支持保存相册、复制直链、系统分享；另支持直播间拉流地址提取（HLS / FLV / RTMP）。"))
                                .font(AppFont.s(size: 13))
                                .foregroundStyle(Color.primary.opacity(0.75))
                                .fixedSize(horizontal: false, vertical: true)
                            Divider().overlay(Color.primary.opacity(0.08))
                            Text(isAppStoreBuild
                                 ? "本机不收集、不上传任何个人信息。"
                                 : L("视频解析走主接口 + 备用接口双线路，解析服务由第三方提供。"))
                                .font(AppFont.s(size: 12))
                                .foregroundStyle(Color.primary.opacity(0.55))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, 20)

                    Button {
                        dismiss()
                    } label: {
                        Text(L("知道了"))
                            .font(AppFont.s(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(DSTheme.systemBlue, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                    }
                    .buttonStyle(PressableStyle())
                    .padding(.horizontal, 20)
                    .padding(.bottom, 30)
                }
            }
        }
    }
}

struct KeySheet: View {
    @Binding var key: String
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            AppBackground()
            VStack(alignment: .leading, spacing: 16) {
                Text(L("接口密钥"))
                    .font(AppFont.s(size: 20, weight: .heavy))
                    .foregroundStyle(Color.primary)
                Text(L("默认 DYYY 为公共测试密钥，失效可换成自己的。"))
                    .font(AppFont.s(size: 12))
                    .foregroundStyle(Color.primary.opacity(0.55))

                TextField("DYYY", text: $key)
                    .font(AppFont.s(size: 16, design: .monospaced))
                    .foregroundStyle(Color.primary)
                    .padding(14)
                    .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                    }
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()

                HStack(spacing: 10) {
                    Button {
                        dismiss()
                    } label: {
                        Text(L("取消"))
                            .font(AppFont.s(size: 16, weight: .semibold))
                            .foregroundStyle(Color.primary.opacity(0.7))
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(PressableStyle())

                    Button {
                        onSave()
                        dismiss()
                    } label: {
                        Text(L("保存"))
                            .font(AppFont.s(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(DSTheme.systemBlue, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(PressableStyle())
                }
                Spacer()
            }
            .padding(22)
            .padding(.top, 30)
        }
        .toastHost()
    }
}


/// 语言切换确认弹窗（自绘，使用 AppFont，支持维吾尔语自定义字体与 RTL）
struct LanguageSwitchDialog: View {
    let target: AppLanguage
    let onCancel: () -> Void
    let onConfirm: () -> Void

    private var titleText: String {
        target == .zh ? "切换语言" : (target == .ug ? "تىل ئالماشتۇرۇش" : "Change Language")
    }

    private var cancelText: String {
        target == .zh ? "取消" : (target == .ug ? "بىكار قىلىش" : "Cancel")
    }

    private var confirmText: String {
        target == .zh ? "切换" : (target == .ug ? "ئالماشتۇرۇش" : "Switch")
    }

    private var message: String {
        switch target {
        case .zh:
            return "确定要把界面语言切换为简体中文吗？切换后界面会重新加载。"
        case .en:
            return "Switch the interface language to English? The app will reload."
        case .ug:
            return "ئۇيغۇرچە ئەپ تىلىگە ئالماشتۇرامسىز؟ ئالماشتۇرغاندىن كېيىن ئەپ قايتا يۈكلىنىدۇ."
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
                .onTapGesture { onCancel() }

            VStack(spacing: 14) {
                Text(titleText)
                    .font(AppFont.text(titleText, size: 17, weight: .semibold))
                    .foregroundStyle(Color.primary)

                Text(message)
                    .font(AppFont.text(message, size: 13.5))
                    .foregroundStyle(Color.primary.opacity(0.68))
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    Button {
                        onCancel()
                    } label: {
                        Text(cancelText)
                            .font(AppFont.text(cancelText, size: 15, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.78))
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(Color.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        onConfirm()
                    } label: {
                        Text(confirmText)
                            .font(AppFont.text(confirmText, size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                            .background(DSTheme.systemBlue, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 2)
            }
            .padding(20)
            .frame(maxWidth: 300)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(Color(uiColor: .systemBackground).opacity(0.86))
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
                    }
            )
            .shadow(color: Color.black.opacity(0.32), radius: 30, x: 0, y: 12)
            .padding(.horizontal, 30)
        }
        .transition(.opacity)
    }
}
