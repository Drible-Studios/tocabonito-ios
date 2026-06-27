import SwiftUI

struct ExploreView: View {
    @Environment(ThemeProvider.self) private var theme
    @State private var viewModel: ExploreViewModel
    @State private var lastVisibleGenreId: Int?
    var onSelectItem: ((MediaItem) -> Void)?

    init(viewModel: ExploreViewModel, onSelectItem: ((MediaItem) -> Void)? = nil) {
        self._viewModel = State(initialValue: viewModel)
        self.onSelectItem = onSelectItem
    }

    var body: some View {
        ZStack(alignment: .top) {
            mainContent
            if viewModel.showingFilter {
                filterOverlay
            }
        }
        .background(
            ZStack {
                theme.colors.background
                SilhouetteBackground(color: theme.colors.silhouetteColor)
            }
            .ignoresSafeArea()
        )
        .task {
            await viewModel.loadGenres()
        }
        .onChange(of: viewModel.selectedType) { _, _ in
            Task { await viewModel.onTypeChanged() }
        }
    }

    private var mainContent: some View {
        VStack(spacing: 0) {
            controlBar
            Group {
                if viewModel.isLoadingGenres {
                    LoadingView()
                } else if let error = viewModel.errorMessage {
                    errorView(error)
                } else {
                    genreScrollView
                }
            }
        }
    }

    private var controlBar: some View {
        VStack(spacing: TocaBonitoTheme.Spacing.sm) {
            HStack {
                HStack(spacing: 0) {
                    ForEach([MediaType.movie, MediaType.series], id: \.self) { type in
                        Button {
                            viewModel.selectedType = type
                        } label: {
                            Text(type == .movie ? "Movies" : "Series")
                                .font(TocaBonitoTheme.Fonts.body)
                                .fontWeight(.medium)
                                .foregroundStyle(viewModel.selectedType == type ? theme.colors.cardBackground : theme.colors.textPrimary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, TocaBonitoTheme.Spacing.sm)
                                .background(viewModel.selectedType == type ? theme.colors.accent : theme.colors.surfaceElevated)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.medium))

                filterButton
            }
            .padding(.horizontal, TocaBonitoTheme.Spacing.lg)
            .padding(.vertical, TocaBonitoTheme.Spacing.sm)
        }
    }

    private var filterButton: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                viewModel.showingFilter.toggle()
            }
        } label: {
            Image(systemName: viewModel.hasActiveFilters ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                .font(.title3)
                .foregroundStyle(viewModel.hasActiveFilters ? theme.colors.accent : theme.colors.textPrimary)
        }
    }

    private var genreScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: TocaBonitoTheme.Spacing.xl) {
                    ForEach(viewModel.visibleGenres) { genre in
                        GenreRowView(
                            genre: genre,
                            items: viewModel.genreRows[genre.id] ?? [],
                            onSelectItem: { onSelectItem?($0) }
                        )
                        .id(genre.id)
                        .onAppear { lastVisibleGenreId = genre.id }
                        .task(id: viewModel.filterVersion) {
                            await viewModel.loadRowIfNeeded(genre: genre)
                        }
                    }
                }
                .padding(.vertical, TocaBonitoTheme.Spacing.lg)
            }
            .onAppear {
                if let genreId = lastVisibleGenreId {
                    proxy.scrollTo(genreId, anchor: .top)
                }
            }
        }
    }

    private var filterOverlay: some View {
        VStack {
            ExploreFilterView(
                selectedGenreIds: $viewModel.selectedGenreIds,
                selectedYearFilter: $viewModel.selectedYearFilter,
                genres: viewModel.genres,
                onToggleGenre: { viewModel.toggleGenre($0) },
                onSelectYear: { viewModel.selectYear($0) },
                onClear: { viewModel.clearFilters() },
                onDismiss: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.showingFilter = false
                    }
                }
            )
            .transition(.move(edge: .top).combined(with: .opacity))
            Spacer()
        }
        .padding(.top, 60)
        .background(Color.black.opacity(0.4).ignoresSafeArea().onTapGesture {
            withAnimation(.easeInOut(duration: 0.2)) {
                viewModel.showingFilter = false
            }
        })
    }

    private func errorView(_ message: String) -> some View {
        VStack(spacing: TocaBonitoTheme.Spacing.lg) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle)
                .foregroundStyle(theme.colors.accent)
            Text(message)
                .font(TocaBonitoTheme.Fonts.body)
                .foregroundStyle(theme.colors.textSecondary)
                .multilineTextAlignment(.center)
            Button("Retry") {
                Task { await viewModel.loadGenres() }
            }
            .foregroundStyle(theme.colors.accent)
        }
        .padding(TocaBonitoTheme.Spacing.xxl)
    }
}

private struct GenreRowView: View {
    let genre: Genre
    let items: [MediaItem]
    var onSelectItem: ((MediaItem) -> Void)?

    var body: some View {
        ContentCarouselView(
            title: genre.name,
            items: items,
            onSelectItem: { onSelectItem?($0) }
        )
    }
}
