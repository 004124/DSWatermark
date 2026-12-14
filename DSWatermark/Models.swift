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

struct HistoryItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var cover: String?
    var link: String
    var date: Date
}

enum HistoryStore {
    static let key = "parseHistory"

    static func load() -> [HistoryItem] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([HistoryItem].self, from: data) else { return [] }
        return list
    }

    static func add(link: String, title: String, cover: String?) -> [HistoryItem] {
        var list = load().filter { $0.link != link }
        list.insert(HistoryItem(title: title, cover: cover, link: link, date: Date()), at: 0)
        if list.count > 30 { list = Array(list.prefix(30)) }
        save(list)
        return list
    }

    static func remove(at link: String) -> [HistoryItem] {
        let list = load().filter { $0.link != link }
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
