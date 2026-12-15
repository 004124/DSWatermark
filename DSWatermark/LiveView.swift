import SwiftUI
import UIKit
import AVKit

struct LiveSection: View {
    @EnvironmentObject private var toast: ToastCenter
    @AppStorage("liveBase") private var liveBase = LiveAPI.defaultBase

    @State private var text = ""
    @State private var loading = false
    @State private var result: LiveResult?
    @State private var diag: ParseDiagnostics?
    @State private var showDiag = false
    @State private var previewURL: URL?

    var body: some View {
        VStack(spacing: 14) {
            inputCard

            GradientButton(title: loading ? "提取中…" : "提取直播流",
                           systemImage: "dot.radiowaves.left.and.right",
                           isLoading: loading,
                           enabled: !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                           action: parse)

            if let diag, result == nil {
                failureBar(diag)
            }

            if let result {
                resultCard(result)
                    .transition(.asymmetric(insertion: .scale(scale: 0.94).combined(with: .opacity),
                                            removal: .opacity))
            }

            Text(L("支持 live.douyin.com 直播间链接，或直接粘 19 位 room_id"))
                .font(AppFont.s(size: 11))
                .foregroundStyle(Color.primary.opacity(0.50))
                .frame(maxWidth: .infinity, alignment: .center)
        }
        .onChange(of: text) { newValue in
            let cleaned = DouyinAPI.normalize(newValue)
            if cleaned != newValue { text = cleaned }
        }
        .fullScreenCover(isPresented: $showDiag) {
            DiagSheet(diag: diag ?? ParseDiagnostics())
        }
        .fullScreenCover(isPresented: Binding(get: { previewURL != nil },
                                             set: { if !$0 { previewURL = nil } })) {
            if let url = previewURL { PlayerSheet(url: url) }
        }
    }

    private var inputCard: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label(L("直播间链接 / room_id"), systemImage: "antenna.radiowaves.left.and.right")
                        .font(AppFont.s(size: 13, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.7))
                    Spacer()
                    Button {
                        pasteClipboard()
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

                TextField(L("https://live.douyin.com/… 或 19 位 room_id"), text: $text, axis: .vertical)
                    .font(AppFont.s(size: 15))
                    .foregroundStyle(Color.primary)
                    .lineLimit(2...4)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .tint(DSTheme.systemBlue)
            }
        }
    }

    private func failureBar(_ d: ParseDiagnostics) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(AppFont.s(size: 13))
                .foregroundStyle(DSTheme.systemBlue)
            VStack(alignment: .leading, spacing: 2) {
                Text(L("这次没提取到拉流地址"))
                    .font(AppFont.s(size: 12.5, weight: .semibold))
                    .foregroundStyle(Color.primary.opacity(0.8))
                Text("HTTP \(d.httpStatus) · 点右边看接口原始返回")
                    .font(AppFont.s(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.4))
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

    private func resultCard(_ result: LiveResult) -> some View {
        GlassCard(padding: 16, corner: 24, style: .solid, shadow: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    CoverImage(urlString: result.cover, aspect: 1)
                        .frame(width: 78, height: 78)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                    VStack(alignment: .leading, spacing: 6) {
                        Text(result.title)
                            .font(AppFont.s(size: 15, weight: .semibold))
                            .foregroundStyle(Color.primary.opacity(0.92))
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 6) {
                            if let author = result.author, !author.isEmpty {
                                Pill(text: author, icon: "person.fill")
                            }
                            Pill(text: "\(result.streams.count) 条流", icon: "waveform")
                        }

                        if let room = result.roomID {
                            Text("ROOM \(room)")
                                .font(AppFont.s(size: 10, design: .monospaced))
                                .foregroundStyle(Color.primary.opacity(0.3))
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                    Spacer(minLength: 0)
                }

                VStack(spacing: 8) {
                    ForEach(result.streams) { stream in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(stream.name)
                                    .font(AppFont.s(size: 12.5, weight: .semibold))
                                    .foregroundStyle(Color.primary.opacity(0.88))
                                Text(stream.url)
                                    .font(AppFont.s(size: 10, design: .monospaced))
                                    .foregroundStyle(Color.primary.opacity(0.50))
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }
                            Spacer(minLength: 6)

                            Button {
                                UIPasteboard.general.string = stream.url
                                toast.show(L("拉流地址已复制"))
                            } label: {
                                Image(systemName: "doc.on.doc")
                                    .font(AppFont.s(size: 15, weight: .semibold))
                                    .foregroundStyle(Color.primary.opacity(0.75))
                                    .frame(width: 34, height: 34)
                                    .background(Color.primary.opacity(0.07), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                if let url = URL(string: stream.url) { previewURL = url }
                            } label: {
                                Image(systemName: "play.fill")
                                    .font(AppFont.s(size: 13, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 34, height: 34)
                                    .background(DSTheme.systemBlue, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 10)
                        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                        }
                    }
                }

                HStack(spacing: 10) {
                    ActionChip(title: L("复制全部"), systemImage: "doc.on.doc.fill", tint: DSTheme.systemBlue) {
                        UIPasteboard.general.string = result.streams.map { $0.url }.joined(separator: "\n")
                        toast.show("已复制 \(result.streams.count) 条地址")
                    }
                    ActionChip(title: L("分享"), systemImage: "square.and.arrow.up") {
                        if let first = result.streams.first, let url = URL(string: first.url) {
                            shareURL = url
                        }
                    }
                    ActionChip(title: L("原始返回"), systemImage: "curlybraces") {
                        diag = ParseDiagnostics(requestURL: "直播接口", httpStatus: 200, rawResponse: result.raw, note: "直播解析原始返回")
                        showDiag = true
                    }
                }
            }
        }
        .sheet(isPresented: Binding(get: { shareURL != nil },
                                   set: { if !$0 { shareURL = nil } })) {
            if let url = shareURL { ShareSheet(items: [url]) }
        }
    }

    @State private var shareURL: URL?

    private func pasteClipboard() {
        guard let clip = UIPasteboard.general.string, !clip.isEmpty else {
            toast.show(L("剪贴板是空的"))
            return
        }
        if let target = LiveAPI.extractTarget(from: clip) {
            text = target
            toast.show(L("已识别直播间目标"))
        } else {
            text = clip
        }
    }

    private func parse() {
        let raw = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !raw.isEmpty else {
            toast.show(L("先粘贴直播间链接或 room_id"))
            return
        }
        if let target = LiveAPI.extractTarget(from: raw), target != raw {
            text = target
        }
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        loading = true
        diag = nil
        withAnimation { result = nil }

        Task {
            do {
                let r = try await LiveAPI.fetch(text: raw, base: liveBase)
                let link = LiveAPI.extractTarget(from: raw) ?? raw
                _ = HistoryStore.add(link: link,
                                     title: r.title,
                                     cover: r.cover,
                                     videoURL: r.streams.first?.url,
                                     kind: .live,
                                     streams: r.streams.map { $0.url })
                await MainActor.run {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                        self.result = r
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
}
