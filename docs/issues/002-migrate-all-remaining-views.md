# Issue 2: Migrate All Remaining Views to Dynamic Theme

## What to build

Mechanical migration of all remaining views (~13 files) from static `TocaBonitoTheme.Colors.X` to dynamic `theme.colors.X` via `@Environment(ThemeProvider.self)`. After this issue, the ENTIRE app follows the active theme — every screen, every component.

Also removes the now-dead `Colors` enum from `TocaBonitoTheme.swift`, leaving only the static layout constants (Spacing, CornerRadius, Poster, Hero, Fonts).

The migration per file is:
1. Add `@Environment(ThemeProvider.self) private var theme`
2. Find-replace `TocaBonitoTheme.Colors.` → `theme.colors.`

Stream badge colors in DetailView (`.blue`, `.cyan`, `.teal`, `.orange`, `.purple`) remain hardcoded — they represent source metadata, not brand identity.

## Acceptance criteria

- [ ] ContentCarouselView uses `theme.colors.X` for all color references
- [ ] PosterCardView uses `theme.colors.X` for all color references
- [ ] LoadingView uses `theme.colors.X` for all color references
- [ ] ExploreView uses `theme.colors.X` for all color references
- [ ] ExploreFilterView uses `theme.colors.X` for all color references
- [ ] SearchView uses `theme.colors.X` for all color references
- [ ] MyListView uses `theme.colors.X` for all color references
- [ ] DetailView uses `theme.colors.X` for all theme color references (stream badge colors unchanged)
- [ ] FormatGuideView uses `theme.colors.X` for all color references
- [ ] PlayerView uses `theme.colors.X` for all color references
- [ ] TrackSelectionView uses `theme.colors.X` for all color references
- [ ] DownloadsView uses `theme.colors.X` for all color references
- [ ] `TocaBonitoTheme.Colors` enum is removed — only Spacing, CornerRadius, Poster, Hero, Fonts remain
- [ ] Zero references to `TocaBonitoTheme.Colors` in the entire codebase (grep confirms)
- [ ] Build succeeds
- [ ] Full test suite passes
- [ ] Switching theme in Settings visually updates ALL screens

## Blocked by

- Issue 1: Theme Infrastructure + Tracer Bullet
