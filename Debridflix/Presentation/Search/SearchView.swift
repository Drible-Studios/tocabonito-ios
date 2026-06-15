import SwiftUI

struct SearchView: View {
    @State private var viewModel: SearchViewModel
    var onSelectItem: ((MediaItem) -> Void)?

    init(viewModel: SearchViewModel, onSelectItem: ((MediaItem) -> Void)? = nil) {
        self._viewModel = State(initialValue: viewModel)
        self.onSelectItem = onSelectItem
    }

    private let columns = [
        GridItem(.flexible(), spacing: DebridflixTheme.Spacing.sm),
        GridItem(.flexible(), spacing: DebridflixTheme.Spacing.sm),
        GridItem(.flexible(), spacing: DebridflixTheme.Spacing.sm),
    ]

    var body: some View {
        VStack(spacing: 0) {
            searchBar

            if viewModel.isSearching {
                Spacer()
                ProgressView()
                    .tint(DebridflixTheme.Colors.textSecondary)
                Spacer()
            } else if viewModel.results.isEmpty && !viewModel.query.isEmpty {
                emptyState
            } else {
                resultsGrid
            }
        }
        .background(DebridflixTheme.Colors.background)
    }

    private var searchBar: some View {
        HStack(spacing: DebridflixTheme.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(DebridflixTheme.Colors.textTertiary)
            TextField("Search movies & shows", text: $viewModel.query)
                .foregroundStyle(DebridflixTheme.Colors.textPrimary)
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
                        .foregroundStyle(DebridflixTheme.Colors.textTertiary)
                }
            }
        }
        .padding(DebridflixTheme.Spacing.md)
        .background(DebridflixTheme.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.medium))
        .padding(.horizontal, DebridflixTheme.Spacing.lg)
        .padding(.vertical, DebridflixTheme.Spacing.sm)
    }

    private var resultsGrid: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: DebridflixTheme.Spacing.md) {
                ForEach(viewModel.results) { item in
                    Button {
                        onSelectItem?(item)
                    } label: {
                        PosterCardView(title: item.title, posterURL: item.posterURL)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(DebridflixTheme.Spacing.lg)
        }
    }

    private var emptyState: some View {
        VStack(spacing: DebridflixTheme.Spacing.md) {
            Spacer()
            Image(systemName: "magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(DebridflixTheme.Colors.textTertiary)
            Text("No results found")
                .font(DebridflixTheme.Fonts.body)
                .foregroundStyle(DebridflixTheme.Colors.textSecondary)
            Spacer()
        }
    }
}
