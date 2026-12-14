import Foundation

/// 带进度的下载器（URLSessionDownloadDelegate）
final class ProgressDownloader: NSObject, URLSessionDownloadDelegate {
    private var session: URLSession!
    private var progressHandler: ((Double) -> Void)?
    private var completion: ((Result<URL, Error>) -> Void)?
    private var finished = false
    private var fileName = "download.mp4"

    override init() {
        super.init()
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 600
        session = URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }

    func download(_ url: URL,
                  fileName: String,
                  progress: @escaping (Double) -> Void,
                  completion: @escaping (Result<URL, Error>) -> Void) {
        self.fileName = fileName
        self.progressHandler = progress
        self.completion = completion
        self.finished = false

        var request = URLRequest(url: url)
        request.timeoutInterval = 300
        request.setValue(DouyinAPI.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("https://www.douyin.com/", forHTTPHeaderField: "Referer")

        session.downloadTask(with: request).resume()
    }

    func urlSession(_ session: URLSession,
                    downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        guard totalBytesExpectedToWrite > 0 else { return }
        let value = Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)
        progressHandler?(min(max(value, 0), 1))
    }

    func urlSession(_ session: URLSession,
                    downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {
        guard !finished else { return }
        finished = true

        if let http = downloadTask.response as? HTTPURLResponse, http.statusCode >= 400 {
            completion?(.failure(ParseError.server("下载失败 HTTP \(http.statusCode)")))
            return
        }

        let dest = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        try? FileManager.default.removeItem(at: dest)
        do {
            try FileManager.default.moveItem(at: location, to: dest)
            progressHandler?(1.0)
            completion?(.success(dest))
        } catch {
            completion?(.failure(error))
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error, !finished else { return }
        finished = true
        completion?(.failure(error))
    }
}
