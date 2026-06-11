import AVKit
import SwiftUI

@Observable @MainActor
final class PlayerViewModel: @unchecked Sendable {
    private let streamRepository: any StreamRepository
    private let progressRepository: any ProgressRepository
    private let mediaItem: MediaItem
    private let episodeId: String?
    private let streamOption: StreamOption

    var player: AVPlayer?
    var isPlaying = false
    var showControls = true
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 0
    var isLoading = true
    var errorMessage: String?

    private var timeObserver: Any?
    private var saveTask: Task<Void, Never>?
    private var hideControlsTask: Task<Void, Never>?

    init(
        streamOption: StreamOption,
        mediaItem: MediaItem,
        episodeId: String? = nil,
        streamRepository: any StreamRepository,
        progressRepository: any ProgressRepository
    ) {
        self.streamOption = streamOption
        self.mediaItem = mediaItem
        self.episodeId = episodeId
        self.streamRepository = streamRepository
        self.progressRepository = progressRepository
    }

    func setupPlayer() async {
        isLoading = true
        do {
            let streamLink = try await streamRepository.resolveStream(option: streamOption)
            let url = streamLink.hlsURL ?? streamLink.directURL
            let playerItem = AVPlayerItem(url: url)
            let avPlayer = AVPlayer(playerItem: playerItem)
            self.player = avPlayer

            await restorePosition()
            avPlayer.play()
            isPlaying = true

            addTimeObserver(to: avPlayer)
            startPeriodicSave()
            scheduleHideControls()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func togglePlayPause() {
        guard let player else { return }
        if isPlaying {
            player.pause()
            Task { await saveProgress() }
        } else {
            player.play()
            scheduleHideControls()
        }
        isPlaying.toggle()
    }

    func seekForward() {
        seek(by: 10)
    }

    func seekBackward() {
        seek(by: -10)
    }

    func seek(to fraction: Double) {
        guard let player, duration > 0 else { return }
        let targetTime = CMTime(seconds: fraction * duration, preferredTimescale: 600)
        player.seek(to: targetTime)
        currentTime = fraction * duration
    }

    func toggleControls() {
        showControls.toggle()
        if showControls {
            scheduleHideControls()
        }
    }

    func onDisappear() {
        Task { await saveProgress() }
        cleanup()
    }

    func onPause() {
        Task { await saveProgress() }
    }

    // MARK: - Private

    private func seek(by seconds: Double) {
        guard let player else { return }
        let target = currentTime + seconds
        let clamped = max(0, min(target, duration))
        let time = CMTime(seconds: clamped, preferredTimescale: 600)
        player.seek(to: time)
        currentTime = clamped
    }

    private func addTimeObserver(to player: AVPlayer) {
        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor in
                guard let self else { return }
                self.currentTime = time.seconds
                if let item = player.currentItem {
                    let dur = item.duration.seconds
                    if dur.isFinite && dur > 0 {
                        self.duration = dur
                    }
                }
            }
        }
    }

    private func startPeriodicSave() {
        saveTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(10))
                if !Task.isCancelled {
                    await saveProgress()
                }
            }
        }
    }

    private func scheduleHideControls() {
        hideControlsTask?.cancel()
        hideControlsTask = Task {
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled && isPlaying {
                showControls = false
            }
        }
    }

    private func restorePosition() async {
        if let progress = await progressRepository.get(mediaId: mediaItem.id, episodeId: episodeId) {
            let time = CMTime(seconds: progress.currentTime, preferredTimescale: 600)
            await player?.seek(to: time)
            currentTime = progress.currentTime
        }
    }

    private func saveProgress() async {
        guard duration > 0 else { return }

        let progress = WatchProgress(
            id: "\(mediaItem.id)_\(episodeId ?? "movie")",
            mediaItem: mediaItem,
            currentTime: currentTime,
            duration: duration,
            lastWatched: .now,
            episodeId: episodeId
        )

        if progress.isFinished {
            await progressRepository.markFinished(mediaId: mediaItem.id, episodeId: episodeId)
        } else {
            await progressRepository.save(progress: progress)
        }
    }

    private func cleanup() {
        saveTask?.cancel()
        hideControlsTask?.cancel()
        if let timeObserver, let player {
            player.removeTimeObserver(timeObserver)
        }
        timeObserver = nil
        player?.pause()
        player = nil
    }

    var progressFraction: Double {
        guard duration > 0 else { return 0 }
        return currentTime / duration
    }

    var currentTimeFormatted: String {
        formatTime(currentTime)
    }

    var durationFormatted: String {
        formatTime(duration)
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds) / 3600
        let minutes = (Int(seconds) % 3600) / 60
        let secs = Int(seconds) % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%d:%02d", minutes, secs)
    }
}
