# PRD: Dynamic Theme System — Toca Bonito

## Problem Statement

The app was renamed from Debridflix to Toca Bonito (inspired by "Joga Bonito") but the UI still uses the old Netflix-clone aesthetic: black backgrounds with red accents. The visual identity doesn't match the new brand. The user wants a Brazilian football-inspired design with multiple color options — and the ability to switch between them.

## Solution

A dynamic theme system with 4 color palettes. Three are inspired by the Brazilian national team and Joga Bonito brand, plus one legacy dark aesthetic for users who prefer it. The app ships with "Canarinho" (yellow background, blue cards, green accent) as the default, and the user can switch to "Seleção Azul" (deep blue background), "Joga Bonito" (deep green background, CBF away kit look), or "DarkFlix" (dark background, red accent — the original Netflix-inspired aesthetic) in Settings. All views feature a subtle Ronaldinho silhouette background decoration that adapts to the active theme's colors.

## User Stories

1. As a user, I want the app to default to a yellow/green/blue "Canarinho" theme, so that the visual identity matches the Toca Bonito / Joga Bonito brand
2. As a user, I want to switch between 4 themes in Settings, so that I can choose the color palette I prefer
3. As a user, I want the theme change to take effect immediately without restarting the app, so that the experience feels responsive
4. As a user, I want my theme choice to persist across app launches, so that I don't have to re-select every time
5. As a user, I want the status bar and system chrome to adapt to the active theme (light for Canarinho, dark for Azul/Joga Bonito/DarkFlix), so that text is always readable
6. As a user, I want to see color previews in a dedicated theme picker screen, so that I can visually compare themes before selecting
7. As a user, I want a subtle Ronaldinho silhouette in the background (at ~5% opacity), so that the app feels like a premium branded experience with a Joga Bonito identity
8. As a user, I want the Play button to use the theme's accent color, so that call-to-action elements are always visually prominent regardless of which theme is active
9. As a user, I want progress bars (continue watching) to use a secondary theme color, so that they're visible but don't compete with primary actions
10. As a user, I want filter chips and active tab indicators to follow the theme's accent color, so that selected states are clear
11. As a user, I want poster cards to have subtle border accents in the theme's accent color, so that they pop against the background
12. As a user, I want the nav bar and tab bar borders to use theme-appropriate accent colors, so that the UI chrome feels cohesive

## Implementation Decisions

### Architecture

- **ThemePalette**: Immutable `Sendable` struct holding all color tokens plus a `colorScheme` property (`.light` or `.dark`). Four static instances: `.canarinho`, `.selecaoAzul`, `.jogaBonito`, `.darkFlix`.
- **ThemeProvider**: `@Observable @MainActor` class owning the active selection. Persists choice to UserDefaults (key: `tocabonito_selected_theme`). Exposes `colors: ThemePalette` and `colorScheme: ColorScheme` computed properties. Contains `AppTheme` enum (`CaseIterable`, `Identifiable`) with `palette` and `displayName` accessors.
- **Injection**: `ThemeProvider` is owned by `@State` at the app root and injected via `.environment(themeProvider)`. Views access it with `@Environment(ThemeProvider.self) private var theme`.
- **No singletons**. No `@Entry`. No `@EnvironmentObject`. Single access pattern throughout.
- **Static layout constants** (`Spacing`, `CornerRadius`, `Poster`, `Hero`, `Fonts`) remain unchanged in `TocaBonitoTheme` — they do not vary by theme.

### Color Palettes

Each palette defines: `background`, `cardBackground`, `surfaceElevated`, `accent`, `secondary`, `textPrimary`, `textSecondary`, `textTertiary`, `gradientBottom`, `silhouetteColor`, `colorScheme`.

**Canarinho (default):**
- Background: #FFD100 (yellow), Cards: #001A4D (blue), Surface: #A6A500 (muted gold), Accent: #009B3A (green), Secondary: #001A4D (blue), Text: dark blue, Silhouette: dark blue, ColorScheme: light

**Seleção Azul:**
- Background: #001A4D (blue), Cards: #002466 (lighter blue), Surface: #003399 (bright blue), Accent: #FFD100 (yellow), Secondary: #009B3A (green), Text: white, Silhouette: white, ColorScheme: dark

**Joga Bonito:**
- Background: #002E1A (green), Cards: #003D24 (lighter green), Surface: #004D2E (bright green), Accent: #FFD100 (yellow), Secondary: #003399 (blue), Text primary: #FFD100 (yellow — CBF away kit look), Text secondary/tertiary: white at 75%/50%, Silhouette: yellow, ColorScheme: dark

**DarkFlix:**
- Background: #141414 (near-black), Cards: #1F1F1F (dark gray), Surface: #2E2E2E (medium gray), Accent: #E31E26 (red), Secondary: #4D4D4D (gray), Text: white, Silhouette: red, ColorScheme: dark

### Migration approach

- Mechanical find-replace of `TocaBonitoTheme.Colors.X` → `theme.colors.X` across ~16 view files
- Each view gains `@Environment(ThemeProvider.self) private var theme`
- The old `Colors` enum is removed from `TocaBonitoTheme.swift`
- Hardcoded `.preferredColorScheme(.dark)` at root is replaced with `.preferredColorScheme(themeProvider.colorScheme)`
- All hardcoded white colors replaced with theme palette equivalents

### Background decoration

- **SilhouetteBackground**: A `ronaldinho_silhouette` image asset rendered as a template image in the palette's `silhouetteColor` at 5% opacity, scaled to 90% and centered. Used as background across all main screens (Home, Explore, Search, Downloads, My List, Settings, Detail, Theme Picker).
- The silhouette color adapts per theme: dark blue (Canarinho), white (Seleção Azul), yellow (Joga Bonito), red (DarkFlix).
- No geometric patterns (cantoneiras, triangles, diamonds) were implemented — the silhouette provides sufficient branded texture.

### Settings UI

- New "Appearance" section in SettingsView with a row that navigates to the theme picker
- `ThemePickerView` presented as a `.sheet` modal with a `NavigationStack`
- 2-column grid of theme cards, each showing a color preview (background, card, accent colors)
- Active theme indicated by accent-colored border stroke + filled checkmark icon
- Tapping a card calls `theme.selected = .newTheme` — propagation is instant
- "Done" button dismisses the sheet

## Testing Decisions

### What makes a good test

Tests should verify external behavior: does ThemeProvider persist and restore the correct theme? Does it expose the right palette for each selection? Tests should NOT verify SwiftUI view rendering or environment propagation — those are framework guarantees.

### Modules to test

- **ThemeProvider** — the only module with meaningful logic (selection, persistence, default fallback)
- **ThemePalette** — verify all four static palettes have distinct, non-nil values (guards against copy-paste errors)

### Test approach

Following the existing pattern in `SettingsViewModelTests.swift`:
- Use Swift Testing framework (`@Suite(.serialized)`, `@Test`, `#expect`)
- Test against real UserDefaults (clear before/after each test)
- `@MainActor` for actor-isolated classes
- No mocking of UserDefaults — same approach as existing settings tests

### Test cases

- ThemeProvider defaults to `.canarinho` when no stored value
- ThemeProvider restores stored selection on init (tested with `.selecaoAzul`)
- `selected` didSet persists to UserDefaults (tested with `.jogaBonito`)
- `colorScheme` returns `.light` for canarinho, `.dark` for all others (azul, jogaBonito, darkFlix)
- Unknown stored string falls back to `.canarinho` (e.g. legacy "campoVerde" value)
- All four palettes are `Equatable`-distinct from each other
- DarkFlix restores correctly from storage
- `silhouetteColor` exists and is correct on all palettes

## Out of Scope

- Light/dark mode toggle independent of theme selection
- Per-screen or per-component theme overrides
- User-customizable colors (color picker)
- Dynamic font or spacing changes between themes
- Animated transitions between themes
- Theme scheduling (auto-switch by time of day)
- Additional themes beyond the initial 4
- App icon changes per theme
- Geometric decorative patterns (cantoneiras, section triangles, card corner accents) — replaced by the silhouette approach

## Further Notes

- The "Canarinho" default theme uses `.light` colorScheme because its yellow background needs dark text in the status bar. This is a departure from the current hardcoded dark mode.
- The `SilhouetteBackground` is purely additive — it doesn't replace any existing layout logic, it overlays on top via ZStack.
- The theme system is designed so adding a 5th theme requires only adding a new `ThemePalette` static instance and a new case to `AppTheme` — no view changes needed.
- Stream badge colors (WEB-DL blue, BluRay cyan, etc.) in DetailView remain hardcoded — they represent source metadata, not brand identity.
- "Joga Bonito" uses yellow as `textPrimary` (not white) to evoke the CBF away kit aesthetic — text and silhouette are both gold against dark green.
- "DarkFlix" preserves the original Debridflix look for users who preferred the Netflix-style dark UI with red accents.
