import AVKit
import SwiftUI

struct PlayerView: View {
    @State private var viewModel: PlayerViewModel
    @State private var dragOffset: CGFloat = 0
    var onDismiss: (() -> Void)?

    init(viewModel: PlayerViewModel, onDismiss: (() -> Void)? = nil) {
        self._viewModel = State(initialValue: viewModel)
        self.onDismiss = onDismiss
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if viewModel.isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(1.5)
                        .accessibilityIdentifier(AccessibilityID.Player.loadingIndicator)
                    if let status = viewModel.statusMessage {
                        Text(status)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                            .accessibilityIdentifier(AccessibilityID.Player.statusMessage)
                    }
                }
            } else if let error = viewModel.errorMessage {
                VStack(spacing: 16) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundStyle(.orange)
                    Text(error)
                        .font(.body)
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .accessibilityIdentifier(AccessibilityID.Player.errorMessage)
                    Button("Dismiss") { onDismiss?() }
                        .foregroundStyle(.blue)
                }
                .padding()
            } else if viewModel.activePlayerType != nil {
                ZStack {
                    playerVideoView
                        .ignoresSafeArea()

                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture {
                            viewModel.toggleControls()
                        }

                    if viewModel.isBuffering {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(1.5)
                    }

                    if viewModel.showControls {
                        controlsOverlay
                    }
                }
                .ignoresSafeArea()
            }
        }
        .accessibilityIdentifier(AccessibilityID.Player.view)
        .offset(y: max(0, dragOffset))
        .scaleEffect(dragOffset > 0 ? 1 - (dragOffset / 2000) : 1)
        .gesture(dismissDragGesture)
        .task {
            await viewModel.setupPlayer()
        }
        .onDisappear {
            viewModel.onDisappear()
        }
    }

    @ViewBuilder
    private var playerVideoView: some View {
        if let player = viewModel.player {
            VideoPlayer(player: player)
        } else if let vlc = viewModel.vlcPlayer {
            VLCVideoView(player: vlc)
        }
    }

    private var dismissDragGesture: some Gesture {
        DragGesture(minimumDistance: 30, coordinateSpace: .global)
            .onChanged { value in
                if value.translation.height > 0 {
                    dragOffset = value.translation.height
                }
            }
            .onEnded { value in
                if value.translation.height > 150 || value.predictedEndTranslation.height > 300 {
                    withAnimation(.easeOut(duration: 0.2)) {
                        dragOffset = UIScreen.main.bounds.height
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                        viewModel.onDisappear()
                        onDismiss?()
                    }
                } else {
                    withAnimation(.spring(response: 0.3)) {
                        dragOffset = 0
                    }
                }
            }
    }

    private func playerContent(player: AVPlayer) -> some View {
        ZStack {
            AVPlayerControllerView(player: player)
                .ignoresSafeArea()

            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    viewModel.toggleControls()
                }

            if viewModel.isBuffering {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.5)
                    .allowsHitTesting(false)
            }

            if viewModel.showControls {
                controlsOverlay
            }
        }
    }

    private var controlsOverlay: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
                .onTapGesture {
                    viewModel.toggleControls()
                }

            VStack {
                topBar
                Spacer()
                centerControls
                Spacer()
                bottomBar
            }
            .padding(DebridflixTheme.Spacing.lg)
        }
    }

    private var topBar: some View {
        HStack {
            Spacer()
        }
    }

    private var centerControls: some View {
        HStack(spacing: DebridflixTheme.Spacing.xxl) {
            Button {
                viewModel.seekBackward()
            } label: {
                Image(systemName: "gobackward.10")
                    .font(.system(size: 32))
                    .foregroundStyle(.white)
            }
            .accessibilityIdentifier(AccessibilityID.Player.seekBackwardButton)

            Button {
                viewModel.togglePlayPause()
            } label: {
                Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(.white)
            }
            .accessibilityIdentifier(AccessibilityID.Player.playPauseButton)

            Button {
                viewModel.seekForward()
            } label: {
                Image(systemName: "goforward.10")
                    .font(.system(size: 32))
                    .foregroundStyle(.white)
            }
            .accessibilityIdentifier(AccessibilityID.Player.seekForwardButton)
        }
    }

    private var bottomBar: some View {
        VStack(spacing: DebridflixTheme.Spacing.sm) {
            Slider(
                value: Binding(
                    get: { viewModel.progressFraction },
                    set: { viewModel.seek(to: $0) }
                ),
                in: 0...1
            )
            .tint(DebridflixTheme.Colors.accent)
            .accessibilityIdentifier(AccessibilityID.Player.progressSlider)

            HStack {
                Text(viewModel.currentTimeFormatted)
                    .font(DebridflixTheme.Fonts.caption)
                    .foregroundStyle(.white)
                    .accessibilityIdentifier(AccessibilityID.Player.currentTimeLabel)
                Spacer()
                Text(viewModel.durationFormatted)
                    .font(DebridflixTheme.Fonts.caption)
                    .foregroundStyle(.white)
                    .accessibilityIdentifier(AccessibilityID.Player.durationLabel)
            }
        }
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: DebridflixTheme.Spacing.lg) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(DebridflixTheme.Colors.accent)
            Text(message)
                .font(DebridflixTheme.Fonts.body)
                .foregroundStyle(.white)
            Button("Dismiss") {
                onDismiss?()
            }
            .foregroundStyle(DebridflixTheme.Colors.accent)
        }
    }
}
