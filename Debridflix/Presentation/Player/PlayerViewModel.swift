import AVKit
import SwiftUI
import os

private let logger = Logger(subsystem: "com.debridflix", category: "Player")

@Observable @MainActor
final class PlayerViewModel: @unchecked Sendable {
    private let streamRepository: any StreamRepository
    private let progressRepository: any ProgressRepository
    private let mediaItem: MediaItem
    private let episodeId: String?
    private let allStreams: [StreamOption]
    private let startIndex: Int

    var player: AVPlayer?
    var isPlaying = false
    var isBuffering = false
    var showControls = true
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 0
    var isLoading = true
    var errorMessage: String?
    var statusMessage: String?

    private var timeObserver: Any?
    private var statusObserver: NSKeyValueObservation?
    private var itemStatusObserver: NSKeyValueObservation?
    private var saveTask: Task<Void, Never>?
    private var hideControlsTask: Task<Void, Never>?

    init(
        streamOption: StreamOption,
        allStreams: [StreamOption] = [],
        mediaItem: MediaItem,
        episodeId: String? = nil,
        streamRepository: any StreamRepository,
        progressRepository: any ProgressRepository
    ) {
        self.allStreams = allStreams.isEmpty ? [streamOption] : allStreams
        self.startIndex = self.allStreams.firstIndex(where: { $0.id == streamOption.id }) ?? 0
        self.mediaItem = mediaItem
        self.episodeId = episodeId
        self.streamRepository = streamRepository
        self.progressRepository = progressRepository
    }

    func setupPlayer() async {
        isLoading = true

        let candidates = buildCandidateList()
        let maxAttempts = min(candidates.count, 20)
        var dmcaCount = 0

        for i in 0..<maxAttempts {
            let option = candidates[i]
            logger.info("▶️ Attempt \(i+1)/\(maxAttempts): \(option.title) hash=\(option.infoHash.prefix(8))...")
            statusMessage = "Trying source \(i+1)/\(maxAttempts)..."

            if i > 0 {
                try? await Task.sleep(for: .seconds(1.5))
            }

            do {
                let streamLink = try await streamRepository.resolveStream(option: option)
                let url = streamLink.hlsURL ?? streamLink.directURL
                logger.info("▶️ Playing URL: \(url.absoluteString)")
                statusMessage = nil
                let avPlayer = AVPlayer(url: url)
                self.player = avPlayer
                isLoading = false
                avPlayer.play()
                isPlaying = true

                addTimeObserver(to: avPlayer)
                startPeriodicSave()
                scheduleHideControls()
                return
            } catch let error as HTTPError where error.isUnavailable {
                dmcaCount += 1
                logger.warning("▶️ Source \(i+1) DMCA blocked (\(dmcaCount) total), trying next...")
                continue
            } catch let error as HTTPError where error.isRateLimited {
                logger.warning("▶️ Rate limited! Waiting 5s before next attempt...")
                statusMessage = "Rate limited, waiting..."
                try? await Task.sleep(for: .seconds(5))
                continue
            } catch {
                logger.error("▶️ setupPlayer FAILED: \(error)")
                errorMessage = error.localizedDescription
                isLoading = false
                return
            }
        }

        if dmcaCount == maxAttempts {
            errorMessage = "All sources blocked by copyright. Try a different title."
        } else {
            errorMessage = "Could not find a working source (\(dmcaCount) blocked). Try a different title."
        }
        statusMessage = nil
        isLoading = false
    }

    private func buildCandidateList() -> [StreamOption] {
        guard allStreams.count > 1 else { return allStreams }
        var candidates: [StreamOption] = []
        let selected = allStreams[startIndex]
        candidates.append(selected)
        let rest = allStreams.enumerated()
            .filter { $0.offset != startIndex }
            .map { $0.element }
        candidates.append(contentsOf: rest)
        return candidates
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

    private func observePlayerStatus(_ player: AVPlayer) {
        statusObserver = player.observe(\.timeControlStatus, options: [.new]) { [weak self] player, _ in
            Task { @MainActor in
                guard let self else { return }
                switch player.timeControlStatus {
                case .playing:
                    self.isBuffering = false
                    logger.info("▶️ Player: playing")
                case .waitingToPlayAtSpecifiedRate:
                    self.isBuffering = true
                    let reason = player.reasonForWaitingToPlay?.rawValue ?? "unknown"
                    logger.info("▶️ Player: buffering (reason=\(reason))")
                case .paused:
                    self.isBuffering = false
                @unknown default:
                    break
                }
            }
        }

        if let item = player.currentItem {
            itemStatusObserver = item.observe(\.status, options: [.new]) { [weak self] item, _ in
                Task { @MainActor in
                    guard let self else { return }
                    switch item.status {
                    case .readyToPlay:
                        let tracks = item.tracks.map { "\($0.assetTrack?.mediaType.rawValue ?? "?")" }
                        logger.info("▶️ Item ready. Tracks: \(tracks)")
                    case .failed:
                        let err = item.error?.localizedDescription ?? "unknown"
                        logger.error("▶️ Item FAILED: \(err)")
                        self.errorMessage = err
                    default:
                        break
                    }
                }
            }
        }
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
        statusObserver?.invalidate()
        statusObserver = nil
        itemStatusObserver?.invalidate()
        itemStatusObserver = nil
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
