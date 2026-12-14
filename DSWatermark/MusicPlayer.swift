import SwiftUI
import UIKit
import AVKit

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

    private let timer = Timer.publish(every: 0.4, on: .main, in: .common).autoconnect()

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

            // 模糊封面壁纸
            if let coverImage {
                Image(uiImage: coverImage)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                    .blur(radius: 42)
                    .overlay(Color.black.opacity(0.42))
                    .ignoresSafeArea()
            } else {
                AppBackground()
            }

            VStack(spacing: 16) {
                HStack {
                    Spacer()
                    Button {
                        stop()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(Color.black.opacity(0.35), in: Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)

                Spacer(minLength: 4)

                // 当前音频封面
                ZStack {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(Color.white.opacity(0.10))
                    if let coverImage {
                        Image(uiImage: coverImage)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 250, height: 250)
                            .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                    } else {
                        Image(systemName: "music.note")
                            .font(.system(size: 64, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                }
                .frame(width: 250, height: 250)
                .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                .shadow(color: Color.black.opacity(0.5), radius: 26, x: 0, y: 14)
                .scaleEffect(isPlaying ? 1.0 : 0.96)
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: isPlaying)

                VStack(spacing: 5) {
                    Text(title)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 26)
                    if let track = currentTrack {
                        HStack(spacing: 6) {
                            Text(track.quality)
                            if tracks.count > 1 {
                                Text("· \(index + 1)/\(tracks.count)")
                            }
                        }
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))
                    }
                }
                .padding(.top, 6)

                // 进度条
                VStack(spacing: 2) {
                    Slider(value: Binding(get: { current }, set: { seek($0) }),
                           in: 0...max(1, duration))
                        .tint(.white)
                    HStack {
                        Text(formatTime(current))
                        Spacer()
                        Text(formatTime(duration))
                    }
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.65))
                }
                .padding(.horizontal, 26)
                .padding(.top, 6)

                // 控制：上一首 / 播放暂停 / 下一首
                HStack(spacing: 40) {
                    Button { previous() } label: {
                        Image(systemName: "backward.fill")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(tracks.count > 1 ? .white : .white.opacity(0.28))
                            .frame(width: 52, height: 52)
                    }
                    .buttonStyle(.plain)
                    .disabled(tracks.count <= 1)

                    Button { toggle() } label: {
                        Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 76))
                            .foregroundStyle(.white)
                            .shadow(color: Color.black.opacity(0.35), radius: 12, x: 0, y: 6)
                    }
                    .buttonStyle(.plain)

                    Button { next() } label: {
                        Image(systemName: "forward.fill")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(tracks.count > 1 ? .white : .white.opacity(0.28))
                            .frame(width: 52, height: 52)
                    }
                    .buttonStyle(.plain)
                    .disabled(tracks.count <= 1)
                }
                .padding(.top, 4)

                Spacer(minLength: 10)
            }
        }
        .onAppear {
            loadCover()
            loadTrack(autoplay: true)
        }
        .onDisappear { stop() }
        .onReceive(timer) { _ in updateProgress() }
    }

    private func loadCover() {
        if let coverImage { _ = coverImage; return }
        guard let coverURL, !coverURL.isEmpty else { return }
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
        let time = CMTime(seconds: value, preferredTimescale: 600)
        player.seek(to: time)
        current = value
    }

    private func updateProgress() {
        guard let player else { return }
        let time = CMTimeGetSeconds(player.currentTime())
        if time.isFinite { current = max(0, time) }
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
