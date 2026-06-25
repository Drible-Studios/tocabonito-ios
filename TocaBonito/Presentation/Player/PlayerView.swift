import SwiftUI

struct PlayerView: View {
    @Environment(ThemeProvider.self) private var theme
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
        .simultaneousGesture(dismissDragGesture)
        .task {
            await viewModel.setupPlayer()
        }
        .onDisappear {
            viewModel.onDisappear()
        }
        .sheet(isPresented: Binding(
            get: { viewModel.showTrackSelection },
            set: { viewModel.showTrackSelection = $0 }
        )) {
            TrackSelectionView(viewModel: viewModel) {
                viewModel.showTrackSelection = false
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationBackground(theme.colors.background)
        }
    }

    @ViewBuilder
    private var playerVideoView: some View {
        if let player = viewModel.player {
            AVPlayerControllerView(player: player)
        } else if let vlc = viewModel.vlcPlayer {
            VLCVideoView(player: vlc) {
                viewModel.onVLCDrawableReady()
            }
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
            .padding(TocaBonitoTheme.Spacing.lg)
        }
    }

    private var topBar: some View {
        HStack {
            Spacer()
        }
    }

    private var centerControls: some View {
        HStack(spacing: TocaBonitoTheme.Spacing.xxl) {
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
        VStack(spacing: TocaBonitoTheme.Spacing.sm) {
            Slider(
                value: Binding(
                    get: { viewModel.progressFraction },
                    set: { viewModel.seek(to: $0) }
                ),
                in: 0...1
            )
            .tint(theme.colors.accent)
            .accessibilityIdentifier(AccessibilityID.Player.progressSlider)

            HStack {
                Text(viewModel.currentTimeFormatted)
                    .font(TocaBonitoTheme.Fonts.caption)
                    .foregroundStyle(.white)
                    .accessibilityIdentifier(AccessibilityID.Player.currentTimeLabel)
                Spacer()
                Text(viewModel.durationFormatted)
                    .font(TocaBonitoTheme.Fonts.caption)
                    .foregroundStyle(.white)
                    .accessibilityIdentifier(AccessibilityID.Player.durationLabel)
            }

            if viewModel.hasTrackOptions {
                HStack {
                    Spacer()
                    Button {
                        viewModel.showTrackSelection = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "captions.bubble")
                                .font(.system(size: 16))
                            Text("Audio & Subtitles")
                                .font(.system(size: 13, weight: .medium))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().fill(Color.white.opacity(0.2))
                        )
                    }
                    .accessibilityIdentifier(AccessibilityID.Player.trackButton)
                    Spacer()
                }
                .padding(.top, TocaBonitoTheme.Spacing.xs)
            }
        }
    }

}
