import SwiftUI

struct MyListView: View {
    @Environment(ThemeProvider.self) private var theme
    @State private var viewModel: MyListViewModel
    var onSelectItem: ((MediaItem) -> Void)?

    init(viewModel: MyListViewModel, onSelectItem: ((MediaItem) -> Void)? = nil) {
        self._viewModel = State(initialValue: viewModel)
        self.onSelectItem = onSelectItem
    }

    private let columns = [
        GridItem(.flexible(), spacing: TocaBonitoTheme.Spacing.sm),
        GridItem(.flexible(), spacing: TocaBonitoTheme.Spacing.sm),
        GridItem(.flexible(), spacing: TocaBonitoTheme.Spacing.sm),
    ]

    var body: some View {
        Group {
            if viewModel.isLoading {
                LoadingView()
            } else if viewModel.favorites.isEmpty {
                emptyState
            } else {
                gridContent
            }
        }
        .scrollContentBackground(.hidden)
        .background(
            ZStack {
                theme.colors.background
                SilhouetteBackground(color: theme.colors.silhouetteColor)
            }
            .ignoresSafeArea()
        )
        .task {
            await viewModel.loadFavorites()
        }
    }

    private var gridContent: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: TocaBonitoTheme.Spacing.md) {
                ForEach(viewModel.favorites) { item in
                    Button {
                        onSelectItem?(item)
                    } label: {
                        PosterCardView(title: item.title, posterURL: item.posterURL)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive) {
                            Task { await viewModel.removeFavorite(id: item.id) }
                        } label: {
                            Label("Remove from My List", systemImage: "minus.circle")
                        }
                    }
                }
            }
            .padding(TocaBonitoTheme.Spacing.lg)
        }
    }

    private var emptyState: some View {
        VStack(spacing: TocaBonitoTheme.Spacing.md) {
            Spacer()
            Image(systemName: "heart.slash")
                .font(.system(size: 48))
                .foregroundStyle(theme.colors.textTertiary)
            Text("Your list is empty")
                .font(TocaBonitoTheme.Fonts.sectionTitle)
                .foregroundStyle(theme.colors.textPrimary)
            Text("Add movies and shows to keep track of what you want to watch.")
                .font(TocaBonitoTheme.Fonts.body)
                .foregroundStyle(theme.colors.textSecondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(TocaBonitoTheme.Spacing.xxl)
        .accessibilityIdentifier(AccessibilityID.MyList.emptyState)
    }
}
