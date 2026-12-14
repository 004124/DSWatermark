import SwiftUI
import UIKit
import AVKit

struct HomeView: View {
    @EnvironmentObject private var toast: ToastCenter
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var download: DownloadHub

    @AppStorage("apiKey") private var apiKey = DouyinAPI.defaultKey
    @AppStorage("apiBase") private var apiBase = DouyinAPI.defaultBase
    @AppStorage("autoClipboard") private var autoClipboard = true
    @AppStorage("autoSave") private var autoSave = false
    @AppStorage("sourceMode") private var sourceMode = "auto"
    @AppStorage("homePlatform") private var platformRaw = "douyin"
    @Binding var mode: HomeMode

    @State private var text = ""
    @State private var isLoading = false
    @State private var result: ParseResult?
    @State private var history: [HistoryItem] = HistoryStore.load()
    @State private var previewURL: URL?
    @State private var shareItems: [Any] = []
    @State private var showShare = false
    @State private var busyID: String?
    @State private var diag: ParseDiagnostics?
    @State private var showDiag = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                header
                modeSwitch

                if mode == .video {
                    videoSection
                } else {
                    LiveSection()
                    Text("直播拉流地址有时效，提取后请尽快播放或下载")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.50))
                }

                Text(mode == .video ? "当前支持抖音 · 视频解析主备双线路" : "直播支持 HLS / FLV / RTMP")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.50))
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 130)
        }
        .onAppear { fillFromClipboard() }
        .fullScreenCover(isPresented: Binding(get: { previewURL != nil },
                                             set: { if !$0 { previewURL = nil } })) {
            if let url = previewURL { PlayerSheet(url: url) }
        }
        .sheet(isPresented: $showShare) {
            ShareSheet(items: shareItems)
        }
        .fullScreenCover(isPresented: $showDiag) {
            DiagSheet(diag: diag ?? ParseDiagnostics())
        }
    }

    private var platform: HomePlatform {
        HomePlatform(rawValue: platformRaw) ?? .douyin
    }

    private var platformPicker: some View {
        ToolChipPicker(options: HomePlatform.allCases.enumerated().map { index, item in
            ToolChip(id: index, title: item.title, icon: item.icon, color: item.color)
        }, selection: Binding(
            get: { HomePlatform.allCases.firstIndex(of: platform) ?? 0 },
            set: { platformRaw = HomePlatform.allCases[$0].rawValue }
        ))
    }

    private var videoSection: some View {
        VStack(spacing: 16) {
            platformPicker

            inputCard

            GradientButton(title: isLoading ? "解析中…" : "开始解析",
                           systemImage: "wand.and.stars",
                           isLoading: isLoading,
                           enabled: !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                           action: parse)

            if let diag, result == nil {
                failureBar(diag)
            }

            if let result {
                ResultCard(result: result,
                           busyID: busyID,
                           onPreview: { url in previewURL = url },
                           onSaveVideo: saveVideo,
                           onSaveCover: saveCover,
                           onCopy: { value in
                               UIPasteboard.general.string = value
                               toast.show("已复制到剪贴板")
                           },
                           onShare: { url in
                               shareItems = [url]
                               showShare = true
                           })
                .transition(.asymmetric(insertion: .scale(scale: 0.94).combined(with: .opacity),
                                        removal: .opacity))
            } else if !history.isEmpty {
                historyCard
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                AppMark(size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Greasy Tool")
                        .font(.system(size: 26, weight: .heavy))
                        .foregroundStyle(Color.primary)
                    Text("无水印视频 · 直播拉流 · 一条链接搞定")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.primary.opacity(0.55))
                }
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    private var modeSwitch: some View {
        HStack(spacing: 5) {
            ForEach(HomeMode.allCases) { item in
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) { mode = item }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: item.icon)
                            .font(.system(size: 12, weight: .bold))
                        Text(item.title)
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(mode == item ? DSTheme.systemBlue : Color.primary.opacity(0.55))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background {
                        // 选中不再加背景，只靠颜色区分
                        EmptyView()
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(Color.primary.opacity(0.06), in: Capsule())
        .overlay {
            Capsule().strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
        }
    }

    private func failureBar(_ d: ParseDiagnostics) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 13))
                .foregroundStyle(DSTheme.systemBlue)
            VStack(alignment: .leading, spacing: 2) {
                Text("这次没解析出来")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Color.primary.opacity(0.8))
                Text("HTTP \(d.httpStatus) · 点右边看接口原始返回")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.4))
            }
            Spacer(minLength: 6)
            Button {
                showDiag = true
            } label: {
                Text("诊断")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(DSTheme.systemBlue, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
        }
        .transition(.opacity)
    }

    private var inputCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("视频链接", systemImage: "link")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.7))
                    Spacer()
                    Button {
                        fillFromClipboard(force: true)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "doc.on.clipboard.fill")
                            Text("粘贴")
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(DSTheme.systemBlue.opacity(0.15), in: Capsule())
                        .overlay {
                            Capsule().strokeBorder(DSTheme.systemBlue.opacity(0.28), lineWidth: 1)
                        }
                    }
                    if !text.isEmpty {
                        Button {
                            text = ""
                            withAnimation { result = nil }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(Color.primary.opacity(0.45))
                        }
                    }
                }

                TextField(platform.placeholder, text: $text, axis: .vertical)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.primary)
                    .lineLimit(2...5)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .tint(DSTheme.systemBlue)
            }
        }
    }

    private var historyCard: some View {
        GlassCard(padding: 14, corner: 22, style: .solid, shadow: false) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("最近解析", systemImage: "clock.arrow.circlepath")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.7))
                    Spacer()
                    Button("清空") {
                        HistoryStore.clear()
                        withAnimation { history = [] }
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.primary.opacity(0.55))
                }

                ForEach(history.prefix(5)) { item in
                    Button {
                        text = item.link
                        parse()
                    } label: {
                        HStack(spacing: 10) {
                            CoverImage(urlString: item.cover, aspect: 1, corner: 10)
                                .frame(width: 44, height: 44)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title)
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Color.primary.opacity(0.85))
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 0)
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Color.primary.opacity(0.3))
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func fillFromClipboard(force: Bool = false) {
        guard force || (autoClipboard && text.isEmpty && result == nil) else { return }
        guard let clip = UIPasteboard.general.string,
              let link = DouyinAPI.extractLink(from: clip) else {
            if force { toast.show("剪贴板里没有找到链接") }
            return
        }
        text = link
        if force { toast.show("已粘贴链接") }
    }

    private func parse() {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else {
            toast.show("先粘贴一条抖音分享链接")
            return
        }
        hideKeyboard()
        isLoading = true
        diag = nil
        withAnimation { result = nil }

        Task {
            do {
                let parsed: ParseResult
                if platform == .douyin {
                    parsed = try await DouyinAPI.parse(text: input, key: apiKey, primaryBase: apiBase, mode: sourceMode)
                } else {
                    parsed = try await AnyMediaAPI.parse(platform: platform, text: input)
                }
                let link = DouyinAPI.extractLink(from: input) ?? input
                let newHistory = HistoryStore.add(link: link, title: parsed.title, cover: parsed.cover, videoURL: parsed.best?.url)
                await MainActor.run {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                        self.result = parsed
                        self.isLoading = false
                        self.history = newHistory
                    }
                    if autoSave, let video = parsed.best {
                        self.saveVideo(video)
                    }
                }
            } catch {
                await MainActor.run {
                    withAnimation { self.isLoading = false }
                    if let d = ParseLog.last { self.diag = d }
                    self.toast.show(error.localizedDescription)
                }
            }
        }
    }

    private func saveVideo(_ item: VideoItem) {
        busyID = item.id.uuidString
        download.begin("正在保存视频")

        Task {
            do {
                let file = try await MediaSaver.downloadWithProgress(item.url) { value in
                    download.update(value)
                }
                download.update(0.99, detail: "写入相册…")
                try await MediaSaver.saveVideoFile(file)
                await MainActor.run {
                    busyID = nil
                    download.finish("已保存到相册")
                    toast.show("视频已保存到相册")
                }
            } catch {
                await MainActor.run {
                    busyID = nil
                    download.finish("保存失败")
                    toast.show(error.localizedDescription)
                }
            }
        }
    }

    private func saveCover(_ urlString: String) {
        busyID = "cover"
        Task {
            do {
                try await MediaSaver.saveImage(from: urlString)
                await MainActor.run {
                    busyID = nil
                    toast.show("封面已保存到相册")
                }
            } catch {
                await MainActor.run {
                    busyID = nil
                    toast.show(error.localizedDescription)
                }
            }
        }
    }

    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                        to: nil, from: nil, for: nil)
    }
}

struct PreviewBox: Identifiable {
    let id = UUID()
    let url: URL
}

struct PlayerSheet: View {
    let url: URL
    @Environment(\.dismiss) private var dismiss
    @State private var player: AVPlayer
    @State private var isPlaying = false

    init(url: URL) {
        self.url = url
        _player = State(initialValue: AVPlayer(url: url))
    }

    private var isAudio: Bool {
        let ext = url.pathExtension.lowercased()
        return ["mp3", "m4a", "aac", "wav", "flac", "ogg"].contains(ext) || url.absoluteString.lowercased().contains("music")
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()

                if isAudio {
                    VStack(spacing: 22) {
                        Image(systemName: "music.note")
                            .font(.system(size: 46, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 120, height: 120)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 28, style: .continuous))

                        Text("音频预览")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white.opacity(0.65))

                        Button {
                            if isPlaying {
                                player.pause()
                            } else {
                                player.play()
                            }
                            isPlaying.toggle()
                        } label: {
                            Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                                .font(.system(size: 62))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    VideoPlayer(player: player)
                        .ignoresSafeArea()
                }
            }
            .navigationTitle(isAudio ? "音频预览" : "预览")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") {
                        player.pause()
                        dismiss()
                    }
                    .foregroundStyle(.white)
                }
            }
            .onAppear { player.play() }
            .onDisappear { player.pause() }
        }
    }
}

enum HomeMode: String, CaseIterable, Identifiable {
    case video
    case live

    var id: String { rawValue }

    var title: String {
        switch self {
        case .video: return "视频解析"
        case .live: return "直播拉流"
        }
    }

    var icon: String {
        switch self {
        case .video: return "play.rectangle.fill"
        case .live: return "dot.radiowaves.left.and.right"
        }
    }
}

struct DiagSheet: View {
    let diag: ParseDiagnostics
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        block("请求地址", diag.requestURL)
                        block("HTTP 状态", String(diag.httpStatus))
                        if !diag.note.isEmpty {
                            block("备注", diag.note)
                        }
                        block("接口原始返回", diag.rawResponse.isEmpty ? "（空）" : diag.rawResponse)
                    }
                    .padding(18)
                }
            }
            .navigationTitle("解析诊断")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                        .foregroundStyle(DSTheme.systemBlue)
                }
            }
        }
    }

    private func block(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(DSTheme.systemBlue)
            Text(body)
                .font(.system(size: 11.5, design: .monospaced))
                .foregroundStyle(Color.primary.opacity(0.75))
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
        }
    }
}
