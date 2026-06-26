// TocaBonito/Presentation/Settings/ThemePickerView.swift
import SwiftUI

struct ThemePickerView: View {
    @Environment(ThemeProvider.self) private var theme
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: TocaBonitoTheme.Spacing.lg) {
                    ForEach(ThemeProvider.AppTheme.allCases) { appTheme in
                        Button {
                            theme.selected = appTheme
                        } label: {
                            themeCard(appTheme)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(TocaBonitoTheme.Spacing.lg)
            }
            .navigationTitle("Choose Theme")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(theme.colors.accent)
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
        }
    }

    private func themeCard(_ appTheme: ThemeProvider.AppTheme) -> some View {
        VStack(spacing: TocaBonitoTheme.Spacing.sm) {
            RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.large)
                .fill(appTheme.palette.background)
                .frame(height: 120)
                .overlay(
                    VStack(spacing: TocaBonitoTheme.Spacing.xs) {
                        RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.small)
                            .fill(appTheme.palette.cardBackground)
                            .frame(width: 50, height: 35)
                        RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.small)
                            .fill(appTheme.palette.accent)
                            .frame(width: 40, height: 8)
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: TocaBonitoTheme.CornerRadius.large)
                        .stroke(
                            theme.selected == appTheme
                                ? appTheme.palette.accent
                                : Color.clear,
                            lineWidth: 3
                        )
                )

            Text(appTheme.displayName)
                .font(TocaBonitoTheme.Fonts.cardTitle)
                .foregroundStyle(theme.colors.textPrimary)

            Image(systemName: theme.selected == appTheme ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(theme.selected == appTheme ? theme.colors.accent : theme.colors.textTertiary)
                .font(.body)
        }
    }
}
