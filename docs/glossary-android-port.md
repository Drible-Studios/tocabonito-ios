# Glossary — TocaBonito Android Port

## Architecture

| Term | Definition |
|------|-----------|
| **MVI** | Model-View-Intent. Unidirectional architecture where user actions (Intents) produce new state (Model) rendered by the View. Single source of truth for UI state. |
| **Fully Reactive Pipeline** | Architecture where every data layer emits continuous streams (Flow). No pull-based data fetching — the UI subscribes and recomposes on every emission. Room → Flow → Repository → Flow → ViewModel → StateFlow → Compose. |
| **Multi-module Gradle** | Project structured as independent Gradle modules with explicit dependency declarations. Enables parallel compilation, enforces architectural boundaries at build time. |
| **Convention Plugin** | Shared Gradle build logic (in `build-logic/`) applied to modules via `plugins { id("tocabonito.android.feature") }`. Eliminates duplicated build configuration. |
| **Feature Module** | A Gradle module containing one user-facing feature (e.g. `:feature:player`). Self-contained: has its own UI, ViewModel, navigation, and tests. Never depends on other feature modules. |
| **Core Module** | A Gradle module containing shared infrastructure (e.g. `:core:data`, `:core:ui`). Feature modules depend on core modules, never the reverse. |

## Reactive Primitives (Kotlin)

| Term | Definition |
|------|-----------|
| **Flow** | Cold asynchronous stream. Emits values lazily when collected. Used for data that changes over time (DB queries, network polling). |
| **StateFlow** | Hot stream that always holds the latest value. Used in ViewModels to expose UI state. Compose collects it via `collectAsStateWithLifecycle()`. |
| **SharedFlow** | Hot stream for events (one-shot navigation, snackbar). Unlike StateFlow, can emit without subscribers and doesn't replay by default. |
| **Turbine** | Testing library for Flow. Lets you assert emissions sequentially: `flow.test { assertEquals(expected, awaitItem()) }`. |

## Android-Specific

| Term | Definition |
|------|-----------|
| **Jetpack Compose** | Android's modern declarative UI toolkit. Functions annotated `@Composable` describe UI that recomposes when state changes. SwiftUI equivalent. |
| **Hilt** | Dependency injection framework built on Dagger. Provides compile-time verified DI with Android lifecycle awareness. `@Inject`, `@HiltViewModel`, `@Module`. |
| **Room** | SQLite abstraction with compile-time query verification. DAOs return `Flow<T>` for reactive queries. SwiftData equivalent. |
| **Media3 / ExoPlayer** | Google's media playback library. Handles HLS/DASH, subtitles, track selection, DRM. The player behind YouTube. AVPlayer equivalent. |
| **WorkManager** | Guaranteed background execution that survives process death. Used for downloads, sync. Respects battery/network constraints. |
| **Paparazzi** | Screenshot testing library. Renders Composables to images WITHOUT a device/emulator. Catches visual regressions in CI. |
| **Coil** | Image loading library built for Compose. Coroutine-based, memory-efficient, supports placeholder/crossfade. AsyncImage equivalent. |
| **Ktor** | Kotlin-native HTTP client. Coroutine-based, multiplatform-ready. Used for all API calls (RealDebrid, TMDB, Torrentio, OpenSubtitles). |
| **Maestro** | E2E testing framework. Declarative YAML flows that drive the real app. Used for smoke tests of critical user journeys. |
| **Detekt** | Static analysis / linting for Kotlin. Custom rules enforce architecture (e.g. "feature modules cannot import from other features"). |

## Testing

| Term | Definition |
|------|-----------|
| **Fake** | A lightweight, hand-written implementation of an interface for testing. Preferred over mocks because it tests behavior, not call sequences. Lives in `:core:testing`. |
| **Contract Test** | Verifies that serialized API responses match expected shapes. Catches backend drift without hitting the network. Uses JSON fixture files. |
| **Property-Based Test** | Generates random inputs (via Kotest generators) and asserts invariants hold for ALL of them. Finds edge cases humans miss. Example: "sorted streams are always in descending quality order, regardless of input ordering." |
| **Screenshot Test** | Renders a Composable to a PNG and compares against a golden reference. Catches visual regressions without running on device. (Paparazzi) |
| **Smoke Test** | Minimal E2E test that exercises the critical happy path. "Can a user search, select, and play a stream?" (Maestro) |

## Cross-Platform

| Term | Definition |
|------|-----------|
| **Specs Repo** | `Drible-Studios/tocabonito-specs` — shared source of truth for API contracts, feature specifications, and cross-platform ADRs. Both apps implement against these. |
| **Feature Parity** | Both platforms deliver the same user-facing capabilities, verified by implementing from the same spec. |
| **API Contract** | JSON schema or documented response shape for an external API (RealDebrid, TMDB, etc.). Shared between platforms to prevent behavioral drift. |
| **Backend-Agnostic Sync** | Architecture pattern where sync services are defined as interfaces (`:core:domain`) and backends (Firebase, iCloud, etc.) are interchangeable implementations in `:core:data`. Both platforms use this pattern. |
