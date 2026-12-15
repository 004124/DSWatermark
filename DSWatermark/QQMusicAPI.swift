import Foundation
import AVFoundation
import Combine

// MARK: - 模型

struct QQSong: Identifiable, Hashable {
    let id: String          // songmid
    let name: String
    let artist: String
    let album: String
    let albumMid: String
    let duration: Double    // 秒
    let coverURL: String
}

struct LyricLine: Hashable {
    let time: TimeInterval
    let text: String
}

enum QQMusicError: LocalizedError {
    case notConfigured
    case network(String)
    case server(String)

    var errorDescription: String? {
        switch self {
        case .notConfigured: return "还没有设置 QQ 音乐服务地址，请先在设置 → 音乐服务里填写"
        case .network(let m): return "网络错误：\(m)"
        case .server(let m): return m
        }
    }
}

// MARK: - QQMusicApi 客户端（jsososo/QQMusicApi 部署的服务）

enum QQMusicService {
    static let baseKey = "qqMusicBase"
    static let cookieKey = "qqMusicCookie"

    static var base: String {
        (UserDefaults.standard.string(forKey: baseKey) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static var cookie: String {
        (UserDefaults.standard.string(forKey: cookieKey) ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func clean(_ s: String) -> String {
        s.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func get(_ path: String, query: [String: String]) async throws -> [String: Any] {
        let rawBase = base
        guard !rawBase.isEmpty else { throw QQMusicError.notConfigured }
        let normalized = rawBase.hasPrefix("http://") || rawBase.hasPrefix("https://") ? rawBase : "http://" + rawBase
        guard let baseURL = URL(string: normalized) else { throw QQMusicError.notConfigured }

        var basePath = baseURL.absoluteString
        while basePath.hasSuffix("/") { basePath.removeLast() }
        guard var comps = URLComponents(string: basePath + path) else { throw QQMusicError.notConfigured }
        comps.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        guard let url = comps.url else { throw QQMusicError.notConfigured }

        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue(DouyinAPI.userAgent, forHTTPHeaderField: "User-Agent")
        if !cookie.isEmpty {
            request.setValue(cookie, forHTTPHeaderField: "Cookie")
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw QQMusicError.network(error.localizedDescription)
        }
        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            throw QQMusicError.server("音乐服务返回 HTTP \(http.statusCode)")
        }
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw QQMusicError.server("音乐服务返回的不是 JSON")
        }
        if let result = obj["result"] as? Int, result != 100 {
            throw QQMusicError.server((obj["errMsg"] as? String) ?? "音乐服务返回错误 \(result)")
        }
        return obj
    }

    /// 搜索单曲：/search?key=&pageNo=&pageSize=&t=0
    static func search(key: String, page: Int = 1, size: Int = 30) async throws -> [QQSong] {
        let obj = try await get("/search", query: [
            "key": key,
            "pageNo": "\(page)",
            "pageSize": "\(size)",
            "t": "0"
        ])
        let data = obj["data"] as? [String: Any] ?? [:]
        let list = data["list"] as? [[String: Any]] ?? []
        return list.compactMap { item -> QQSong? in
            guard let mid = (item["songmid"] as? String) ?? (item["mid"] as? String), !mid.isEmpty else { return nil }
            let name = clean((item["songname"] as? String) ?? (item["name"] as? String) ?? "未知歌曲")
            var artist = "未知歌手"
            if let singers = item["singer"] as? [[String: Any]] {
                let names = singers.compactMap { $0["name"] as? String }
                if !names.isEmpty { artist = names.joined(separator: " / ") }
            }
            let album = clean((item["albumname"] as? String) ?? "")
            let albumMid = (item["albummid"] as? String) ?? ""
            let duration = (item["interval"] as? NSNumber)?.doubleValue ?? 0
            let cover = albumMid.isEmpty ? "" : "https://y.gtimg.cn/music/photo_new/T002R300x300M000\(albumMid).jpg"
            return QQSong(id: mid, name: name, artist: artist, album: album, albumMid: albumMid, duration: duration, coverURL: cover)
        }
    }

    /// 热搜词：/search/hot
    static func hotKeywords() async throws -> [String] {
        let obj = try await get("/search/hot", query: [:])
        let data = obj["data"]
        var result: [String] = []
        if let arr = data as? [[String: Any]] {
            result = arr.compactMap { ($0["k"] as? String) ?? ($0["keyword"] as? String) }
        } else if let dict = data as? [String: Any] {
            if let arr = dict["hotkey"] as? [[String: Any]] {
                result = arr.compactMap { ($0["k"] as? String) ?? ($0["keyword"] as? String) }
            }
        }
        return Array(result.prefix(12))
    }

    /// 获取播放直链：/song/url?id=<songmid>&type=320 → data 为 URL 字符串
    static func streamURL(songmid: String) async throws -> String {
        var lastError: Error = QQMusicError.server("无法获取播放链接")
        for quality in ["320", "128"] {
            do {
                let obj = try await get("/song/url", query: ["id": songmid, "type": quality])
                if let urlString = obj["data"] as? String, urlString.lowercased().hasPrefix("http") {
                    return securedURLString(urlString)
                }
                if let dict = obj["data"] as? [String: Any],
                   let urlString = dict["url"] as? String, urlString.lowercased().hasPrefix("http") {
                    return securedURLString(urlString)
                }
            } catch {
                lastError = error
            }
        }
        throw lastError
    }

    /// 歌词：/lyric?songmid= → data.lyric / data.trans 为 LRC 文本
    static func lyric(songmid: String) async throws -> (lines: [LyricLine], trans: [LyricLine]) {
        let obj = try await get("/lyric", query: ["songmid": songmid])
        let data = obj["data"] as? [String: Any] ?? [:]
        let lyricText = (data["lyric"] as? String) ?? ""
        let transText = (data["trans"] as? String) ?? ""
        return (parseLRC(lyricText), parseLRC(transText))
    }

    /// 解析 LRC（支持一行多个时间标签）
    static func parseLRC(_ raw: String) -> [LyricLine] {
        guard !raw.isEmpty else { return [] }
        let pattern = #"\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        var lines: [LyricLine] = []

        for rawLine in raw.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty else { continue }
            let ns = line as NSString
            let matches = regex.matches(in: line, range: NSRange(location: 0, length: ns.length))
            guard !matches.isEmpty else { continue }

            // 去掉所有时间标签，剩下的是歌词文本
            let text = regex.stringByReplacingMatches(in: line, range: NSRange(location: 0, length: ns.length), withTemplate: "")
                .trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty else { continue }
            if text.hasPrefix("作词") || text.hasPrefix("作曲") || text.hasPrefix("编曲") { continue }

            for m in matches {
                guard let minRange = Range(m.range(at: 1), in: line),
                      let secRange = Range(m.range(at: 2), in: line),
                      let minutes = Double(line[minRange]),
                      let seconds = Double(line[secRange]) else { continue }
                var fraction = 0.0
                if m.range(at: 3).location != NSNotFound, let frRange = Range(m.range(at: 3), in: line) {
                    let fracString = String(line[frRange])
                    if let value = Double(fracString) {
                        fraction = fracString.count == 3 ? value / 1000.0 : value / 100.0
                    }
                }
                lines.append(LyricLine(time: minutes * 60 + seconds + fraction, text: text))
            }
        }
        return lines.sorted { $0.time < $1.time }
    }
}

// MARK: - 播放引擎（全 App 共享，支撑 mini 播放条与 Now Playing 页面）

final class MusicPlayerEngine: ObservableObject {
    @Published var playlist: [QQSong] = []
    @Published var currentIndex: Int = 0
    @Published var isPlaying = false
    @Published var isLoadingURL = false
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
    @Published var lyrics: [LyricLine] = []
    @Published var translated: [LyricLine] = []
    @Published var lyricsLoading = false
    @Published var toastMessage: String?
    @Published var repeatMode = 0      // 0 列表循环, 1 单曲循环, 2 随机
    @Published var showNowPlaying = false

    private var player: AVPlayer?
    private var timer: Timer?
    private var loadGeneration = 0

    var current: QQSong? {
        playlist.indices.contains(currentIndex) ? playlist[currentIndex] : nil
    }

    var activeLyricIndex: Int {
        guard !lyrics.isEmpty else { return -1 }
        var active = -1
        for (i, line) in lyrics.enumerated() {
            if line.time <= currentTime + 0.15 { active = i } else { break }
        }
        return active
    }

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    deinit {
        timer?.invalidate()
    }

    // MARK: 控制

    func play(song: QQSong, in list: [QQSong]) {
        playlist = list
        currentIndex = list.firstIndex(of: song) ?? 0
        loadCurrent(autoplay: true)
    }

    func toggle() {
        guard let player else { return }
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            if currentTime >= duration - 0.3 && duration > 0 {
                player.seek(to: .zero)
                currentTime = 0
            }
            player.play()
            isPlaying = true
        }
    }

    func next(fromEnd: Bool = false) {
        guard !playlist.isEmpty else { return }
        if fromEnd && repeatMode == 1 {
            seek(to: 0)
            player?.play()
            isPlaying = true
            return
        }
        var nextIndex: Int
        if repeatMode == 2 {
            var candidate = Int.random(in: 0..<playlist.count)
            if playlist.count > 1 {
                while candidate == currentIndex { candidate = Int.random(in: 0..<playlist.count) }
            }
            nextIndex = candidate
        } else {
            nextIndex = currentIndex + 1
            if nextIndex >= playlist.count {
                if fromEnd && repeatMode == 0 && playlist.count == 1 { nextIndex = 0 }
                else if nextIndex >= playlist.count { nextIndex = 0 }
            }
        }
        currentIndex = nextIndex
        loadCurrent(autoplay: true)
    }

    func previous() {
        guard !playlist.isEmpty else { return }
        if currentTime > 3 {
            seek(to: 0)
            return
        }
        currentIndex = (currentIndex - 1 + playlist.count) % playlist.count
        loadCurrent(autoplay: true)
    }

    func play(at index: Int) {
        guard playlist.indices.contains(index) else { return }
        currentIndex = index
        loadCurrent(autoplay: true)
    }

    func seek(to value: Double) {
        let clamped = min(max(value, 0), max(duration, 0))
        player?.seek(to: CMTime(seconds: clamped, preferredTimescale: 600))
        currentTime = clamped
    }

    func cycleRepeat() {
        repeatMode = (repeatMode + 1) % 3
    }

    // MARK: 加载

    private func loadCurrent(autoplay: Bool) {
        guard let song = current else { return }
        loadGeneration += 1
        let generation = loadGeneration

        player?.pause()
        player = nil
        isPlaying = false
        currentTime = 0
        duration = song.duration
        lyrics = []
        translated = []
        isLoadingURL = true
        lyricsLoading = true

        // 歌词（与直链并行）
        Task { [weak self] in
            let result = try? await QQMusicService.lyric(songmid: song.id)
            await MainActor.run {
                guard let self, self.loadGeneration == generation else { return }
                self.lyrics = result?.lines ?? []
                self.translated = result?.trans ?? []
                self.lyricsLoading = false
            }
        }

        Task { [weak self] in
            do {
                let urlString = try await QQMusicService.streamURL(songmid: song.id)
                guard !urlString.isEmpty, let url = URL(string: urlString) else {
                    throw QQMusicError.server("播放地址为空，可能需要在服务端配置 QQ 音乐 Cookie")
                }
                await MainActor.run {
                    guard let self, self.loadGeneration == generation else { return }
                    let item = AVPlayerItem(url: url)
                    let newPlayer = AVPlayer(playerItem: item)
                    self.player = newPlayer
                    self.isLoadingURL = false
                    self.registerEndObserver()
                    if autoplay {
                        newPlayer.play()
                        self.isPlaying = true
                    }
                }
            } catch {
                await MainActor.run {
                    guard let self, self.loadGeneration == generation else { return }
                    self.isLoadingURL = false
                    self.lyricsLoading = false
                    self.toastMessage = error.localizedDescription
                }
            }
        }
    }

    private var endObserver: NSObjectProtocol?

    private func registerEndObserver() {
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
        guard let item = player?.currentItem else { return }
        endObserver = NotificationCenter.default.addObserver(forName: .AVPlayerItemDidPlayToEndTime,
                                                             object: item,
                                                             queue: .main) { [weak self] _ in
            self?.next(fromEnd: true)
        }
    }

    private func tick() {
        guard let player else { return }
        let time = CMTimeGetSeconds(player.currentTime())
        if time.isFinite && time >= 0 {
            currentTime = time
        }
        if let itemDuration = player.currentItem?.duration {
            let seconds = CMTimeGetSeconds(itemDuration)
            if seconds.isFinite && seconds > 0 && abs(seconds - duration) > 1 {
                duration = seconds
            }
        }
    }
}
