import Foundation
import Photos
import UIKit

enum MediaSaver {
    static func requestPermission() async -> Bool {
        let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
        if status == .authorized || status == .limited { return true }
        if status == .denied || status == .restricted { return false }
        let newStatus = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        return newStatus == .authorized || newStatus == .limited
    }

    static func download(_ urlString: String) async throws -> URL {
        guard let url = URL(string: urlString) else { throw ParseError.badLink }
        var request = URLRequest(url: url)
        request.timeoutInterval = 120
        request.setValue(DouyinAPI.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("https://www.douyin.com/", forHTTPHeaderField: "Referer")
        let (tmp, response) = try await URLSession.shared.download(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode >= 400 {
            throw ParseError.server("下载失败 HTTP \(http.statusCode)")
        }
        let ext = url.pathExtension.isEmpty ? "mp4" : url.pathExtension
        let dest = FileManager.default.temporaryDirectory
            .appendingPathComponent("ds-\(UUID().uuidString).\(ext)")
        try? FileManager.default.removeItem(at: dest)
        try FileManager.default.moveItem(at: tmp, to: dest)
        return dest
    }

    static func saveVideo(from urlString: String) async throws {
        let file = try await download(urlString)
        defer { try? FileManager.default.removeItem(at: file) }

        guard await requestPermission() else { throw ParseError.permission }

        let authorized = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard authorized == .authorized || authorized == .limited else { throw ParseError.permission }

        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: file)
        }
    }

    static func saveImage(from urlString: String) async throws {
        guard let url = URL(string: urlString) else { throw ParseError.badLink }
        var request = URLRequest(url: url)
        request.timeoutInterval = 60
        request.setValue(DouyinAPI.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("https://www.douyin.com/", forHTTPHeaderField: "Referer")
        let (data, _) = try await URLSession.shared.data(for: request)
        guard let image = UIImage(data: data) else { throw ParseError.server("封面下载失败") }

        guard await requestPermission() else { throw ParseError.permission }
        let authorized = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard authorized == .authorized || authorized == .limited else { throw ParseError.permission }

        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        }
    }
}
