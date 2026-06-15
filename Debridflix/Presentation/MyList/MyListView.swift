import SwiftUI

struct MyListView: View {
    @State private var viewModel: MyListViewModel
    var onSelectItem: ((MediaItem) -> Void)?

    init(viewModel: MyListViewModel, onSelectItem: ((MediaItem) -> Void)? = nil) {
        self._viewModel = State(initialValue: viewModel)
        self.onSelectItem = onSelectItem
    }

    private let columns = [
        GridItem(.flexible(), spacing: DebridflixTheme.Spacing.sm),
        GridItem(.flexible(), spacing: DebridflixTheme.Spacing.sm),
        GridItem(.flexible(), spacing: DebridflixTheme.Spacing.sm),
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
        .background(DebridflixTheme.Colors.background)
        .task {
            await viewModel.loadFavorites()
        }
    }

    private var gridContent: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: DebridflixTheme.Spacing.md) {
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
            .padding(DebridflixTheme.Spacing.lg)
        }
    }

    private var emptyState: some View {
        VStack(spacing: DebridflixTheme.Spacing.md) {
            Spacer()
            Image(systemName: "heart.slash")
                .font(.system(size: 48))
                .foregroundStyle(DebridflixTheme.Colors.textTertiary)
            Text("Your list is empty")
                .font(DebridflixTheme.Fonts.sectionTitle)
                .foregroundStyle(DebridflixTheme.Colors.textPrimary)
            Text("Add movies and shows to keep track of what you want to watch.")
                .font(DebridflixTheme.Fonts.body)
                .foregroundStyle(DebridflixTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(DebridflixTheme.Spacing.xxl)
        .accessibilityIdentifier(AccessibilityID.MyList.emptyState)
    }
}
