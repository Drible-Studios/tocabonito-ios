# Issue 1: Theme Infrastructure + Tracer Bullet

## What to build

Create the dynamic theme system infrastructure (ThemePalette struct + ThemeProvider observable) and prove it works end-to-end by migrating HomeView, HeroBannerView, and MainTabView to the new system. Add a theme selector in Settings with 3 tappable previews. After this issue, a user can: open the app → see Canarinho theme → go to Settings → switch to Seleção Azul → return to Home → see the change instantly.

This is the tracer bullet: it cuts through every layer (data persistence, state management, DI via environment, view rendering, user interaction) in the thinnest possible vertical slice.

Key decisions:
- `ThemePalette` is an immutable `Equatable, Sendable` struct with 3 static instances
- `ThemeProvider` is `@Observable @MainActor`, persists to UserDefaults, owned by `@State` at app root
- Injection via `.environment(themeProvider)`, access via `@Environment(ThemeProvider.self)`
- No singletons, no `@Entry`, no `@EnvironmentObject`
- Default theme: `.canarinho` (yellow BG, blue cards, green accent, light colorScheme)
- `.preferredColorScheme` at root adapts based on active theme

## Acceptance criteria

- [ ] `ThemePalette` struct exists with `background`, `cardBackground`, `surfaceElevated`, `accent`, `secondary`, `textPrimary`, `textSecondary`, `textTertiary`, `gradientBottom`, `colorScheme` properties
- [ ] Three static palette instances: `.canarinho`, `.selecaoAzul`, `.campoVerde` with correct hex values per spec
- [ ] `ThemeProvider` defaults to `.canarinho` when no UserDefaults value stored
- [ ] `ThemeProvider` persists selection to UserDefaults on change
- [ ] `ThemeProvider` restores stored selection on init
- [ ] Unknown stored value falls back to `.canarinho`
- [ ] ThemeProvider is injected at app root via `.environment()`
- [ ] `.preferredColorScheme` at root uses `themeProvider.colorScheme` (light for canarinho, dark for others)
- [ ] HomeView, HeroBannerView, MainTabView use `@Environment(ThemeProvider.self)` and `theme.colors.X`
- [ ] Settings has "Appearance" section with 3 mini-previews showing each theme's colors
- [ ] Tapping a theme in Settings changes all migrated views immediately
- [ ] All unit tests pass (ThemeProvider persistence, defaults, fallback, palette distinctness)
- [ ] Build succeeds with zero warnings related to theme

## Blocked by

None - can start immediately.
