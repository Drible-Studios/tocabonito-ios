import SwiftUI

struct DetailView: View {
    @State private var viewModel: DetailViewModel
    var onPlay: ((StreamOption) -> Void)?

    init(viewModel: DetailViewModel, onPlay: ((StreamOption) -> Void)? = nil) {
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
        .background(DebridflixTheme.Colors.background)
        .task {
            await viewModel.loadDetails()
            await viewModel.loadStreams()
        }
    }

    private var contentView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.lg) {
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
        ZStack(alignment: .bottomLeading) {
            AsyncImage(url: viewModel.displayItem.backdropURL) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().aspectRatio(contentMode: .fill)
                default:
                    Rectangle().fill(DebridflixTheme.Colors.cardBackground)
                }
            }
            .frame(height: 250)
            .clipped()

            LinearGradient(
                colors: [.clear, DebridflixTheme.Colors.background],
                startPoint: .center,
                endPoint: .bottom
            )
        }
    }

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.xs) {
            Text(viewModel.displayItem.title)
                .font(DebridflixTheme.Fonts.heroTitle)
                .foregroundStyle(DebridflixTheme.Colors.textPrimary)

            HStack(spacing: DebridflixTheme.Spacing.md) {
                Text(String(viewModel.displayItem.releaseYear))
                    .font(DebridflixTheme.Fonts.caption)
                    .foregroundStyle(DebridflixTheme.Colors.textSecondary)

                HStack(spacing: DebridflixTheme.Spacing.xs) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(.yellow)
                        .font(.caption2)
                    Text(String(format: "%.1f", viewModel.displayItem.voteAverage))
                        .font(DebridflixTheme.Fonts.caption)
                        .foregroundStyle(DebridflixTheme.Colors.textSecondary)
                }

                Text(viewModel.displayItem.mediaType == .movie ? "Movie" : "Series")
                    .font(DebridflixTheme.Fonts.caption)
                    .foregroundStyle(DebridflixTheme.Colors.textTertiary)
                    .padding(.horizontal, DebridflixTheme.Spacing.sm)
                    .padding(.vertical, 2)
                    .background(DebridflixTheme.Colors.surfaceElevated)
                    .clipShape(RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.small))
            }
        }
        .padding(.horizontal, DebridflixTheme.Spacing.lg)
    }

    private var actionButtons: some View {
        HStack(spacing: DebridflixTheme.Spacing.md) {
            if let firstStream = viewModel.streams.first {
                Button {
                    onPlay?(firstStream)
                } label: {
                    HStack(spacing: DebridflixTheme.Spacing.xs) {
                        Image(systemName: "play.fill")
                        Text("Play")
                    }
                    .font(DebridflixTheme.Fonts.body)
                    .fontWeight(.semibold)
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DebridflixTheme.Spacing.md)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.small))
                }
            }

            Button {
                Task { await viewModel.toggleFavorite() }
            } label: {
                VStack(spacing: DebridflixTheme.Spacing.xs) {
                    Image(systemName: viewModel.isFavorite ? "checkmark" : "plus")
                        .font(.title3)
                    Text("My List")
                        .font(DebridflixTheme.Fonts.caption)
                }
                .foregroundStyle(DebridflixTheme.Colors.textPrimary)
            }
        }
        .padding(.horizontal, DebridflixTheme.Spacing.lg)
    }

    private var overviewSection: some View {
        Text(viewModel.displayItem.overview)
            .font(DebridflixTheme.Fonts.body)
            .foregroundStyle(DebridflixTheme.Colors.textSecondary)
            .padding(.horizontal, DebridflixTheme.Spacing.lg)
    }

    private var streamsSection: some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.sm) {
            if viewModel.isLoadingStreams {
                ProgressView()
                    .tint(DebridflixTheme.Colors.textSecondary)
                    .padding(.horizontal, DebridflixTheme.Spacing.lg)
            } else if !viewModel.streams.isEmpty {
                Text("Available Streams")
                    .font(DebridflixTheme.Fonts.sectionTitle)
                    .foregroundStyle(DebridflixTheme.Colors.textPrimary)
                    .padding(.horizontal, DebridflixTheme.Spacing.lg)

                ForEach(viewModel.streams) { stream in
                    Button {
                        onPlay?(stream)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(stream.quality)
                                    .font(DebridflixTheme.Fonts.body)
                                    .fontWeight(.medium)
                                    .foregroundStyle(DebridflixTheme.Colors.textPrimary)
                                Text(stream.title)
                                    .font(DebridflixTheme.Fonts.caption)
                                    .foregroundStyle(DebridflixTheme.Colors.textTertiary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text(stream.size)
                                .font(DebridflixTheme.Fonts.caption)
                                .foregroundStyle(DebridflixTheme.Colors.textSecondary)
                            Image(systemName: "play.circle.fill")
                                .foregroundStyle(DebridflixTheme.Colors.accent)
                        }
                        .padding(DebridflixTheme.Spacing.md)
                        .background(DebridflixTheme.Colors.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.medium))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, DebridflixTheme.Spacing.lg)
                }
            }
        }
    }

    private var seasonPickerSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DebridflixTheme.Spacing.sm) {
                ForEach(0..<viewModel.seasons.count, id: \.self) { index in
                    Button {
                        viewModel.selectedSeason = index
                    } label: {
                        Text("Season \(index + 1)")
                            .font(DebridflixTheme.Fonts.body)
                            .foregroundStyle(
                                viewModel.selectedSeason == index
                                    ? DebridflixTheme.Colors.textPrimary
                                    : DebridflixTheme.Colors.textTertiary
                            )
                            .padding(.horizontal, DebridflixTheme.Spacing.md)
                            .padding(.vertical, DebridflixTheme.Spacing.sm)
                            .background(
                                viewModel.selectedSeason == index
                                    ? DebridflixTheme.Colors.surfaceElevated
                                    : Color.clear
                            )
                            .clipShape(RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.medium))
                    }
                }
            }
            .padding(.horizontal, DebridflixTheme.Spacing.lg)
        }
    }

    private var episodeListSection: some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.sm) {
            ForEach(viewModel.currentEpisodes) { episode in
                HStack(spacing: DebridflixTheme.Spacing.md) {
                    if let stillURL = episode.stillURL {
                        AsyncImage(url: stillURL) { phase in
                            switch phase {
                            case .success(let image):
                                image.resizable().aspectRatio(contentMode: .fill)
                            default:
                                Rectangle().fill(DebridflixTheme.Colors.cardBackground)
                            }
                        }
                        .frame(width: 120, height: 68)
                        .clipShape(RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.small))
                    } else {
                        Rectangle()
                            .fill(DebridflixTheme.Colors.cardBackground)
                            .frame(width: 120, height: 68)
                            .clipShape(RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.small))
                            .overlay {
                                Image(systemName: "play.circle")
                                    .foregroundStyle(DebridflixTheme.Colors.textTertiary)
                            }
                    }

                    VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.xs) {
                        Text("\(episode.formattedCode) - \(episode.name)")
                            .font(DebridflixTheme.Fonts.body)
                            .fontWeight(.medium)
                            .foregroundStyle(DebridflixTheme.Colors.textPrimary)
                            .lineLimit(1)
                        Text(episode.overview)
                            .font(DebridflixTheme.Fonts.caption)
                            .foregroundStyle(DebridflixTheme.Colors.textTertiary)
                            .lineLimit(2)
                    }

                    Spacer()
                }
                .padding(.horizontal, DebridflixTheme.Spacing.lg)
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
                .foregroundStyle(DebridflixTheme.Colors.textSecondary)
            Button("Retry") {
                Task {
                    await viewModel.loadDetails()
                    await viewModel.loadStreams()
                }
            }
            .foregroundStyle(DebridflixTheme.Colors.accent)
        }
        .padding(DebridflixTheme.Spacing.xxl)
    }
}
