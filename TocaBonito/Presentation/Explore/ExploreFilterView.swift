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
        VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.lg) {
            headerBar
            yearSection
            genreSection
        }
        .padding(TocaBonitoTheme.Spacing.lg)
        .background(TocaBonitoTheme.Colors.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.large))
        .shadow(color: .black.opacity(0.5), radius: 20)
        .padding(.horizontal, TocaBonitoTheme.Spacing.lg)
    }

    private var headerBar: some View {
        HStack {
            Text("Filters")
                .font(TocaBonitoTheme.Fonts.sectionTitle)
                .foregroundStyle(TocaBonitoTheme.Colors.textPrimary)
            Spacer()
            if !selectedGenreIds.isEmpty || selectedYearFilter != nil {
                Button("Clear") {
                    onClear()
                }
                .font(TocaBonitoTheme.Fonts.body)
                .foregroundStyle(TocaBonitoTheme.Colors.accent)
            }
            Button {
                onDismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(TocaBonitoTheme.Colors.textSecondary)
            }
        }
    }

    private var yearSection: some View {
        VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.sm) {
            Text("Year")
                .font(TocaBonitoTheme.Fonts.body)
                .foregroundStyle(TocaBonitoTheme.Colors.textSecondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 70))], spacing: TocaBonitoTheme.Spacing.sm) {
                ForEach(YearFilter.allCases) { year in
                    chipButton(label: year.label, isSelected: selectedYearFilter == year) {
                        onSelectYear(year)
                    }
                }
            }
        }
    }

    private var genreSection: some View {
        VStack(alignment: .leading, spacing: TocaBonitoTheme.Spacing.sm) {
            Text("Genres")
                .font(TocaBonitoTheme.Fonts.body)
                .foregroundStyle(TocaBonitoTheme.Colors.textSecondary)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100))], spacing: TocaBonitoTheme.Spacing.sm) {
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
                .font(TocaBonitoTheme.Fonts.caption)
                .lineLimit(1)
                .padding(.horizontal, TocaBonitoTheme.Spacing.md)
                .padding(.vertical, TocaBonitoTheme.Spacing.sm)
                .frame(maxWidth: .infinity)
                .background(isSelected ? TocaBonitoTheme.Colors.accent : TocaBonitoTheme.Colors.cardBackground)
                .foregroundStyle(isSelected ? .white : TocaBonitoTheme.Colors.textPrimary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
