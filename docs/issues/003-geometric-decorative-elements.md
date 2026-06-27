# Issue 3: Geometric Decorative Elements

## What to build

Add the "Full Joga Bonito" visual identity layer: geometric decorative elements that give the app a premium, Brazilian-football-inspired feel. These are purely additive overlays — they don't replace any existing layout, they enhance it.

Elements to add:
- **Hero cantoneiras**: Corner bracket overlays on HeroBannerView. Top-left uses `theme.colors.accent`, top-right uses `theme.colors.secondary`.
- **Section triangles**: Small arrow-shaped marker before each section title in ContentCarouselView. Uses `theme.colors.accent`.
- **Card corner accents**: Small triangle at top-right of poster cards in PosterCardView. Uses `theme.colors.accent`.
- **Background geo-pattern**: Subtle repeating triangular pattern at ~5% opacity behind scrollable content in HomeView. Uses `theme.colors.accent` + `theme.colors.secondary`.
- **Nav/tab bar borders**: Toolbar background matching the theme's background color.

All elements reference `accent` and `secondary` from the active palette, so they automatically adapt when the user switches themes.

## Acceptance criteria

- [ ] HeroBannerView shows corner bracket (cantoneira) at top-left in accent color
- [ ] HeroBannerView shows corner bracket (cantoneira) at top-right in secondary color
- [ ] ContentCarouselView shows a small triangle before each section title in accent color
- [ ] PosterCardView shows a small triangle accent at top-right corner in accent color
- [ ] HomeView has a subtle geometric background pattern at ~5% opacity
- [ ] Background pattern uses both accent and secondary colors
- [ ] Navigation bar background matches the active theme's background color
- [ ] All decorative elements adapt color when the user switches theme
- [ ] Decorative elements don't interfere with tap targets or content readability
- [ ] Build succeeds
- [ ] All existing tests still pass (decorations are purely visual, no logic changes)

## Blocked by

- Issue 2: Migrate All Remaining Views to Dynamic Theme
