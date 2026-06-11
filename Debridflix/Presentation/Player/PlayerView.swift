import AVKit
import SwiftUI

struct PlayerView: View {
    @State private var viewModel: PlayerViewModel
    var onDismiss: (() -> Void)?

    init(viewModel: PlayerViewModel, onDismiss: (() -> Void)? = nil) {
        self._viewModel = State(initialValue: viewModel)
        self.onDismiss = onDismiss
    }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            if viewModel.isLoading {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.5)
            } else if let error = viewModel.errorMessage {
                errorView(error)
            } else if let player = viewModel.player {
                playerContent(player: player)
            }
        }
        .statusBarHidden()
        .task {
            await viewModel.setupPlayer()
        }
        .onDisappear {
            viewModel.onDisappear()
        }
    }

    private func playerContent(player: AVPlayer) -> some View {
        ZStack {
            VideoPlayer(player: player)
                .ignoresSafeArea()
                .onTapGesture {
                    viewModel.toggleControls()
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
            Button {
                viewModel.onDisappear()
                onDismiss?()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .padding(DebridflixTheme.Spacing.sm)
            }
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

            Button {
                viewModel.togglePlayPause()
            } label: {
                Image(systemName: viewModel.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(.white)
            }

            Button {
                viewModel.seekForward()
            } label: {
                Image(systemName: "goforward.10")
                    .font(.system(size: 32))
                    .foregroundStyle(.white)
            }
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

            HStack {
                Text(viewModel.currentTimeFormatted)
                    .font(DebridflixTheme.Fonts.caption)
                    .foregroundStyle(.white)
                Spacer()
                Text(viewModel.durationFormatted)
                    .font(DebridflixTheme.Fonts.caption)
                    .foregroundStyle(.white)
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
