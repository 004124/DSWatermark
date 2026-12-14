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

    /// 带进度的下载，返回临时文件路径
    static func downloadWithProgress(_ urlString: String,
                                     ext: String = "mp4",
                                     onProgress: @escaping (Double) -> Void) async throws -> URL {
        guard let url = URL(string: urlString) else { throw ParseError.badLink }
        let name = "ds-\(UUID().uuidString).\(ext)"

        return try await withCheckedThrowingContinuation { continuation in
            let downloader = ProgressDownloader()
            downloader.download(url, fileName: name, progress: { value in
                onProgress(value)
            }, completion: { result in
                switch result {
                case .success(let fileURL):
                    continuation.resume(returning: fileURL)
                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            })
            // URLSession 会强引用 delegate，downloader/session 互相持有，回调期间不会释放
        }
    }

    static func saveVideoFile(_ fileURL: URL) async throws {
        guard await requestPermission() else { throw ParseError.permission }
        let authorized = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard authorized == .authorized || authorized == .limited else { throw ParseError.permission }

        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: fileURL)
        }
        try? FileManager.default.removeItem(at: fileURL)
    }

    static func saveImage(_ image: UIImage) async throws {
        guard await requestPermission() else { throw ParseError.permission }
        let authorized = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard authorized == .authorized || authorized == .limited else { throw ParseError.permission }

        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        }
    }

    static func saveImage(from urlString: String,
                          onProgress: ((Double) -> Void)? = nil) async throws {
        guard let url = URL(string: urlString) else { throw ParseError.badLink }
        var request = URLRequest(url: url)
        request.timeoutInterval = 60
        request.setValue(DouyinAPI.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("https://www.douyin.com/", forHTTPHeaderField: "Referer")
        let (data, _) = try await URLSession.shared.data(for: request)
        onProgress?(1.0)
        guard let image = UIImage(data: data) else { throw ParseError.server("封面下载失败") }

        guard await requestPermission() else { throw ParseError.permission }
        let authorized = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard authorized == .authorized || authorized == .limited else { throw ParseError.permission }

        try await PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAsset(from: image)
        }
    }
}
