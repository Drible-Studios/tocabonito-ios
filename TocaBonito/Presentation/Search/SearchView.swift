import SwiftUI

struct SearchView: View {
    @Environment(ThemeProvider.self) private var theme
    @State private var viewModel: SearchViewModel
    var onSelectItem: ((MediaItem) -> Void)?

    init(viewModel: SearchViewModel, onSelectItem: ((MediaItem) -> Void)? = nil) {
        self._viewModel = State(initialValue: viewModel)
        self.onSelectItem = onSelectItem
    }

    private let columns = [
        GridItem(.flexible(), spacing: TocaBonitoTheme.Spacing.sm),
        GridItem(.flexible(), spacing: TocaBonitoTheme.Spacing.sm),
        GridItem(.flexible(), spacing: TocaBonitoTheme.Spacing.sm),
    ]

    var body: some View {
        VStack(spacing: 0) {
            searchBar

            if viewModel.isSearching {
                Spacer()
                ProgressView()
                    .tint(theme.colors.textSecondary)
                Spacer()
            } else if viewModel.results.isEmpty && !viewModel.query.isEmpty {
                emptyState
            } else {
                resultsGrid
            }
        }
        .background(
            ZStack {
                theme.colors.background
                SilhouetteBackground(color: theme.colors.silhouetteColor)
            }
            .ignoresSafeArea()
        )
    }

    private var searchBar: some View {
        HStack(spacing: TocaBonitoTheme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(theme.colors.textTertiary)
            TextField("Search movies & shows", text: $viewModel.query)
                .foregroundStyle(theme.colors.textPrimary)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .accessibilityIdentifier(AccessibilityID.Search.searchField)
                .onChange(of: viewModel.query) {
                    viewModel.searchQueryChanged()
                }
            if !viewModel.query.isEmpty {
                Button {
                    viewModel.query = ""
                    viewModel.results = []
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(theme.colors.textTertiary)
                }
            }
        }
        .padding(TocaBonitoTheme.Spacing.md)
        .background(theme.colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.medium))
        .padding(.horizontal, TocaBonitoTheme.Spacing.lg)
        .padding(.vertical, TocaBonitoTheme.Spacing.sm)
    }

    private var resultsGrid: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: TocaBonitoTheme.Spacing.md) {
                ForEach(viewModel.results) { item in
                    Button {
                        onSelectItem?(item)
                    } label: {
                        PosterCardView(title: item.title, posterURL: item.posterURL)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(TocaBonitoTheme.Spacing.lg)
        }
    }

    private var emptyState: some View {
        VStack(spacing: TocaBonitoTheme.Spacing.md) {
            Spacer()
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(theme.colors.textTertiary)
            Text("No results found")
                .font(TocaBonitoTheme.Fonts.body)
                .foregroundStyle(theme.colors.textSecondary)
            Spacer()
        }
    }
}
