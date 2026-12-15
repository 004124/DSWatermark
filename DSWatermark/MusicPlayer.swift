import SwiftUI
import UIKit
import AVKit

/// Apple Music 风格进度条：细轨道 + 已播段 + 小圆点，可按住拖动
struct MusicProgressBar: View {
    let value: Double
    let total: Double
    let onSeek: (Double) -> Void

    @State private var dragging = false
    @State private var dragValue: Double = 0

    private var safeTotal: Double { max(total, 0.01) }

    private var displayValue: Double {
        dragging ? dragValue : value
    }

    private var fraction: CGFloat {
        CGFloat(min(max(displayValue / safeTotal, 0), 1))
    }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let thumb: CGFloat = dragging ? 16 : 11
            let filled = max(thumb, width * fraction)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.24))
                    .frame(height: 5)

                Capsule()
                    .fill(Color.white)
                    .frame(width: filled, height: 5)

                Circle()
                    .fill(Color.white)
                    .frame(width: thumb, height: thumb)
                    .shadow(color: Color.black.opacity(0.3), radius: 3, x: 0, y: 1)
                    .offset(x: min(max(width * fraction - thumb / 2, 0), width - thumb))
                    .animation(.easeOut(duration: 0.12), value: dragging)
            }
            .frame(height: 22)
            .frame(maxHeight: .infinity, alignment: .center)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        if !dragging {
                            dragging = true
                            dragValue = value
                        }
                        let ratio = min(max(gesture.location.x / max(width, 1), 0), 1)
                        dragValue = Double(ratio) * safeTotal
                    }
                    .onEnded { _ in
                        let target = dragValue
                        onSeek(target)
                        dragging = false
                    }
            )
        }
        .frame(height: 26)
    }
}

struct MusicPlayerSheet: View {
    let title: String
    let coverURL: String?
    let tracks: [VideoItem]
    let startIndex: Int

    @Environment(\.dismiss) private var dismiss

    @State private var index: Int
    @State private var player: AVPlayer?
    @State private var isPlaying = false
    @State private var current: Double = 0
    @State private var duration: Double = 0
    @State private var coverImage: UIImage?
    @State private var isDragging = false

    private let timer = Timer.publish(every: 0.3, on: .main, in: .common).autoconnect()

    init(title: String, coverURL: String?, tracks: [VideoItem], startIndex: Int = 0) {
        self.title = title
        self.coverURL = coverURL
        self.tracks = tracks
        self.startIndex = startIndex
        _index = State(initialValue: min(max(0, startIndex), max(0, tracks.count - 1)))
    }

    private var currentTrack: VideoItem? {
        guard tracks.indices.contains(index) else { return nil }
        return tracks[index]
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            // 背景壁纸：用 GeometryReader 严格约束到屏幕大小，不参与内容布局计算
            GeometryReader { geo in
                if let coverImage {
                    Image(uiImage: coverImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                        .blur(radius: 46)
                        .overlay(Color.black.opacity(0.44))
                } else {
                    AppBackground()
                }
            }
            .ignoresSafeArea()

            // 内容严格限制在安全区内
            VStack(spacing: 0) {
                topBar

                Spacer(minLength: 6)

                // 当前音频封面
                ZStack {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color.white.opacity(0.10))
                    if let coverImage {
                        Image(uiImage: coverImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 250, height: 250)
                            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    } else {
                        Image(systemName: "music.note")
                            .font(AppFont.s(size: 64, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .frame(width: 250, height: 250)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(color: Color.black.opacity(0.55), radius: 28, x: 0, y: 14)
                .scaleEffect(isPlaying ? 1.0 : 0.95)
                .animation(.spring(response: 0.45, dampingFraction: 0.8), value: isPlaying)

                Spacer(minLength: 10)

                // 歌名 / 音质
                VStack(spacing: 5) {
                    Text(title)
                        .font(AppFont.s(size: 19, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    if let track = currentTrack {
                        Text(tracks.count > 1
                             ? "\(track.quality) · \(index + 1)/\(tracks.count)"
                             : track.quality)
                            .font(AppFont.s(size: 12.5, weight: .medium))
                            .foregroundStyle(.white.opacity(0.62))
                    }
                }

                // Apple Music 风格进度条 + 下方时间（左已播 / 右总时长）
                VStack(spacing: 2) {
                    MusicProgressBar(value: current, total: duration, onSeek: { target in
                        seek(target)
                    })

                    HStack {
                        Text(formatTime(current))
                        Spacer(minLength: 0)
                        Text(formatTime(duration))
                    }
                    .font(AppFont.s(size: 11.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.62))
                }
                .padding(.horizontal, 28)
                .padding(.top, 16)

                // 控制：上一首 / 播放暂停 / 下一首
                HStack(spacing: 46) {
                    Button {
                        previous()
                    } label: {
                        Image(systemName: "backward.fill")
                            .font(AppFont.s(size: 27, weight: .semibold))
                            .foregroundStyle(tracks.count > 1 ? .white : .white.opacity(0.25))
                            .frame(width: 52, height: 52)
                    }
                    .buttonStyle(.plain)
                    .disabled(tracks.count <= 1)

                    Button {
                        toggle()
                    } label: {
                        Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(AppFont.s(size: 76))
                            .foregroundStyle(.white)
                            .shadow(color: Color.black.opacity(0.35), radius: 14, x: 0, y: 7)
                    }
                    .buttonStyle(.plain)

                    Button {
                        next()
                    } label: {
                        Image(systemName: "forward.fill")
                            .font(AppFont.s(size: 27, weight: .semibold))
                            .foregroundStyle(tracks.count > 1 ? .white : .white.opacity(0.25))
                            .frame(width: 52, height: 52)
                    }
                    .buttonStyle(.plain)
                    .disabled(tracks.count <= 1)
                }
                .padding(.top, 20)

                Spacer(minLength: 24)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear {
            loadCover()
            loadTrack(autoplay: true)
        }
        .onDisappear { stop() }
        .onReceive(timer) { _ in updateProgress() }
    }

    private var topBar: some View {
        ZStack {
            Text(L("正在播放"))
                .font(AppFont.s(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))

            HStack {
                Button {
                    stop()
                    dismiss()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "chevron.left")
                            .font(AppFont.s(size: 16, weight: .semibold))
                        Text(L("返回"))
                            .font(AppFont.s(size: 15, weight: .medium))
                    }
                    .foregroundStyle(.white)
                    .padding(.vertical, 6)
                    .padding(.trailing, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Spacer()
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func loadCover() {
        guard coverImage == nil, let coverURL, !coverURL.isEmpty else { return }
        Task {
            let image = await QRImageLoader.load(coverURL, maxPixel: 900)
            await MainActor.run { coverImage = image }
        }
    }

    private func loadTrack(autoplay: Bool) {
        guard let track = currentTrack, let url = URL(string: track.url) else { return }
        player?.pause()
        let item = AVPlayerItem(url: url)
        let newPlayer = AVPlayer(playerItem: item)
        player = newPlayer
        current = 0
        duration = 0
        isPlaying = false
        if autoplay {
            newPlayer.play()
            isPlaying = true
        }
    }

    private func toggle() {
        guard let player else { return }
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
        }
    }

    private func previous() {
        guard tracks.count > 1 else { return }
        index = (index - 1 + tracks.count) % tracks.count
        loadTrack(autoplay: true)
    }

    private func next() {
        guard tracks.count > 1 else { return }
        index = (index + 1) % tracks.count
        loadTrack(autoplay: true)
    }

    private func seek(_ value: Double) {
        guard let player else { return }
        let clamped = min(max(value, 0), max(duration, 0))
        let time = CMTime(seconds: clamped, preferredTimescale: 600)
        player.seek(to: time)
        current = clamped
    }

    private func updateProgress() {
        guard let player else { return }
        let time = CMTimeGetSeconds(player.currentTime())
        if time.isFinite && !isDragging {
            current = max(0, time)
        }
        if let itemDuration = player.currentItem?.duration {
            let seconds = CMTimeGetSeconds(itemDuration)
            if seconds.isFinite && seconds > 0 { duration = seconds }
        }
        if duration > 0 && current >= duration - 0.3 && isPlaying {
            if tracks.count > 1 {
                next()
            } else {
                isPlaying = false
                player.pause()
            }
        }
    }

    private func stop() {
        player?.pause()
        player = nil
    }

    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let total = Int(seconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
