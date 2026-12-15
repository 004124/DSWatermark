import SwiftUI
import UIKit
import AVKit

// MARK: - 音乐 Tab（搜索 / 热词 / 结果列表）

struct MusicTabView: View {
    @EnvironmentObject private var player: MusicPlayerEngine
    @AppStorage(QQMusicService.baseKey) private var base = ""
    @State private var query = ""
    @State private var results: [QQSong] = []
    @State private var total = 0
    @State private var page = 1
    @State private var hot: [String] = []
    @State private var loading = false
    @State private var loadingMore = false
    @State private var errorText: String?
    @State private var showServiceSettings = false
    @State private var draftBase = ""

    private let pageSize = 30

    var body: some View {
        ScrollView(showsIndicators: false) {
            LazyVStack(spacing: 12) {
                header

                if base.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    setupCard
                } else {
                    searchBar

                    if let errorText {
                        errorCard(errorText)
                    }

                    if results.isEmpty && !loading {
                        hotSection
                    } else if loading && results.isEmpty {
                        loadingView
                    } else {
                        resultsList
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 150)
        }
        .task { await loadHotIfNeeded() }
        .onChange(of: base) { _ in
            Task { await loadHotIfNeeded() }
        }
        .sheet(isPresented: $showServiceSettings) {
            MusicServiceSettingsView()
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("音乐")
                    .font(AppFont.s(size: 26, weight: .heavy))
                    .foregroundStyle(Color.primary)
                Text(base.isEmpty ? "配置 QQ 音乐服务后即可搜索播放" : "在线搜索 · 免费听歌 · 同步歌词")
                    .font(AppFont.s(size: 12))
                    .foregroundStyle(Color.primary.opacity(0.45))
            }
            Spacer(minLength: 0)
            Button {
                showServiceSettings = true
            } label: {
                Image(systemName: "server.rack")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(DSTheme.systemBlue)
                    .frame(width: 36, height: 36)
                    .background(DSTheme.systemBlue.opacity(0.12), in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 4)
    }

    private var setupCard: some View {
        GlassCard(padding: 16, corner: 20, style: .solid, shadow: false) {
            VStack(alignment: .leading, spacing: 12) {
                Label("连接 QQ 音乐服务", systemImage: "server.rack")
                    .font(AppFont.s(size: 15, weight: .semibold))
                    .foregroundStyle(DSTheme.systemBlue)

                Text("本功能使用开源的 QQMusicApi（jsososo/QQMusicApi）服务：在服务器上部署后，把服务地址填在下面，并可在设置里为服务配置 QQ 音乐 Cookie 以获得完整播放权限。")
                    .font(AppFont.s(size: 12))
                    .foregroundStyle(Color.primary.opacity(0.6))
                    .fixedSize(horizontal: false, vertical: true)

                TextField("http://你的服务器IP:3300", text: $draftBase)
                    .font(AppFont.s(size: 14, design: .monospaced))
                    .foregroundStyle(Color.primary)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .padding(12)
                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                GradientButton(title: "保存并连接",
                               systemImage: "checkmark.circle.fill",
                               enabled: !draftBase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                    let value = draftBase.trimmingCharacters(in: .whitespacesAndNewlines)
                    base = value
                    draftBase = ""
                }
            }
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(DSTheme.systemBlue)
            TextField("搜索歌曲 / 歌手 / 专辑", text: $query)
                .font(AppFont.s(size: 14))
                .foregroundStyle(Color.primary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .onSubmit { search() }
            if !query.isEmpty {
                Button {
                    query = ""
                    results = []
                    errorText = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Color.primary.opacity(0.3))
                }
                .buttonStyle(.plain)
            }
            Button {
                search()
            } label: {
                Text("搜索")
                    .font(AppFont.s(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(DSTheme.systemBlue, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
        }
    }
    private func errorCard(_ text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Color(red: 0.95, green: 0.55, blue: 0.15))
            Text(text)
                .font(AppFont.s(size: 12.5))
                .foregroundStyle(Color.primary.opacity(0.75))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if !query.isEmpty {
                Button("重试") { search() }
                    .font(AppFont.s(size: 12, weight: .semibold))
                    .foregroundStyle(DSTheme.systemBlue)
                    .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var loadingView: some View {
        VStack(spacing: 10) {
            ProgressView()
            Text("正在搜索…")
                .font(AppFont.s(size: 12))
                .foregroundStyle(Color.primary.opacity(0.45))
        }
        .padding(.top, 60)
    }

    private var hotSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("热门搜索", systemImage: "flame.fill")
                .font(AppFont.s(size: 12.5, weight: .semibold))
                .foregroundStyle(Color(red: 0.95, green: 0.45, blue: 0.20))
                .frame(maxWidth: .infinity, alignment: .leading)

            if hot.isEmpty {
                Text("输入歌名或歌手开始搜索")
                    .font(AppFont.s(size: 12))
                    .foregroundStyle(Color.primary.opacity(0.4))
                    .padding(.top, 4)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 105), spacing: 8)], alignment: .leading, spacing: 8) {
                    ForEach(Array(hot.enumerated()), id: \.offset) { index, word in
                        Button {
                            query = word
                            search()
                        } label: {
                            HStack(spacing: 6) {
                                Text("\(index + 1)")
                                    .font(AppFont.s(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(index < 3 ? Color(red: 0.95, green: 0.45, blue: 0.20) : Color.primary.opacity(0.4))
                                Text(word)
                                    .font(AppFont.s(size: 12.5))
                                    .foregroundStyle(Color.primary.opacity(0.82))
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(.top, 4)
    }

    private var resultsList: some View {
        VStack(spacing: 8) {
            if !results.isEmpty {
                HStack {
                    Label("\(total) 首结果", systemImage: "music.note.list")
                        .font(AppFont.s(size: 11.5, weight: .semibold))
                        .foregroundStyle(Color.primary.opacity(0.45))
                    Spacer()
                    if loadingMore { ProgressView().scaleEffect(0.8) }
                }
                .padding(.top, 2)
            }

            ForEach(Array(results.enumerated()), id: \.element.id) { index, song in
                songRow(song, index: index)
            }

            if results.count < total {
                Button {
                    loadMore()
                } label: {
                    Text(loadingMore ? "加载中…" : "加载更多")
                        .font(AppFont.s(size: 13, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(DSTheme.systemBlue.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(loadingMore)
                .padding(.top, 2)
            }
        }
    }

    private func songRow(_ song: QQSong, index: Int) -> some View {
        let isCurrent = player.current?.id == song.id
        return Button {
            player.play(song: song, in: results)
            player.showNowPlaying = true
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.primary.opacity(0.06))
                    if isCurrent {
                        Image(systemName: player.isPlaying ? "waveform" : "pause.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(DSTheme.systemBlue)
                    } else {
                        Text("\(index + 1)")
                            .font(AppFont.s(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color.primary.opacity(0.4))
                    }
                }
                .frame(width: 48, height: 48)

                CoverImage(urlString: song.coverURL, aspect: 1, corner: 11)
                    .frame(width: 52, height: 52)

                VStack(alignment: .leading, spacing: 3) {
                    Text(song.name)
                        .font(AppFont.s(size: 14, weight: isCurrent ? .semibold : .medium))
                        .foregroundStyle(isCurrent ? DSTheme.systemBlue : Color.primary.opacity(0.92))
                        .lineLimit(1)
                    Text(song.album.isEmpty ? song.artist : "\(song.artist) · \(song.album)")
                        .font(AppFont.s(size: 11.5))
                        .foregroundStyle(Color.primary.opacity(0.45))
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                if song.duration > 0 {
                    Text(formatDuration(song.duration))
                        .font(AppFont.s(size: 11, design: .monospaced))
                        .foregroundStyle(Color.primary.opacity(0.35))
                }
            }
            .padding(8)
            .background(Color.primary.opacity(isCurrent ? 0.085 : 0.045),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(isCurrent ? DSTheme.systemBlue.opacity(0.4) : Color.primary.opacity(0.05),
                                  lineWidth: 1)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func formatDuration(_ seconds: Double) -> String {
        let s = Int(seconds)
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    // MARK: 数据加载

    private func loadHotIfNeeded() async {
        guard !base.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, hot.isEmpty else { return }
        if let words = try? await QQMusicService.hotKeywords(), !words.isEmpty {
            await MainActor.run { hot = words }
        }
    }

    private func search() {
        let key = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return }
        hideKeyboard()
        loading = true
        errorText = nil
        page = 1
        Task {
            do {
                let list = try await QQMusicService.search(key: key, page: 1, size: pageSize)
                await MainActor.run {
                    results = list
                    total = list.count
                    loading = false
                }
            } catch {
                await MainActor.run {
                    results = []
                    loading = false
                    errorText = error.localizedDescription
                }
            }
        }
    }

    private func loadMore() {
        guard !loadingMore else { return }
        let key = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return }
        loadingMore = true
        let nextPage = page + 1
        Task {
            do {
                let list = try await QQMusicService.search(key: key, page: nextPage, size: pageSize)
                await MainActor.run {
                    let existing = Set(results.map { $0.id })
                    results.append(contentsOf: list.filter { !existing.contains($0.id) })
                    page = nextPage
                    total = max(total, results.count)
                    loadingMore = false
                }
            } catch {
                await MainActor.run { loadingMore = false }
            }
        }
    }

    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

// MARK: - 底部迷你播放条

struct MiniPlayerBar: View {
    @EnvironmentObject private var player: MusicPlayerEngine

    var body: some View {
        if let song = player.current {
            HStack(spacing: 10) {
                CoverImage(urlString: song.coverURL, aspect: 1, corner: 8)
                    .frame(width: 42, height: 42)

                VStack(alignment: .leading, spacing: 1) {
                    Text(song.name)
                        .font(AppFont.s(size: 13, weight: .semibold))
                        .foregroundStyle(Color.primary)
                        .lineLimit(1)
                    Text(song.artist)
                        .font(AppFont.s(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.55))
                        .lineLimit(1)
                }

                Spacer(minLength: 4)

                Button {
                    player.toggle()
                } label: {
                    Group {
                        if player.isLoadingURL {
                            ProgressView().scaleEffect(0.75)
                        } else {
                            Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(Color.primary)
                        }
                    }
                    .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)

                Button {
                    player.next()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.primary)
                        .frame(width: 34, height: 34)
                }
                .buttonStyle(.plain)
            }
            .padding(.leading, 8)
            .padding(.trailing, 10)
            .padding(.vertical, 6)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay {
                Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 1)
            }
            .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 6)
            .padding(.horizontal, 18)
            .contentShape(Capsule())
            .onTapGesture {
                player.showNowPlaying = true
            }
        }
    }
}

// MARK: - 音乐服务设置

struct MusicServiceSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var base: String = QQMusicService.base
    @State private var cookie: String = QQMusicService.cookie

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("服务地址", systemImage: "server.rack")
                                .font(AppFont.s(size: 13, weight: .semibold))
                                .foregroundStyle(DSTheme.systemBlue)
                            TextField("http://你的服务器IP:3300", text: $base)
                                .font(AppFont.s(size: 14, design: .monospaced))
                                .foregroundStyle(Color.primary)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .keyboardType(.URL)
                                .padding(12)
                                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Label("QQ 音乐 Cookie（可选）", systemImage: "key.fill")
                                .font(AppFont.s(size: 13, weight: .semibold))
                                .foregroundStyle(DSTheme.systemBlue)
                            TextField("uin=...; qqmusic_key=...; qm_keyst=...", text: $cookie)
                                .font(AppFont.s(size: 13, design: .monospaced))
                                .foregroundStyle(Color.primary)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                                .padding(12)
                                .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            Text("在 y.qq.com 登录后从浏览器 Cookie 复制 uin、qqmusic_key、qm_keyst 三项，用分号连接。不填时使用服务端保存的 Cookie；都没有时部分歌曲拿不到播放链接。")
                                .font(AppFont.s(size: 11))
                                .foregroundStyle(Color.primary.opacity(0.45))
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Text("本项目使用开源的 QQMusicApi（github.com/jsososo/QQMusicApi），需要自行部署 Node 服务。")
                            .font(AppFont.s(size: 11))
                            .foregroundStyle(Color.primary.opacity(0.4))
                            .fixedSize(horizontal: false, vertical: true)

                        GradientButton(title: "保存设置", systemImage: "checkmark.circle.fill") {
                            UserDefaults.standard.set(base.trimmingCharacters(in: .whitespacesAndNewlines), forKey: QQMusicService.baseKey)
                            UserDefaults.standard.set(cookie.trimmingCharacters(in: .whitespacesAndNewlines), forKey: QQMusicService.cookieKey)
                            dismiss()
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 18)
                }
            }
            .navigationTitle("音乐服务")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                        .font(AppFont.s(size: 15, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)
                }
            }
        }
    }
}

// MARK: - Now Playing（Apple Music 风格）

struct NowPlayingView: View {
    @EnvironmentObject private var player: MusicPlayerEngine
    @Environment(\.dismiss) private var dismiss

    @State private var coverImage: UIImage?
    @State private var showQueue = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // 模糊封面壁纸
            GeometryReader { geo in
                if let coverImage {
                    Image(uiImage: coverImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                        .blur(radius: 48)
                        .overlay(Color.black.opacity(0.42))
                } else {
                    AppBackground()
                }
            }
            .ignoresSafeArea()

            VStack(spacing: 0) {
                topBar

                Spacer(minLength: 4)

                // 封面
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.10))
                    if let coverImage {
                        Image(uiImage: coverImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 268, height: 268)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    } else {
                        Image(systemName: "music.note")
                            .font(.system(size: 68, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.75))
                    }
                    if player.isLoadingURL {
                        Color.black.opacity(0.35)
                            .frame(width: 268, height: 268)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        ProgressView().tint(.white)
                    }
                }
                .frame(width: 268, height: 268)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: Color.black.opacity(0.55), radius: 30, x: 0, y: 16)
                .scaleEffect(player.isPlaying ? 1.0 : 0.95)
                .animation(.spring(response: 0.45, dampingFraction: 0.8), value: player.isPlaying)

                VStack(spacing: 4) {
                    Text(player.current?.name ?? "未在播放")
                        .font(AppFont.s(size: 20, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Text(player.current?.artist ?? "")
                        .font(AppFont.s(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.65))
                        .lineLimit(1)
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)

                Spacer(minLength: 8)

                if showQueue {
                    queueArea
                } else {
                    lyricsArea
                }

                // 进度条（Apple Music 风格）
                VStack(spacing: 2) {
                    MusicProgressBar(value: player.currentTime, total: max(player.duration, 0.01)) { target in
                        player.seek(to: target)
                    }
                    HStack {
                        Text(formatTime(player.currentTime))
                        Spacer()
                        Text(formatTime(player.duration))
                    }
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.55))
                }
                .padding(.horizontal, 26)
                .padding(.top, 6)

                // 控制区
                HStack(spacing: 38) {
                    Button {
                        player.cycleRepeat()
                    } label: {
                        Image(systemName: repeatIcon)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(player.repeatMode == 0 ? .white.opacity(0.55) : DSTheme.systemBlue)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)

                    Button {
                        player.previous()
                    } label: {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 50, height: 50)
                    }
                    .buttonStyle(.plain)

                    Button {
                        player.toggle()
                    } label: {
                        Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 80))
                            .foregroundStyle(.white)
                            .shadow(color: Color.black.opacity(0.35), radius: 14, x: 0, y: 7)
                    }
                    .buttonStyle(.plain)

                    Button {
                        player.next()
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 50, height: 50)
                    }
                    .buttonStyle(.plain)

                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { showQueue.toggle() }
                    } label: {
                        Image(systemName: showQueue ? "quote.bubble.fill" : "list.bullet")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(showQueue ? DSTheme.systemBlue : .white.opacity(0.55))
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 10)

                Spacer(minLength: 16)
            }
        }
        .onAppear { loadCover() }
        .onChange(of: player.current?.id) { _ in loadCover() }
        .overlay(alignment: .top) {
            if let message = player.toastMessage {
                Text(message)
                    .font(AppFont.s(size: 12.5, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.black.opacity(0.75), in: Capsule())
                    .padding(.top, 8)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                            if player.toastMessage == message { player.toastMessage = nil }
                        }
                    }
            }
        }
    }

    private var repeatIcon: String {
        switch player.repeatMode {
        case 1: return "repeat.1"
        case 2: return "shuffle"
        default: return "repeat"
        }
    }

    private var topBar: some View {
        ZStack {
            Text("正在播放")
                .font(AppFont.s(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { showQueue.toggle() }
                } label: {
                    Image(systemName: showQueue ? "quote.bubble" : "list.bullet")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 6)
    }

    private var lyricsArea: some View {
        Group {
            if player.lyricsLoading {
                ProgressView().tint(.white).frame(height: 190)
            } else if player.lyrics.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "quote.bubble")
                        .font(.system(size: 26, weight: .light))
                        .foregroundStyle(.white.opacity(0.35))
                    Text("暂无歌词")
                        .font(AppFont.s(size: 13))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .frame(height: 190)
            } else {
                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 16) {
                            ForEach(Array(player.lyrics.enumerated()), id: \.offset) { index, line in
                                let active = index == player.activeLyricIndex
                                VStack(spacing: 3) {
                                    Text(line.text)
                                        .font(AppFont.s(size: active ? 19 : 15, weight: active ? .bold : .regular))
                                        .foregroundStyle(.white.opacity(active ? 1.0 : 0.42))
                                        .multilineTextAlignment(.center)
                                        .frame(maxWidth: .infinity)
                                    if let trans = translation(for: line) {
                                        Text(trans)
                                            .font(AppFont.s(size: 12.5))
                                            .foregroundStyle(.white.opacity(active ? 0.75 : 0.28))
                                            .multilineTextAlignment(.center)
                                            .frame(maxWidth: .infinity)
                                    }
                                }
                                .id(index)
                                .onTapGesture {
                                    player.seek(to: line.time)
                                }
                            }
                        }
                        .padding(.vertical, 26)
                        .padding(.horizontal, 22)
                    }
                    .frame(height: 190)
                    .mask(
                        LinearGradient(stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .black, location: 0.16),
                            .init(color: .black, location: 0.84),
                            .init(color: .clear, location: 1)
                        ], startPoint: .top, endPoint: .bottom)
                    )
                    .onChange(of: player.activeLyricIndex) { index in
                        guard index >= 0, index < player.lyrics.count else { return }
                        withAnimation(.easeInOut(duration: 0.35)) {
                            proxy.scrollTo(index, anchor: .center)
                        }
                    }
                    .onAppear {
                        if player.activeLyricIndex >= 0 {
                            proxy.scrollTo(player.activeLyricIndex, anchor: .center)
                        }
                    }
                }
            }
        }
    }

    private func translation(for line: LyricLine) -> String? {
        guard !player.translated.isEmpty else { return nil }
        return player.translated.first(where: { abs($0.time - line.time) < 0.25 })?.text
    }

    private var queueArea: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 2) {
                    ForEach(Array(player.playlist.enumerated()), id: \.element.id) { index, song in
                        let isCurrent = index == player.currentIndex
                        Button {
                            player.play(at: index)
                        } label: {
                            HStack(spacing: 10) {
                                CoverImage(urlString: song.coverURL, aspect: 1, corner: 7)
                                    .frame(width: 40, height: 40)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(song.name)
                                        .font(AppFont.s(size: 13.5, weight: isCurrent ? .semibold : .regular))
                                        .foregroundStyle(isCurrent ? DSTheme.systemBlue : .white.opacity(0.9))
                                        .lineLimit(1)
                                    Text(song.artist)
                                        .font(AppFont.s(size: 11))
                                        .foregroundStyle(.white.opacity(0.5))
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 0)
                                if isCurrent {
                                    Image(systemName: player.isPlaying ? "waveform" : "pause.fill")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(DSTheme.systemBlue)
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(isCurrent ? Color.white.opacity(0.10) : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .id(index)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
            }
            .frame(height: 190)
            .onAppear {
                proxy.scrollTo(player.currentIndex, anchor: .center)
            }
        }
    }

    private func loadCover() {
        guard let url = player.current?.coverURL, !url.isEmpty else {
            coverImage = nil
            return
        }
        Task {
            let image = await QRImageLoader.load(url, maxPixel: 900)
            await MainActor.run { coverImage = image }
        }
    }

    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
