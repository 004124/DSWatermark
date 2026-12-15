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
    case rotate
    case blur
    case base64
    case timestamp
    case colorConvert
    case password
    case rmbUpper
    case wordCount
    case jsonFormat
    case morse
    case channels
    case qishui
    case netease

    var id: String { rawValue }

    var title: String {
        switch self {
        case .idPhoto: return L("证件照制作")
        case .idPhotoBG: return L("证件照换底色")
        case .compress: return L("图片压缩")
        case .resize: return L("图片改尺寸")
        case .convert: return L("格式转换")
        case .crop: return L("图片裁剪")
        case .watermark: return L("图片加水印")
        case .scan: return L("扫描件滤镜")
        case .qrGen: return L("二维码生成")
        case .qrScan: return L("二维码识别")
        case .colorPicker: return L("图片取色")
        case .videoCompress: return L("视频压缩")
        case .rotate: return L("旋转翻转")
        case .blur: return L("图片模糊")
        case .base64: return L("Base64 编解码")
        case .timestamp: return L("时间戳转换")
        case .colorConvert: return L("颜色转换")
        case .password: return L("随机密码")
        case .rmbUpper: return L("人民币大写")
        case .wordCount: return L("字数统计")
        case .jsonFormat: return L("JSON 格式化")
        case .morse: return L("摩斯电码")
        case .channels: return L("视频号解析")
        case .qishui: return L("汽水音乐解析")
        case .netease: return L("网易云音乐解析")
        }
    }

    var desc: String {
        switch self {
        case .idPhoto: return L("1寸 / 小2寸 / 2寸")
        case .idPhotoBG: return L("白 / 蓝 / 红底")
        case .compress: return L("调质量，体积立减")
        case .resize: return L("按比例改分辨率")
        case .convert: return "PNG ↔ JPEG"
        case .crop: return "1:1 / 4:3 / 16:9"
        case .watermark: return L("右下角加文字")
        case .scan: return L("黑白、增强对比")
        case .qrGen: return L("文字转二维码")
        case .qrScan: return L("从图片里读码")
        case .colorPicker: return L("点图取 HEX 色值")
        case .videoCompress: return L("中等 / 低质量导出")
        case .rotate: return L("左转右转 / 翻转")
        case .blur: return L("调节高斯模糊强度")
        case .base64: return L("文本 ↔ Base64")
        case .timestamp: return L("秒 / 毫秒 ↔ 日期")
        case .colorConvert: return "HEX ↔ RGB ↔ UIColor"
        case .password: return L("随机强密码，可复制")
        case .rmbUpper: return L("数字转中文大写")
        case .wordCount: return L("字数 / 行数 / 字节")
        case .jsonFormat: return L("美化与压缩 JSON")
        case .morse: return L("英文数字转电码")
        case .channels: return L("视频号分享链接解析")
        case .qishui: return L("汽水音乐分享链接")
        case .netease: return L("歌曲链接 / 分享文案")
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
        case .rotate: return "rotate.right"
        case .blur: return "camera.filters"
        case .base64: return "chevron.left.forwardslash.chevron.right"
        case .timestamp: return "clock.badge.checkmark"
        case .colorConvert: return "paintpalette"
        case .password: return "key"
        case .rmbUpper: return "yensign.circle"
        case .wordCount: return "textformat.size"
        case .jsonFormat: return "curlybraces"
        case .morse: return "waveform"
        case .channels: return "video.badge.waveform"
        case .qishui: return "music.note"
        case .netease: return "music.note.list"
        }
    }

    /// 上架审核版隐藏依赖第三方平台解析的工具
    static var availableCases: [ToolKind] {
        if isAppStoreBuild {
            return allCases.filter { $0 != .channels && $0 != .qishui && $0 != .netease }
        }
        return allCases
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
        case .rotate: return Color(red: 0.10, green: 0.47, blue: 0.95)
        case .blur: return Color(red: 0.32, green: 0.45, blue: 0.55)
        case .base64: return Color(red: 0.13, green: 0.72, blue: 0.45)
        case .timestamp: return Color(red: 0.95, green: 0.55, blue: 0.15)
        case .colorConvert: return Color(red: 0.92, green: 0.42, blue: 0.62)
        case .password: return Color(red: 0.36, green: 0.40, blue: 0.90)
        case .rmbUpper: return Color(red: 0.13, green: 0.72, blue: 0.45)
        case .wordCount: return Color(red: 0.10, green: 0.47, blue: 0.95)
        case .jsonFormat: return Color(red: 0.55, green: 0.36, blue: 0.96)
        case .morse: return Color(red: 0.95, green: 0.55, blue: 0.15)
        case .channels: return Color(red: 0.13, green: 0.72, blue: 0.45)
        case .qishui: return Color(red: 0.92, green: 0.32, blue: 0.50)
        case .netease: return Color(red: 0.85, green: 0.19, blue: 0.19)
        }
    }
}

struct ToolsTabView: View {
    @State private var selected: ToolKind?
    @State private var favorites: [ToolKind] = ToolUsageStore.favorites()
    @State private var query = ""

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var searching: Bool { !trimmedQuery.isEmpty }

    private var results: [ToolKind] {
        let q = trimmedQuery.lowercased()
        return ToolKind.availableCases.filter {
            $0.title.lowercased().contains(q) || $0.desc.lowercased().contains(q)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                header

                searchBar

                if searching {
                    if results.isEmpty {
                        emptyResult
                    } else {
                        Label("找到 \(results.count) 个工具", systemImage: "magnifyingglass")
                            .font(AppFont.s(size: 11.5, weight: .semibold))
                            .foregroundStyle(DSTheme.systemBlue)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(results) { tool in
                                toolButton(tool, badge: favorites.contains(tool))
                            }
                        }
                    }
                } else {
                    if !favorites.isEmpty {
                        Label(L("常用工具"), systemImage: "star.fill")
                            .font(AppFont.s(size: 11.5, weight: .semibold))
                            .foregroundStyle(Color(red: 0.95, green: 0.55, blue: 0.15))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 2)

                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(favorites) { tool in
                                toolButton(tool, badge: true)
                            }
                        }

                        Label(L("全部工具"), systemImage: "square.grid.2x2.fill")
                            .font(AppFont.s(size: 11.5, weight: .semibold))
                            .foregroundStyle(Color.primary.opacity(0.45))
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 4)
                    }

                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(ToolKind.availableCases) { tool in
                            toolButton(tool, badge: false)
                        }
                    }

                    Text(L("所有工具都在本机离线处理，不会上传你的图片"))
                        .font(AppFont.s(size: 11))
                        .foregroundStyle(Color.primary.opacity(0.35))
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 4)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 130)
        }
        .onAppear { favorites = ToolUsageStore.favorites() }
        .fullScreenCover(item: $selected, onDismiss: {
            favorites = ToolUsageStore.favorites()
        }) { tool in
            ToolHostView(kind: tool)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(L("工具箱"))
                .font(AppFont.s(size: 26, weight: .heavy))
                .foregroundStyle(Color.primary)
            Text("\(ToolKind.availableCases.count) 个本地实用工具 · 点开即用")
                .font(AppFont.s(size: 12))
                .foregroundStyle(Color.primary.opacity(0.45))
        }
        .padding(.top, 4)
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(AppFont.s(size: 14, weight: .semibold))
                .foregroundStyle(trimmedQuery.isEmpty ? Color.primary.opacity(0.35) : DSTheme.systemBlue)

            TextField(L("搜索工具，如 压缩 / 二维码 / 音乐"), text: $query)
                .font(AppFont.s(size: 14))
                .foregroundStyle(Color.primary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)

            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(AppFont.s(size: 15))
                        .foregroundStyle(Color.primary.opacity(0.3))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(trimmedQuery.isEmpty ? Color.primary.opacity(0.08) : DSTheme.systemBlue.opacity(0.4),
                              lineWidth: 1)
        }
    }

    private var emptyResult: some View {
        VStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(AppFont.s(size: 34, weight: .light))
                .foregroundStyle(Color.primary.opacity(0.22))
            Text("没有找到「\(trimmedQuery)」相关的工具")
                .font(AppFont.s(size: 13, weight: .medium))
                .foregroundStyle(Color.primary.opacity(0.45))
                .multilineTextAlignment(.center)
            Text(L("试试搜索 压缩、证件照、二维码、翻译、时间戳"))
                .font(AppFont.s(size: 11))
                .foregroundStyle(Color.primary.opacity(0.32))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 70)
    }

    private func toolButton(_ tool: ToolKind, badge: Bool) -> some View {
        Button {
            selected = tool
        } label: {
            ToolCard(tool: tool, isFavorite: badge)
        }
        .buttonStyle(.plain)
    }
}

struct ToolCard: View {
    let tool: ToolKind
    var isFavorite: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(tool.color.opacity(0.16))
                Image(systemName: tool.icon)
                    .font(AppFont.s(size: 21, weight: .semibold))
                    .foregroundStyle(tool.color)
            }
            .frame(width: 46, height: 46)

            VStack(alignment: .leading, spacing: 3) {
                Text(tool.title)
                    .font(AppFont.s(size: 14.5, weight: .semibold))
                    .foregroundStyle(Color.primary.opacity(0.92))
                    .lineLimit(1)
                Text(tool.desc)
                    .font(AppFont.s(size: 11))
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
        .overlay(alignment: .topTrailing) {
            if isFavorite {
                Text(L("常用"))
                    .font(AppFont.s(size: 9.5, weight: .bold))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color(red: 0.95, green: 0.55, blue: 0.15), in: Capsule())
                    .padding(8)
            }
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
                case .rotate:
                    RotateTool()
                case .blur:
                    BlurTool()
                case .base64:
                    Base64Tool()
                case .timestamp:
                    TimestampTool()
                case .colorConvert:
                    ColorConvertTool()
                case .password:
                    PasswordTool()
                case .rmbUpper:
                    RmbUpperTool()
                case .wordCount:
                    WordCountTool()
                case .jsonFormat:
                    JsonTool()
                case .morse:
                    MorseTool()
                case .channels:
                    PlatformToolView(platform: .channels)
                case .qishui:
                    PlatformToolView(platform: .qishui)
                case .netease:
                    PlatformToolView(platform: .netease)
                }
            }
            .appNavigationTitle(kind.title)
            .navigationBarTitleDisplayMode(.inline)
            .onAppear { ToolUsageStore.record(kind) }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("关闭")) { dismiss() }
                        .font(AppFont.s(size: 15, weight: .semibold))
                        .foregroundStyle(DSTheme.systemBlue)
                }
            }
        }
        .toastHost()
    }
}
