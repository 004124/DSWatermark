import SwiftUI
import Foundation

enum HomePlatform: String, CaseIterable, Identifiable {
    case douyin
    case channels
    case qishui
    case netease

    var id: String { rawValue }

    var title: String {
        switch self {
        case .douyin: return "抖音"
        case .channels: return "视频号"
        case .qishui: return "汽水"
        case .netease: return "网易云"
        }
    }

    var queryKey: String {
        switch self {
        case .douyin: return "dy"
        case .channels: return "sph"
        case .qishui: return "qs"
        case .netease: return "wy"
        }
    }

    var icon: String {
        switch self {
        case .douyin: return "play.rectangle.fill"
        case .channels: return "video.badge.waveform"
        case .qishui: return "music.note"
        case .netease: return "music.note.list"
        }
    }

    var color: Color {
        switch self {
        case .douyin: return Color(red: 0.10, green: 0.47, blue: 0.95)
        case .channels: return Color(red: 0.13, green: 0.72, blue: 0.45)
        case .qishui: return Color(red: 0.92, green: 0.32, blue: 0.50)
        case .netease: return Color(red: 0.85, green: 0.19, blue: 0.19)
        }
    }

    var placeholder: String {
        switch self {
        case .douyin: return "https://v.douyin.com/… 或整段分享文案"
        case .channels: return "视频号分享链接"
        case .qishui: return "汽水音乐分享链接"
        case .netease: return "https://music.163.com/song?id=… 或分享文案"
        }
    }
}

enum AnyMediaAPI {
    static let base = "https://pan.hlywlkjj.cn/sph/index.php"

    static func parse(platform: HomePlatform, text: String) async throws -> ParseResult {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { throw ParseError.emptyLink }
        let link = DouyinAPI.extractLink(from: input) ?? input

        guard var comps = URLComponents(string: base) else { throw ParseError.badLink }
        comps.queryItems = [URLQueryItem(name: platform.queryKey, value: link)]
        guard let url = comps.url else { throw ParseError.badLink }

        var request = URLRequest(url: url)
        request.timeoutInterval = 25
        request.setValue(DouyinAPI.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        var diag = ParseDiagnostics()
        diag.requestURL = url.absoluteString
        diag.note = "线路: " + platform.title

        var data: Data?
        var response: URLResponse?
        var lastError: Error?
        for attempt in 0..<2 {
            do {
                let (d, r) = try await URLSession.shared.data(for: request)
                data = d
                response = r
                lastError = nil
                break
            } catch {
                lastError = error
                if attempt == 0 { try? await Task.sleep(nanoseconds: 600_000_000) }
            }
        }
        if let lastError {
            ParseLog.last = diag
            throw ParseError.network(lastError.localizedDescription)
        }
        guard let data, let response else {
            ParseLog.last = diag
            throw ParseError.network("没有响应")
        }
        if let http = response as? HTTPURLResponse { diag.httpStatus = http.statusCode }
        diag.rawResponse = String(data: data, encoding: .utf8) ?? "<\(data.count) 字节>"

        guard let root = (try? JSONSerialization.jsonObject(with: data)) else {
            ParseLog.last = diag
            throw ParseError.server("返回的不是 JSON（HTTP \(diag.httpStatus)）")
        }

        if let dict = root as? [String: Any] {
            if let ok = dict["ok"] as? Bool, ok == false {
                ParseLog.last = diag
                let msg = (dict["msg"] as? String) ?? (dict["error"] as? String) ?? "解析失败"
                throw ParseError.server(msg)
            }
            if let code = dict["code"] as? Int, code != 200 {
                ParseLog.last = diag
                throw ParseError.server((dict["msg"] as? String) ?? "解析失败（code \(code)）")
            }
        }

        // 元信息
        let title = findString(root, keys: ["歌曲名", "title", "歌名", "标题", "desc", "description"]) ?? platform.title + "内容"
        let author = findString(root, keys: ["歌手", "author", "nickname", "作者", "singer"])
        let cover = findString(root, keys: ["封面", "cover", "封面图", "pic", "image", "thumbnail"])
        let vid = findString(root, keys: ["歌曲ID", "aweme_id", "vid", "id"])

        // 媒体地址
        var media: [String] = []
        var seen = Set<String>()
        collectMedia(root, key: "", into: &media, seen: &seen)

        if media.isEmpty {
            ParseLog.last = diag
            throw ParseError.noVideo
        }

        let videos = media.enumerated().map { index, urlString in
            VideoItem(url: urlString,
                      quality: mediaLabel(urlString, index: index),
                      size: nil)
        }

        var fullTitle = title
        if let author, !author.isEmpty, !title.contains(author) {
            fullTitle = "\(title) - \(author)"
        }

        diag.note = "线路: \(platform.title) · \(videos.count) 条地址"
        ParseLog.last = diag
        return ParseResult(title: fullTitle,
                           cover: cover,
                           videos: videos,
                           images: [],
                           vid: vid,
                           source: platform.title)
    }

    private static func collectMedia(_ any: Any, key: String, into acc: inout [String], seen: inout Set<String>) {
        if let dict = any as? [String: Any] {
            for (k, value) in dict {
                collectMedia(value, key: k, into: &acc, seen: &seen)
            }
        } else if let arr = any as? [Any] {
            for item in arr { collectMedia(item, key: key, into: &acc, seen: &seen) }
        } else if let s = any as? String {
            guard s.lowercased().hasPrefix("http") else { return }
            let l = s.lowercased()
            let lk = key.lowercased()
            let looksMedia = l.contains(".mp4") || l.contains(".m3u8") || l.contains(".mp3")
                || l.contains(".m4a") || l.contains(".aac") || l.contains(".flac") || l.contains(".wav")
                || l.contains(".flv") || l.contains("video_id") || l.contains("/video/")
            let keySuggests = lk.contains("直链") || lk.contains("播放") || lk.contains("url")
                || lk.contains("video") || lk.contains("audio") || lk.contains("music") || lk.contains("stream")
            guard looksMedia || keySuggests else { return }
            if l.hasSuffix(".jpg") || l.hasSuffix(".jpeg") || l.hasSuffix(".png") || l.hasSuffix(".webp") { return }
            if !seen.contains(s) {
                seen.insert(s)
                acc.append(s)
            }
        }
    }

    private static func mediaLabel(_ url: String, index: Int) -> String {
        let l = url.lowercased()
        if l.contains(".mp3") || l.contains(".m4a") || l.contains(".aac") || l.contains(".flac") || l.contains(".wav") {
            return index == 0 ? "播放直链" : "备用音源"
        }
        if l.contains(".m3u8") { return "HLS" }
        if l.contains(".flv") { return "FLV" }
        return index == 0 ? "播放直链" : "线路 \(index + 1)"
    }

    private static func findString(_ any: Any, keys: [String]) -> String? {
        if let dict = any as? [String: Any] {
            for key in keys {
                if let s = dict[key] as? String, !s.isEmpty, !s.lowercased().hasPrefix("http") {
                    return s
                }
                if let s = dict[key] as? String, !s.isEmpty, key.contains("封面") || key.lowercased().contains("cover") || key.lowercased().contains("pic") {
                    return s
                }
            }
            for (_, value) in dict {
                if let found = findString(value, keys: keys) { return found }
            }
        }
        return nil
    }
}
