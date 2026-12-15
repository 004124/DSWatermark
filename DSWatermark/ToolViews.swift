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
            .font(AppFont.s(size: 13, weight: .semibold))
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
                    .font(AppFont.s(size: 12))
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
                    await MainActor.run { toast.show(L("已保存到相册")) }
                } catch {
                    await MainActor.run { toast.show(error.localizedDescription) }
                }
            }
        }
    }
}

struct ToolChip: Identifiable {
    let id: Int
    let title: String
    var icon: String? = nil
    var color: Color? = nil
    var swatch: Color? = nil
}

struct ToolChipPicker: View {
    let options: [ToolChip]
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(options) { opt in
                let active = selection == opt.id
                Button {
                    selection = opt.id
                } label: {
                    HStack(spacing: 5) {
                        if let swatch = opt.swatch {
                            Circle()
                                .fill(swatch)
                                .frame(width: 13, height: 13)
                                .overlay {
                                    Circle().strokeBorder(Color.primary.opacity(0.28), lineWidth: 1)
                                }
                        } else if let icon = opt.icon {
                            Image(systemName: icon)
                                .font(AppFont.s(size: 12, weight: .semibold))
                                .foregroundStyle(opt.color ?? DSTheme.systemBlue)
                        }
                        Text(opt.title)
                            .font(AppFont.text(opt.title, size: 12.5, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .foregroundStyle(active ? Color.primary : Color.primary.opacity(0.55))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .padding(.horizontal, 4)
                    .background(Color.primary.opacity(active ? 0.10 : 0.04),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder((opt.color ?? DSTheme.systemBlue).opacity(active ? 0.55 : 0),
                                          lineWidth: 1)
                    }
                }
                .buttonStyle(.plain)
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
                PickImageButton(image: $image, title: L("选择一张正面照"))

                ToolChipPicker(options: [
                    ToolChip(id: 0, title: L("1寸"), icon: "person.crop.rectangle", color: Color(red: 0.10, green: 0.47, blue: 0.95)),
                    ToolChip(id: 1, title: L("小2寸"), icon: "person.crop.rectangle", color: Color(red: 0.55, green: 0.36, blue: 0.96)),
                    ToolChip(id: 2, title: L("2寸"), icon: "person.crop.rectangle", color: Color(red: 0.13, green: 0.72, blue: 0.45))
                ], selection: $specIndex)

                ToolPreviewBox(image: result, placeholder: "选一张人像照片，自动居中裁切到证件照比例")

                Label("输出尺寸 \(Int(specs[specIndex].size.width)) × \(Int(specs[specIndex].size.height)) px",
                      systemImage: "ruler")
                    .font(AppFont.s(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.45))

                ToolSaveButton(title: L("保存证件照"), image: result)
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
                PickImageButton(image: $image, title: L("选择需要换底的照片"))

                ToolChipPicker(options: [
                    ToolChip(id: 0, title: L("白底"), color: Color.primary.opacity(0.55), swatch: .white),
                    ToolChip(id: 1, title: L("蓝底"), color: Color(red: 0.10, green: 0.47, blue: 0.95),
                             swatch: Color(red: 0.10, green: 0.47, blue: 0.95)),
                    ToolChip(id: 2, title: L("红底"), color: Color(red: 0.85, green: 0.15, blue: 0.18),
                             swatch: Color(red: 0.85, green: 0.15, blue: 0.18))
                ], selection: $bgIndex)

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
                    ToolSaveButton(title: L("保存换底照片"), image: result)
                }

                Label(L("使用本机人像分割换底，适合纯色背景的半身证件照"), systemImage: "person.crop.rectangle")
                    .font(AppFont.s(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.42))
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
                    toast.show(L("没识别到人像，换一张更清晰的照片试试"))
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
                PickImageButton(image: $image, title: L("选择要压缩的图片"))

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Label(L("压缩质量"), systemImage: "slider.horizontal.3")
                            .font(AppFont.s(size: 13, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.75))
                        Spacer()
                        Text("\(Int(quality * 100))%")
                            .font(AppFont.s(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(DSTheme.systemBlue)
                    }
                    Slider(value: $quality, in: 0.05...1.0)
                        .tint(DSTheme.systemBlue)
                    HStack {
                        Label("原图 \(originalText)", systemImage: "photo")
                            .foregroundStyle(Color.primary.opacity(0.45))
                        Spacer()
                        Label("压缩后 \(compressedText)", systemImage: "arrow.down.right.and.arrow.up.left")
                            .foregroundStyle(DSTheme.systemBlue)
                    }
                    .font(AppFont.s(size: 11))
                }
                .padding(14)
                .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                ToolPreviewBox(image: resultImage ?? image, placeholder: "选一张图，拖动质量滑块看体积变化")

                ToolSaveButton(title: L("保存压缩结果"), image: resultImage)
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
                PickImageButton(image: $image, title: L("选择图片"))

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Label(L("缩放比例"), systemImage: "aspectratio")
                            .font(AppFont.s(size: 13, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.75))
                        Spacer()
                        Text("\(Int(factor * 100))%")
                            .font(AppFont.s(size: 13, weight: .semibold, design: .rounded))
                            .foregroundStyle(DSTheme.systemBlue)
                    }
                    Slider(value: $factor, in: 0.1...2.0, step: 0.05)
                        .tint(DSTheme.systemBlue)
                    Label("输出尺寸：\(sizeText)", systemImage: "ruler")
                        .font(AppFont.s(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.45))
                }
                .padding(14)
                .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                ToolPreviewBox(image: result ?? image, placeholder: "选一张图，拖动比例缩放")

                ToolSaveButton(title: L("保存缩放结果"), image: result)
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
                PickImageButton(image: $image, title: L("选择图片"))

                ToolChipPicker(options: [
                    ToolChip(id: 0, title: "PNG", icon: "photo", color: Color(red: 0.10, green: 0.47, blue: 0.95)),
                    ToolChip(id: 1, title: "JPEG", icon: "photo.fill", color: Color(red: 0.95, green: 0.55, blue: 0.15))
                ], selection: Binding(get: { toPNG ? 0 : 1 }, set: { toPNG = ($0 == 0) }))

                ToolPreviewBox(image: image, placeholder: "选一张图，选择输出格式后保存")

                HStack {
                    Label(L("目标格式"), systemImage: "doc")
                        .foregroundStyle(DSTheme.systemBlue)
                    Spacer()
                    Text(toPNG ? "PNG（无损，可透明）" : "JPEG（质量 92%，体积小）")
                        .foregroundStyle(DSTheme.systemBlue)
                }
                .font(AppFont.s(size: 12))
                .foregroundStyle(Color.primary.opacity(0.5))
                .padding(.horizontal, 4)

                HStack {
                    Label(L("转换后大小"), systemImage: "internaldrive")
                        .foregroundStyle(DSTheme.systemBlue)
                    Spacer()
                    Text(ImageOps.fileSizeText(outputData))
                        .foregroundStyle(DSTheme.systemBlue)
                }
                .font(AppFont.s(size: 12))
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
                PickImageButton(image: $image, title: L("选择图片"))

                ToolChipPicker(options: [
                    ToolChip(id: 0, title: "1:1", icon: "square", color: Color(red: 0.10, green: 0.47, blue: 0.95)),
                    ToolChip(id: 1, title: "4:3", icon: "rectangle", color: Color(red: 0.13, green: 0.72, blue: 0.45)),
                    ToolChip(id: 2, title: "3:4", icon: "rectangle.portrait", color: Color(red: 0.55, green: 0.36, blue: 0.96)),
                    ToolChip(id: 3, title: "16:9", icon: "rectangle", color: Color(red: 0.95, green: 0.55, blue: 0.15))
                ], selection: $ratioIndex)

                ToolPreviewBox(image: result ?? image, placeholder: "选一张图，选择比例后居中裁切")

                if let result {
                    Label("裁切结果 \(Int(result.size.width)) × \(Int(result.size.height)) px", systemImage: "crop")
                        .font(AppFont.s(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.45))
                }

                ToolSaveButton(title: L("保存裁切结果"), image: result)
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
                PickImageButton(image: $image, title: L("选择图片"))

                Label(L("水印文字"), systemImage: "textformat.alt")
                    .font(AppFont.s(size: 12.5, weight: .semibold))
                    .foregroundStyle(DSTheme.systemBlue)
                    .frame(maxWidth: .infinity, alignment: .leading)

                TextField(L("水印文字"), text: $text)
                    .font(AppFont.s(size: 15))
                    .foregroundStyle(Color.primary)
                    .padding(12)
                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }

                ToolPreviewBox(image: result ?? image, placeholder: "选图后输入水印文字，预览在右下角")

                ToolSaveButton(title: L("保存带水印图片"), image: result)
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
                PickImageButton(image: $image, title: L("选择文档 / 纸张照片"))

                ToolChipPicker(options: [
                    ToolChip(id: 0, title: L("原图"), icon: "photo", color: Color(red: 0.10, green: 0.47, blue: 0.95)),
                    ToolChip(id: 1, title: L("黑白"), icon: "circle.lefthalf.filled", color: Color.primary.opacity(0.65)),
                    ToolChip(id: 2, title: L("增强"), icon: "wand.and.stars", color: Color(red: 0.95, green: 0.55, blue: 0.15))
                ], selection: $style)

                ToolPreviewBox(image: result, placeholder: "选一张纸质文件照片，试试扫描滤镜")

                ToolSaveButton(title: L("保存扫描件"), image: result)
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
                Label(L("内容"), systemImage: "text.alignleft")
                    .font(AppFont.s(size: 12.5, weight: .semibold))
                    .foregroundStyle(DSTheme.systemBlue)
                    .frame(maxWidth: .infinity, alignment: .leading)

                TextField(L("输入文字或链接"), text: $text)
                    .font(AppFont.s(size: 15))
                    .foregroundStyle(Color.primary)
                    .padding(12)
                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                GradientButton(title: L("生成二维码"),
                               systemImage: "qrcode",
                               enabled: !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                    result = ImageOps.qrCode(from: text)
                }

                ToolPreviewBox(image: result, placeholder: "输入内容后点「生成二维码」")

                if result != nil {
                    ToolSaveButton(title: L("保存二维码到相册"), image: result)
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
                PickImageButton(image: $image, title: L("选择含二维码的图片")) { picked in
                    results = ImageOps.detectQR(picked)
                    scanned = true
                }

                ToolPreviewBox(image: image, placeholder: "选一张带二维码的图，自动识别")

                if scanned {
                    Label(L("识别结果"), systemImage: results.isEmpty ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                        .font(AppFont.s(size: 12.5, weight: .semibold))
                        .foregroundStyle(results.isEmpty ? Color.red : DSTheme.systemBlue)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    if results.isEmpty {
                        Text(L("没有识别到二维码"))
                            .font(AppFont.s(size: 13))
                            .foregroundStyle(Color.primary.opacity(0.45))
                    } else {
                        VStack(alignment: .leading, spacing: 10) {
                            ForEach(results, id: \.self) { value in
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(value)
                                        .font(AppFont.s(size: 12.5))
                                        .foregroundStyle(Color.primary.opacity(0.85))
                                        .textSelection(.enabled)
                                    HStack(spacing: 10) {
                                        Button {
                                            UIPasteboard.general.string = value
                                        } label: {
                                            Label(L("复制内容"), systemImage: "doc.on.doc")
                                                .font(AppFont.s(size: 12, weight: .semibold))
                                                .foregroundStyle(DSTheme.systemBlue)
                                        }
                                        .buttonStyle(.plain)

                                        if let url = URL(string: value), value.lowercased().hasPrefix("http") {
                                            Button {
                                                UIApplication.shared.open(url)
                                            } label: {
                                                Label(L("打开链接"), systemImage: "safari")
                                                    .font(AppFont.s(size: 12, weight: .semibold))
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
    @State private var rgbText = ""
    @State private var dragPoint: CGPoint?
    @State private var loupeImage: UIImage?
    @State private var recent: [String] = []

    private let loupeSize: CGFloat = 116
    private let loupeZoom: CGFloat = 4

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PickImageButton(image: $image, title: L("选择图片")) { _ in
                    picked = nil
                    hex = ""
                    rgbText = ""
                    dragPoint = nil
                    loupeImage = nil
                }

                if let image {
                    GeometryReader { geo in
                        let container = geo.size
                        let scale = min(container.width / max(1, image.size.width),
                                        container.height / max(1, image.size.height))
                        let drawn = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                        let origin = CGPoint(x: (container.width - drawn.width) / 2,
                                             y: (container.height - drawn.height) / 2)

                        ZStack(alignment: .topLeading) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFit()
                                .frame(width: container.width, height: container.height)

                            if let dragPoint {
                                loupe(color: picked ?? .gray)
                                    .position(dragPoint)
                                    .allowsHitTesting(false)
                            }
                        }
                        .frame(width: container.width, height: container.height)
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0, coordinateSpace: .local)
                                .onChanged { value in
                                    dragPoint = value.location
                                    sample(value.location, image: image, scale: scale, origin: origin)
                                }
                                .onEnded { _ in
                                    dragPoint = nil
                                    rememberCurrent()
                                }
                        )
                    }
                    .frame(height: 340)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }

                    Label(L("按住图片拖动，放大镜中心就是取色点"), systemImage: "eyedropper")
                        .font(AppFont.s(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.42))

                    if let picked {
                        resultCard(picked)
                    }

                    if !recent.isEmpty {
                        recentRow
                    }
                } else {
                    ToolPreviewBox(image: nil, placeholder: "选一张图片，按住拖动放大镜取色")
                }
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }

    /// 跟随手指的放大镜：中心十字就是取样点
    private func loupe(color: UIColor) -> some View {
        ZStack {
            if let loupeImage {
                Image(uiImage: loupeImage)
                    .resizable()
                    .interpolation(.none)
                    .frame(width: loupeSize, height: loupeSize)
            } else {
                Color.black
            }

            // 十字准星
            Rectangle()
                .fill(Color.white.opacity(0.75))
                .frame(width: 1, height: 14)
            Rectangle()
                .fill(Color.white.opacity(0.75))
                .frame(width: 14, height: 1)

            // 中心取样圈
            Circle()
                .strokeBorder(Color.white, lineWidth: 2)
                .frame(width: 18, height: 18)
            Circle()
                .strokeBorder(Color(uiColor: color), lineWidth: 2)
                .frame(width: 12, height: 12)
        }
        .frame(width: loupeSize, height: loupeSize)
        .clipShape(Circle())
        .overlay {
            Circle().strokeBorder(Color(uiColor: color), lineWidth: 5)
        }
        .overlay {
            Circle().strokeBorder(Color.white.opacity(0.9), lineWidth: 1.2)
        }
        .shadow(color: Color.black.opacity(0.35), radius: 10, x: 0, y: 4)
    }

    private func resultCard(_ color: UIColor) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(uiColor: color))
                .frame(width: 54, height: 54)
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                }
            VStack(alignment: .leading, spacing: 3) {
                Text(hex)
                    .font(AppFont.s(size: 17, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.primary)
                Text("RGB \(rgbText)")
                    .font(AppFont.s(size: 11, design: .monospaced))
                    .foregroundStyle(Color.primary.opacity(0.45))
            }
            Spacer(minLength: 0)
            Button {
                UIPasteboard.general.string = hex
                toast.show(L("色值已复制"))
            } label: {
                Text(L("复制"))
                    .font(AppFont.s(size: 12.5, weight: .semibold))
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

    private var recentRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(L("最近取色"), systemImage: "clock")
                .font(AppFont.s(size: 11, weight: .semibold))
                .foregroundStyle(Color.primary.opacity(0.42))
                .frame(maxWidth: .infinity, alignment: .leading)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(recent, id: \.self) { item in
                        Button {
                            UIPasteboard.general.string = item
                            toast.show("已复制 \(item)")
                        } label: {
                            Circle()
                                .fill(colorFromHex(item))
                                .frame(width: 32, height: 32)
                                .overlay {
                                    Circle().strokeBorder(Color.primary.opacity(0.15), lineWidth: 1)
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func sample(_ location: CGPoint, image: UIImage, scale: CGFloat, origin: CGPoint) {
        let px = (location.x - origin.x) / scale
        let py = (location.y - origin.y) / scale
        guard px >= 0, py >= 0, px < image.size.width, py < image.size.height else { return }
        guard let color = ImageOps.pixelColor(image, at: CGPoint(x: px, y: py)) else { return }
        picked = color
        hex = hexString(color)
        rgbText = rgb(color)
        loupeImage = makeLoupeCrop(image: image, px: px, py: py)
    }

    /// 以 (px,py) 为中心裁一块小图放大显示
    private func makeLoupeCrop(image: UIImage, px: CGFloat, py: CGFloat) -> UIImage? {
        let side = loupeSize / loupeZoom
        let half = side / 2
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            image.draw(in: CGRect(x: -(px - half), y: -(py - half),
                                  width: image.size.width * image.scale,
                                  height: image.size.height * image.scale))
        }
    }

    private func rememberCurrent() {
        guard !hex.isEmpty else { return }
        recent.removeAll { $0 == hex }
        recent.insert(hex, at: 0)
        if recent.count > 8 { recent = Array(recent.prefix(8)) }
    }

    private func colorFromHex(_ hex: String) -> Color {
        let raw = hex.replacingOccurrences(of: "#", with: "")
        var value: UInt64 = 0
        Scanner(string: raw).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b)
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

    private func rgb(_ color: UIColor) -> String {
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
                        Text(L("选择视频"))
                    }
                    .font(AppFont.s(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(DSTheme.systemBlue, in: Capsule())
                }
                .buttonStyle(.plain)

                ToolChipPicker(options: [
                    ToolChip(id: 0, title: L("中等"), icon: "film", color: Color(red: 0.58, green: 0.40, blue: 0.85)),
                    ToolChip(id: 1, title: L("低质量"), icon: "arrow.down.right.and.arrow.up.left", color: Color(red: 0.13, green: 0.72, blue: 0.45)),
                    ToolChip(id: 2, title: "640×480", icon: "aspectratio", color: Color(red: 0.10, green: 0.47, blue: 0.95))
                ], selection: $presetIndex)

                VStack(alignment: .leading, spacing: 8) {
                    Label(status, systemImage: working ? "hourglass" : "info.circle.fill")
                        .font(AppFont.s(size: 13, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.75))
                    if inputSize > 0 {
                        Label("原视频 \(ByteCountFormatter.string(fromByteCount: inputSize, countStyle: .file))", systemImage: "film")
                            .font(AppFont.s(size: 11))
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

                Text(L("压缩后的视频会直接存入相册（替换前请自行备份原片）"))
                    .font(AppFont.s(size: 11))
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
                    toast.show(L("视频已压缩并保存到相册"))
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

// MARK: - 13. 图片旋转翻转

struct RotateTool: View {
    @State private var image: UIImage?
    @State private var result: UIImage?

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PickImageButton(image: $image, title: L("选择图片")) { picked in
                    result = picked
                }

                ToolPreviewBox(image: result ?? image, placeholder: "选一张图，用下面的按钮旋转或翻转")

                if result != nil {
                    HStack(spacing: 10) {
                        ActionChip(title: L("左转 90°"), systemImage: "rotate.left", tint: DSTheme.systemBlue) {
                            if let current = result { result = ImageOps.rotated(current, clockwise: false) }
                        }
                        ActionChip(title: L("右转 90°"), systemImage: "rotate.right", tint: DSTheme.systemBlue) {
                            if let current = result { result = ImageOps.rotated(current, clockwise: true) }
                        }
                        ActionChip(title: L("水平翻转"), systemImage: "arrow.left.and.right.righttriangle.left.righttriangle.right", tint: DSTheme.systemBlue) {
                            if let current = result { result = ImageOps.flipped(current, horizontal: true) }
                        }
                        ActionChip(title: L("垂直翻转"), systemImage: "arrow.up.and.down.righttriangle.up.righttriangle.down", tint: DSTheme.systemBlue) {
                            if let current = result { result = ImageOps.flipped(current, horizontal: false) }
                        }
                    }

                    if let result {
                        Label("当前结果 \(Int(result.size.width)) × \(Int(result.size.height)) px",
                              systemImage: "ruler")
                            .font(AppFont.s(size: 11))
                            .foregroundStyle(Color.primary.opacity(0.45))
                    }

                    ToolSaveButton(title: L("保存旋转结果"), image: result)
                }
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }
}

// MARK: - 14. 图片模糊

struct BlurTool: View {
    @State private var image: UIImage?
    @State private var radius: Double = 12

    private var result: UIImage? {
        guard let image else { return nil }
        return ImageOps.blurred(image, radius: CGFloat(radius)) ?? image
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                PickImageButton(image: $image, title: L("选择图片"))

                VStack(alignment: .leading, spacing: 8) {
                    Label(L("模糊强度"), systemImage: "camera.filters")
                        .font(AppFont.s(size: 13, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.75))
                    Slider(value: $radius, in: 0...60, step: 1)
                        .tint(DSTheme.systemBlue)
                    HStack {
                        Label(L("半径"), systemImage: "circle.dotted")
                            .font(AppFont.s(size: 11))
                            .foregroundStyle(Color.primary.opacity(0.45))
                        Spacer()
                        Text("\(Int(radius)) px")
                            .font(AppFont.s(size: 12, weight: .semibold, design: .rounded))
                            .foregroundStyle(DSTheme.systemBlue)
                    }
                }
                .padding(14)
                .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                ToolPreviewBox(image: result ?? image, placeholder: "选一张图，拖动滑块调整模糊程度")

                ToolSaveButton(title: L("保存模糊结果"), image: result)
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }
}

// MARK: - 15. Base64 编解码

struct Base64Tool: View {
    @EnvironmentObject private var toast: ToastCenter

    @State private var input = ""
    @State private var output = ""
    @State private var isError = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                Label(L("输入内容"), systemImage: "text.alignleft")
                    .font(AppFont.s(size: 12.5, weight: .semibold))
                    .foregroundStyle(DSTheme.systemBlue)
                    .frame(maxWidth: .infinity, alignment: .leading)

                TextEditor(text: $input)
                    .font(AppFont.s(size: 14, design: .monospaced))
                    .foregroundStyle(Color.primary)
                    .scrollContentBackground(.hidden)
                    .frame(height: 120)
                    .padding(10)
                    .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                HStack(spacing: 10) {
                    GradientButton(title: L("编码"), systemImage: "lock.fill",
                                   enabled: !input.isEmpty) {
                        encode()
                    }
                    GradientButton(title: L("解码"), systemImage: "lock.open.fill",
                                   enabled: !input.isEmpty) {
                        decode()
                    }
                }

                Label(L("结果"), systemImage: isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                    .font(AppFont.s(size: 12.5, weight: .semibold))
                    .foregroundStyle(isError ? Color.red : DSTheme.systemBlue)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ScrollView {
                    Text(output.isEmpty ? "结果会显示在这里" : output)
                        .font(AppFont.s(size: 13, design: .monospaced))
                        .foregroundStyle(output.isEmpty ? Color.primary.opacity(0.35) : Color.primary.opacity(0.85))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                }
                .frame(height: 140)
                .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                if !output.isEmpty {
                    HStack(spacing: 10) {
                        ActionChip(title: L("复制结果"), systemImage: "doc.on.doc.fill", tint: DSTheme.systemBlue) {
                            UIPasteboard.general.string = output
                            toast.show(L("结果已复制"))
                        }
                        ActionChip(title: L("清空"), systemImage: "trash") {
                            input = ""
                            output = ""
                            isError = false
                        }
                    }
                }
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }

    private func encode() {
        let data = Data(input.utf8)
        output = data.base64EncodedString()
        isError = false
    }

    private func decode() {
        let cleaned = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if let data = Data(base64Encoded: cleaned, options: [.ignoreUnknownCharacters]),
           let text = String(data: data, encoding: .utf8) {
            output = text
            isError = false
        } else {
            output = "不是有效的 Base64 内容"
            isError = true
        }
    }
}

// MARK: - 16. 时间戳转换

struct TimestampTool: View {
    @EnvironmentObject private var toast: ToastCenter

    @State private var now = Date()
    @State private var tsInput = ""
    @State private var dateResult = ""
    @State private var pickDate = Date()

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                GlassCard(padding: 14, corner: 18, style: .solid, shadow: false) {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(L("当前时间"), systemImage: "clock.fill")
                            .font(AppFont.s(size: 12.5, weight: .semibold))
                            .foregroundStyle(DSTheme.systemBlue)
                        Text("\(Int(now.timeIntervalSince1970))")
                            .font(AppFont.s(size: 22, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.primary)
                        Text(now.formatted(date: .numeric, time: .standard))
                            .font(AppFont.s(size: 11))
                            .foregroundStyle(Color.primary.opacity(0.45))
                        Button {
                            UIPasteboard.general.string = "\(Int(now.timeIntervalSince1970))"
                            toast.show(L("时间戳已复制"))
                        } label: {
                            Label(L("复制时间戳"), systemImage: "doc.on.doc")
                                .font(AppFont.s(size: 12, weight: .semibold))
                                .foregroundStyle(DSTheme.systemBlue)
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Label(L("时间戳 → 时间"), systemImage: "arrow.right.circle")
                        .font(AppFont.s(size: 12.5, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)

                    TextField(L("输入秒或毫秒时间戳，如 1797220360"), text: $tsInput)
                        .font(AppFont.s(size: 14, design: .monospaced))
                        .foregroundStyle(Color.primary)
                        .keyboardType(.numberPad)
                        .padding(12)
                        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                    GradientButton(title: L("转换"), systemImage: "arrow.triangle.2.circlepath",
                                   enabled: !tsInput.isEmpty) {
                        convert()
                    }

                    if !dateResult.isEmpty {
                        Label(dateResult, systemImage: "calendar")
                            .font(AppFont.s(size: 13, weight: .medium))
                            .foregroundStyle(Color.primary.opacity(0.85))
                            .textSelection(.enabled)
                    }
                }
                .padding(14)
                .background(Color(uiColor: .secondarySystemBackground).opacity(0.5),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(alignment: .leading, spacing: 10) {
                    Label(L("时间 → 时间戳"), systemImage: "calendar.badge.clock")
                        .font(AppFont.s(size: 12.5, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)

                    DatePicker("选择时间", selection: $pickDate)
                        .datePickerStyle(.compact)
                        .font(AppFont.s(size: 13))

                    HStack {
                        Text("\(Int(pickDate.timeIntervalSince1970))")
                            .font(AppFont.s(size: 15, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color.primary)
                            .textSelection(.enabled)
                        Spacer()
                        Button {
                            UIPasteboard.general.string = "\(Int(pickDate.timeIntervalSince1970))"
                            toast.show(L("时间戳已复制"))
                        } label: {
                            Label(L("复制"), systemImage: "doc.on.doc")
                                .font(AppFont.s(size: 12, weight: .semibold))
                                .foregroundStyle(DSTheme.systemBlue)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(14)
                .background(Color(uiColor: .secondarySystemBackground).opacity(0.5),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
        .onReceive(timer) { value in
            now = value
        }
    }

    private func convert() {
        let raw = tsInput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Double(raw) else {
            dateResult = "请输入纯数字时间戳"
            return
        }
        // 13 位按毫秒处理
        let seconds = value > 100_000_000_000 ? value / 1000 : value
        let date = Date(timeIntervalSince1970: seconds)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        dateResult = formatter.string(from: date)
    }
}

// MARK: - 17. 颜色格式转换

struct ColorConvertTool: View {
    @EnvironmentObject private var toast: ToastCenter

    @State private var hexInput = "#007AFF"
    @State private var color = Color(red: 0.0, green: 0.478, blue: 1.0)
    @State private var rgbText = "0, 122, 255"
    @State private var uiColorText = "UIColor(red: 0/255, green: 122/255, blue: 255/255, alpha: 1)"
    @State private var valid = true

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(color)
                    .frame(height: 120)
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
                    }

                VStack(alignment: .leading, spacing: 8) {
                    Label(L("输入颜色（HEX 或 RGB）"), systemImage: "eyedropper.halffull")
                        .font(AppFont.s(size: 12.5, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)

                    TextField(L("如 #007AFF 或 0,122,255"), text: $hexInput)
                        .font(AppFont.s(size: 14, design: .monospaced))
                        .foregroundStyle(Color.primary)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .padding(12)
                        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .onSubmit { parse() }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                GradientButton(title: L("转换"), systemImage: "paintpalette.fill",
                               enabled: !hexInput.isEmpty) {
                    parse()
                }

                if !valid {
                    Label(L("格式无法识别，试试 #RRGGBB 或 r,g,b"), systemImage: "exclamationmark.triangle.fill")
                        .font(AppFont.s(size: 12))
                        .foregroundStyle(Color.red)
                }

                VStack(spacing: 10) {
                    resultRow(title: "HEX", value: hexText, icon: "number")
                    resultRow(title: "RGB", value: rgbText, icon: "drop.fill")
                    resultRow(title: "UIColor", value: uiColorText, icon: "swatchpalette")
                }
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
        .onAppear { parse() }
    }

    private var hexText: String {
        let c = components
        return String(format: "#%02X%02X%02X", Int(round(c.0 * 255)), Int(round(c.1 * 255)), Int(round(c.2 * 255)))
    }

    private var components: (CGFloat, CGFloat, CGFloat) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        return (r, g, b)
    }

    private func resultRow(title: String, value: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Label(title, systemImage: icon)
                .font(AppFont.s(size: 11.5, weight: .semibold))
                .foregroundStyle(Color.primary.opacity(0.45))
                .frame(width: 86, alignment: .leading)
            Text(value)
                .font(AppFont.s(size: 12, design: .monospaced))
                .foregroundStyle(Color.primary.opacity(0.88))
                .textSelection(.enabled)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            Spacer(minLength: 0)
            Button {
                UIPasteboard.general.string = value
                toast.show("\(title) 已复制")
            } label: {
                Image(systemName: "doc.on.doc")
                    .font(AppFont.s(size: 13, weight: .semibold))
                    .foregroundStyle(DSTheme.systemBlue)
                    .frame(width: 30, height: 30)
                    .background(DSTheme.systemBlue.opacity(0.12), in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(10)
        .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func parse() {
        let raw = hexInput.trimmingCharacters(in: .whitespacesAndNewlines)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        var parsed = false

        if raw.hasPrefix("#") || (raw.count == 6 && raw.allSatisfy { $0.isHexDigit }) {
            let hex = raw.replacingOccurrences(of: "#", with: "")
            var value: UInt64 = 0
            if hex.count == 6, Scanner(string: hex).scanHexInt64(&value) {
                r = CGFloat((value >> 16) & 0xFF) / 255
                g = CGFloat((value >> 8) & 0xFF) / 255
                b = CGFloat(value & 0xFF) / 255
                parsed = true
            }
        } else {
            let parts = raw.split(whereSeparator: { $0 == "," || $0 == " " }).compactMap { Double($0) }
            if parts.count >= 3, parts[0] >= 0, parts[0] <= 255, parts[1] >= 0, parts[1] <= 255, parts[2] >= 0, parts[2] <= 255 {
                r = CGFloat(parts[0]) / 255
                g = CGFloat(parts[1]) / 255
                b = CGFloat(parts[2]) / 255
                parsed = true
            }
        }

        valid = parsed
        guard parsed else { return }
        color = Color(red: Double(r), green: Double(g), blue: Double(b))
        rgbText = "\(Int(round(r * 255))), \(Int(round(g * 255))), \(Int(round(b * 255)))"
        uiColorText = "UIColor(red: \(Int(round(r * 255)))/255, green: \(Int(round(g * 255)))/255, blue: \(Int(round(b * 255)))/255, alpha: 1)"
    }
}

// MARK: - 18. 随机密码生成

struct PasswordTool: View {
    @EnvironmentObject private var toast: ToastCenter

    @State private var length: Double = 16
    @State private var useUpper = true
    @State private var useDigits = true
    @State private var useSymbols = true
    @State private var result = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                Label(L("生成结果"), systemImage: "key.fill")
                    .font(AppFont.s(size: 12.5, weight: .semibold))
                    .foregroundStyle(DSTheme.systemBlue)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Text(result.isEmpty ? "点下面「生成密码」" : result)
                    .font(AppFont.s(size: 17, weight: .semibold, design: .monospaced))
                    .foregroundStyle(result.isEmpty ? Color.primary.opacity(0.35) : Color.primary)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity)
                    .padding(16)
                    .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }

                VStack(alignment: .leading, spacing: 8) {
                    Label(L("长度"), systemImage: "ruler")
                        .font(AppFont.s(size: 13, weight: .medium))
                        .foregroundStyle(Color.primary.opacity(0.75))
                    Slider(value: $length, in: 6...32, step: 1)
                        .tint(DSTheme.systemBlue)
                    Text("\(Int(length)) 位")
                        .font(AppFont.s(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(DSTheme.systemBlue)
                }
                .padding(14)
                .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                VStack(spacing: 4) {
                    Toggle(isOn: $useUpper) {
                        Label(L("包含大写字母 A-Z"), systemImage: "textformat.abc")
                            .font(AppFont.s(size: 13))
                    }
                    .tint(DSTheme.systemBlue)
                    Toggle(isOn: $useDigits) {
                        Label(L("包含数字 0-9"), systemImage: "number")
                            .font(AppFont.s(size: 13))
                    }
                    .tint(DSTheme.systemBlue)
                    Toggle(isOn: $useSymbols) {
                        Label(L("包含符号 !@#$"), systemImage: "asterisk")
                            .font(AppFont.s(size: 13))
                    }
                    .tint(DSTheme.systemBlue)
                }
                .padding(14)
                .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                GradientButton(title: L("生成密码"), systemImage: "arrow.clockwise") {
                    result = makePassword()
                }

                if !result.isEmpty {
                    ActionChip(title: L("复制密码"), systemImage: "doc.on.doc.fill", tint: DSTheme.systemBlue) {
                        UIPasteboard.general.string = result
                        toast.show(L("密码已复制"))
                    }
                }
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }

    private func makePassword() -> String {
        var pool = "abcdefghijklmnopqrstuvwxyz"
        if useUpper { pool += "ABCDEFGHIJKLMNOPQRSTUVWXYZ" }
        if useDigits { pool += "0123456789" }
        if useSymbols { pool += "!@#$%^&*()-_=+[]{}<>?" }

        let count = Int(length)
        let chars = Array(pool)
        var output = ""
        for _ in 0..<count {
            if chars.isEmpty { break }
            let index = Int.random(in: 0..<chars.count)
            output.append(chars[index])
        }
        guard !output.isEmpty else { return L("请至少勾选一项字符类型") }
        return output
    }
}

// MARK: - 19. 人民币大写

struct RmbUpperTool: View {
    @EnvironmentObject private var toast: ToastCenter

    @State private var input = ""
    @State private var output = ""
    @State private var errorText = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                Label(L("输入金额"), systemImage: "yensign.circle")
                    .font(AppFont.s(size: 12.5, weight: .semibold))
                    .foregroundStyle(DSTheme.systemBlue)
                    .frame(maxWidth: .infinity, alignment: .leading)

                TextField(L("如 1234.56"), text: $input)
                    .font(AppFont.s(size: 18, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.primary)
                    .keyboardType(.decimalPad)
                    .padding(14)
                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }

                GradientButton(title: L("转换大写"), systemImage: "textformat.123",
                               enabled: !input.trimmingCharacters(in: .whitespaces).isEmpty) {
                    convert()
                }

                if !errorText.isEmpty {
                    Label(errorText, systemImage: "exclamationmark.triangle.fill")
                        .font(AppFont.s(size: 12))
                        .foregroundStyle(Color.red)
                }

                if !output.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(L("大写金额"), systemImage: "doc.text.fill")
                            .font(AppFont.s(size: 12, weight: .semibold))
                            .foregroundStyle(DSTheme.systemBlue)
                        Text(output)
                            .font(AppFont.s(size: 18, weight: .bold))
                            .foregroundStyle(Color.primary)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            UIPasteboard.general.string = output
                            toast.show(L("已复制大写金额"))
                        } label: {
                            Label(L("复制结果"), systemImage: "doc.on.doc")
                                .font(AppFont.s(size: 12, weight: .semibold))
                                .foregroundStyle(DSTheme.systemBlue)
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                Label(L("支持到亿级，自动四舍五入到分"), systemImage: "info.circle")
                    .font(AppFont.s(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.4))
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }

    private func convert() {
        errorText = ""
        output = ""
        let raw = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Double(raw), value >= 0, value < 1e16 else {
            errorText = "请输入 0 ~ 1e16 之间的数字"
            return
        }
        output = RmbConverter.uppercase(value)
    }
}

enum RmbConverter {
    static func uppercase(_ amount: Double) -> String {
        let digits = ["零", "壹", "贰", "叁", "肆", "伍", "陆", "柒", "捌", "玖"]
        let units = ["", "拾", "佰", "仟"]
        let bigUnits = ["", "万", "亿", "万亿"]

        var cents = Int((amount * 100).rounded())
        if cents <= 0 { return L("零元整") }
        let yuan = cents / 100
        let jiao = (cents / 10) % 10
        let fen = cents % 10

        func groupText(_ group: Int) -> String {
            let chars = Array(String(format: "%04d", group))
            var out = ""
            var zeroPending = false
            for (i, ch) in chars.enumerated() {
                guard let d = Int(String(ch)) else { continue }
                let unit = units[3 - i]
                if d == 0 {
                    zeroPending = true
                } else {
                    if zeroPending && !out.isEmpty { out += "零" }
                    zeroPending = false
                    out += digits[d] + unit
                }
            }
            return out
        }

        var result = ""
        if yuan > 0 {
            var groups: [Int] = []
            var n = yuan
            while n > 0 {
                groups.append(n % 10000)
                n /= 10000
            }
            for i in stride(from: groups.count - 1, through: 0, by: -1) {
                let g = groups[i]
                if g == 0 { continue }
                if !result.isEmpty && g < 1000 { result += "零" }
                result += groupText(g) + bigUnits[i]
            }
            result += "元"
        }

        if jiao == 0 && fen == 0 {
            result += "整"
        } else {
            if jiao > 0 {
                result += digits[jiao] + "角"
            } else if yuan > 0 {
                result += "零"
            }
            if fen > 0 {
                result += digits[fen] + "分"
            }
        }
        return result
    }
}

// MARK: - 20. 字数统计

struct WordCountTool: View {
    @State private var input = ""

    private var stats: [(String, String, String)] {
        let text = input
        let chars = text.count
        let noSpace = text.filter { !$0.isWhitespace && !$0.isNewline }.count
        let lines = text.isEmpty ? 0 : text.components(separatedBy: .newlines).count
        let bytes = text.utf8.count
        let cjk = text.unicodeScalars.filter { (0x4E00...0x9FFF).contains($0.value) }.count
        return [
            ("字符数", "\(chars)", "textformat.abc"),
            ("不含空白", "\(noSpace)", "text.word.spacing"),
            ("中文字数", "\(cjk)", "character.book.closed"),
            ("行数", "\(lines)", "list.number"),
            ("UTF-8 字节", "\(bytes)", "internaldrive"),
            ("单词数", "\(wordCount(text))", "captions.bubble")
        ]
    }

    private func wordCount(_ text: String) -> Int {
        var count = 0
        var inWord = false
        for ch in text {
            if ch.isLetter || ch.isNumber {
                if !inWord { count += 1; inWord = true }
            } else {
                inWord = false
            }
        }
        return count
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                Label(L("输入文本"), systemImage: "text.alignleft")
                    .font(AppFont.s(size: 12.5, weight: .semibold))
                    .foregroundStyle(DSTheme.systemBlue)
                    .frame(maxWidth: .infinity, alignment: .leading)

                TextEditor(text: $input)
                    .font(AppFont.s(size: 14))
                    .foregroundStyle(Color.primary)
                    .scrollContentBackground(.hidden)
                    .frame(height: 180)
                    .padding(10)
                    .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }

                VStack(spacing: 8) {
                    ForEach(stats, id: \.0) { item in
                        HStack(spacing: 10) {
                            Label(item.0, systemImage: item.2)
                                .font(AppFont.s(size: 12, weight: .medium))
                                .foregroundStyle(Color.primary.opacity(0.55))
                            Spacer()
                            Text(item.1)
                                .font(AppFont.s(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(DSTheme.systemBlue)
                        }
                        .padding(10)
                        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }

                if !input.isEmpty {
                    ActionChip(title: L("清空文本"), systemImage: "trash", tint: Color.red) {
                        input = ""
                    }
                }
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }
}

// MARK: - 21. JSON 格式化

struct JsonTool: View {
    @EnvironmentObject private var toast: ToastCenter

    @State private var input = ""
    @State private var output = ""
    @State private var errorText = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                Label(L("输入 JSON"), systemImage: "curlybraces")
                    .font(AppFont.s(size: 12.5, weight: .semibold))
                    .foregroundStyle(DSTheme.systemBlue)
                    .frame(maxWidth: .infinity, alignment: .leading)

                TextEditor(text: $input)
                    .font(AppFont.s(size: 13, design: .monospaced))
                    .foregroundStyle(Color.primary)
                    .scrollContentBackground(.hidden)
                    .frame(height: 160)
                    .padding(10)
                    .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()

                HStack(spacing: 10) {
                    GradientButton(title: L("格式化"), systemImage: "text.line.spacing") {
                        process(pretty: true)
                    }
                    GradientButton(title: L("压缩"), systemImage: "arrow.down.right.and.arrow.up.left") {
                        process(pretty: false)
                    }
                }
                .opacity(input.isEmpty ? 0.5 : 1)
                .disabled(input.isEmpty)

                if !errorText.isEmpty {
                    Label(errorText, systemImage: "exclamationmark.triangle.fill")
                        .font(AppFont.s(size: 12))
                        .foregroundStyle(Color.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if !output.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label(L("结果"), systemImage: "checkmark.circle.fill")
                                .font(AppFont.s(size: 12.5, weight: .semibold))
                                .foregroundStyle(DSTheme.systemBlue)
                            Spacer()
                            Button {
                                UIPasteboard.general.string = output
                                toast.show(L("结果已复制"))
                            } label: {
                                Label(L("复制"), systemImage: "doc.on.doc")
                                    .font(AppFont.s(size: 12, weight: .semibold))
                                    .foregroundStyle(DSTheme.systemBlue)
                            }
                            .buttonStyle(.plain)
                        }
                        Text(output)
                            .font(AppFont.s(size: 12, design: .monospaced))
                            .foregroundStyle(Color.primary.opacity(0.85))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(12)
                    .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }

    private func process(pretty: Bool) {
        errorText = ""
        output = ""
        let raw = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = raw.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]) else {
            errorText = "不是合法的 JSON"
            return
        }
        let options: JSONSerialization.WritingOptions = pretty
            ? [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
            : [.sortedKeys, .withoutEscapingSlashes]
        guard let out = try? JSONSerialization.data(withJSONObject: object, options: options),
              let text = String(data: out, encoding: .utf8) else {
            errorText = "处理失败"
            return
        }
        output = text
    }
}

// MARK: - 22. 摩斯电码

struct MorseTool: View {
    @EnvironmentObject private var toast: ToastCenter

    @State private var input = ""
    @State private var output = ""

    private static let table: [Character: String] = [
        "A": ".-", "B": "-...", "C": "-.-.", "D": "-..", "E": ".", "F": "..-.",
        "G": "--.", "H": "....", "I": "..", "J": ".---", "K": "-.-", "L": ".-..",
        "M": "--", "N": "-.", "O": "---", "P": ".--.", "Q": "--.-", "R": ".-.",
        "S": "...", "T": "-", "U": "..-", "V": "...-", "W": ".--", "X": "-..-",
        "Y": "-.--", "Z": "--..",
        "0": "-----", "1": ".----", "2": "..---", "3": "...--", "4": "....-",
        "5": ".....", "6": "-....", "7": "--...", "8": "---..", "9": "----."
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 14) {
                Label(L("输入英文或数字"), systemImage: "waveform")
                    .font(AppFont.s(size: 12.5, weight: .semibold))
                    .foregroundStyle(DSTheme.systemBlue)
                    .frame(maxWidth: .infinity, alignment: .leading)

                TextField("SOS 123", text: $input)
                    .font(AppFont.s(size: 16, design: .monospaced))
                    .foregroundStyle(Color.primary)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .padding(14)
                    .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                    }

                GradientButton(title: L("转换电码"), systemImage: "arrow.right.arrow.left",
                               enabled: !input.trimmingCharacters(in: .whitespaces).isEmpty) {
                    output = encode(input)
                }

                if !output.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(L("摩斯电码"), systemImage: "waveform.path.ecg")
                            .font(AppFont.s(size: 12, weight: .semibold))
                            .foregroundStyle(DSTheme.systemBlue)
                        Text(output)
                            .font(AppFont.s(size: 15, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color.primary)
                            .textSelection(.enabled)
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            UIPasteboard.general.string = output
                            toast.show(L("摩斯电码已复制"))
                        } label: {
                            Label(L("复制结果"), systemImage: "doc.on.doc")
                                .font(AppFont.s(size: 12, weight: .semibold))
                                .foregroundStyle(DSTheme.systemBlue)
                        }
                        .buttonStyle(.plain)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                Label(L("字母之间用空格分隔，单词之间用 / 分隔；中文会跳过"), systemImage: "info.circle")
                    .font(AppFont.s(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.4))
            }
            .padding(.horizontal, toolHorizontalPadding)
            .padding(.vertical, 16)
        }
    }

    private func encode(_ text: String) -> String {
        let parts = text.uppercased().split(separator: " ", omittingEmptySubsequences: true)
        var words: [String] = []
        for word in parts {
            var codes: [String] = []
            for ch in word {
                if let code = MorseTool.table[ch] { codes.append(code) }
            }
            if !codes.isEmpty { words.append(codes.joined(separator: " ")) }
        }
        return words.joined(separator: " / ")
    }
}
