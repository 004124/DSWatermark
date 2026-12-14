import SwiftUI

enum ToolKind: String, CaseIterable, Identifiable {
    case idPhoto
    case idPhotoBG
    case compress
    case resize
    case convert
    case crop
    case watermark
    case scan
    case qrGen
    case qrScan
    case colorPicker
    case videoCompress

    var id: String { rawValue }

    var title: String {
        switch self {
        case .idPhoto: return "证件照制作"
        case .idPhotoBG: return "证件照换底色"
        case .compress: return "图片压缩"
        case .resize: return "图片改尺寸"
        case .convert: return "格式转换"
        case .crop: return "图片裁剪"
        case .watermark: return "图片加水印"
        case .scan: return "扫描件滤镜"
        case .qrGen: return "二维码生成"
        case .qrScan: return "二维码识别"
        case .colorPicker: return "图片取色"
        case .videoCompress: return "视频压缩"
        }
    }

    var desc: String {
        switch self {
        case .idPhoto: return "1寸 / 小2寸 / 2寸"
        case .idPhotoBG: return "白 / 蓝 / 红底"
        case .compress: return "调质量，体积立减"
        case .resize: return "按比例改分辨率"
        case .convert: return "PNG ↔ JPEG"
        case .crop: return "1:1 / 4:3 / 16:9"
        case .watermark: return "右下角加文字"
        case .scan: return "黑白、增强对比"
        case .qrGen: return "文字转二维码"
        case .qrScan: return "从图片里读码"
        case .colorPicker: return "点图取 HEX 色值"
        case .videoCompress: return "中等 / 低质量导出"
        }
    }

    var icon: String {
        switch self {
        case .idPhoto: return "person.crop.rectangle"
        case .idPhotoBG: return "person.crop.rectangle.stack"
        case .compress: return "arrow.down.right.and.arrow.up.left"
        case .resize: return "aspectratio"
        case .convert: return "arrow.triangle.2.circlepath"
        case .crop: return "crop"
        case .watermark: return "textformat.alt"
        case .scan: return "doc.viewfinder"
        case .qrGen: return "qrcode"
        case .qrScan: return "qrcode.viewfinder"
        case .colorPicker: return "eyedropper"
        case .videoCompress: return "film.stack"
        }
    }

    var color: Color {
        switch self {
        case .idPhoto: return Color(red: 0.10, green: 0.47, blue: 0.95)
        case .idPhotoBG: return Color(red: 0.55, green: 0.36, blue: 0.96)
        case .compress: return Color(red: 0.13, green: 0.72, blue: 0.45)
        case .resize: return Color(red: 0.00, green: 0.62, blue: 0.72)
        case .convert: return Color(red: 0.95, green: 0.55, blue: 0.15)
        case .crop: return Color(red: 0.90, green: 0.30, blue: 0.42)
        case .watermark: return Color(red: 0.36, green: 0.40, blue: 0.90)
        case .scan: return Color(red: 0.32, green: 0.45, blue: 0.55)
        case .qrGen: return Color(red: 0.12, green: 0.52, blue: 0.95)
        case .qrScan: return Color(red: 0.20, green: 0.66, blue: 0.52)
        case .colorPicker: return Color(red: 0.92, green: 0.42, blue: 0.62)
        case .videoCompress: return Color(red: 0.58, green: 0.40, blue: 0.85)
        }
    }
}

struct ToolsTabView: View {
    @State private var selected: ToolKind?

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                header

                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(ToolKind.allCases) { tool in
                        Button {
                            selected = tool
                        } label: {
                            ToolCard(tool: tool)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text("所有工具都在本机离线处理，不会上传你的图片")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.35))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 130)
        }
        .fullScreenCover(item: $selected) { tool in
            ToolHostView(kind: tool)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("工具箱")
                .font(.system(size: 26, weight: .heavy))
                .foregroundStyle(Color.primary)
            Text("\(ToolKind.allCases.count) 个本地实用工具 · 点开即用")
                .font(.system(size: 12))
                .foregroundStyle(Color.primary.opacity(0.45))
        }
        .padding(.top, 4)
    }
}

struct ToolCard: View {
    let tool: ToolKind

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(tool.color.opacity(0.16))
                Image(systemName: tool.icon)
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(tool.color)
            }
            .frame(width: 46, height: 46)

            VStack(alignment: .leading, spacing: 3) {
                Text(tool.title)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(Color.primary.opacity(0.92))
                    .lineLimit(1)
                Text(tool.desc)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.primary.opacity(0.42))
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.07), lineWidth: 1)
        }
    }
}

struct ToolHostView: View {
    let kind: ToolKind
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()

                switch kind {
                case .idPhoto:
                    IDPhotoTool()
                case .idPhotoBG:
                    IDPhotoBGTool()
                case .compress:
                    CompressTool()
                case .resize:
                    ResizeTool()
                case .convert:
                    ConvertTool()
                case .crop:
                    CropTool()
                case .watermark:
                    WatermarkTool()
                case .scan:
                    ScanTool()
                case .qrGen:
                    QRGenTool()
                case .qrScan:
                    QRScanTool()
                case .colorPicker:
                    ColorPickTool()
                case .videoCompress:
                    VideoCompressTool()
                }
            }
            .navigationTitle(kind.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                        .foregroundStyle(DSTheme.systemBlue)
                }
            }
        }
        .toastHost()
    }
}
