import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var toast: ToastCenter

    @AppStorage("apiKey") private var apiKey = DouyinAPI.defaultKey
    @AppStorage("apiBase") private var apiBase = DouyinAPI.defaultBase
    @AppStorage("autoClipboard") private var autoClipboard = true
    @AppStorage("autoSave") private var autoSave = false
    @AppStorage("appearance") private var appearance = "dark"
    @AppStorage("sourceMode") private var sourceMode = "auto"
    @AppStorage("liveBase") private var liveBase = LiveAPI.defaultBase

    @State private var showAbout = false
    @State private var showKeyEditor = false
    @State private var draftKey = ""
    @State private var historyCount = 0
    @State private var showHistory = false
    @State private var showTip = false

    private var version: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.3.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "4"
        return "\(v) (\(b))"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 14) {
                profileHeader

                section(title: "解析设置") {
                    row(icon: "key.fill", tint: DSTheme.systemBlue, title: "接口密钥",
                        detail: apiKey.isEmpty ? "未填写" : apiKey) {
                        draftKey = apiKey
                        showKeyEditor = true
                    }
                    divider
                    toggleRow(icon: "doc.on.clipboard.fill", tint: DSTheme.systemBlue,
                              title: "自动读取剪贴板", subtitle: "进主页自动填入抖音链接",
                              value: $autoClipboard)
                    divider
                    toggleRow(icon: "arrow.down.to.line.circle.fill", tint: DSTheme.systemBlue,
                              title: "解析后自动保存", subtitle: "自动把无水印视频存进相册",
                              value: $autoSave)
                    divider
                    row(icon: "server.rack", tint: DSTheme.systemBlue, title: "接口地址",
                        detail: apiBase.contains("qsy.ink") ? "默认线路" : "自定义") {
                        apiBase = DouyinAPI.defaultBase
                        toast.show("已恢复默认接口")
                    }
                }

                section(title: "解析线路") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            iconBadge("arrow.triangle.branch", DSTheme.systemBlue)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("优先接口")
                                    .font(.system(size: 15, weight: .medium))
                                    .foregroundStyle(Color.primary.opacity(0.9))
                                Text("自动 = 主接口失败后切备用")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.primary.opacity(0.50))
                            }
                            Spacer(minLength: 8)
                        }
                        Picker("优先接口", selection: $sourceMode) {
                            Text("自动").tag("auto")
                            Text("主接口").tag("primary")
                            Text("备用接口").tag("backup")
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding(.vertical, 4)
                    divider
                    row(icon: "externaldrive.connected.to.line.below", tint: DSTheme.systemBlue,
                        title: "备用接口", detail: "") {
                        UIPasteboard.general.string = DouyinAPI.backupBase
                        toast.show("备用接口地址已复制")
                    }
                    divider
                    row(icon: "dot.radiowaves.left.and.right", tint: DSTheme.systemBlue,
                        title: "直播接口", detail: "") {
                        UIPasteboard.general.string = liveBase
                        toast.show("直播接口地址已复制")
                    }
                }

                section(title: "外观") {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            iconBadge("circle.lefthalf.filled", DSTheme.systemBlue)
                            Text("显示模式")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Color.primary.opacity(0.9))
                            Spacer(minLength: 8)
                        }
                        Picker("显示模式", selection: $appearance) {
                            Text("深色").tag("dark")
                            Text("浅色").tag("light")
                            Text("跟随系统").tag("system")
                        }
                        .pickerStyle(.segmented)
                    }
                    .padding(.vertical, 4)
                }

                section(title: "通用") {
                    row(icon: "clock.arrow.circlepath", tint: DSTheme.systemBlue,
                        title: "解析记录", detail: "\(historyCount) 条") {
                        showHistory = true
                    }
                    divider
                    row(icon: "arrow.counterclockwise.circle.fill", tint: DSTheme.systemBlue,
                        title: "重置所有设置", detail: "") {
                        resetAll()
                    }
                }

                section(title: "关于") {
                    row(icon: "info.circle.fill", tint: DSTheme.systemBlue, title: "关于软件",
                        detail: version) {
                        showAbout = true
                    }
                    divider
                    row(icon: "person.2.fill", tint: DSTheme.systemBlue, title: "开发者",
                        detail: "Greasy") {
                        openDeveloper()
                    }
                    divider
                    row(icon: "heart.fill", tint: Color(red: 0.95, green: 0.30, blue: 0.42),
                        title: "赞赏作者", detail: "为爱发电") {
                        showTip = true
                    }
                }

                Text("Greasy助手 · v\(version)\n仅用于个人学习与备份自己的作品")
                    .font(.system(size: 11))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color.primary.opacity(0.50))
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 130)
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
        .fullScreenCover(isPresented: $showTip) {
            TipSheet()
        }
        .fullScreenCover(isPresented: $showHistory) {
            HistorySheet()
                .onDisappear { historyCount = HistoryStore.load().count }
        }
        .fullScreenCover(isPresented: $showKeyEditor) {
            KeySheet(key: $draftKey) {
                apiKey = draftKey.trimmingCharacters(in: .whitespacesAndNewlines)
                toast.show("密钥已更新")
            }
        }
    }

    private var profileHeader: some View {
        GlassCard(padding: 16, corner: 24, style: .solid, shadow: false) {
            HStack(spacing: 14) {
                Image(systemName: "play.slash.fill")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Color.white)
                    .frame(width: 58, height: 58)
                    .background(DSTheme.systemBlue, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .shadow(color: DSTheme.systemBlue.opacity(0.26), radius: 12, y: 5)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Greasy助手")
                        .font(.system(size: 18, weight: .heavy))
                        .foregroundStyle(Color.primary)
                    Text("无水印视频 · 直播拉流 · v\(version)")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.primary.opacity(0.5))
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func section<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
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
            .font(.system(size: 14, weight: .semibold))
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
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.primary.opacity(0.9))
                Spacer(minLength: 8)
                if !detail.isEmpty {
                    Text(detail)
                        .font(.system(size: 13))
                        .foregroundStyle(Color.primary.opacity(0.55))
                        .lineLimit(1)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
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
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Color.primary.opacity(0.9))
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.50))
            }
            Spacer(minLength: 8)
            Toggle("", isOn: value)
                .labelsHidden()
                .tint(DSTheme.systemBlue)
        }
        .padding(.vertical, 8)
    }

    private func openDeveloper() {
        let link = "https://ti.qq.com/open_qq/index2.html?url=mqqapi%3A%2F%2Fuserprofile%2Ffriend_profile_card%3Fsrc_type%3Dweb%26version%3D1.0%26source%3D2%26uin%3D1628818830"
        if let url = URL(string: link) {
            UIApplication.shared.open(url, options: [:]) { ok in
                if !ok, let fallback = URL(string: "mqqapi://card/show_pslcard?src_type=internal&version=1&uin=1628818830&card_type=person&source=sharecard") {
                    UIApplication.shared.open(fallback)
                }
            }
        }
    }

    private func resetAll() {
        apiKey = DouyinAPI.defaultKey
        apiBase = DouyinAPI.defaultBase
        autoClipboard = true
        autoSave = false
        appearance = "dark"
        sourceMode = "auto"
        liveBase = LiveAPI.defaultBase
        HistoryStore.clear()
        historyCount = 0
        toast.show("已恢复默认设置")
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
                    Image(systemName: "play.slash.fill")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(Color.white)
                        .frame(width: 78, height: 78)
                        .background(DSTheme.systemBlue, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .shadow(color: DSTheme.systemBlue.opacity(0.26), radius: 16, y: 8)
                        .padding(.top, 32)

                    Text("Greasy助手")
                        .font(.system(size: 22, weight: .heavy))
                        .foregroundStyle(Color.primary)
                    Text("版本 \(version)")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.primary.opacity(0.55))

                    GlassCard(padding: 16, corner: 22, style: .solid, shadow: false) {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("软件说明")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(DSTheme.systemBlue)
                            Text("粘贴抖音分享文案会自动识别链接，解析无水印视频与封面，支持保存相册、复制直链、系统分享；另支持直播间拉流地址提取（HLS / FLV / RTMP）。")
                                .font(.system(size: 13))
                                .foregroundStyle(Color.primary.opacity(0.75))
                                .fixedSize(horizontal: false, vertical: true)
                            Divider().overlay(Color.primary.opacity(0.08))
                            Text("视频解析走主接口 + 备用接口双线路，解析服务由第三方提供。")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.primary.opacity(0.55))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.horizontal, 20)

                    Button {
                        dismiss()
                    } label: {
                        Text("知道了")
                            .font(.system(size: 16, weight: .bold))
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
                Text("接口密钥")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(Color.primary)
                Text("默认 DYYY 为公共测试密钥，失效可换成自己的。")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.primary.opacity(0.55))

                TextField("DYYY", text: $key)
                    .font(.system(size: 16, design: .monospaced))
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
                        Text("取消")
                            .font(.system(size: 16, weight: .semibold))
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
                        Text("保存")
                            .font(.system(size: 16, weight: .bold))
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
