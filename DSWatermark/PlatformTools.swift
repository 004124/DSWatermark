import SwiftUI
import UIKit

private let platformToolPadding: CGFloat = 20

/// 视频号 / 汽水 / 网易云 的解析工具页
struct PlatformToolView: View {
    let platform: HomePlatform

    @EnvironmentObject private var toast: ToastCenter
    @EnvironmentObject private var download: DownloadHub

    @State private var text = ""
    @State private var loading = false
    @State private var result: ParseResult?
    @State private var diag: ParseDiagnostics?
    @State private var showDiag = false
    @State private var videoPreview: URL?
    @State private var musicRequest: MusicRequest?
    @State private var shareURL: URL?
    @State private var savingId: String?

    struct MusicRequest: Identifiable {
        let id = UUID()
        let title: String
        let cover: String?
        let tracks: [VideoItem]
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                inputCard

                GradientButton(title: loading ? "解析中…" : "开始解析",
                               systemImage: "wand.and.stars",
                               isLoading: loading,
                               enabled: !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                    parse()
                }

                if let diag, result == nil {
                    failureBar(diag)
                }

                if let result {
                    resultCard(result)
                }

                Label(platform.isMusic ? "支持歌曲链接或整段分享文案，解析后可在线试听" : "粘贴视频号分享链接或整段分享文案",
                      systemImage: "info.circle")
                    .font(AppFont.s(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.4))
            }
            .padding(.horizontal, platformToolPadding)
            .padding(.vertical, 16)
        }
        .fullScreenCover(isPresented: $showDiag) {
            DiagSheet(diag: diag ?? ParseDiagnostics())
        }
        .fullScreenCover(isPresented: Binding(get: { videoPreview != nil },
                                             set: { if !$0 { videoPreview = nil } })) {
            if let url = videoPreview { PlayerSheet(url: url) }
        }
        .fullScreenCover(item: $musicRequest) { request in
            MusicPlayerSheet(title: request.title,
                             coverURL: request.cover,
                             tracks: request.tracks,
                             startIndex: 0)
        }
        .sheet(isPresented: Binding(get: { shareURL != nil },
                                   set: { if !$0 { shareURL = nil } })) {
            if let url = shareURL { ShareSheet(items: [url]) }
        }
    }

    private var inputCard: some View {
        GlassCard(padding: 16, corner: 20, style: .solid, shadow: false) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(platform.shortTitle + "链接", systemImage: platform.icon)
                        .font(AppFont.s(size: 12.5, weight: .semibold))
                        .foregroundStyle(platform.color)
                    Spacer()
                    Button {
                        paste()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "doc.on.clipboard.fill")
                            Text(L("粘贴"))
                        }
                        .font(AppFont.s(size: 12, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(DSTheme.systemBlue.opacity(0.15), in: Capsule())
                        .overlay {
                            Capsule().strokeBorder(DSTheme.systemBlue.opacity(0.28), lineWidth: 1)
                        }
                    }
                    .buttonStyle(.plain)
                }

                TextField(platform.placeholder, text: $text, axis: .vertical)
                    .font(AppFont.s(size: 14.5))
                    .foregroundStyle(Color.primary)
                    .lineLimit(2...5)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        }
    }

    private func failureBar(_ d: ParseDiagnostics) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(AppFont.s(size: 13))
                .foregroundStyle(platform.color)
            VStack(alignment: .leading, spacing: 2) {
                Text(L("这次没解析出来"))
                    .font(AppFont.s(size: 12.5, weight: .semibold))
                    .foregroundStyle(Color.primary.opacity(0.8))
                Text("HTTP \(d.httpStatus) · 点右边看接口原始返回")
                    .font(AppFont.s(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.45))
            }
            Spacer(minLength: 6)
            Button {
                showDiag = true
            } label: {
                Text(L("诊断"))
                    .font(AppFont.s(size: 12, weight: .bold))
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
    }

    private func resultCard(_ result: ParseResult) -> some View {
        GlassCard(padding: 16, corner: 22, style: .solid, shadow: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    CoverImage(urlString: result.cover, aspect: 1, corner: 14)
                        .frame(width: 92, height: 92)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(result.title)
                            .font(AppFont.s(size: 14.5, weight: .semibold))
                            .foregroundStyle(Color.primary.opacity(0.92))
                            .lineLimit(4)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 6) {
                            Pill(text: result.source, icon: platform.icon)
                            Pill(text: "\(result.videos.count) 条", icon: "waveform")
                        }
                    }
                    Spacer(minLength: 0)
                }

                if let first = result.best {
                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            ActionChip(title: L("播放"), systemImage: "play.fill", tint: DSTheme.systemBlue) {
                                if let url = URL(string: first.url) {
                                    if platform.isMusic {
                                        musicRequest = MusicRequest(title: result.title,
                                                                    cover: result.cover,
                                                                    tracks: result.videos)
                                    } else {
                                        videoPreview = url
                                    }
                                }
                            }
                            ActionChip(title: L("复制直链"), systemImage: "link",
                                       tint: Color(red: 0.00, green: 0.62, blue: 0.72)) {
                                UIPasteboard.general.string = first.url
                                toast.show(L("直链已复制"))
                            }
                            ActionChip(title: L("分享"), systemImage: "square.and.arrow.up",
                                       tint: Color(red: 0.55, green: 0.36, blue: 0.96)) {
                                if let url = URL(string: first.url) { shareURL = url }
                            }
                        }

                        HStack(spacing: 10) {
                            if !platform.isMusic {
                                ActionChip(title: L("保存视频"), systemImage: "arrow.down.to.line",
                                           tint: Color(red: 0.10, green: 0.47, blue: 0.95),
                                           busy: savingId == first.id.uuidString) {
                                    saveVideo(first)
                                }
                            }
                            if result.cover != nil {
                                ActionChip(title: L("保存封面"), systemImage: "photo",
                                           tint: Color(red: 0.13, green: 0.72, blue: 0.45),
                                           busy: savingId == "cover") {
                                    saveCover(result.cover ?? "")
                                }
                            }
                        }
                    }
                }

                if result.videos.count > 1 {
                    Label("共 \(result.videos.count) 条地址，长按任意一条可复制直链", systemImage: "hand.tap")
                        .font(AppFont.s(size: 10.5))
                        .foregroundStyle(Color.primary.opacity(0.4))
                }
            }
        }
    }

    private func paste() {
        guard let clip = UIPasteboard.general.string, !clip.isEmpty else {
            toast.show(L("剪贴板是空的"))
            return
        }
        let link = DouyinAPI.extractLink(from: clip) ?? clip
        text = link
        toast.show(L("已粘贴"))
    }

    private func parse() {
        let raw = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else {
            toast.show(L("先粘贴分享链接"))
            return
        }
        let link = DouyinAPI.extractLink(from: raw) ?? raw
        if link != raw { text = link }

        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        loading = true
        diag = nil
        withAnimation { result = nil }

        Task {
            do {
                let parsed = try await AnyMediaAPI.parse(platform: platform, text: link)
                _ = HistoryStore.add(link: AnyMediaAPI.canonicalLink(link, platform: platform),
                                     title: parsed.title,
                                     cover: parsed.cover,
                                     videoURL: parsed.best?.url,
                                     kind: platform.isMusic ? .music : .video,
                                     streams: platform.isMusic ? parsed.videos.map { $0.url } : nil)
                await MainActor.run {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.85)) {
                        self.result = parsed
                        self.loading = false
                    }
                }
            } catch {
                await MainActor.run {
                    withAnimation { self.loading = false }
                    if let d = ParseLog.last { self.diag = d }
                    self.toast.show(error.localizedDescription)
                }
            }
        }
    }

    private func saveVideo(_ item: VideoItem) {
        guard savingId == nil else { return }
        savingId = item.id.uuidString
        download.begin("正在保存视频")

        Task {
            do {
                let file = try await MediaSaver.downloadWithProgress(item.url) { value in
                    download.update(value)
                }
                try await MediaSaver.saveVideoFile(file)
                await MainActor.run {
                    savingId = nil
                    download.finish("已保存到相册")
                    toast.show(L("视频已保存到相册"))
                }
            } catch {
                await MainActor.run {
                    savingId = nil
                    download.finish("保存失败")
                    toast.show(error.localizedDescription)
                }
            }
        }
    }

    private func saveCover(_ urlString: String) {
        guard savingId == nil else { return }
        savingId = "cover"
        Task {
            do {
                try await MediaSaver.saveImage(from: urlString)
                await MainActor.run {
                    savingId = nil
                    toast.show(L("封面已保存到相册"))
                }
            } catch {
                await MainActor.run {
                    savingId = nil
                    toast.show(error.localizedDescription)
                }
            }
        }
    }
}
