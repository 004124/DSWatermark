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
        case .emptyLink: return "先粘贴一条抖音分享链接"
        case .badLink: return "没找到链接，请粘贴完整的分享文案"
        case .network(let m): return "网络错误：\(m)"
        case .server(let m): return m
        case .noVideo: return "接口没有返回可下载的视频"
        case .permission: return "没有相册写入权限，请到设置里打开"
        }
    }
}

struct DouyinAPI {
    static let defaultBase = "https://api.qsy.ink/api/douyin"
    static let defaultKey = "DYYY"

    static let userAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1"

    /// 从分享文案里抽出第一条链接
    static func extractLink(from text: String) -> String? {
        let pattern = #"https?://[A-Za-z0-9._~:/?#\[\]@!$&'()*+,;=%\-]+"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        let matches = regex.matches(in: text, range: range)
        var found: [String] = []
        for m in matches {
            if let r = Range(m.range, in: text) {
                found.append(String(text[r]).trimmingCharacters(in: CharacterSet(charactersIn: "，。,.、)）]】")))
            }
        }
        if let douyin = found.first(where: { $0.contains("douyin.com") || $0.contains("iesdouyin.com") }) {
            return douyin
        }
        return found.first
    }

    static func parse(text: String, key: String, base: String) async throws -> ParseResult {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { throw ParseError.emptyLink }
        guard let link = extractLink(from: input) else { throw ParseError.badLink }

        guard var comps = URLComponents(string: base.trimmingCharacters(in: .whitespaces)) else {
            throw ParseError.badLink
        }
        comps.queryItems = [
            URLQueryItem(name: "key", value: key.trimmingCharacters(in: .whitespaces)),
            URLQueryItem(name: "url", value: link)
        ]
        guard let url = comps.url else { throw ParseError.badLink }

        var request = URLRequest(url: url)
        request.timeoutInterval = 25
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw ParseError.network(error.localizedDescription)
        }

        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            throw ParseError.server("接口返回 HTTP \(http.statusCode)")
        }

        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ParseError.server("接口返回的不是 JSON")
        }

        if let code = root["code"] as? Int, code != 200 {
            throw ParseError.server((root["msg"] as? String) ?? "解析失败（code \(code)）")
        }
        if let success = root["success"] as? Bool, success == false {
            throw ParseError.server((root["msg"] as? String) ?? "解析失败")
        }

        let box = (root["data"] as? [String: Any]) ?? root
        var title = firstString(in: box, keys: ["title", "desc", "caption", "text"]) ?? "抖音视频"
        if title.isEmpty { title = "抖音视频" }
        let cover = firstString(in: box, keys: ["cover", "cover_url", "origin_cover", "dynamic_cover"])
        let vid = firstString(in: box, keys: ["vid", "aweme_id", "id"])

        var videos: [VideoItem] = []
        var seen = Set<String>()
        if let list = box["video_list"] as? [[String: Any]] {
            for raw in list {
                guard let u = firstString(in: raw, keys: ["url", "play", "src"]) else { continue }
                guard !seen.contains(u) else { continue }
                seen.insert(u)
                let size = (raw["size"] as? NSNumber)?.int64Value
                let quality = (raw["quality"] as? String) ?? qualityLabel(index: videos.count)
                videos.append(VideoItem(url: u, quality: quality, size: size))
            }
        }
        if let single = firstString(in: box, keys: ["url", "video", "play", "video_url"]), !seen.contains(single) {
            videos.append(VideoItem(url: single, quality: videos.isEmpty ? "默认" : "备用线路", size: nil))
        }

        var images: [String] = []
        if let arr = box["images"] as? [String] {
            images = arr
        } else if let arr = box["images"] as? [[String: Any]] {
            images = arr.compactMap { firstString(in: $0, keys: ["url", "src"]) }
        }

        if videos.isEmpty && images.isEmpty {
            throw ParseError.noVideo
        }

        return ParseResult(title: title, cover: cover, videos: videos, images: images, vid: vid)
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
