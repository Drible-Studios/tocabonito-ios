import SwiftUI

struct TrackSelectionView: View {
    @Bindable var viewModel: PlayerViewModel
    var onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.xl) {
                    if !viewModel.audioTracks.isEmpty {
                        audioSection
                    }

                    if !viewModel.subtitleTracks.isEmpty {
                        subtitleSection
                    }

                    if !viewModel.subtitleTracks.isEmpty {
                        subtitleDelaySection
                    }
                }
                .padding(DebridflixTheme.Spacing.lg)
            }
            .background(DebridflixTheme.Colors.background)
            .navigationTitle("Audio & Subtitles")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { onDismiss() }
                        .foregroundStyle(.white)
                }
            }
            .toolbarBackground(DebridflixTheme.Colors.background, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
        }
        .accessibilityIdentifier(AccessibilityID.Player.trackSheet)
    }

    private var audioSection: some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.sm) {
            Label("Audio", systemImage: "speaker.wave.2.fill")
                .font(DebridflixTheme.Fonts.sectionTitle)
                .foregroundStyle(.white)
                .accessibilityIdentifier(AccessibilityID.Player.audioSection)

            ForEach(viewModel.audioTracks) { track in
                trackRow(
                    name: track.displayName,
                    isSelected: viewModel.selectedAudioTrack == track,
                    accessibilityId: AccessibilityID.Player.audioTrackRow(track.index)
                ) {
                    viewModel.selectAudioTrack(track)
                }
            }
        }
    }

    private var subtitleSection: some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.sm) {
            Label("Subtitles", systemImage: "captions.bubble.fill")
                .font(DebridflixTheme.Fonts.sectionTitle)
                .foregroundStyle(.white)
                .accessibilityIdentifier(AccessibilityID.Player.subtitleSection)

            trackRow(
                name: "Off",
                isSelected: viewModel.selectedSubtitleTrack == nil,
                accessibilityId: AccessibilityID.Player.subtitleTrackRow(-1)
            ) {
                viewModel.selectSubtitleTrack(nil)
            }

            ForEach(viewModel.subtitleTracks) { track in
                trackRow(
                    name: track.displayName,
                    isSelected: viewModel.selectedSubtitleTrack == track,
                    accessibilityId: AccessibilityID.Player.subtitleTrackRow(track.index)
                ) {
                    viewModel.selectSubtitleTrack(track)
                }
            }
        }
    }

    private var subtitleDelaySection: some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.sm) {
            Label("Subtitle Sync", systemImage: "timer")
                .font(DebridflixTheme.Fonts.sectionTitle)
                .foregroundStyle(.white)
                .accessibilityIdentifier(AccessibilityID.Player.subtitleDelaySection)

            HStack(spacing: DebridflixTheme.Spacing.lg) {
                Button {
                    viewModel.decrementSubtitleDelay()
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                }
                .accessibilityIdentifier(AccessibilityID.Player.subtitleDelayDecrement)

                Text(viewModel.subtitleDelayFormatted)
                    .font(.system(size: 18, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white)
                    .frame(minWidth: 60)
                    .accessibilityIdentifier(AccessibilityID.Player.subtitleDelayValue)

                Button {
                    viewModel.incrementSubtitleDelay()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                }
                .accessibilityIdentifier(AccessibilityID.Player.subtitleDelayIncrement)

                Spacer()

                Button {
                    viewModel.resetSubtitleDelay()
                } label: {
                    Text("Reset")
                        .font(DebridflixTheme.Fonts.body)
                        .foregroundStyle(DebridflixTheme.Colors.accent)
                }
                .accessibilityIdentifier(AccessibilityID.Player.subtitleDelayReset)
            }
            .padding(.vertical, DebridflixTheme.Spacing.sm)

            Text("Adjust if subtitles are out of sync. Positive = later, negative = earlier.")
                .font(DebridflixTheme.Fonts.caption)
                .foregroundStyle(DebridflixTheme.Colors.textTertiary)
        }
    }

    private func trackRow(name: String, isSelected: Bool, accessibilityId: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(name)
                    .font(DebridflixTheme.Fonts.body)
                    .foregroundStyle(isSelected ? DebridflixTheme.Colors.accent : .white)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(DebridflixTheme.Colors.accent)
                }
            }
            .padding(.vertical, DebridflixTheme.Spacing.sm)
            .padding(.horizontal, DebridflixTheme.Spacing.md)
            .background(
                RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.medium)
                    .fill(isSelected ? DebridflixTheme.Colors.surfaceElevated : Color.clear)
            )
        }
        .accessibilityIdentifier(accessibilityId)
    }
}
