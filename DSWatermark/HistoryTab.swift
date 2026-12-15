import SwiftUI
import UIKit

struct HistoryTabView: View {
    var isActive: Bool

    @EnvironmentObject private var toast: ToastCenter

    @State private var items: [HistoryItem] = HistoryStore.load()
    @State private var filter = isAppStoreBuild ? 3 : 0
    @State private var editing = false
    @State private var selected: Set<UUID> = []
    @State private var detail: HistoryItem?
    @State private var confirmDelete = false
    @State private var favTools: [ToolKind] = ToolUsageStore.favorites()
    @State private var recentTools: [ToolKind] = ToolUsageStore.recent()
    @State private var openedTool: ToolKind?

    private var videoCount: Int { isAppStoreBuild ? 0 : items.filter { $0.kind == .video }.count }
    private var liveCount: Int { isAppStoreBuild ? 0 : items.filter { $0.isLive }.count }
    private var musicCount: Int { isAppStoreBuild ? 0 : items.filter { $0.isMusic }.count }

    private var chipOptions: [ToolChip] {
        if isAppStoreBuild {
            return [ToolChip(id: 3, title: "工具 \(recentTools.count)",
                             icon: "wrench.and.screwdriver.fill",
                             color: Color(red: 0.95, green: 0.55, blue: 0.15))]
        }
        return [
            ToolChip(id: 0, title: "视频 \(videoCount)", icon: "play.rectangle.fill", color: DSTheme.systemBlue),
            ToolChip(id: 1, title: "直播 \(liveCount)", icon: "dot.radiowaves.left.and.right", color: Color(red: 0.90, green: 0.30, blue: 0.42)),
            ToolChip(id: 2, title: "音乐 \(musicCount)", icon: "music.note", color: Color(red: 0.55, green: 0.36, blue: 0.96)),
            ToolChip(id: 3, title: "工具 \(recentTools.count)", icon: "wrench.and.screwdriver.fill", color: Color(red: 0.95, green: 0.55, blue: 0.15))
        ]
    }

    private var filtered: [HistoryItem] {
        switch filter {
        case 0: return items.filter { $0.kind == .video }
        case 1: return items.filter { $0.isLive }
        default: return items.filter { $0.isMusic }
        }
    }

    private var allSelected: Bool {
        !filtered.isEmpty && selected.count == filtered.count
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 10) {
                header

                if !items.isEmpty || !recentTools.isEmpty {
                    ToolChipPicker(options: chipOptions, selection: $filter)
                    .onChange(of: filter) { _ in selected.removeAll(); editing = false }
                }

                if filter == 3 {
                    toolsSection
                } else if items.isEmpty {
                    emptyState
                } else if filtered.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: emptyIcon)
                            .font(AppFont.s(size: 34, weight: .light))
                            .foregroundStyle(Color.primary.opacity(0.2))
                        Text(emptyTitle)
                            .font(AppFont.s(size: 13, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.45))
                        Text(emptyHint)
                            .font(AppFont.s(size: 11))
                            .foregroundStyle(Color.primary.opacity(0.32))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 70)
                } else {
                    toolbar

                    ForEach(filtered) { item in
                        HistoryTabRow(item: item,
                                      editing: editing,
                                      isSelected: selected.contains(item.id)) {
                            if editing {
                                toggle(item.id)
                            } else {
                                detail = item
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 130)
        }
        .onChange(of: isActive) { active in
            if active { reload() }
        }
        .onAppear { reload() }
        .fullScreenCover(item: $detail) { item in
            HistoryDetailView(item: item)
        }
        .fullScreenCover(item: $openedTool, onDismiss: { reload() }) { tool in
            ToolHostView(kind: tool)
        }
        .confirmationDialog("删除选中的 \(selected.count) 条记录？",
                            isPresented: $confirmDelete,
                            titleVisibility: .visible) {
            Button(L("删除"), role: .destructive) { deleteSelected() }
            Button(L("取消"), role: .cancel) {}
        } message: {
            Text(L("只删除本机的记录，不会影响已经保存到相册的文件。"))
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(L("历史记录"))
                    .font(AppFont.s(size: 26, weight: .heavy))
                    .foregroundStyle(Color.primary)
                Text(isAppStoreBuild
                     ? (recentTools.isEmpty ? L("还没有任何记录") : "\(recentTools.count) 条工具使用记录")
                     : (items.isEmpty
                        ? "解析过的视频、直播和音乐会出现在这里"
                        : "视频 \(videoCount) · 直播 \(liveCount) · 音乐 \(musicCount) · 点一下看详情"))
                    .font(AppFont.s(size: 12))
                    .foregroundStyle(Color.primary.opacity(0.45))
            }
            Spacer(minLength: 0)

            if filter != 3 && !filtered.isEmpty {
                Button {
                    withAnimation(.easeOut(duration: 0.18)) {
                        editing.toggle()
                        if !editing { selected.removeAll() }
                    }
                } label: {
                    Text(editing ? "完成" : "编辑")
                        .font(AppFont.s(size: 13, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(DSTheme.systemBlue.opacity(0.14), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 4)
    }

    private var toolbar: some View {
        Group {
            if editing {
                HStack(spacing: 10) {
                    Button {
                        withAnimation(.easeOut(duration: 0.15)) {
                            if allSelected {
                                selected.removeAll()
                            } else {
                                selected = Set(filtered.map { $0.id })
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: allSelected ? "checkmark.circle.fill" : "circle")
                            Text(allSelected ? "取消全选" : "全选")
                        }
                        .font(AppFont.s(size: 12.5, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(DSTheme.systemBlue.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)

                    Spacer(minLength: 0)

                    Button {
                        guard !selected.isEmpty else { return }
                        confirmDelete = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "trash.fill")
                            Text("删除\(selected.isEmpty ? "" : " (\(selected.count))")")
                        }
                        .font(AppFont.s(size: 12.5, weight: .semibold))
                        .foregroundStyle(selected.isEmpty ? Color.primary.opacity(0.3) : Color.red)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(selected.isEmpty ? Color.primary.opacity(0.05) : Color.red.opacity(0.12), in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(selected.isEmpty)
                }
            }
        }
    }

    private var emptyIcon: String {
        switch filter {
        case 0: return "play.rectangle"
        case 1: return "dot.radiowaves.left.and.right"
        default: return "music.note"
        }
    }

    private var emptyTitle: String {
        switch filter {
        case 0: return L("还没有视频解析记录")
        case 1: return L("还没有直播拉流记录")
        default: return L("还没有音乐解析记录")
        }
    }

    private var emptyHint: String {
        switch filter {
        case 0: return L("回主页解析一条视频")
        case 1: return L("到主页切到「直播拉流」提取一次")
        default: return L("工具里用网易云 / 汽水音乐解析一首歌")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "clock.arrow.circlepath")
                .font(AppFont.s(size: 40, weight: .light))
                .foregroundStyle(Color.primary.opacity(0.22))
            Text(L("还没有任何记录"))
                .font(AppFont.s(size: 14, weight: .medium))
                .foregroundStyle(Color.primary.opacity(0.5))
            Text(L("主页解析视频或提取直播流后会出现在这里"))
                .font(AppFont.s(size: 11))
                .foregroundStyle(Color.primary.opacity(0.32))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 90)
    }

    private func toggle(_ id: UUID) {
        if selected.contains(id) { selected.remove(id) } else { selected.insert(id) }
    }

    private func reload() {
        items = HistoryStore.load()
        let ids = Set(items.map { $0.id })
        selected = selected.intersection(ids)
        favTools = ToolUsageStore.favorites()
        recentTools = ToolUsageStore.recent()
    }

    private var toolsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if recentTools.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "wrench.and.screwdriver")
                        .font(AppFont.s(size: 34, weight: .light))
                        .foregroundStyle(Color.primary.opacity(0.2))
                    Text(L("还没有使用过工具"))
                        .font(AppFont.s(size: 13, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.45))
                    Text(L("去「工具」里随便用几个，这里会记下来"))
                        .font(AppFont.s(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.32))
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 70)
            } else {
                if !favTools.isEmpty {
                    toolGroupTitle("常用工具", icon: "star.fill", color: Color(red: 0.95, green: 0.55, blue: 0.15))
                    ForEach(favTools) { tool in
                        toolRow(tool, badge: "常用")
                    }
                }
                toolGroupTitle("最近使用", icon: "clock", color: DSTheme.systemBlue)
                ForEach(recentTools) { tool in
                    toolRow(tool, badge: nil)
                }
            }
        }
    }

    private func toolGroupTitle(_ text: String, icon: String, color: Color) -> some View {
        Label(text, systemImage: icon)
            .font(AppFont.s(size: 12, weight: .semibold))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 4)
    }

    private func toolRow(_ tool: ToolKind, badge: String?) -> some View {
        Button {
            openedTool = tool
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .fill(tool.color.opacity(0.16))
                    Image(systemName: tool.icon)
                        .font(AppFont.s(size: 16, weight: .semibold))
                        .foregroundStyle(tool.color)
                }
                .frame(width: 40, height: 40)

                VStack(alignment: .leading, spacing: 2) {
                    Text(tool.title)
                        .font(AppFont.s(size: 14, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.9))
                    Text(tool.desc)
                        .font(AppFont.s(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.4))
                }

                Spacer(minLength: 6)

                if let badge {
                    Text(badge)
                        .font(AppFont.s(size: 9.5, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color(red: 0.95, green: 0.55, blue: 0.15), in: Capsule())
                }

                Image(systemName: "chevron.right")
                    .font(AppFont.s(size: 11, weight: .bold))
                    .foregroundStyle(Color.primary.opacity(0.22))
            }
            .padding(10)
            .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func deleteSelected() {
        let links = Set(filtered.filter { selected.contains($0.id) }.map { $0.link })
        withAnimation(.easeOut(duration: 0.22)) {
            items = HistoryStore.remove(links: links)
            selected.removeAll()
            if filtered.isEmpty { editing = false }
        }
        toast.show("已删除 \(links.count) 条记录")
    }
}

struct HistoryTabRow: View {
    let item: HistoryItem
    let editing: Bool
    let isSelected: Bool
    let action: () -> Void

    private var badge: (text: String, color: Color)? {
        if item.isLive {
            let count = item.streamURLs?.count ?? 0
            return ("直播" + (count > 0 ? " · \(count) 条流" : ""),
                    Color(red: 0.90, green: 0.30, blue: 0.42))
        }
        if item.isMusic {
            let count = item.streamURLs?.count ?? (item.videoURL == nil ? 0 : 1)
            return ("音乐" + (count > 0 ? " · \(count) 条音源" : ""),
                    Color(red: 0.55, green: 0.36, blue: 0.96))
        }
        return item.videoURL == nil ? nil : ("可预览", DSTheme.systemBlue)
    }

    private var accent: Color {
        if item.isLive { return Color(red: 0.90, green: 0.30, blue: 0.42) }
        if item.isMusic { return Color(red: 0.55, green: 0.36, blue: 0.96) }
        return DSTheme.systemBlue
    }

    private var glyph: String {
        if item.isLive { return "dot.radiowaves.left.and.right" }
        if item.isMusic { return "music.note" }
        return "play.rectangle.fill"
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if editing {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(AppFont.s(size: 20, weight: .semibold))
                        .foregroundStyle(isSelected ? DSTheme.systemBlue : Color.primary.opacity(0.25))
                        .transition(.scale.combined(with: .opacity))
                }

                ZStack {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .fill(accent.opacity(0.12))
                    if item.cover != nil {
                        CoverImage(urlString: item.cover, aspect: 1, corner: 13)
                            .frame(width: 58, height: 58)
                    } else {
                        Image(systemName: glyph)
                            .font(AppFont.s(size: 20, weight: .semibold))
                            .foregroundStyle(accent)
                    }
                }
                .frame(width: 58, height: 58)

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(AppFont.s(size: 13.5, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.9))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 6) {
                        Text(item.date.formatted(date: .numeric, time: .shortened))
                            .font(AppFont.s(size: 10.5))
                            .foregroundStyle(Color.primary.opacity(0.35))
                        if let badge {
                            Text(badge.text)
                                .font(AppFont.s(size: 9.5, weight: .semibold))
                                .foregroundStyle(badge.color)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(badge.color.opacity(0.12), in: Capsule())
                        }
                    }
                }

                Spacer(minLength: 4)

                if !editing {
                    Image(systemName: "chevron.right")
                        .font(AppFont.s(size: 11, weight: .bold))
                        .foregroundStyle(Color.primary.opacity(0.22))
                }
            }
            .padding(10)
            .background(Color.primary.opacity(isSelected ? 0.08 : 0.045),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isSelected ? DSTheme.systemBlue.opacity(0.35) : Color.primary.opacity(0.06),
                                  lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 详情 / 预览

struct HistoryDetailView: View {
    let item: HistoryItem

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var toast: ToastCenter
    @EnvironmentObject private var download: DownloadHub

    @AppStorage("sourceMode") private var sourceMode = "auto"
    @AppStorage("apiKey") private var apiKey = DouyinAPI.defaultKey
    @AppStorage("apiBase") private var apiBase = DouyinAPI.defaultBase
    @AppStorage("liveBase") private var liveBase = LiveAPI.defaultBase

    @State private var videoURL: String?
    @State private var streams: [String] = []
    @State private var showMusic = false
    @State private var autoPlayAfterResolve = false
    @State private var coverURL: String?
    @State private var isLoading = false
    @State private var isSaving = false
    @State private var previewURL: URL?
    @State private var shareURL: URL?

    private var playURL: URL? { videoURL.flatMap { URL(string: $0) } }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        CoverImage(urlString: item.cover, aspect: item.isLive ? 16.0 / 9.0 : 16.0 / 10.0)
                            .frame(maxWidth: .infinity)
                            .overlay {
                                if isLoading {
                                    ProgressView().tint(.white)
                                        .frame(width: 44, height: 44)
                                        .background(Color.black.opacity(0.45), in: Circle())
                                } else if playURL != nil {
                                    Button {
                                        previewURL = playURL
                                    } label: {
                                        Image(systemName: "play.fill")
                                            .font(AppFont.s(size: 18, weight: .bold))
                                            .foregroundStyle(.white)
                                            .frame(width: 46, height: 46)
                                            .background(Color.black.opacity(0.5), in: Circle())
                                            .overlay { Circle().strokeBorder(Color.white.opacity(0.55), lineWidth: 1) }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                        VStack(alignment: .leading, spacing: 8) {
                            Text(item.title)
                                .font(AppFont.s(size: 16, weight: .semibold))
                                .foregroundStyle(Color.primary.opacity(0.92))
                                .fixedSize(horizontal: false, vertical: true)

                            HStack(spacing: 8) {
                                Pill(text: item.date.formatted(date: .numeric, time: .shortened),
                                     icon: "calendar")
                                Pill(text: item.isLive ? "直播" : "视频",
                                     icon: item.isLive ? "dot.radiowaves.left.and.right" : "play.rectangle.fill")
                                if item.isLive, !streams.isEmpty {
                                    Pill(text: "\(streams.count) 条流", icon: "waveform")
                                }
                            }

                            Text(item.link)
                                .font(AppFont.s(size: 11, design: .monospaced))
                                .foregroundStyle(Color.primary.opacity(0.35))
                                .lineLimit(2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        if item.isLive {
                            liveActions
                        } else if item.isMusic {
                            musicActions
                        } else {
                            videoActions
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                }
            }
            .appNavigationTitle(item.isLive ? L("直播记录") : (item.isMusic ? L("音乐记录") : L("记录详情")))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("关闭")) { dismiss() }
                        .font(AppFont.s(size: 15, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)
                }
            }
            .fullScreenCover(isPresented: Binding(get: { previewURL != nil },
                                                 set: { if !$0 { previewURL = nil } })) {
                if let url = previewURL { PlayerSheet(url: url) }
            }
            .sheet(isPresented: Binding(get: { shareURL != nil },
                                       set: { if !$0 { shareURL = nil } })) {
                if let url = shareURL { ShareSheet(items: [url]) }
            }
            .fullScreenCover(isPresented: $showMusic) {
                MusicPlayerSheet(title: item.title,
                                 coverURL: coverURL ?? item.cover,
                                 tracks: musicTracks,
                                 startIndex: 0)
            }
        }
        .toastHost()
        .onAppear {
            videoURL = item.videoURL
            streams = item.streamURLs ?? []
            coverURL = item.cover
        }
    }

    private var musicTracks: [VideoItem] {
        let urls: [String]
        if !streams.isEmpty {
            urls = streams
        } else if let videoURL {
            urls = [videoURL]
        } else {
            urls = []
        }
        return urls.map { VideoItem(url: $0, quality: "播放直链", size: nil) }
    }

    private var musicActions: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                ActionChip(title: L("播放"), systemImage: "play.fill",
                           tint: Color(red: 0.55, green: 0.36, blue: 0.96)) {
                    if musicTracks.isEmpty {
                        autoPlayAfterResolve = true
                        resolveMusic()
                    } else {
                        showMusic = true
                    }
                }
                ActionChip(title: L("复制直链"), systemImage: "doc.on.doc",
                           tint: Color(red: 0.00, green: 0.62, blue: 0.72)) {
                    let target = musicTracks.first?.url ?? item.link
                    UIPasteboard.general.string = target
                    toast.show(L("直链已复制"))
                }
                ActionChip(title: L("分享"), systemImage: "square.and.arrow.up",
                           tint: Color(red: 0.90, green: 0.30, blue: 0.42)) {
                    if let first = musicTracks.first, let url = URL(string: first.url) {
                        shareURL = url
                    } else {
                        toast.show(L("还没有直链，先解析一次"))
                    }
                }
            }

            if musicTracks.isEmpty {
                GradientButton(title: isLoading ? "解析中…" : "重新解析这首歌",
                               systemImage: "music.note",
                               isLoading: isLoading,
                               enabled: !isLoading,
                               action: resolveMusic)
            }
        }
    }

    private func resolveMusic() {
        guard !isLoading else { return }
        isLoading = true
        let platform: HomePlatform = item.link.contains("163.com") ? .netease : .qishui
        Task {
            do {
                let parsed = try await AnyMediaAPI.parse(platform: platform, text: item.link)
                await MainActor.run {
                    isLoading = false
                    streams = parsed.videos.map { $0.url }
                    videoURL = streams.first
                    if let cover = parsed.cover {
                        coverURL = cover
                    }
                    toast.show("已拿到 \(streams.count) 条音源")
                    if autoPlayAfterResolve && !streams.isEmpty {
                        autoPlayAfterResolve = false
                        showMusic = true
                    }
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    toast.show(error.localizedDescription)
                }
            }
        }
    }

    private var videoActions: some View {
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                ActionChip(title: L("播放"), systemImage: "play.fill", tint: DSTheme.systemBlue) {
                    if let url = playURL { previewURL = url } else { resolve() }
                }
                ActionChip(title: L("保存视频"), systemImage: "arrow.down.to.line",
                           tint: DSTheme.systemBlue, busy: isSaving) {
                    saveVideo()
                }
                ActionChip(title: L("复制直链"), systemImage: "doc.on.doc") {
                    UIPasteboard.general.string = videoURL ?? item.link
                    toast.show(L("直链已复制"))
                }
                ActionChip(title: L("分享"), systemImage: "square.and.arrow.up") {
                    if let url = playURL { shareURL = url } else { toast.show(L("还没有直链，先解析一次")) }
                }
            }

            if playURL == nil {
                GradientButton(title: isLoading ? "解析中…" : "重新解析这条记录",
                               systemImage: "wand.and.stars",
                               isLoading: isLoading,
                               enabled: !isLoading,
                               action: resolve)
            }
        }
    }

    private var liveActions: some View {
        VStack(spacing: 12) {
            if streams.isEmpty {
                GradientButton(title: isLoading ? "提取中…" : "重新提取拉流地址",
                               systemImage: "dot.radiowaves.left.and.right",
                               isLoading: isLoading,
                               enabled: !isLoading,
                               action: resolveLive)
            } else {
                VStack(spacing: 8) {
                    ForEach(Array(streams.enumerated()), id: \.offset) { index, urlString in
                        HStack(spacing: 10) {
                            Text("\(index + 1)")
                                .font(AppFont.s(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color(red: 0.90, green: 0.30, blue: 0.42))
                                .frame(width: 22, height: 22)
                                .background(Color(red: 0.90, green: 0.30, blue: 0.42).opacity(0.12), in: Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(streamLabel(urlString))
                                    .font(AppFont.s(size: 12, weight: .semibold))
                                    .foregroundStyle(Color.primary.opacity(0.85))
                                Text(urlString)
                                    .font(AppFont.s(size: 10, design: .monospaced))
                                    .foregroundStyle(Color.primary.opacity(0.35))
                                    .lineLimit(1)
                                    .truncationMode(.middle)
                            }

                            Spacer(minLength: 4)

                            Button {
                                UIPasteboard.general.string = urlString
                                toast.show(L("拉流地址已复制"))
                            } label: {
                                Image(systemName: "doc.on.doc")
                                    .font(AppFont.s(size: 14, weight: .semibold))
                                    .foregroundStyle(DSTheme.systemBlue)
                                    .frame(width: 32, height: 32)
                                    .background(DSTheme.systemBlue.opacity(0.12), in: Circle())
                            }
                            .buttonStyle(.plain)

                            Button {
                                if let url = URL(string: urlString) { previewURL = url }
                            } label: {
                                Image(systemName: "play.fill")
                                    .font(AppFont.s(size: 12, weight: .bold))
                                    .foregroundStyle(.white)
                                    .frame(width: 32, height: 32)
                                    .background(DSTheme.systemBlue, in: Circle())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(10)
                        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }

                HStack(spacing: 10) {
                    ActionChip(title: L("复制全部"), systemImage: "doc.on.doc.fill", tint: DSTheme.systemBlue) {
                        UIPasteboard.general.string = streams.joined(separator: "\n")
                        toast.show("已复制 \(streams.count) 条地址")
                    }
                    ActionChip(title: L("重新提取"), systemImage: "arrow.clockwise") {
                        resolveLive()
                    }
                    ActionChip(title: L("分享"), systemImage: "square.and.arrow.up") {
                        if let first = streams.first, let url = URL(string: first) { shareURL = url }
                    }
                }
            }
        }
    }

    private func streamLabel(_ url: String) -> String {
        let l = url.lowercased()
        if l.contains(".flv") { return L("FLV 拉流") }
        if l.contains(".m3u8") { return L("HLS 拉流") }
        if l.contains("rtmp") { return L("RTMP 拉流") }
        return L("拉流地址")
    }

    private func resolve() {
        guard !isLoading else { return }
        isLoading = true
        Task {
            do {
                let parsed = try await DouyinAPI.parse(text: item.link,
                                                       key: apiKey,
                                                       primaryBase: apiBase,
                                                       mode: sourceMode)
                await MainActor.run {
                    isLoading = false
                    videoURL = parsed.best?.url
                    toast.show(videoURL == nil ? "这条记录没有可下载的视频" : "已拿到直链，可播放或保存")
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    toast.show(error.localizedDescription)
                }
            }
        }
    }

    private func resolveLive() {
        guard !isLoading else { return }
        isLoading = true
        let target = LiveAPI.extractTarget(from: item.link) ?? item.link
        Task {
            do {
                let result = try await LiveAPI.fetch(text: target, base: liveBase)
                await MainActor.run {
                    isLoading = false
                    streams = result.streams.map { $0.url }
                    videoURL = streams.first
                    toast.show("拉到 \(streams.count) 条流")
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    toast.show(error.localizedDescription)
                }
            }
        }
    }

    private func saveVideo() {
        guard !isSaving else { return }
        guard let urlString = videoURL else {
            resolve()
            return
        }
        isSaving = true
        download.begin("正在保存视频")

        Task {
            do {
                let file = try await MediaSaver.downloadWithProgress(urlString) { value in
                    download.update(value)
                }
                try await MediaSaver.saveVideoFile(file)
                await MainActor.run {
                    isSaving = false
                    download.finish("已保存到相册")
                    toast.show(L("视频已保存到相册"))
                }
            } catch {
                await MainActor.run {
                    isSaving = false
                    download.finish("保存失败")
                    toast.show(error.localizedDescription)
                }
            }
        }
    }
}
