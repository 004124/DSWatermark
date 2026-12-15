import Foundation

struct LiveStream: Identifiable, Hashable {
    let id = UUID()
    var name: String
    var url: String

    var host: String {
        guard let u = URL(string: url), let h = u.host else { return "" }
        return h
    }
}

struct LiveResult: Identifiable {
    let id = UUID()
    var title: String
    var author: String?
    var cover: String?
    var roomID: String?
    var streams: [LiveStream]
    var raw: String
}

enum LiveAPI {
    static let defaultBase = "https://pan.hlywlkjj.cn/sph/index.php"

    /// 从分享文案里取直播目标：19 位 room_id 优先，其次链接
    static func extractTarget(from raw: String) -> String? {
        let text = DouyinAPI.normalize(raw)
        if let r = text.range(of: #"\d{19}"#, options: .regularExpression) {
            return String(text[r])
        }
        return DouyinAPI.extractLink(from: text)
    }

    static func isStreamURL(_ s: String) -> Bool {
        let l = s.lowercased()
        guard l.hasPrefix("http") || l.hasPrefix("rtmp") else { return false }
        if l.contains(".m3u8") || l.contains(".flv") || l.contains("rtmp://") { return true }
        if l.contains("pull_hls") || l.contains("pull_flv") || l.contains("hls_pull")
            || l.contains("flv_pull") || l.contains(".mp4") { return true }
        return false
    }

    static func fetch(text: String, base: String) async throws -> LiveResult {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { throw ParseError.emptyLink }
        guard let target = extractTarget(from: input) else { throw ParseError.badLink }

        guard var comps = URLComponents(string: base.trimmingCharacters(in: .whitespaces)) else {
            throw ParseError.badLink
        }
        comps.queryItems = [URLQueryItem(name: "live", value: target)]
        guard let url = comps.url else { throw ParseError.badLink }

        var request = URLRequest(url: url)
        request.timeoutInterval = 25
        request.setValue(DouyinAPI.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        var diag = ParseDiagnostics()
        diag.requestURL = url.absoluteString
        diag.note = "直播接口 · 目标 \(target)"

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            diag.note += " · 网络失败"
            ParseLog.last = diag
            throw ParseError.network(error.localizedDescription)
        }

        if let http = response as? HTTPURLResponse { diag.httpStatus = http.statusCode }
        let body = String(data: data, encoding: .utf8) ?? ""
        diag.rawResponse = body

        var streams: [LiveStream] = []
        var seen = Set<String>()
        var title = "抖音直播"
        var author: String?
        var cover: String?
        var roomID: String? = (target.count == 19) ? target : nil

        if let object = try? JSONSerialization.jsonObject(with: data) {
            if let root = object as? [String: Any], let code = root["code"] as? Int, code != 200 {
                ParseLog.last = diag
                throw ParseError.server((root["msg"] as? String) ?? "直播接口 code \(code)")
            }
            collectStreams(object, into: &streams, seen: &seen)
            if let t = findString(object, keys: ["title", "room_title", "nickname", "anchor_name"]), !t.isEmpty {
                title = t
            }
            author = findString(object, keys: ["nickname", "anchor_name", "user_name", "author"])
            cover = findString(object, keys: ["cover", "room_cover", "cover_url", "avatar_thumb"])
            if roomID == nil { roomID = findString(object, keys: ["room_id", "web_rid"]) }
        } else {
            for url in plainURLs(in: body) where !seen.contains(url) {
                seen.insert(url)
                streams.append(LiveStream(name: nameForPlainURL(url), url: url))
            }
            if streams.isEmpty {
                ParseLog.last = diag
                throw ParseError.server("返回里没有拉流地址（HTTP \(diag.httpStatus)）")
            }
        }

        if streams.isEmpty {
            ParseLog.last = diag
            throw ParseError.noVideo
        }

        diag.note = "直播接口 · 抓到 \(streams.count) 条流"
        ParseLog.last = diag
        return LiveResult(title: title, author: author, cover: cover, roomID: roomID, streams: streams, raw: body)
    }

    // MARK: - 递归找流地址
    private static func collectStreams(_ any: Any, into acc: inout [LiveStream], seen: inout Set<String>) {
        if let dict = any as? [String: Any] {
            for (key, value) in dict {
                if let s = value as? String, isStreamURL(s) {
                    if !seen.contains(s) {
                        seen.insert(s)
                        acc.append(LiveStream(name: nameForKey(key, url: s), url: s))
                    }
                } else {
                    collectStreams(value, into: &acc, seen: &seen)
                }
            }
        } else if let arr = any as? [Any] {
            for item in arr { collectStreams(item, into: &acc, seen: &seen) }
        }
    }

    private static func nameForKey(_ key: String, url: String) -> String {
        let k = key.lowercased()
        let l = url.lowercased()
        let fmt: String
        if l.contains(".flv") { fmt = "FLV" }
        else if l.contains(".m3u8") { fmt = "HLS" }
        else if l.contains("rtmp://") { fmt = "RTMP" }
        else { fmt = "流" }

        let map: [(String, String)] = [
            ("origin", "原画"), ("or4", "原画"),
            ("uhd", "超清"), ("full_hd", "超清"), ("fullhd", "超清"),
            ("hd1", "高清"), ("hd", "高清"),
            ("sd", "标清"), ("ld", "流畅")
        ]
        for (needle, label) in map where k.contains(needle) {
            return "\(label) · \(fmt)"
        }
        if k.contains("hls") { return "HLS · \(key)" }
        if k.contains("flv") { return "FLV · \(key)" }
        return "\(fmt) · \(key)"
    }

    private static func nameForPlainURL(_ url: String) -> String {
        let l = url.lowercased()
        if l.contains(".flv") { return L("FLV 拉流") }
        if l.contains(".m3u8") { return L("HLS 拉流") }
        if l.contains("rtmp") { return L("RTMP 拉流") }
        return L("拉流地址")
    }

    private static func plainURLs(in text: String) -> [String] {
        let pattern = #"(?:https?|rtmp)://[^\s"'<>\\]+"#
        guard let re = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return re.matches(in: text, range: range).compactMap { m in
            Range(m.range, in: text).map { String(text[$0]) }
        }.filter { isStreamURL($0) }
    }

    private static func findString(_ any: Any, keys: [String]) -> String? {
        if let dict = any as? [String: Any] {
            for key in keys {
                if let s = dict[key] as? String, !s.isEmpty, !isStreamURL(s) {
                    return s
                }
            }
            for (_, value) in dict {
                if let found = findString(value, keys: keys) { return found }
            }
        } else if let arr = any as? [Any] {
            for item in arr {
                if let found = findString(item, keys: keys) { return found }
            }
        }
        return nil
    }
}
