# TocaBonito Android Port — Phase Plan

## Overview

Full port of TocaBonito from iOS (Swift/SwiftUI) to Android (Kotlin/Compose).
Architecture: Fully reactive, multi-module, MVI.
Organization: `Drible-Studios` on GitHub.

---

## Phase 0: Infrastructure Setup
**Goal:** Repos exist, Android project compiles, theme is applied, navigation shell works.

### Tasks
1. Create GitHub org `Drible-Studios`
2. Create repos: `tocabonito-android`, `tocabonito-specs`
3. Migrate current iOS repo to `Drible-Studios/tocabonito-ios`
4. Scaffold Android project with multi-module Gradle structure:
   - `:app`, `:core:domain`, `:core:data`, `:core:ui`, `:core:testing`
   - `:feature:catalog`, `:feature:player`, `:feature:detail`, `:feature:downloads`, `:feature:settings`, `:feature:mylist` (empty shells)
5. Configure Gradle convention plugins (`build-logic/`):
   - `tocabonito.android.application`
   - `tocabonito.android.library`
   - `tocabonito.android.feature`
   - `tocabonito.android.compose`
   - `tocabonito.kotlin.library` (for :core:domain — pure Kotlin, no Android)
   - Application ID: `studios.drible.tocabonito`
6. Set up Hilt at `:app` level
7. Implement TocaBonito design system in `:core:ui`:
   - Theme (dark-first, Material 3, matching iOS palette)
   - Typography, spacing, color tokens
8. Implement navigation shell in `:app`:
   - Bottom navigation (Home, Explore, Search, Downloads, My List)
   - Settings accessed from Home toolbar button (not a tab)
   - Navigation coordinator managing per-tab back stacks
   - Empty placeholder screens in each feature module
9. Secrets management: `local.properties` + BuildConfig fields for API keys
10. `.gitignore`, `gradle.properties`, version catalog (`libs.versions.toml`)

### Deliverable
App compiles and runs. Shows bottom nav with 5 tabs (Home, Explore, Search, Downloads, My List), each showing "Coming soon" placeholder. Settings accessible from Home toolbar. Theme matches iOS app's dark aesthetic.

---

## Phase 1: Core Data Layer
**Goal:** Network clients, database, and repository interfaces work end-to-end.

### Tasks
1. `:core:domain` — Port all domain entities, repository interfaces, and service protocols:
   - Entities: `MediaItem` (includes `MediaType` enum), `StreamOption`, `StreamLink`, `Episode`
   - Entities: `AudioTrack`, `SubtitleTrack`, `WatchProgress`, `DownloadItem`, `DownloadState`, `DownloadError`, `Genre`
   - Repository interfaces: `CatalogRepository`, `StreamRepository`, `FavoritesRepository`, `ProgressRepository`, `DownloadRepository`, `FileStorageRepository`
   - Service protocols: `CloudAccountProvider`, `DataPortabilityService`, `FavoritesSyncService`, `ProgressSyncService`, `SettingsSyncService`, `SyncStatusProvider`
   - Infrastructure protocols: `KeyValueStore`, `KeyValueSyncStore`, `NetworkConnectivity`, `NotificationObserving`
   - Pure Kotlin — no Android dependencies
2. `:core:data` — Implement all infrastructure:
   - Ktor HTTP clients: `TMDBClient`, `TorrentioClient`, `RealDebridClient`, `OpenSubtitlesClient`
   - Room database: `FavoriteEntity`, `WatchProgressEntity`, `DownloadEntity` + DAOs (Flow-returning)
   - Repository implementations: `CatalogRepositoryImpl`, `StreamRepositoryImpl`, `FavoritesRepositoryImpl`, `ProgressRepositoryImpl`
   - `StreamSorter` (port from iOS) + `StreamMetadataParser` (Torrentio response parsing)
   - Contract tests with JSON fixtures from real API responses
3. `:core:testing` — Fakes for all repository interfaces and service protocols defined in `:core:domain`
4. Property-based tests for `StreamSorter` and `StreamMetadataParser` (Kotest)

### Deliverable
All repositories compile and pass integration tests. No UI yet (tests drive everything).

---

## Phase 2: Catalog & Search (First Visible Feature)
**Goal:** User can browse and search content.

### Tasks
1. `:feature:catalog` — Implement:
   - `HomeScreen` (trending movies, trending series, continue watching)
   - `ExploreScreen` (genre-based browsing, horizontal carousels, genre + year filter chips)
   - `SearchScreen` (debounced search, results grid)
   - ViewModels: `HomeViewModel`, `ExploreViewModel`, `SearchViewModel`
   - MVI state machines with sealed UiState classes
2. Image loading with Coil (poster grids, backdrop headers)
3. Pull-to-refresh, pagination (TMDB pages)
4. Shimmer loading states (matching iOS)
5. Paparazzi screenshot tests for key screens
6. Wire navigation: Home tab → HomeScreen, Explore tab → ExploreScreen, Search tab → SearchScreen

### Deliverable
App shows real TMDB content. User can browse home, explore by genre, and search. No playback yet.

---

## Phase 3: Detail & Stream Resolution
**Goal:** User can view movie/series details and see available streams.

### Tasks
1. `:feature:detail` — Implement:
   - `DetailScreen` (backdrop, metadata, cast, overview)
   - `SeasonEpisodeList` (for series — expandable seasons)
   - `StreamSelectionSheet` (bottom sheet with sorted/filtered streams)
   - `DetailViewModel` (orchestrates stream fetching + resolution)
2. Stream sorting UI (quality badges, file size, source labels)
3. Filter chips (quality, source, size)
4. Loading/error states for stream resolution
5. Navigation: catalog item tap → detail screen

### Deliverable
User can tap any item, see details, select a stream, and trigger resolution (but no playback yet).

---

## Phase 4: Video Player
**Goal:** Full playback experience with track selection.

### Tasks
1. `:feature:player` — Implement:
   - `PlayerScreen` (Media3 ExoPlayer in Compose)
   - Transport controls (play/pause, seek, skip ±10s)
   - Gesture controls (swipe brightness/volume, double-tap skip)
   - `TrackSelectionSheet` (audio track + subtitle picker)
   - `PlayerViewModel` (MVI: play/pause/seek intents)
2. Subtitle rendering (Media3 built-in + external SRT/VTT from OpenSubtitles)
3. Watch progress tracking (save position on pause/exit)
4. Resume playback ("Continue watching" integration with Phase 2)
5. Picture-in-Picture support
6. Media session (notification controls, lock screen)
7. Stream quality adaptation (HLS adaptive bitrate)

### Deliverable
Full playback works. User can search → detail → select stream → play with subtitles and track selection.

---

## Phase 5: Favorites & My List
**Goal:** User can save favorites and manage watchlist.

> **Note:** This phase is small by design. Room persistence is already built in Phase 1, and the add/remove UI lives in `:feature:detail` (Phase 3). This phase only adds the dedicated My List tab screen.

### Tasks
1. `:feature:mylist` — Implement:
   - `MyListScreen` (grid of favorited items, reactive via Flow)
   - Empty state with call-to-action
2. Wire navigation: My List tab → grid → tap item → detail screen (reuses Phase 3 navigation)

### Deliverable
User can favorite items (from detail screen) and see them in My List tab. Reactive — add/remove reflects immediately.

---

## Phase 6: Downloads
**Goal:** Offline playback via download management.

### Tasks
1. `:core:data` — Implement `DownloadRepositoryImpl` and download infrastructure:
   - `DownloadPipeline` (WorkManager-based)
   - Stream resolution → download URL → background download
   - Progress tracking, pause/resume, integrity verification (`IntegrityVerifier`)
   - Rate limiting (`RDRateLimiter` — RealDebrid API limits)
   - Circuit breaker for failed downloads
   - Network observer (pause on metered/disconnected)
2. `:feature:downloads` — Implement:
   - `DownloadsScreen` (active, completed, failed sections)
   - Download progress indicators
   - Swipe-to-delete, retry failed
   - Storage management (total space, per-item size)
3. Offline playback (Media3 from local file)
4. Background download notifications

### Deliverable
User can download streams for offline viewing. Downloads survive app/process death.

---

## Phase 7: Cloud Sync & Settings
**Goal:** Watch progress, favorites, and settings sync across devices. Architecture is backend-agnostic.

### Tasks
1. `:core:data` — Implement sync services (interfaces defined in Phase 1):
   - Firebase Auth (anonymous + upgrade to email)
   - `FirebaseProgressSyncService` (implements `ProgressSyncService`)
   - `FirebaseFavoritesSyncService` (implements `FavoritesSyncService`)
   - `FirebaseSettingsSyncService` (implements `SettingsSyncService`)
   - `FirebaseSyncStatusProvider` (implements `SyncStatusProvider`)
   - `FirebaseAccountProvider` (implements `CloudAccountProvider`)
   - `FirestoreKeyValueSyncStore` (implements `KeyValueSyncStore`)
   - Conflict resolution (last-write-wins, same as iOS)
   - Architecture is backend-agnostic: sync services are protocol-driven, Firebase is one implementation. Same pattern as iOS where iCloud and Firebase are interchangeable backends behind the same interfaces.
2. `:feature:settings` — Implement:
   - `SettingsScreen` (account, sync status, preferences)
   - Data portability (export/import JSON — `DataPortabilityService`)
   - About/version info
3. Offline-first: Room is source of truth, sync backends push/pull in background

### Deliverable
Full feature parity with iOS. User data syncs via Firebase (swappable backend). Settings configurable.

---

## Phase 8: Polish & Parity
**Goal:** Match iOS quality, fill gaps, harden.

### Tasks
1. Error handling UX (network errors, API failures, graceful degradation)
2. Deep links / share intents
3. Adaptive layouts (tablet, foldable — Compose WindowSizeClass)
4. Performance profiling (startup, scroll jank, memory)
5. Accessibility (TalkBack, content descriptions, focus order)
6. ProGuard/R8 optimization
7. App icon, splash screen (Jetpack Splash)
8. E2E smoke tests with Maestro (3-5 critical journeys)
9. Detekt custom rules enforcing architecture (no cross-feature imports)

### Deliverable
Production-ready Android app with full feature parity.

---

## Dependency Graph (Phase Order)

```
Phase 0 (infra) → Phase 1 (data) → Phase 2 (catalog) → Phase 3 (detail) → Phase 4 (player)
                                  → Phase 5 (favorites) [after Phase 3 — needs detail screen]
                                  → Phase 6 (downloads) [after Phase 4]
                                  → Phase 7 (sync) [after Phase 1 — needs data layer + at least one consumer]
                                  → Phase 8 (polish) [after all]
```

Phases 2-5 can partially overlap. Phase 6 requires Phase 4 (player for offline playback).
Phase 7's real dependency is Phase 1 (data layer provides interfaces) — it syncs progress, favorites, and settings, so ideally runs after Phase 5 when all three data types exist.

---

## Out of Scope (for now)
- CI/CD (GitHub Actions) — added later
- Play Store release pipeline
- Analytics/crash reporting (Firebase Crashlytics)
- TV/Wear OS variants
- Widgets
