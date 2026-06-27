# ADR-0008: Android Architecture — Fully Reactive Multi-Module

## Status
Accepted

## Date
2026-06-27

## Context

The Android app must be built with state-of-the-art practices (2026), prioritizing:
- Fully reactive data pipeline (no imperative data fetching)
- Maximum modularity with compile-time boundary enforcement
- Testability at every layer without mock-heavy approaches
- Jetpack Compose as the UI framework

## Decision

### Architecture Pattern: MVI + Fully Reactive Pipeline

```
Room/Network → Flow → Repository → Flow → ViewModel (MVI) → Compose State → UI
```

Every layer emits `Flow<T>`. No single-shot suspend functions for observable data.
Suspend functions are reserved for one-shot commands (write operations, navigation triggers).

### Module Structure (Feature-first — Netflix/Spotify model)

```
:app                    → Application entry point, navigation host, Hilt setup
:core:domain            → Domain entities + repository interfaces + service protocols (pure Kotlin, no Android)
:core:data              → Repository impls, Room DB, Ktor clients, sync service impls, WorkManager
:core:ui                → Design system, theme, shared Composables, resources
:core:testing           → Shared fakes for all interfaces, Turbine helpers, Kotest generators, fixtures
:feature:catalog        → Home, Explore, Search (screens + ViewModels + feature logic)
:feature:player         → Video playback, track selection, subtitle rendering
:feature:detail         → Movie/series detail, stream selection, episodes
:feature:downloads      → Download management UI + download pipeline orchestration
:feature:settings       → Preferences, sync status, account, data portability
:feature:mylist         → Favorites/watchlist
```

**Fat features, thin core.** Each `:feature:*` owns its full vertical slice —
ViewModel, UI, navigation, and feature-specific orchestration logic. The `:core:*`
modules provide shared primitives that multiple features consume.

### Dependency Rules (enforced via Gradle module dependencies)
- `:feature:*` → `:core:domain`, `:core:data`, `:core:ui`
- `:feature:*` → NEVER depends on another `:feature:*`
- `:core:data` → `:core:domain` (implements interfaces defined there)
- `:core:domain` → no dependencies (pure Kotlin)
- `:core:testing` → `:core:domain` (provides fakes for all interfaces)
- `:app` → all `:feature:*` modules (for navigation graph assembly)

### Technology Stack

| Concern | Library | Rationale |
|---------|---------|-----------|
| UI | Jetpack Compose + Material 3 | Declarative, reactive, SwiftUI equivalent |
| Architecture | MVI (custom or Orbit MVI) | Unidirectional, testable, composable |
| Async | Kotlin Coroutines + Flow + StateFlow | Native reactive primitives |
| DI | Hilt | Compile-time safe, lifecycle-aware |
| Network | Ktor + kotlinx.serialization | Coroutine-native, suspend-based API, lightweight |
| Database | Room + Flow queries | Reactive local persistence |
| Media | Media3 (ExoPlayer) | Industry standard, subtitle/track support |
| Images | Coil 3 (Compose) | Coroutine-native, memory efficient |
| Cloud sync | Firebase Android SDK | Same backend as iOS app (backend-agnostic via interfaces) |
| Downloads | WorkManager + custom pipeline | Process-death safe, resumable |
| Navigation | Compose Navigation (type-safe) | Compiler-verified routes |
| Testing | JUnit5 + Turbine + Kotest + Paparazzi | Flow testing, property-based, screenshot |

### Reactive Pipeline Detail

```kotlin
// Room DAO — always returns Flow, never suspend for queries
@Query("SELECT * FROM favorites ORDER BY addedAt DESC")
fun observeAll(): Flow<List<FavoriteEntity>>

// Repository — exposes domain models as Flow
fun observeFavorites(): Flow<List<MediaItem>>

// ViewModel — reduces to UI state via MVI
val uiState: StateFlow<MyListUiState>
```

### Testing Strategy

| Layer | Test type | Tools |
|-------|-----------|-------|
| :core:domain | Property-based | Kotest property testing, generators |
| :core:data (network) | Contract tests | JSON fixtures, kotlinx.serialization |
| :core:data (database) | Integration | Room in-memory + Turbine for Flow |
| :core:data (repos) | Integration | Real Room + fake network |
| :feature:* | UI (screenshot) | Paparazzi (zero-device) |
| :feature:* | Compose UI tests | Compose test rules |
| :app | E2E smoke tests | Maestro (3-5 critical user journeys) |

No mock-heavy unit tests. Prefer fakes (in :core:testing) over mocks.
Property-based tests for data transformations (sorting, filtering, parsing).

### Backend-Agnostic Sync Architecture

Sync services are defined as interfaces in `:core:domain` and implemented in `:core:data`.
Firebase is one backend; the architecture supports swapping it without touching feature code.

```kotlin
// :core:domain — interface
interface SettingsSyncService {
    suspend fun pushAll()
    suspend fun pullAll()
    fun startObserving()
    fun stopObserving()
}

// :core:data — one implementation (Firebase)
class FirebaseSettingsSyncService @Inject constructor(...) : SettingsSyncService

// Same pattern applies to: ProgressSyncService, FavoritesSyncService, CloudAccountProvider
```

This mirrors the iOS architecture where iCloud and Firebase are interchangeable backends behind the same protocols.

## Consequences

### Positive
- Fully reactive: UI always reflects latest data, no stale state
- Modules compile in parallel — fast incremental builds
- Dependency rules prevent spaghetti
- :core:domain is pure Kotlin — portable, trivially testable
- Fakes over mocks — tests verify behavior, not implementation

### Negative
- More modules = more Gradle configuration boilerplate
- Fully reactive requires discipline (no sneaky `.first()` calls)
- Initial setup time is higher than a monolithic app module

### Mitigations
- Gradle convention plugins reduce boilerplate
- Lint rules / detekt custom rules flag non-reactive patterns
- :core:testing provides utilities that make reactive testing ergonomic
