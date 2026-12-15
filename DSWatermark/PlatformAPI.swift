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
        case .douyin: return L("抖音")
        case .channels: return L("视频号解析")
        case .qishui: return L("汽水音乐解析")
        case .netease: return L("网易云音乐解析")
        }
    }

    var shortTitle: String {
        switch self {
        case .douyin: return L("抖音")
        case .channels: return L("视频号")
        case .qishui: return L("汽水")
        case .netease: return L("网易云")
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

    var desc: String {
        switch self {
        case .douyin: return L("抖音无水印解析")
        case .channels: return L("视频号分享链接解析")
        case .qishui: return L("汽水音乐分享链接")
        case .netease: return L("歌曲链接 / 分享文案")
        }
    }

    var placeholder: String {
        switch self {
        case .douyin: return "https://v.douyin.com/…"
        case .channels: return L("粘贴视频号分享链接或文案")
        case .qishui: return L("粘贴汽水音乐分享链接")
        case .netease: return L("粘贴网易云歌曲链接或分享文案")
        }
    }

    var isMusic: Bool {
        self == .qishui || self == .netease
    }
}

enum AnyMediaAPI {
    static let base = "https://pan.hlywlkjj.cn/sph/index.php"

    /// 历史记录里用：链接去掉多余片段，保证同一首歌只留一条
    static func canonicalLink(_ link: String, platform: HomePlatform) -> String {
        let trimmed = link.trimmingCharacters(in: .whitespacesAndNewlines)
        if platform == .netease, let range = trimmed.range(of: "id=") {
            let digits = trimmed[range.upperBound...].prefix { $0.isNumber }
            if !digits.isEmpty { return "https://music.163.com/song?id=\(digits)" }
        }
        return trimmed
    }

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
        diag.note = "线路: " + platform.shortTitle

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

        guard let root = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else {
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

        // 文本类字段（视频号接口用维吾尔语键名：quxanqa=文案；其余用中英文键名）
        let titleKeys = ["quxanqa", "歌曲名", "title", "歌名", "文案", "标题", "desc", "description", "content"]
        let coverKeys = ["mukawa", "封面", "cover", "封面图", "pic", "image", "thumbnail", "avatar"]
        let authorKeys = ["歌手", "author", "nickname", "作者", "singer", "artist"]
        let idKeys = ["歌曲ID", "aweme_id", "vid", "id", "music_id"]

        let title = findString(root, keys: titleKeys, wantURL: false, preferredURL: false) ?? platform.shortTitle + "内容"
        let author = findString(root, keys: authorKeys, wantURL: false, preferredURL: false)
        let cover = findString(root, keys: coverKeys, wantURL: true, preferredURL: true).map(securedURLString)
        let vid = findString(root, keys: idKeys, wantURL: false, preferredURL: false)

        // 媒体地址：任意 http 字符串，排除封面和图片扩展名
        var media: [String] = []
        var seen = Set<String>()
        collectMedia(root, into: &media, seen: &seen, cover: cover)

        if media.isEmpty {
            ParseLog.last = diag
            throw ParseError.noVideo
        }

        let videos = media.enumerated().map { index, urlString in
            VideoItem(url: urlString,
                      quality: mediaLabel(urlString, index: index),
                      size: nil)
        }

        var fullTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if let author, !author.isEmpty, !fullTitle.contains(author) {
            fullTitle = "\(fullTitle) - \(author)"
        }
        if fullTitle.isEmpty { fullTitle = platform.shortTitle + "内容" }

        diag.note = "线路: \(platform.shortTitle) · \(videos.count) 条地址"
        ParseLog.last = diag
        return ParseResult(title: fullTitle,
                           cover: cover,
                           videos: videos,
                           images: [],
                           vid: vid,
                           source: platform.shortTitle)
    }

    private static func isImageURL(_ s: String) -> Bool {
        let l = s.lowercased()
        let path = l.split(separator: "?").first.map(String.init) ?? l
        return path.hasSuffix(".jpg") || path.hasSuffix(".jpeg") || path.hasSuffix(".png")
            || path.hasSuffix(".webp") || path.hasSuffix(".gif") || path.hasSuffix(".heic")
            || path.hasSuffix(".bmp")
    }

    private static func collectMedia(_ any: Any, key: String = "", into acc: inout [String], seen: inout Set<String>, cover: String?) {
        if let dict = any as? [String: Any] {
            for (k, value) in dict {
                collectMedia(value, key: k, into: &acc, seen: &seen, cover: cover)
            }
        } else if let arr = any as? [Any] {
            for item in arr { collectMedia(item, key: key, into: &acc, seen: &seen, cover: cover) }
        } else if let s = any as? String {
            guard s.lowercased().hasPrefix("http") else { return }
            if let cover, s == cover { return }
            if isImageURL(s) { return }

            let lk = key.lowercased()
            // 封面、分享页、来源页之类的字段不收
            let skipKey = lk.contains("封面") || lk.contains("cover") || lk.contains("mukawa")
                || lk.contains("pic") || lk.contains("image") || lk.contains("avatar")
                || lk.contains("分享") || lk.contains("share") || lk.contains("page")
                || lk.contains("版权") || lk.contains("音质")
            if skipKey { return }

            let safe = securedURLString(s)
            if !seen.contains(safe) {
                seen.insert(safe)
                acc.append(safe)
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
        return index == 0 ? "视频直链" : "线路 \(index + 1)"
    }

    /// 递归找字段：wantURL=true 时只接受 http 链接，否则只接受非链接文本
    private static func findString(_ any: Any, keys: [String], wantURL: Bool, preferredURL: Bool) -> String? {
        if let dict = any as? [String: Any] {
            for key in keys {
                if let s = dict[key] as? String, !s.isEmpty {
                    let isURL = s.lowercased().hasPrefix("http")
                    if wantURL == isURL { return s }
                }
            }
            for (_, value) in dict {
                if let found = findString(value, keys: keys, wantURL: wantURL, preferredURL: preferredURL) {
                    return found
                }
            }
        } else if let arr = any as? [Any] {
            for item in arr {
                if let found = findString(item, keys: keys, wantURL: wantURL, preferredURL: preferredURL) {
                    return found
                }
            }
        }
        return nil
    }
}
