import UIKit
import CoreImage
import Vision
import AVFoundation

enum ToolError: LocalizedError {
    case generic(String)

    var errorDescription: String? {
        switch self {
        case .generic(let m): return m
        }
    }
}

enum ImageOps {
    /// 统一方向 + 1:1 像素（后面所有坐标运算都按像素来）
    static func normalized(_ image: UIImage) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = true
        let size = image.size
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    static func resize(_ image: UIImage, to size: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let target = CGSize(width: max(1, size.width.rounded()), height: max(1, size.height.rounded()))
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }

    static func scale(_ image: UIImage, factor: CGFloat) -> UIImage {
        let img = normalized(image)
        return resize(img, to: CGSize(width: img.size.width * factor, height: img.size.height * factor))
    }

    static func cropCenter(_ image: UIImage, aspect: CGFloat) -> UIImage {
        let img = normalized(image)
        let w = img.size.width, h = img.size.height
        guard w > 0, h > 0, aspect > 0 else { return img }
        var cw = w
        var ch = w / aspect
        if ch > h {
            ch = h
            cw = h * aspect
        }
        let rect = CGRect(x: (w - cw) / 2, y: (h - ch) / 2, width: cw, height: ch)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: cw.rounded(), height: ch.rounded()), format: format).image { _ in
            img.draw(in: CGRect(x: -rect.origin.x, y: -rect.origin.y, width: w, height: h))
        }
    }

    static func cropCenter(_ image: UIImage, toPixelSize target: CGSize) -> UIImage {
        let aspect = target.width / target.height
        let cropped = cropCenter(image, aspect: aspect)
        return resize(cropped, to: target)
    }

    static func jpegData(_ image: UIImage, quality: CGFloat) -> Data? {
        image.jpegData(compressionQuality: max(0.05, min(1, quality)))
    }

    static func pngData(_ image: UIImage) -> Data? {
        image.pngData()
    }

    static func watermark(_ image: UIImage, text: String) -> UIImage {
        let img = normalized(image)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: img.size, format: format).image { _ in
            img.draw(in: CGRect(origin: .zero, size: img.size))

            let fontSize = max(14, img.size.width / 18)
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: fontSize, weight: .bold),
                .foregroundColor: UIColor.white.withAlphaComponent(0.85),
                .strokeColor: UIColor.black.withAlphaComponent(0.40),
                .strokeWidth: -3.0
            ]
            let str = NSAttributedString(string: text, attributes: attrs)
            let size = str.size()
            let margin = max(10, fontSize * 0.8)
            str.draw(at: CGPoint(x: img.size.width - size.width - margin,
                                 y: img.size.height - size.height - margin))
        }
    }

    static func grayscale(_ image: UIImage) -> UIImage? {
        let input = CIImage(image: normalized(image))
        guard let input else { return nil }
        let filter = CIFilter(name: "CIColorControls")
        filter?.setValue(input, forKey: kCIInputImageKey)
        filter?.setValue(0.0, forKey: kCIInputSaturationKey)
        filter?.setValue(0.05, forKey: kCIInputContrastKey)
        return render(filter?.outputImage)
    }

    static func documentEnhance(_ image: UIImage) -> UIImage? {
        let input = CIImage(image: normalized(image))
        guard let input else { return nil }
        let mono = CIFilter(name: "CIColorControls")
        mono?.setValue(input, forKey: kCIInputImageKey)
        mono?.setValue(0.0, forKey: kCIInputSaturationKey)
        mono?.setValue(1.45, forKey: kCIInputContrastKey)
        mono?.setValue(0.08, forKey: kCIInputBrightnessKey)
        guard let step1 = mono?.outputImage else { return nil }
        let sharp = CIFilter(name: "CISharpenLuminance")
        sharp?.setValue(step1, forKey: kCIInputImageKey)
        sharp?.setValue(0.6, forKey: kCIInputSharpnessKey)
        return render(sharp?.outputImage)
    }

    static func render(_ ci: CIImage?) -> UIImage? {
        guard let ci else { return nil }
        let ctx = CIContext()
        guard let cg = ctx.createCGImage(ci, from: ci.extent) else { return nil }
        return UIImage(cgImage: cg)
    }

    static func qrCode(from string: String) -> UIImage? {
        guard let data = string.data(using: .utf8), !data.isEmpty else { return nil }
        guard let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue("M", forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage else { return nil }
        let scaled = output.transformed(by: CGAffineTransform(scaleX: 12, y: 12))
        let ctx = CIContext()
        guard let cg = ctx.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cg)
    }

    static func detectQR(_ image: UIImage) -> [String] {
        guard let ci = CIImage(image: normalized(image)) else { return [] }
        let detector = CIDetector(ofType: CIDetectorTypeQRCode,
                                  context: nil,
                                  options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
        let features = detector?.features(in: ci) ?? []
        return features.compactMap { ($0 as? CIQRCodeFeature)?.messageString }
    }

    static func pixelColor(_ image: UIImage, at point: CGPoint) -> UIColor? {
        guard let cg = image.cgImage else { return nil }
        let x = Int(point.x), y = Int(point.y)
        guard x >= 0, y >= 0, x < cg.width, y < cg.height else { return nil }
        guard let one = cg.cropping(to: CGRect(x: x, y: y, width: 1, height: 1)) else { return nil }
        var pixel = [UInt8](repeating: 0, count: 4)
        let space = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(data: &pixel, width: 1, height: 1, bitsPerComponent: 8,
                                  bytesPerRow: 4, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(one, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return UIColor(red: CGFloat(pixel[0]) / 255,
                       green: CGFloat(pixel[1]) / 255,
                       blue: CGFloat(pixel[2]) / 255,
                       alpha: 1)
    }

    /// 用 Vision 人像分割把背景换成纯色
    static func replaceBackground(_ image: UIImage, with color: UIColor) async -> UIImage? {
        let img = normalized(image)
        guard let cg = img.cgImage else { return nil }

        let request = VNGeneratePersonSegmentationRequest()
        request.qualityLevel = .accurate
        request.outputPixelFormat = kCVPixelFormatType_OneComponent8

        let handler = VNImageRequestHandler(cgImage: cg, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return nil
        }
        guard let observation = request.results?.first else { return nil }

        let original = CIImage(cgImage: cg)
        let maskBuffer = observation.pixelBuffer
        var mask = CIImage(cvPixelBuffer: maskBuffer)
        let sx = original.extent.width / max(1, mask.extent.width)
        let sy = original.extent.height / max(1, mask.extent.height)
        mask = mask.transformed(by: CGAffineTransform(scaleX: sx, y: sy))

        let solid = CIImage(color: CIColor(color: color)).cropped(to: original.extent)
        guard let blend = CIFilter(name: "CIBlendWithMask") else { return nil }
        blend.setValue(original, forKey: kCIInputImageKey)
        blend.setValue(solid, forKey: kCIInputBackgroundImageKey)
        blend.setValue(mask, forKey: kCIInputMaskImageKey)
        guard let output = blend.outputImage else { return nil }

        let ctx = CIContext()
        guard let outCG = ctx.createCGImage(output, from: original.extent) else { return nil }
        return UIImage(cgImage: outCG)
    }

    static func rotated(_ image: UIImage, clockwise: Bool) -> UIImage {
        let img = normalized(image)
        let size = img.size
        let newSize = CGSize(width: size.height, height: size.width)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: newSize, format: format).image { ctx in
            let cg = ctx.cgContext
            cg.translateBy(x: newSize.width / 2, y: newSize.height / 2)
            cg.rotate(by: clockwise ? .pi / 2 : -.pi / 2)
            img.draw(in: CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height))
        }
    }

    static func flipped(_ image: UIImage, horizontal: Bool) -> UIImage {
        let img = normalized(image)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        return UIGraphicsImageRenderer(size: img.size, format: format).image { ctx in
            let cg = ctx.cgContext
            cg.translateBy(x: horizontal ? img.size.width : 0, y: horizontal ? 0 : img.size.height)
            cg.scaleBy(x: horizontal ? -1 : 1, y: horizontal ? 1 : -1)
            img.draw(in: CGRect(origin: .zero, size: img.size))
        }
    }

    static func blurred(_ image: UIImage, radius: CGFloat) -> UIImage? {
        guard let input = CIImage(image: normalized(image)) else { return nil }
        let clamped = input.clampedToExtent()
        guard let filter = CIFilter(name: "CIGaussianBlur") else { return nil }
        filter.setValue(clamped, forKey: kCIInputImageKey)
        filter.setValue(max(0, radius), forKey: kCIInputRadiusKey)
        guard let output = filter.outputImage else { return nil }
        return render(output.cropped(to: input.extent))
    }

    static func fileSizeText(_ data: Data?) -> String {
        guard let data else { return "—" }
        return ByteCountFormatter.string(fromByteCount: Int64(data.count), countStyle: .file)
    }
}

enum VideoOps {
    static func compress(_ data: Data, preset: String) async throws -> URL {
        let input = FileManager.default.temporaryDirectory.appendingPathComponent("tool-in-\(UUID().uuidString).mov")
        try data.write(to: input)
        let asset = AVURLAsset(url: input)

        guard let session = AVAssetExportSession(asset: asset, presetName: preset) else {
            throw ToolError.generic("设备不支持该压缩档位")
        }
        let output = FileManager.default.temporaryDirectory.appendingPathComponent("tool-out-\(UUID().uuidString).mp4")
        try? FileManager.default.removeItem(at: output)
        session.outputURL = output
        session.outputFileType = .mp4

        return try await withCheckedThrowingContinuation { continuation in
            session.exportAsynchronously {
                if session.status == .completed {
                    continuation.resume(returning: output)
                } else {
                    continuation.resume(throwing: session.error ?? ToolError.generic("视频导出失败"))
                }
            }
        }
    }
}
