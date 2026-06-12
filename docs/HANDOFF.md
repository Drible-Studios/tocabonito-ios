# Handoff: Debridflix iOS MVP

## What is this project?

A Netflix-like iOS app that streams content via **Real-Debrid** (torrent CDN/cache) + **Torrentio** (content resolver) + **TMDB** (catalog/metadata). Native Swift/SwiftUI, iOS 18+.

## Current State

**The app builds, installs on physical iPhone, and loads real TMDB data (movie posters, trending, etc.).**

### What works:
- Project compiles (Swift 6.3, Xcode 26.5, XcodeGen)
- TMDB API integration (Bearer token auth) — loads real catalog data
- All screens exist: Home, Search, My List, Detail, Player, Settings
- Tab navigation with Coordinator pattern
- Settings screen saves API keys to UserDefaults
- App detects first launch and shows Settings if no keys configured
- Installs and runs on physical iPhone 16 Pro

### What doesn't work yet:
1. **Torrentio blocked on corporate WiFi** — the Play button triggers Torrentio API which is blocked by the corporate network. Works on 4G/5G. The `nw_connection` errors in logs are just iOS noise, not the real error.
2. **Detail screen layout** — text is slightly cut off on the left edge. Last fix used `GeometryReader` to constrain backdrop image width. Needs verification on device (latest build installed but not confirmed).
3. **Player not tested end-to-end** — needs Torrentio working (requires non-corporate network) to resolve a stream and play via AVPlayer HLS.

## Architecture

```
Clean Architecture (3 layers) + MVVM + Repository + DI + Coordinator

Domain:  Entities + Protocol definitions
Data:    API Clients (TMDB, Torrentio, RealDebrid) + SwiftData + Repository impls
Present: SwiftUI Views + @Observable ViewModels
```

Key files:
- `project.yml` — XcodeGen project definition (run `xcodegen generate` after changes)
- `Debridflix/DI/DependencyContainer.swift` — wires everything, has `.live()` and `.mock()` factories
- `Debridflix/App/DebridflixApp.swift` — entry point, creates container from UserDefaults keys
- `Debridflix/App/AppCoordinator.swift` — navigation state management

## Build Commands

**IMPORTANT:** Scheme-based `xcodebuild` with `-destination` does NOT work on this machine (Xcode 26.5 platform issue). Use:

```bash
# Build for device
xcodebuild -project Debridflix.xcodeproj -scheme Debridflix -configuration Debug -destination 'id=D7A613EF-643D-5763-B7D4-6BAE9A7F01E3' build

# Build for simulator
xcodebuild -project Debridflix.xcodeproj -scheme Debridflix -configuration Debug -destination 'id=FE168664-CEB7-419F-93B6-CA39E05FD110' build

# Install on device
xcrun devicectl device install app --device D7A613EF-643D-5763-B7D4-6BAE9A7F01E3 <path-to-.app>

# Simulator screenshot
xcrun simctl io FE168664-CEB7-419F-93B6-CA39E05FD110 screenshot /tmp/screenshot.png
```

## Environment Constraints

- **Netskope** system extension on Mac intercepts all traffic — Torrentio (`torrentio.strem.fun`) is blocked
- **iPhone on WiFi** may also be blocked if on corporate WiFi — use 4G/5G for Torrentio
- **TMDB** works fine from both Mac and iPhone
- **Real-Debrid API** works from Mac (tested with curl)
- iOS Simulator uses Mac network (Torrentio blocked) — use device on cellular for full flow testing

## Git History

```
34607d8 feat: implement frontend UI (screens, player, navigation, app shell)
dfc0207 feat: implement backend data layer (API clients, persistence, repositories, mocks)
6360e9d feat: add domain entities, repository protocols, and DI container
cfea16e chore: initial project setup with XcodeGen
```

Plus uncommitted fixes:
- TMDB auth changed from `?api_key=` to `Authorization: Bearer` header
- `#if DEBUG` mock removed — now always uses live repos if keys exist
- `AppCoordinator.init()` checks `SettingsViewModel.keysAreConfigured`
- Detail/Hero backdrop constrained with GeometryReader to fix left-cut layout

## What to do next

Priority order:

1. **Fix the Detail screen left-cut layout** — verify GeometryReader fix works, or try `.containerRelativeFrame(.horizontal)` instead
2. **Test Play flow on 4G** — switch iPhone to cellular, tap Play on a movie, verify Torrentio resolves → RD transcodes → AVPlayer plays HLS
3. **Handle Torrentio failures gracefully** — show "Switch to mobile data" message if Torrentio returns network error
4. **Polish UI** — the Home hero banner text is also slightly cut (same backdrop issue), poster cards may need size tuning
5. **Commit all uncommitted fixes**

## Reference Documents

- Implementation plans: `docs/superpowers/plans/2026-06-11-plan1-foundation.md`, `plan2-backend.md`, `plan3-frontend.md`
- Memory: `/Users/JFUJIOK/.claude/projects/-Users-JFUJIOK-projects-jeffujioka-realdebrid/memory/`

## Suggested Skills

- `/superpowers:systematic-debugging` — for diagnosing the layout cut issue and player flow
- `/superpowers:verification-before-completion` — before claiming any fix works, verify on device
- `/run` — to launch and visually verify changes on simulator
- `/diagnose` — if the player flow fails end-to-end on cellular
