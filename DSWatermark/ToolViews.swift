import SwiftUI
import UIKit
import PhotosUI
import AVFoundation

// MARK: - 公共组件

struct PickImageButton: View {
    @Binding var image: UIImage?
    var title: String = "选择图片"
    var onPicked: ((UIImage) -> Void)? = nil

    @State private var item: PhotosPickerItem?

    var body: some View {
        PhotosPicker(selection: $item, matching: .images, photoLibrary: .shared()) {
            HStack(spacing: 6) {
                Image(systemName: "photo.on.rectangle")
                Text(title)
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(DSTheme.systemBlue, in: Capsule())
        }
        .buttonStyle(.plain)
        .onChange(of: item) { newValue in
            guard let newValue else { return }
            Task {
                if let data = try? await newValue.loadTransferable(type: Data.self),
                   let picked = UIImage(data: data) {
                    let normalized = ImageOps.normalized(picked)
                    await MainActor.run {
                        image = normalized
                        onPicked?(normalized)
                        item = nil
                    }
                } else {
                    await MainActor.run { item = nil }
                }
            }
        }
    }
}

struct ToolPreviewBox: View {
    let image: UIImage?
    var placeholder: String = "还没有结果"

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.primary.opacity(0.05))
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .padding(6)
            } else {
                Text(placeholder)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.primary.opacity(0.35))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 280)
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
        }
    }
}

struct ToolSaveButton: View {
    let title: String
    let image: UIImage?
    @EnvironmentObject private var toast: ToastCenter

    var body: some View {
        GradientButton(title: title,
                       systemImage: "square.and.arrow.down",
                       enabled: image != nil) {
            guard let image else { return }
            Task {
                do {
                    try await MediaSaver.saveImage(image)
                    await MainActor.run { toast.show("已保存到相册") }
                } catch {
                    await MainActor.run { toast.show(error.localizedDescription) }
                }
            }
        }
    }
}

private let toolHorizontalPadding: CGFloat = 20

// MARK: - 1. 证件照制作

struct IDPhotoTool: View {
    @State private var image: UIImage?
    @State private var specIndex = 0

    private let specs: [(name: String, size: CGSize)] = [
        ("1寸 295×413", CGSize(width: 295, height: 413)),
        ("小2寸 413×531", CGSize(width: 413, height: 531)),
        ("2寸 413×626", CGSize(width: 413, height: 626))
    ]

    private var result: UIImage? {
        guard let image else { return nil }
        return ImageOps.cropCenter(image, toPixelSize: specs[specIndex].size)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PickImageButton(image: $image, title: "选择一张正面照")

                Picker("规格", selection: $specIndex) {
                    ForEach(specs.indices, id: \.self) { i in
                        Text(specs[i].name).tag(i)
                    }
                }
                .pickerStyle(.segmented)

                ToolPreviewBox(image: result, placeholder: "选一张人像照片，自动居中裁切到证件照比例")

                Text("输出尺寸 \(Int(specs[specIndex].size.width)) × \(Int(specs[specIndex].size.height)) px")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.45))

                ToolSaveButton(title: "保存证件照", image: result)
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }
}

// MARK: - 2. 证件照换底色

struct IDPhotoBGTool: View {
    @EnvironmentObject private var toast: ToastCenter

    @State private var image: UIImage?
    @State private var bgIndex = 0
    @State private var result: UIImage?
    @State private var working = false

    private let colors: [(name: String, color: UIColor)] = [
        ("白底", UIColor.white),
        ("蓝底", UIColor(red: 0.10, green: 0.47, blue: 0.95, alpha: 1)),
        ("红底", UIColor(red: 0.85, green: 0.15, blue: 0.18, alpha: 1))
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PickImageButton(image: $image, title: "选择需要换底的照片")

                Picker("底色", selection: $bgIndex) {
                    ForEach(colors.indices, id: \.self) { i in
                        Text(colors[i].name).tag(i)
                    }
                }
                .pickerStyle(.segmented)

                if working {
                    ProgressView().padding(.vertical, 6)
                }

                ToolPreviewBox(image: result ?? image, placeholder: "选照片后点「生成换底」")

                GradientButton(title: working ? "换底中…" : "生成换底",
                               systemImage: "wand.and.stars",
                               isLoading: working,
                               enabled: image != nil && !working) {
                    generate()
                }

                if result != nil {
                    ToolSaveButton(title: "保存换底照片", image: result)
                }

                Text("使用本机人像分割换底，适合纯色背景的半身证件照")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.38))
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }

    private func generate() {
        guard let image else { return }
        working = true
        result = nil
        let color = colors[bgIndex].color

        Task {
            let output = await ImageOps.replaceBackground(image, with: color)
            await MainActor.run {
                working = false
                result = output ?? image
                if output == nil {
                    toast.show("没识别到人像，换一张更清晰的照片试试")
                }
            }
        }
    }
}

// MARK: - 3. 图片压缩

struct CompressTool: View {
    @State private var image: UIImage?
    @State private var quality: Double = 0.6

    private var originalText: String {
        guard let image else { return "—" }
        return ImageOps.fileSizeText(ImageOps.jpegData(image, quality: 1.0))
    }

    private var compressedData: Data? {
        guard let image else { return nil }
        return ImageOps.jpegData(image, quality: CGFloat(quality))
    }

    private var compressedText: String {
        ImageOps.fileSizeText(compressedData)
    }

    private var resultImage: UIImage? {
        guard let data = compressedData else { return nil }
        return UIImage(data: data)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PickImageButton(image: $image, title: "选择要压缩的图片")

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("压缩质量")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.75))
                        Spacer()
                        Text("\(Int(quality * 100))%")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(DSTheme.systemBlue)
                    }
                    Slider(value: $quality, in: 0.05...1.0)
                        .tint(DSTheme.systemBlue)
                    HStack {
                        Text("原图 \(originalText)")
                        Spacer()
                        Text("压缩后 \(compressedText)")
                            .foregroundStyle(DSTheme.systemBlue)
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.45))
                }
                .padding(14)
                .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                ToolPreviewBox(image: resultImage ?? image, placeholder: "选一张图，拖动质量滑块看体积变化")

                ToolSaveButton(title: "保存压缩结果", image: resultImage)
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }
}

// MARK: - 4. 图片改尺寸

struct ResizeTool: View {
    @State private var image: UIImage?
    @State private var factor: Double = 0.5

    private var result: UIImage? {
        guard let image else { return nil }
        return ImageOps.scale(image, factor: CGFloat(factor))
    }

    private var sizeText: String {
        guard let result else { return "—" }
        return "\(Int(result.size.width)) × \(Int(result.size.height)) px"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PickImageButton(image: $image, title: "选择图片")

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("缩放比例")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.75))
                        Spacer()
                        Text("\(Int(factor * 100))%")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(DSTheme.systemBlue)
                    }
                    Slider(value: $factor, in: 0.1...2.0, step: 0.05)
                        .tint(DSTheme.systemBlue)
                    Text("输出尺寸：\(sizeText)")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.45))
                }
                .padding(14)
                .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                ToolPreviewBox(image: result ?? image, placeholder: "选一张图，拖动比例缩放")

                ToolSaveButton(title: "保存缩放结果", image: result)
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }
}

// MARK: - 5. 格式转换

struct ConvertTool: View {
    @State private var image: UIImage?
    @State private var toPNG = true

    private var outputData: Data? {
        guard let image else { return nil }
        return toPNG ? ImageOps.pngData(image) : ImageOps.jpegData(image, quality: 0.92)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PickImageButton(image: $image, title: "选择图片")

                Picker("目标格式", selection: $toPNG) {
                    Text("PNG").tag(true)
                    Text("JPEG").tag(false)
                }
                .pickerStyle(.segmented)

                ToolPreviewBox(image: image, placeholder: "选一张图，选择输出格式后保存")

                HStack {
                    Text("目标格式")
                    Spacer()
                    Text(toPNG ? "PNG（无损，可透明）" : "JPEG（质量 92%，体积小）")
                        .foregroundStyle(DSTheme.systemBlue)
                }
                .font(.system(size: 12))
                .foregroundStyle(Color.primary.opacity(0.5))
                .padding(.horizontal, 4)

                HStack {
                    Text("转换后大小")
                    Spacer()
                    Text(ImageOps.fileSizeText(outputData))
                        .foregroundStyle(DSTheme.systemBlue)
                }
                .font(.system(size: 12))
                .foregroundStyle(Color.primary.opacity(0.5))
                .padding(.horizontal, 4)

                ToolSaveButton(title: toPNG ? "保存为 PNG" : "保存为 JPEG", image: image)
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }
}

// MARK: - 6. 图片裁剪

struct CropTool: View {
    @State private var image: UIImage?
    @State private var ratioIndex = 0

    private let ratios: [(name: String, value: CGFloat)] = [
        ("1:1", 1),
        ("4:3", 4.0 / 3.0),
        ("3:4", 3.0 / 4.0),
        ("16:9", 16.0 / 9.0)
    ]

    private var result: UIImage? {
        guard let image else { return nil }
        return ImageOps.cropCenter(image, aspect: ratios[ratioIndex].value)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PickImageButton(image: $image, title: "选择图片")

                Picker("比例", selection: $ratioIndex) {
                    ForEach(ratios.indices, id: \.self) { i in
                        Text(ratios[i].name).tag(i)
                    }
                }
                .pickerStyle(.segmented)

                ToolPreviewBox(image: result ?? image, placeholder: "选一张图，选择比例后居中裁切")

                if let result {
                    Text("裁切结果 \(Int(result.size.width)) × \(Int(result.size.height)) px")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.45))
                }

                ToolSaveButton(title: "保存裁切结果", image: result)
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }
}

// MARK: - 7. 图片加水印

struct WatermarkTool: View {
    @State private var image: UIImage?
    @State private var text = "Greasy Tool"

    private var result: UIImage? {
        guard let image else { return nil }
        let mark = text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Greasy Tool" : text
        return ImageOps.watermark(image, text: mark)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PickImageButton(image: $image, title: "选择图片")

                TextField("水印文字", text: $text)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.primary)
                    .padding(12)
                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }

                ToolPreviewBox(image: result ?? image, placeholder: "选图后输入水印文字，预览在右下角")

                ToolSaveButton(title: "保存带水印图片", image: result)
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }
}

// MARK: - 8. 扫描件滤镜

struct ScanTool: View {
    @State private var image: UIImage?
    @State private var style = 0

    private var result: UIImage? {
        guard let image else { return nil }
        switch style {
        case 1: return ImageOps.grayscale(image) ?? image
        case 2: return ImageOps.documentEnhance(image) ?? image
        default: return image
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PickImageButton(image: $image, title: "选择文档 / 纸张照片")

                Picker("风格", selection: $style) {
                    Text("原图").tag(0)
                    Text("黑白").tag(1)
                    Text("增强").tag(2)
                }
                .pickerStyle(.segmented)

                ToolPreviewBox(image: result, placeholder: "选一张纸质文件照片，试试扫描滤镜")

                ToolSaveButton(title: "保存扫描件", image: result)
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }
}

// MARK: - 9. 二维码生成

struct QRGenTool: View {
    @State private var text = ""
    @State private var result: UIImage?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                TextField("输入文字或链接", text: $text)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.primary)
                    .padding(12)
                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                GradientButton(title: "生成二维码",
                               systemImage: "qrcode",
                               enabled: !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                    result = ImageOps.qrCode(from: text)
                }

                ToolPreviewBox(image: result, placeholder: "输入内容后点「生成二维码」")

                if result != nil {
                    ToolSaveButton(title: "保存二维码到相册", image: result)
                }
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }
}

// MARK: - 10. 二维码识别

struct QRScanTool: View {
    @State private var image: UIImage?
    @State private var results: [String] = []
    @State private var scanned = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PickImageButton(image: $image, title: "选择含二维码的图片") { picked in
                    results = ImageOps.detectQR(picked)
                    scanned = true
                }

                ToolPreviewBox(image: image, placeholder: "选一张带二维码的图，自动识别")

                if scanned {
                    if results.isEmpty {
                        Text("没有识别到二维码")
                            .font(.system(size: 13))
                            .foregroundStyle(Color.primary.opacity(0.45))
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(results, id: \.self) { value in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(value)
                                        .font(.system(size: 12.5))
                                        .foregroundStyle(Color.primary.opacity(0.85))
                                        .textSelection(.enabled)
                                    HStack(spacing: 10) {
                                        Button {
                                            UIPasteboard.general.string = value
                                        } label: {
                                            Label("复制内容", systemImage: "doc.on.doc")
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundStyle(DSTheme.systemBlue)
                                        }
                                        .buttonStyle(.plain)

                                        if let url = URL(string: value), value.lowercased().hasPrefix("http") {
                                            Button {
                                                UIApplication.shared.open(url)
                                            } label: {
                                                Label("打开链接", systemImage: "safari")
                                                    .font(.system(size: 12, weight: .semibold))
                                                    .foregroundStyle(DSTheme.systemBlue)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
        .toastHost()
    }
}

// MARK: - 11. 图片取色

struct ColorPickTool: View {
    @EnvironmentObject private var toast: ToastCenter

    @State private var image: UIImage?
    @State private var picked: UIColor?
    @State private var hex = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PickImageButton(image: $image, title: "选择图片")

                if let image {
                    GeometryReader { geo in
                        let container = geo.size
                        let scale = min(container.width / max(1, image.size.width),
                                        container.height / max(1, image.size.height))
                        let drawn = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                        let origin = CGPoint(x: (container.width - drawn.width) / 2,
                                             y: (container.height - drawn.height) / 2)

                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(width: container.width, height: container.height)
                            .contentShape(Rectangle())
                            .onTapGesture(coordinateSpace: .local) { location in
                                let px = (location.x - origin.x) / scale
                                let py = (location.y - origin.y) / scale
                                guard px >= 0, py >= 0, px < image.size.width, py < image.size.height else { return }
                                if let color = ImageOps.pixelColor(image, at: CGPoint(x: px, y: py)) {
                                    picked = color
                                    hex = hexString(color)
                                }
                            }
                    }
                    .frame(height: 300)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }

                    Text("点图片任意位置取色")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.4))

                    if let picked {
                        HStack(spacing: 12) {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(Color(uiColor: picked))
                                .frame(width: 54, height: 54)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                                }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(hex)
                                    .font(.system(size: 17, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color.primary)
                                Text("RGB \(rgbText(picked))")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(Color.primary.opacity(0.45))
                            }
                            Spacer(minLength: 0)
                            Button {
                                UIPasteboard.general.string = hex
                                toast.show("色值已复制")
                            } label: {
                                Text("复制")
                                    .font(.system(size: 12.5, weight: .semibold))
                                    .foregroundStyle(DSTheme.systemBlue)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(DSTheme.systemBlue.opacity(0.14), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(12)
                        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                } else {
                    ToolPreviewBox(image: nil, placeholder: "选一张图片，点图片任意位置取色")
                }
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }

    private func components(_ color: UIColor) -> (CGFloat, CGFloat, CGFloat) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: &a)
        return (r, g, b)
    }

    private func hexString(_ color: UIColor) -> String {
        let (r, g, b) = components(color)
        return String(format: "#%02X%02X%02X", Int(round(r * 255)), Int(round(g * 255)), Int(round(b * 255)))
    }

    private func rgbText(_ color: UIColor) -> String {
        let (r, g, b) = components(color)
        return "\(Int(round(r * 255))), \(Int(round(g * 255))), \(Int(round(b * 255)))"
    }
}

// MARK: - 12. 视频压缩

struct VideoCompressTool: View {
    @EnvironmentObject private var toast: ToastCenter

    @State private var item: PhotosPickerItem?
    @State private var presetIndex = 0
    @State private var working = false
    @State private var status = "选择一段视频开始压缩"
    @State private var inputSize: Int64 = 0

    private let presets: [(name: String, value: String)] = [
        ("中等质量", AVAssetExportPresetMediumQuality),
        ("低质量", AVAssetExportPresetLowQuality),
        ("640×480", AVAssetExportPreset640x480)
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PhotosPicker(selection: $item, matching: .videos, photoLibrary: .shared()) {
                    HStack(spacing: 6) {
                        Image(systemName: "video.on.rectangle")
                        Text("选择视频")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(DSTheme.systemBlue, in: Capsule())
                }
                .buttonStyle(.plain)

                Picker("压缩档位", selection: $presetIndex) {
                    ForEach(presets.indices, id: \.self) { i in
                        Text(presets[i].name).tag(i)
                    }
                }
                .pickerStyle(.segmented)

                VStack(alignment: .leading, spacing: 8) {
                    Text(status)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.75))
                    if inputSize > 0 {
                        Text("原视频 \(ByteCountFormatter.string(fromByteCount: inputSize, countStyle: .file))")
                            .font(.system(size: 11))
                            .foregroundStyle(Color.primary.opacity(0.45))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                GradientButton(title: working ? "压缩中…" : "开始压缩并保存",
                               systemImage: "arrow.down.right.and.arrow.up.left",
                               isLoading: working,
                               enabled: item != nil && !working) {
                    start()
                }

                Text("压缩后的视频会直接存入相册（替换前请自行备份原片）")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.38))
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
        .onChange(of: item) { newValue in
            guard let newValue else { return }
            Task {
                if let data = try? await newValue.loadTransferable(type: Data.self) {
                    await MainActor.run {
                        inputSize = Int64(data.count)
                        status = "已选择视频，点下面开始压缩"
                    }
                } else {
                    await MainActor.run { status = "读取视频失败，换一段试试" }
                }
            }
        }
    }

    private func start() {
        guard let item else { return }
        working = true
        status = "读取视频中…"
        let preset = presets[presetIndex].value

        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self) else {
                    throw ToolError.generic("读取视频失败")
                }
                await MainActor.run {
                    inputSize = Int64(data.count)
                    status = "压缩中，请稍候…"
                }
                let out = try await VideoOps.compress(data, preset: preset)
                let attrs = try? FileManager.default.attributesOfItem(atPath: out.path)
                let outSize = (attrs?[.size] as? NSNumber)?.int64Value ?? 0
                try await MediaSaver.saveVideoFile(out)
                await MainActor.run {
                    working = false
                    status = "完成：\(ByteCountFormatter.string(fromByteCount: inputSize, countStyle: .file)) → \(ByteCountFormatter.string(fromByteCount: outSize, countStyle: .file))，已存入相册"
                    toast.show("视频已压缩并保存到相册")
                }
            } catch {
                await MainActor.run {
                    working = false
                    status = "压缩失败：\(error.localizedDescription)"
                    toast.show(error.localizedDescription)
                }
            }
        }
    }
}
