import SwiftUI

struct DetailView: View {
    @State private var viewModel: DetailViewModel
    var onPlay: ((StreamOption, [StreamOption], String?, String?, String) -> Void)?

    init(viewModel: DetailViewModel, onPlay: ((StreamOption, [StreamOption], String?, String?, String) -> Void)? = nil) {
        self._viewModel = State(initialValue: viewModel)
        self.onPlay = onPlay
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                LoadingView()
            } else if let error = viewModel.errorMessage {
                errorView(error)
            } else {
                contentView
            }
        }
        .background(TocaBonitoTheme.Colors.background)
        .task {
            await viewModel.loadDetails()
            await viewModel.loadStreams()
        }
        .alert("Large Download", isPresented: $viewModel.showLargeDownloadAlert) {
            Button("Download", role: .destructive) { viewModel.confirmLargeDownload() }
            Button("Cancel", role: .cancel) { viewModel.cancelLargeDownload() }
        } message: {
            if let stream = viewModel.pendingLargeDownload {
                Text("This file is \(stream.size). Are you sure you want to download it?")
            }
        }
        .alert("Download Failed", isPresented: $viewModel.showDownloadError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.downloadErrorMessage ?? "An error occurred while starting the download.")
        }
    }

    private var contentView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.lg) {
                backdropHeader
                infoSection
                actionButtons
                overviewSection
                streamsSection

                if viewModel.mediaItem.mediaType == .series {
                    seasonPickerSection
                    episodeListSection
                }
            }
        }
    }

    private var backdropHeader: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottomLeading) {
                AsyncImage(url: viewModel.displayItem.backdropURL) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().aspectRatio(contentMode: .fill)
                    default:
                        Rectangle().fill(TocaBonitoTheme.Colors.cardBackground)
                    }
                }
                .frame(width: geo.size.width, height: 250)
                .clipped()

                LinearGradient(
                    colors: [.clear, TocaBonitoTheme.Colors.background],
                    startPoint: .center,
                    endPoint: .bottom
                )
            }
        }
        .frame(height: 250)
    }

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.xs) {
            Text(viewModel.displayItem.title)
                .font(TocaBonitoTheme.Fonts.heroTitle)
                .foregroundStyle(TocaBonitoTheme.Colors.textPrimary)
                .accessibilityIdentifier(AccessibilityID.Detail.title)

            HStack(spacing: TocaBonitoTheme.Spacing.md) {
                Text(String(viewModel.displayItem.releaseYear))
                    .font(TocaBonitoTheme.Fonts.caption)
                    .foregroundStyle(TocaBonitoTheme.Colors.textSecondary)

                HStack(spacing: TocaBonitoTheme.Spacing.xs) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                        .font(.caption2)
                    Text(String(format: "%.1f", viewModel.displayItem.voteAverage))
                        .font(TocaBonitoTheme.Fonts.caption)
                        .foregroundStyle(TocaBonitoTheme.Colors.textSecondary)
                }

                Text(viewModel.displayItem.mediaType == .movie ? "Movie" : "Series")
                    .font(TocaBonitoTheme.Fonts.caption)
                    .foregroundStyle(TocaBonitoTheme.Colors.textTertiary)
                    .padding(.horizontal, TocaBonitoTheme.Spacing.sm)
                    .padding(.vertical, 2)
                    .background(TocaBonitoTheme.Colors.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.small))
            }
        }
        .padding(.horizontal, TocaBonitoTheme.Spacing.lg)
    }

    private var actionButtons: some View {
        VStack(spacing: TocaBonitoTheme.Spacing.md) {
            Button {
                if let firstStream = viewModel.filteredStreams.first {
                    onPlay?(firstStream, viewModel.filteredStreams, viewModel.selectedLanguage, viewModel.selectedSubtitleLanguage, viewModel.displayItem.id)
                } else {
                    Task {
                        await viewModel.loadStreams()
                        if let firstStream = viewModel.filteredStreams.first {
                            onPlay?(firstStream, viewModel.filteredStreams, viewModel.selectedLanguage, viewModel.selectedSubtitleLanguage, viewModel.displayItem.id)
                        }
                    }
                }
            } label: {
                HStack(spacing: TocaBonitoTheme.Spacing.xs) {
                    if viewModel.isLoadingStreams {
                        ProgressView()
                            .tint(.black)
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "play.fill")
                    }
                    Text("Play")
                }
                .font(TocaBonitoTheme.Fonts.body)
                .fontWeight(.semibold)
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, TocaBonitoTheme.Spacing.md)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.small))
            }
            .accessibilityIdentifier(AccessibilityID.Detail.playButton)

            Button {
                Task { await viewModel.toggleFavorite() }
            } label: {
                HStack(spacing: TocaBonitoTheme.Spacing.xs) {
                    Image(systemName: viewModel.isFavorite ? "checkmark" : "plus")
                    Text(viewModel.isFavorite ? "In My List" : "My List")
                }
                .font(TocaBonitoTheme.Fonts.body)
                .foregroundStyle(TocaBonitoTheme.Colors.textPrimary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, TocaBonitoTheme.Spacing.md)
                .background(TocaBonitoTheme.Colors.surfaceElevated)
                .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.small))
            }
            .accessibilityIdentifier(AccessibilityID.Detail.myListButton)
        }
        .padding(.horizontal, TocaBonitoTheme.Spacing.lg)
    }

    private var overviewSection: some View {
        Text(viewModel.displayItem.overview)
            .font(TocaBonitoTheme.Fonts.body)
            .foregroundStyle(TocaBonitoTheme.Colors.textSecondary)
            .padding(.horizontal, TocaBonitoTheme.Spacing.lg)
    }

    private var streamsSection: some View {
        VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.sm) {
            if viewModel.isLoadingStreams {
                ProgressView()
                    .tint(TocaBonitoTheme.Colors.textSecondary)
                    .padding(.horizontal, TocaBonitoTheme.Spacing.lg)
            } else if !viewModel.streams.isEmpty {
                HStack {
                    Text("Available Streams")
                        .font(TocaBonitoTheme.Fonts.sectionTitle)
                        .foregroundStyle(TocaBonitoTheme.Colors.textPrimary)

                    NavigationLink {
                        FormatGuideView()
                    } label: {
                        Image(systemName: "info.circle")
                            .font(.system(size: 14))
                            .foregroundStyle(TocaBonitoTheme.Colors.textTertiary)
                    }
                }
                .padding(.horizontal, TocaBonitoTheme.Spacing.lg)

                qualityFilter

                ForEach(Array(viewModel.filteredStreams.enumerated()), id: \.element.id) { index, stream in
                    Button {
                        onPlay?(stream, viewModel.filteredStreams, viewModel.selectedLanguage, viewModel.selectedSubtitleLanguage, viewModel.displayItem.id)
                    } label: {
                        streamRow(stream)
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, TocaBonitoTheme.Spacing.lg)
                    .accessibilityIdentifier(AccessibilityID.Detail.streamRow(index))
                }
            }
        }
    }

    private var qualityFilter: some View {
        VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.sm) {
            filterRow(
                label: "Quality",
                options: viewModel.availableQualities,
                selected: viewModel.selectedQuality,
                showAll: true,
                onSelectAll: { viewModel.clearFilters() },
                onSelect: { viewModel.selectedQuality = viewModel.selectedQuality == $0 ? nil : $0 }
            )
            .accessibilityIdentifier(AccessibilityID.Detail.qualityFilterAll)

            if !viewModel.availableSources.isEmpty {
                filterRow(
                    label: "Source",
                    options: viewModel.availableSources,
                    selected: viewModel.selectedSource,
                    onSelect: { viewModel.selectedSource = viewModel.selectedSource == $0 ? nil : $0 }
                )
            }

            if !viewModel.availableCodecs.isEmpty {
                filterRow(
                    label: "Codec",
                    options: viewModel.availableCodecs,
                    selected: viewModel.selectedCodec,
                    onSelect: { viewModel.selectedCodec = viewModel.selectedCodec == $0 ? nil : $0 }
                )
            }

            if !viewModel.availableLanguages.isEmpty {
                filterRow(
                    label: "Audio",
                    options: viewModel.availableLanguages,
                    selected: viewModel.selectedLanguage,
                    onSelect: { viewModel.selectedLanguage = viewModel.selectedLanguage == $0 ? nil : $0 }
                )
            }

            if !viewModel.availableSubtitleLanguages.isEmpty {
                filterRow(
                    label: "Sub",
                    options: viewModel.availableSubtitleLanguages,
                    selected: viewModel.selectedSubtitleLanguage,
                    onSelect: { viewModel.selectedSubtitleLanguage = viewModel.selectedSubtitleLanguage == $0 ? nil : $0 }
                )
            }
        }
    }

    private func filterRow(label: String, options: [String], selected: String?, showAll: Bool = false, onSelectAll: (() -> Void)? = nil, onSelect: @escaping (String) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: TocaBonitoTheme.Spacing.sm) {
                Text(label)
                    .font(TocaBonitoTheme.Fonts.caption)
                    .foregroundStyle(TocaBonitoTheme.Colors.textTertiary)
                    .frame(width: 50, alignment: .leading)

                if showAll {
                    qualityChip("All", isSelected: selected == nil) {
                        onSelectAll?()
                    }
                    .accessibilityIdentifier(AccessibilityID.Detail.qualityFilterAll)
                }

                ForEach(options, id: \.self) { option in
                    qualityChip(option, isSelected: selected == option) {
                        onSelect(option)
                    }
                    .accessibilityIdentifier(AccessibilityID.Detail.qualityFilter(option))
                }
            }
            .padding(.horizontal, TocaBonitoTheme.Spacing.lg)
        }
    }

    private func qualityChip(_ label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(TocaBonitoTheme.Fonts.caption)
                .fontWeight(.medium)
                .foregroundStyle(isSelected ? .black : TocaBonitoTheme.Colors.textPrimary)
                .padding(.horizontal, TocaBonitoTheme.Spacing.md)
                .padding(.vertical, TocaBonitoTheme.Spacing.sm)
                .background(isSelected ? Color.white : TocaBonitoTheme.Colors.surfaceElevated)
                .clipShape(Capsule())
        }
    }

    private var seasonPickerSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: TocaBonitoTheme.Spacing.sm) {
                ForEach(0..<viewModel.seasons.count, id: \.self) { index in
                    Button {
                        viewModel.selectedSeason = index
                    } label: {
                        Text("Season \(index + 1)")
                            .font(TocaBonitoTheme.Fonts.body)
                            .foregroundStyle(
                                viewModel.selectedSeason == index
                                    ? TocaBonitoTheme.Colors.textPrimary
                                    : TocaBonitoTheme.Colors.textTertiary
                            )
                            .padding(.horizontal, TocaBonitoTheme.Spacing.md)
                            .padding(.vertical, TocaBonitoTheme.Spacing.sm)
                            .background(
                                viewModel.selectedSeason == index
                                    ? TocaBonitoTheme.Colors.surfaceElevated
                                    : Color.clear
                            )
                            .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.medium))
                    }
                }
            }
            .padding(.horizontal, TocaBonitoTheme.Spacing.lg)
        }
    }

    private var episodeListSection: some View {
        VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.sm) {
            ForEach(viewModel.currentEpisodes) { episode in
                HStack(spacing: TocaBonitoTheme.Spacing.md) {
                    if let stillURL = episode.stillURL {
                        AsyncImage(url: stillURL) { phase in
                            switch phase {
                            case .success(let image):
                                image.resizable().aspectRatio(contentMode: .fill)
                            default:
                                Rectangle().fill(TocaBonitoTheme.Colors.cardBackground)
                            }
                        }
                        .frame(width: 120, height: 68)
                        .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.small))
                    } else {
                        Rectangle()
                            .fill(TocaBonitoTheme.Colors.cardBackground)
                            .frame(width: 120, height: 68)
                            .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.small))
                            .overlay {
                                Image(systemName: "play.circle")
                                    .foregroundStyle(TocaBonitoTheme.Colors.textTertiary)
                            }
                    }

                    VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.xs) {
                        Text("\(episode.formattedCode) - \(episode.name)")
                            .font(TocaBonitoTheme.Fonts.body)
                            .fontWeight(.medium)
                            .foregroundStyle(TocaBonitoTheme.Colors.textPrimary)
                            .lineLimit(1)
                        Text(episode.overview)
                            .font(TocaBonitoTheme.Fonts.caption)
                            .foregroundStyle(TocaBonitoTheme.Colors.textTertiary)
                            .lineLimit(2)
                    }

                    Spacer()
                }
                .padding(.horizontal, TocaBonitoTheme.Spacing.lg)
            }
        }
    }

    private func streamRow(_ stream: StreamOption) -> some View {
        VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.xs) {
            HStack(spacing: TocaBonitoTheme.Spacing.sm) {
                Text(stream.quality)
                    .font(TocaBonitoTheme.Fonts.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(TocaBonitoTheme.Colors.textPrimary)

                if let source = stream.metadata.source {
                    streamBadge(source, color: sourceBadgeColor(source))
                }
                if let hdr = stream.metadata.hdr {
                    streamBadge(hdr, color: .purple)
                }
                if let codec = stream.metadata.codec {
                    streamBadge(codec, color: TocaBonitoTheme.Colors.textTertiary)
                }

                Spacer()

                if stream.seeders > 0 {
                    HStack(spacing: 2) {
                        Image(systemName: "person.fill")
                            .font(.caption2)
                        Text("\(stream.seeders)")
                            .font(TocaBonitoTheme.Fonts.caption)
                            .fontWeight(.medium)
                    }
                    .foregroundStyle(stream.seeders > 100 ? .green : stream.seeders > 20 ? .yellow : TocaBonitoTheme.Colors.textTertiary)
                }
            }

            HStack(spacing: TocaBonitoTheme.Spacing.sm) {
                if !stream.metadata.languages.isEmpty {
                    HStack(spacing: 2) {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.caption2)
                        Text(stream.metadata.languageLabel)
                            .font(TocaBonitoTheme.Fonts.caption)
                    }
                    .foregroundStyle(TocaBonitoTheme.Colors.textSecondary)
                }

                if !stream.metadata.subtitles.isEmpty {
                    HStack(spacing: 2) {
                        Image(systemName: "captions.bubble.fill")
                            .font(.caption2)
                        Text(stream.metadata.subtitleLabel)
                            .font(TocaBonitoTheme.Fonts.caption)
                    }
                    .foregroundStyle(TocaBonitoTheme.Colors.textTertiary)
                }

                Spacer()

                Text(stream.size)
                    .font(TocaBonitoTheme.Fonts.caption)
                    .foregroundStyle(TocaBonitoTheme.Colors.textSecondary)

                downloadButton(for: stream)

                Image(systemName: "play.circle.fill")
                    .foregroundStyle(TocaBonitoTheme.Colors.accent)
            }

            Text(stream.title)
                .font(.caption2)
                .foregroundStyle(TocaBonitoTheme.Colors.textTertiary)
                .lineLimit(1)
        }
        .padding(TocaBonitoTheme.Spacing.md)
        .background(TocaBonitoTheme.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.medium))
    }

    @ViewBuilder
    private func downloadButton(for stream: StreamOption) -> some View {
        let state = viewModel.streamDownloadStates[stream.id]
        Button {
            viewModel.requestDownload(stream: stream)
        } label: {
            switch state {
            case .resolving, .queued:
                ProgressView()
                    .controlSize(.small)
            case .downloading:
                Image(systemName: "arrow.down.circle.fill")
                    .foregroundStyle(TocaBonitoTheme.Colors.accent)
            case .failed:
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(.red)
            case nil:
                Image(systemName: "arrow.down.circle.fill")
                    .foregroundStyle(TocaBonitoTheme.Colors.textSecondary)
            }
        }
        .buttonStyle(.plain)
        .disabled(state != nil)
    }

    private func streamBadge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.caption2)
            .fontWeight(.medium)
            .foregroundStyle(color)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(color.opacity(0.15))
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    private func sourceBadgeColor(_ source: String) -> Color {
        switch source {
        case "WEB-DL": return .blue
        case "BluRay": return .cyan
        case "WEBRip": return .teal
        case "TS", "CAM": return .orange
        default: return TocaBonitoTheme.Colors.textTertiary
        }
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: TocaBonitoTheme.Spacing.lg) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(TocaBonitoTheme.Colors.accent)
            Text(message)
                .font(TocaBonitoTheme.Fonts.body)
                .foregroundStyle(TocaBonitoTheme.Colors.textSecondary)
            Button("Retry") {
                Task {
                    await viewModel.loadDetails()
                    await viewModel.loadStreams()
                }
            }
            .foregroundStyle(TocaBonitoTheme.Colors.accent)
        }
        .padding(TocaBonitoTheme.Spacing.xxl)
    }
}
