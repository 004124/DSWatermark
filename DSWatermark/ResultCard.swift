import SwiftUI

struct ResultCard: View {
    let result: ParseResult
    let busyID: String?
    let onPreview: (URL) -> Void
    let onSaveVideo: (VideoItem) -> Void
    let onSaveCover: (String) -> Void
    let onCopy: (String) -> Void
    let onShare: (URL) -> Void

    @State private var showAllLines = false

    private var primaryURL: URL? {
        guard let best = result.best else { return nil }
        return URL(string: best.url)
    }

    var body: some View {
        GlassCard(padding: 16, corner: 24, style: .solid, shadow: false) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        CoverImage(urlString: result.cover, aspect: 3.0 / 4.0)
                            .frame(width: 96)
                        if let url = primaryURL {
                            Button {
                                onPreview(url)
                            } label: {
                                Image(systemName: "play.fill")
                                    .font(AppFont.s(size: 15, weight: .bold))
                                    .foregroundStyle(Color.white)
                                    .frame(width: 34, height: 34)
                                    .background(Color.black.opacity(0.45), in: Circle())
                                    .overlay { Circle().strokeBorder(Color.white.opacity(0.5), lineWidth: 1) }
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text(result.title)
                            .font(AppFont.s(size: 15, weight: .semibold))
                            .foregroundStyle(Color.primary.opacity(0.92))
                            .lineLimit(3)
                            .fixedSize(horizontal: false, vertical: true)

                        HStack(spacing: 6) {
                            Pill(text: result.isImagePost ? "\(result.images.count) 张图" : "\(result.videos.count) 条线路",
                                 icon: result.isImagePost ? "photo.on.rectangle" : "film")
                            if let size = result.best?.sizeText, size != "—" {
                                Pill(text: size, icon: "internaldrive")
                            }
                        }

                        if let vid = result.vid {
                            Text("ID \(vid)")
                                .font(AppFont.s(size: 10, design: .monospaced))
                                .foregroundStyle(Color.primary.opacity(0.3))
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                    Spacer(minLength: 0)
                }

                if let best = result.best, let url = primaryURL {
                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            ActionChip(title: L("保存视频"),
                                       systemImage: "arrow.down.to.line",
                                       tint: Color(red: 0.10, green: 0.47, blue: 0.95),
                                       busy: busyID == best.id.uuidString) {
                                onSaveVideo(best)
                            }
                            ActionChip(title: L("保存封面"),
                                       systemImage: "photo",
                                       tint: Color(red: 0.13, green: 0.72, blue: 0.45),
                                       busy: busyID == "cover") {
                                if let cover = result.cover { onSaveCover(cover) }
                            }
                            ActionChip(title: L("复制文案"), systemImage: "text.quote",
                                       tint: Color(red: 0.95, green: 0.55, blue: 0.15)) {
                                onCopy(result.title)
                            }
                        }
                        HStack(spacing: 10) {
                            ActionChip(title: L("复制直链"), systemImage: "link",
                                       tint: Color(red: 0.00, green: 0.62, blue: 0.72)) {
                                onCopy(best.url)
                            }
                            ActionChip(title: L("分享"), systemImage: "square.and.arrow.up",
                                       tint: Color(red: 0.55, green: 0.36, blue: 0.96)) {
                                onShare(url)
                            }
                            if let cover = result.cover {
                                ActionChip(title: L("复制封面链"), systemImage: "photo.on.rectangle",
                                           tint: Color(red: 0.92, green: 0.42, blue: 0.62)) {
                                    onCopy(cover)
                                }
                            }
                        }
                    }
                } else if result.isImagePost {
                    HStack(spacing: 10) {
                        ActionChip(title: L("保存首图"), systemImage: "photo", tint: DSTheme.systemBlue) {
                            if let first = result.images.first { onSaveCover(first) }
                        }
                        ActionChip(title: L("复制图片链接"), systemImage: "doc.on.doc") {
                            onCopy(result.images.joined(separator: "\n"))
                        }
                    }
                }

                if result.videos.count > 1 {
                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                                showAllLines.toggle()
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Text(showAllLines ? "收起其他线路" : "查看全部 \(result.videos.count) 条线路")
                                Image(systemName: showAllLines ? "chevron.up" : "chevron.down")
                                    .font(AppFont.s(size: 10, weight: .bold))
                            }
                            .font(AppFont.s(size: 12, weight: .semibold))
                            .foregroundStyle(Color.primary.opacity(0.55))
                        }
                        .buttonStyle(.plain)

                        if showAllLines {
                            VStack(spacing: 8) {
                                ForEach(Array(result.videos.enumerated()), id: \.element.id) { index, item in
                                    HStack(spacing: 10) {
                                        Text("\(index + 1)")
                                            .font(AppFont.s(size: 11, weight: .bold, design: .monospaced))
                                            .foregroundStyle(DSTheme.systemBlue)
                                            .frame(width: 22, height: 22)
                                            .background(Color.primary.opacity(0.08), in: Circle())
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(item.quality)
                                                .font(AppFont.s(size: 12, weight: .semibold))
                                                .foregroundStyle(Color.primary.opacity(0.85))
                                            Text(item.sizeText)
                                                .font(AppFont.s(size: 10))
                                                .foregroundStyle(Color.primary.opacity(0.50))
                                        }
                                        Spacer(minLength: 0)
                                        Button {
                                            onSaveVideo(item)
                                        } label: {
                                            Group {
                                                if busyID == item.id.uuidString {
                                                    ProgressView().tint(.white)
                                                } else {
                                                    Image(systemName: "arrow.down.circle")
                                                        .font(AppFont.s(size: 18))
                                                }
                                            }
                                            .foregroundStyle(Color.primary.opacity(0.8))
                                            .frame(width: 30, height: 30)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(.vertical, 2)
                                    .contentShape(Rectangle())
                                    .onLongPressGesture(minimumDuration: 0.35) {
                                        onCopy(item.url)
                                    }
                                }

                                Text(L("长按某条线路可复制解析直链"))
                                    .font(AppFont.s(size: 10.5))
                                    .foregroundStyle(Color.primary.opacity(0.35))
                            }
                            .padding(.top, 2)
                            .transition(.opacity)
                        }
                    }
                }
            }
        }
    }
}

struct Pill: View {
    let text: String
    let icon: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(AppFont.s(size: 9, weight: .bold))
            Text(text).font(AppFont.s(size: 10, weight: .semibold))
        }
        .foregroundStyle(Color.primary.opacity(0.7))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.primary.opacity(0.09), in: Capsule())
    }
}
