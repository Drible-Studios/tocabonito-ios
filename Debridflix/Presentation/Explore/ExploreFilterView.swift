import SwiftUI

struct ExploreFilterView: View {
    @Binding var selectedGenreIds: Set<Int>
    @Binding var selectedYearFilter: YearFilter?
    let genres: [Genre]
    let onToggleGenre: (Int) -> Void
    let onSelectYear: (YearFilter?) -> Void
    let onClear: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.lg) {
            headerBar
            yearSection
            genreSection
        }
        .padding(DebridflixTheme.Spacing.lg)
        .background(DebridflixTheme.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: DebridflixTheme.CornerRadius.large))
        .shadow(color: .black.opacity(0.5), radius: 20)
        .padding(.horizontal, DebridflixTheme.Spacing.lg)
    }

    private var headerBar: some View {
        HStack {
            Text("Filters")
                .font(DebridflixTheme.Fonts.sectionTitle)
                .foregroundStyle(DebridflixTheme.Colors.textPrimary)
            Spacer()
            if !selectedGenreIds.isEmpty || selectedYearFilter != nil {
                Button("Clear") {
                    onClear()
                }
                .font(DebridflixTheme.Fonts.body)
                .foregroundStyle(DebridflixTheme.Colors.accent)
            }
            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(DebridflixTheme.Colors.textSecondary)
            }
        }
    }

    private var yearSection: some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.sm) {
            Text("Year")
                .font(DebridflixTheme.Fonts.body)
                .foregroundStyle(DebridflixTheme.Colors.textSecondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 70))], spacing: DebridflixTheme.Spacing.sm) {
                ForEach(YearFilter.allCases) { year in
                    chipButton(label: year.label, isSelected: selectedYearFilter == year) {
                        onSelectYear(year)
                    }
                }
            }
        }
    }

    private var genreSection: some View {
        VStack(alignment: .leading, spacing: DebridflixTheme.Spacing.sm) {
            Text("Genres")
                .font(DebridflixTheme.Fonts.body)
                .foregroundStyle(DebridflixTheme.Colors.textSecondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: DebridflixTheme.Spacing.sm) {
                ForEach(genres) { genre in
                    chipButton(label: genre.name, isSelected: selectedGenreIds.contains(genre.id)) {
                        onToggleGenre(genre.id)
                    }
                }
            }
        }
    }

    private func chipButton(label: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(DebridflixTheme.Fonts.caption)
                .lineLimit(1)
                .padding(.horizontal, DebridflixTheme.Spacing.md)
                .padding(.vertical, DebridflixTheme.Spacing.sm)
                .frame(maxWidth: .infinity)
                .background(isSelected ? DebridflixTheme.Colors.accent : DebridflixTheme.Colors.cardBackground)
                .foregroundStyle(isSelected ? .white : DebridflixTheme.Colors.textPrimary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
