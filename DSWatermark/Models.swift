import Foundation
import Combine
import SwiftUI

struct VideoItem: Identifiable, Hashable {
    let id = UUID()
    let url: String
    let quality: String
    let size: Int64?

    var sizeText: String {
        guard let size, size > 0, size < 100_000_000_000 else { return "—" }
        return ByteCountFormatter.string(fromByteCount: size, countStyle: .file)
    }
}

struct ParseResult: Identifiable {
    let id = UUID()
    var title: String
    var cover: String?
    var videos: [VideoItem]
    var images: [String]
    var vid: String?
    var source: String = ""

    var best: VideoItem? { videos.first }
    var isImagePost: Bool { videos.isEmpty && !images.isEmpty }
}

enum HistoryKind: String, Codable {
    case video
    case live
    case music
}

struct HistoryItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var cover: String?
    var link: String
    var date: Date
    var videoURL: String?
    /// 老记录没有这个字段，默认识别成视频
    var kindRaw: String? = nil
    var streamURLs: [String]? = nil

    var kind: HistoryKind {
        HistoryKind(rawValue: kindRaw ?? "video") ?? .video
    }

    var isLive: Bool { kind == .live }
    var isMusic: Bool { kind == .music }
}

enum HistoryStore {
    static let key = "parseHistory"

    static func load() -> [HistoryItem] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([HistoryItem].self, from: data) else { return [] }
        return list
    }

    static func add(link: String,
                    title: String,
                    cover: String?,
                    videoURL: String? = nil,
                    kind: HistoryKind = .video,
                    streams: [String]? = nil) -> [HistoryItem] {
        var list = load().filter { $0.link != link }
        list.insert(HistoryItem(title: title,
                                cover: cover,
                                link: link,
                                date: Date(),
                                videoURL: videoURL,
                                kindRaw: kind.rawValue,
                                streamURLs: streams),
                    at: 0)
        if list.count > 30 { list = Array(list.prefix(30)) }
        save(list)
        return list
    }

    static func remove(at link: String) -> [HistoryItem] {
        let list = load().filter { $0.link != link }
        save(list)
        return list
    }

    static func remove(links: Set<String>) -> [HistoryItem] {
        let list = load().filter { !links.contains($0.link) }
        save(list)
        return list
    }

    static func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }

    private static func save(_ list: [HistoryItem]) {
        if let data = try? JSONEncoder().encode(list) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

final class ToastCenter: ObservableObject {
    @Published var message: String?
    private var token = UUID()

    func show(_ text: String) {
        let id = UUID()
        token = id
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
            message = text
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            guard let self, self.token == id else { return }
            withAnimation(.easeOut(duration: 0.25)) { self.message = nil }
        }
    }
}

/// 下载进度中心（驱动顶部灵动岛浮窗）
final class DownloadHub: ObservableObject {
    @Published var active = false
    @Published var progress: Double = 0
    @Published var title = "正在保存视频"
    @Published var detail = "准备中…"

    func begin(_ text: String = "正在保存视频") {
        DispatchQueue.main.async {
            self.title = text
            self.detail = "连接中…"
            self.progress = 0
            withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
                self.active = true
            }
        }
    }

    func update(_ value: Double, detail text: String? = nil) {
        DispatchQueue.main.async {
            self.progress = min(max(value, 0), 1)
            self.detail = text ?? "\(Int(self.progress * 100))%"
        }
    }

    func finish(_ text: String = "已保存到相册") {
        DispatchQueue.main.async {
            self.progress = 1
            self.detail = text
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                withAnimation(.easeOut(duration: 0.28)) {
                    self.active = false
                }
            }
        }
    }
}

/// 工具使用统计：常用（按次数）+ 最近使用
enum ToolUsageStore {
    static let countKey = "toolUseCounts"
    static let recentKey = "toolRecentUses"

    static func counts() -> [String: Int] {
        (UserDefaults.standard.dictionary(forKey: countKey) as? [String: Int]) ?? [:]
    }

    static func recentRaw() -> [String] {
        UserDefaults.standard.stringArray(forKey: recentKey) ?? []
    }

    static func record(_ tool: ToolKind) {
        var c = counts()
        c[tool.rawValue, default: 0] += 1
        UserDefaults.standard.set(c, forKey: countKey)

        var rec = recentRaw().filter { $0 != tool.rawValue }
        rec.insert(tool.rawValue, at: 0)
        UserDefaults.standard.set(Array(rec.prefix(12)), forKey: recentKey)
    }

    static func recent() -> [ToolKind] {
        recentRaw().compactMap { ToolKind(rawValue: $0) }.filter { ToolKind.availableCases.contains($0) }
    }

    /// 常用：使用次数前 3（至少用过 1 次）
    static func favorites() -> [ToolKind] {
        let c = counts()
        let sorted = ToolKind.availableCases
            .filter { (c[$0.rawValue] ?? 0) > 0 }
            .sorted { (c[$0.rawValue] ?? 0) > (c[$1.rawValue] ?? 0) }
        return Array(sorted.prefix(3))
    }
}
