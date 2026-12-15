import Foundation

enum ParseError: LocalizedError {
    case emptyLink
    case badLink
    case network(String)
    case server(String)
    case noVideo
    case permission

    var errorDescription: String? {
        switch self {
        case .emptyLink: return L("先粘贴一条抖音分享链接")
        case .badLink: return L("没找到链接，请粘贴完整的分享文案")
        case .network(let m): return "网络错误：\(m)"
        case .server(let m): return "接口返回：\(m)"
        case .noVideo: return L("接口没有返回可下载的视频")
        case .permission: return L("没有相册写入权限，请到设置里打开")
        }
    }
}

struct ParseDiagnostics {
    var requestURL: String = ""
    var httpStatus: Int = 0
    var rawResponse: String = ""
    var note: String = ""
}

enum ParseLog {
    static var last: ParseDiagnostics?
}

struct DouyinAPI {
    static let defaultBase = "https://api.qsy.ink/api/douyin"
    static let backupBase = "https://pan.hlywlkjj.cn/sph/index.php"
    static let defaultKey = "DYYY"

    enum SourceKind: String {
        case primary
        case backup

        var title: String {
            switch self {
            case .primary: return L("主接口")
            case .backup: return L("备用接口")
            }
        }
    }

    static let userAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1"

    /// 归一化：全角转半角、各类短横线统一、清掉零宽字符（分享文案里很常见）
    static func normalize(_ text: String) -> String {
        var out = text
        let pairs: [(String, String)] = [
            ("\u{2010}", "-"), ("\u{2011}", "-"), ("\u{2012}", "-"),
            ("\u{2013}", "-"), ("\u{2014}", "-"), ("\u{2212}", "-"),
            ("\u{FF0D}", "-"), ("\u{FF0F}", "/"), ("\u{FF1A}", ":"),
            ("\u{FF0E}", "."), ("\u{3000}", " "), ("\u{00A0}", " "),
            ("\u{200B}", ""), ("\u{200C}", ""), ("\u{200D}", ""), ("\u{FEFF}", "")
        ]
        for (a, b) in pairs {
            out = out.replacingOccurrences(of: a, with: b)
        }
        return out
    }

    /// 从分享文案里抽出第一条抖音链接
    static func extractLink(from raw: String) -> String? {
        let text = normalize(raw)
        let pattern = #"https?://[A-Za-z0-9._~:/?#\[\]@!$&'()*+,;=%\-]+"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        var found: [String] = []
        for m in regex.matches(in: text, range: range) {
            guard let r = Range(m.range, in: text) else { continue }
            var link = String(text[r])
            while let last = link.last, "，。,.、)）]】>\"'".contains(last) {
                link.removeLast()
            }
            found.append(link)
        }
        if let douyin = found.first(where: {
            let l = $0.lowercased()
            return l.contains("douyin.com") || l.contains("iesdouyin.com")
        }) {
            return douyin
        }
        return found.first
    }

    /// 判断是不是真视频地址（接口会混进广告图）
    static func isVideoURL(_ url: String) -> Bool {
        let l = url.lowercased()
        if l.contains("mime_type=video") { return true }
        if l.contains(".mp4") || l.contains(".m3u8") { return true }
        if l.contains("/video/tos/") || l.contains("douyinvod.com") { return true }
        return false
    }

    static func isImageURL(_ url: String) -> Bool {
        let l = url.lowercased()
        if l.contains("mime_type=video") { return false }
        if l.contains(".jpeg") || l.contains(".jpg") || l.contains(".png") || l.contains(".webp") || l.contains(".heic") {
            return true
        }
        if l.contains("imageview") || l.contains("douyinpic.com") { return true }
        return false
    }

    /// 统一入口：mode = auto / primary / backup
    static func parse(text: String, key: String, primaryBase: String, mode: String) async throws -> ParseResult {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { throw ParseError.emptyLink }
        guard let link = extractLink(from: input) else { throw ParseError.badLink }

        var sources: [SourceKind]
        switch mode {
        case "primary": sources = [.primary]
        case "backup": sources = [.backup]
        default: sources = [.primary, .backup]
        }

        var lastError: Error?
        var notes: [String] = []
        for kind in sources {
            do {
                let result = try await parseOnce(link: link, key: key, primaryBase: primaryBase, kind: kind)
                if var last = ParseLog.last {
                    last.note = notes.joined(separator: " | ") + " | 成功: " + kind.title
                    ParseLog.last = last
                }
                return ParseResult(title: result.title,
                                   cover: result.cover,
                                   videos: result.videos,
                                   images: result.images,
                                   vid: result.vid,
                                   source: kind.title)
            } catch {
                lastError = error
                notes.append(kind.title + " 失败: " + error.localizedDescription)
            }
        }
        if var last = ParseLog.last {
            last.note = notes.joined(separator: " | ")
            ParseLog.last = last
        }
        throw lastError ?? ParseError.noVideo
    }

    static func requestURL(link: String, key: String, primaryBase: String, kind: SourceKind) -> URL? {
        switch kind {
        case .primary:
            guard var comps = URLComponents(string: primaryBase.trimmingCharacters(in: .whitespaces)) else { return nil }
            comps.queryItems = [
                URLQueryItem(name: "key", value: key.trimmingCharacters(in: .whitespaces)),
                URLQueryItem(name: "url", value: link)
            ]
            return comps.url
        case .backup:
            guard var comps = URLComponents(string: backupBase) else { return nil }
            comps.queryItems = [URLQueryItem(name: "dy", value: link)]
            return comps.url
        }
    }

    private static func parseOnce(link: String, key: String, primaryBase: String, kind: SourceKind) async throws -> ParseResult {
        guard let url = requestURL(link: link, key: key, primaryBase: primaryBase, kind: kind) else {
            throw ParseError.badLink
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 25
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        var diag = ParseDiagnostics()
        diag.requestURL = url.absoluteString
        diag.note = "线路: " + kind.title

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
                diag.note = "线路: " + kind.title + " · 第 \(attempt + 1) 次请求失败"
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

        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            ParseLog.last = diag
            throw ParseError.server("返回的不是 JSON（HTTP \(diag.httpStatus)）")
        }
        if let code = root["code"] as? Int, code != 200 {
            ParseLog.last = diag
            let msg = (root["msg"] as? String) ?? "解析失败"
            throw ParseError.server("\(msg)（code \(code)）")
        }
        if let success = root["success"] as? Bool, success == false {
            ParseLog.last = diag
            throw ParseError.server((root["msg"] as? String) ?? "解析失败")
        }

        let box = (root["data"] as? [String: Any]) ?? root
        var title = firstString(in: box, keys: ["title", "desc", "caption", "text"]) ?? "抖音视频"
        if title.isEmpty { title = "抖音视频" }
        let cover = firstString(in: box, keys: ["cover", "cover_url", "origin_cover", "dynamic_cover"])
        let vid = firstString(in: box, keys: ["vid", "aweme_id", "id"])

        var videos: [VideoItem] = []
        var images: [String] = []
        var seenVideos = Set<String>()
        var seenImages = Set<String>()

        if let list = box["video_list"] as? [[String: Any]] {
            for raw in list {
                guard let u = firstString(in: raw, keys: ["url", "play", "src"]) else { continue }
                if isVideoURL(u) {
                    guard !seenVideos.contains(u) else { continue }
                    seenVideos.insert(u)
                    let size = (raw["size"] as? NSNumber)?.int64Value
                    let quality = (raw["quality"] as? String) ?? (raw["level"] as? String) ?? qualityLabel(index: videos.count)
                    videos.append(VideoItem(url: u, quality: quality, size: size))
                } else if isImageURL(u) {
                    if !seenImages.contains(u) { seenImages.insert(u); images.append(u) }
                }
            }
        }

        if let single = firstString(in: box, keys: ["url", "video", "video_url", "play"]) {
            if isVideoURL(single) && !seenVideos.contains(single) {
                videos.append(VideoItem(url: single, quality: videos.isEmpty ? "默认线路" : "备用线路", size: nil))
            } else if isImageURL(single) && !seenImages.contains(single) {
                images.append(single)
            }
        }

        if let arr = box["images"] as? [String] {
            for u in arr where !seenImages.contains(u) { seenImages.insert(u); images.append(u) }
        } else if let arr = box["images"] as? [[String: Any]] {
            for raw in arr {
                if let u = firstString(in: raw, keys: ["url", "src"]), !seenImages.contains(u) {
                    seenImages.insert(u); images.append(u)
                }
            }
        }

        if videos.isEmpty && images.isEmpty {
            ParseLog.last = diag
            throw ParseError.noVideo
        }

        diag.note = "线路: " + kind.title + " · videos=\(videos.count) images=\(images.count)"
        ParseLog.last = diag
        return ParseResult(title: title, cover: cover, videos: videos, images: images, vid: vid, source: kind.title)
    }

    private static func qualityLabel(index: Int) -> String {
        let labels = ["超清", "高清", "标清", "流畅"]
        return index < labels.count ? labels[index] : "线路 \(index + 1)"
    }

    private static func firstString(in dict: [String: Any], keys: [String]) -> String? {
        for key in keys {
            if let s = dict[key] as? String, !s.isEmpty { return s }
            if let n = dict[key] as? NSNumber { return n.stringValue }
        }
        return nil
    }
}
