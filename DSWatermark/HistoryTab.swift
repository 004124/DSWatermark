import SwiftUI
import UIKit

struct HistoryTabView: View {
    var isActive: Bool

    @EnvironmentObject private var toast: ToastCenter

    @State private var items: [HistoryItem] = HistoryStore.load()
    @State private var editing = false
    @State private var selected: Set<UUID> = []
    @State private var detail: HistoryItem?
    @State private var confirmDelete = false

    private var allSelected: Bool {
        !items.isEmpty && selected.count == items.count
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 10) {
                header

                if items.isEmpty {
                    emptyState
                } else {
                    toolbar

                    ForEach(items) { item in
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
        .confirmationDialog("删除选中的 \(selected.count) 条记录？",
                            isPresented: $confirmDelete,
                            titleVisibility: .visible) {
            Button("删除", role: .destructive) { deleteSelected() }
            Button("取消", role: .cancel) {}
        } message: {
            Text("只删除本机的解析记录，不会影响已经保存到相册的视频。")
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text("历史记录")
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundStyle(Color.primary)
                Text(items.isEmpty ? "解析过的视频会出现在这里" : "共 \(items.count) 条 · 点一下可预览")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.primary.opacity(0.45))
            }
            Spacer(minLength: 0)

            if !items.isEmpty {
                Button {
                    withAnimation(.easeOut(duration: 0.18)) {
                        editing.toggle()
                        if !editing { selected.removeAll() }
                    }
                } label: {
                    Text(editing ? "完成" : "编辑")
                        .font(.system(size: 13, weight: .semibold))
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
                                selected = Set(items.map { $0.id })
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: allSelected ? "checkmark.circle.fill" : "circle")
                            Text(allSelected ? "取消全选" : "全选")
                        }
                        .font(.system(size: 12.5, weight: .semibold))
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
                        .font(.system(size: 12.5, weight: .semibold))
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

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "clock.arrow.circlepath")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(Color.primary.opacity(0.22))
            Text("还没有解析记录")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(Color.primary.opacity(0.5))
            Text("回主页解析一条视频就会出现在这里")
                .font(.system(size: 11))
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
    }

    private func deleteSelected() {
        let links = Set(items.filter { selected.contains($0.id) }.map { $0.link })
        withAnimation(.easeOut(duration: 0.22)) {
            items = HistoryStore.remove(links: links)
            selected.removeAll()
            if items.isEmpty { editing = false }
        }
        toast.show("已删除 \(links.count) 条记录")
    }
}

struct HistoryTabRow: View {
    let item: HistoryItem
    let editing: Bool
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if editing {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(isSelected ? DSTheme.systemBlue : Color.primary.opacity(0.25))
                        .transition(.scale.combined(with: .opacity))
                }

                CoverImage(urlString: item.cover, aspect: 1)
                    .frame(width: 58, height: 58)
                    .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))

                VStack(alignment: .leading, spacing: 4) {
                    Text(item.title)
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.9))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 6) {
                        Text(item.date.formatted(date: .numeric, time: .shortened))
                            .font(.system(size: 10.5))
                            .foregroundStyle(Color.primary.opacity(0.35))
                        if item.videoURL != nil {
                            Text("可预览")
                                .font(.system(size: 9.5, weight: .semibold))
                                .foregroundStyle(DSTheme.systemBlue)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(DSTheme.systemBlue.opacity(0.12), in: Capsule())
                        }
                    }
                }

                Spacer(minLength: 4)

                if !editing {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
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

// MARK: - 记录详情 / 预览

struct HistoryDetailView: View {
    let item: HistoryItem

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var toast: ToastCenter
    @EnvironmentObject private var download: DownloadHub

    @AppStorage("sourceMode") private var sourceMode = "auto"
    @AppStorage("apiKey") private var apiKey = DouyinAPI.defaultKey
    @AppStorage("apiBase") private var apiBase = DouyinAPI.defaultBase

    @State private var videoURL: String?
    @State private var isLoading = false
    @State private var isSaving = false
    @State private var previewURL: URL?
    @State private var shareURL: URL?

    private var playURL: URL? {
        videoURL.flatMap { URL(string: $0) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        CoverImage(urlString: item.cover, aspect: 16.0 / 10.0)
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
                                            .font(.system(size: 18, weight: .bold))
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
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Color.primary.opacity(0.92))
                                .fixedSize(horizontal: false, vertical: true)

                            HStack(spacing: 8) {
                                Pill(text: item.date.formatted(date: .numeric, time: .shortened),
                                     icon: "calendar")
                                Pill(text: playURL == nil ? "未缓存直链" : "直链就绪",
                                     icon: playURL == nil ? "exclamationmark.circle" : "checkmark.circle")
                            }

                            Text(item.link)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(Color.primary.opacity(0.35))
                                .lineLimit(2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        HStack(spacing: 10) {
                            ActionChip(title: "播放", systemImage: "play.fill", tint: DSTheme.systemBlue) {
                                if let url = playURL {
                                    previewURL = url
                                } else {
                                    resolve()
                                }
                            }
                            ActionChip(title: "保存视频", systemImage: "arrow.down.to.line",
                                       tint: DSTheme.systemBlue, busy: isSaving) {
                                saveVideo()
                            }
                            ActionChip(title: "复制链接", systemImage: "doc.on.doc") {
                                UIPasteboard.general.string = videoURL ?? item.link
                                toast.show("链接已复制")
                            }
                            ActionChip(title: "分享", systemImage: "square.and.arrow.up") {
                                if let url = playURL { shareURL = url } else { toast.show("还没有直链，先解析一次") }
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
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("记录详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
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
        }
        .toastHost()
        .onAppear {
            videoURL = item.videoURL
        }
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
                    if let url = videoURL {
                        toast.show("已拿到直链，可播放或保存")
                    } else {
                        toast.show("这条记录没有可下载的视频")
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
                    toast.show("视频已保存到相册")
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
