# ADR 0005: Downloads Architecture — Pragmatic Now, World-Class Later

## Status

Accepted (2026-06-24)

## Context

We're adding offline video downloads to Debridflix. This is a large feature touching persistence, background processing, file management, network monitoring, and UI across multiple screens.

The codebase today uses:
- XcodeGen (project.yml) + CocoaPods (MobileVLCKit)
- Monolithic target (no SPM packages)
- @Observable @MainActor ViewModels
- SwiftData with @ModelActor repositories
- Protocol-based DI via DependencyContainer
- Standard async/await (no custom actors, no event bus, no pub/sub)
- Swift 6 strict concurrency (complete mode)
- Mocks in main target (`/Debridflix/Mocks/`)

We considered a "world-class 2026" architecture including SPM modules, event sourcing, domain event bus, @globalActor, property-based testing, projections, and Live Activities. After reviewing the actual codebase, we found that most of these would create architectural inconsistency — alien patterns in a codebase that doesn't use them.

## Decision

### What we implement NOW (Phase 1-3 of Downloads)

Patterns that **fit the existing codebase** or are **justified by the problem domain**:

| Pattern | Justification |
|---------|---------------|
| `actor DownloadManager` | Downloads are inherently concurrent; actor isolation is the correct Swift 6 tool. New to codebase but necessary. |
| `DownloadStateMachine` (struct, pure functions) | State transitions must be explicit and testable. Simple struct with `canTransition(from:to:)`, not full event sourcing. |
| SwiftData `@Model DownloadRecord` | Follows existing persistence pattern (FavoriteItem, WatchProgressRecord). Denormalized metadata like WatchProgressRecord. |
| `@ModelActor SwiftDataDownloadRepository` | Same pattern as SwiftDataProgressRepository. |
| `IntegrityVerifier` (AVAsset check post-download) | Downloads can corrupt; verifying playability before marking complete prevents broken UX. |
| Background `URLSession` with delegate | Required by iOS for downloads that survive app termination. New infrastructure but non-optional. |
| `NWPathMonitor` for network changes | WiFi→cellular detection is required for the "confirm mobile data" UX. |
| Circuit breaker + rate limiter for RD API | Downloads trigger many unrestrict calls; without protection we'd hammer a failing API. Isolated to download module. |
| `ContentSource` enum for PlayerViewModel | Minimal refactor (new convenience init) to support local file playback alongside streaming. |
| `NetworkObserver` actor | Wraps NWPathMonitor with AsyncStream. Isolated, doesn't affect existing networking code. |

### What we DEFER for later refactoring

These patterns would genuinely improve the architecture but require app-wide adoption to be consistent. Each is tracked below with rationale, trigger condition, and migration path.

---

## Deferred: SPM Modularization

**What:** Extract Domain, Data, Presentation into separate Swift Packages with compile-time dependency enforcement.

**Why defer:** The entire app is one target. Introducing SPM for downloads alone creates a two-class system. Modularization should be all-or-nothing.

**Why it's better:** Compile-time boundary enforcement. Faster incremental builds. Independent testing. Clearer ownership boundaries. Prevents imports that violate layer rules.

**Trigger to implement:** When the app has 3+ major features that would benefit from isolation (Downloads, Player, Catalog each as packages), OR when build times exceed 60s.

**Migration path:**
1. Extract `Domain/` into `DebridflixDomain` package (entities + protocols only, zero deps)
2. Extract `Data/` into `DebridflixData` package (depends on Domain)
3. Extract each feature's Presentation into feature packages
4. App target becomes thin shell: DI wiring + entry point
5. Test targets per package with faster feedback loops
6. CocoaPods → SPM for MobileVLCKit (when available) or keep mixed

**Estimated effort:** 3-5 days for full migration. Non-breaking if done correctly.

---

## Deferred: Event Sourcing for Download State

**What:** Replace SwiftData `stateRaw` field with an append-only event log. Current state is derived by replaying events.

**Why defer:** SwiftData `@Model` with explicit state + resumeData covers 95% of the use case. Event sourcing adds complexity (event schema versioning, log compaction, replay performance) without proportional benefit at our current scale.

**Why it's better:**
- Perfect crash recovery (replay exact sequence)
- Time-travel debugging (export log → reproduce in test)
- Audit trail (why did this download fail 3 times?)
- Enables undo/replay features later
- Never lose information (events are immutable facts)

**Trigger to implement:** When debugging download failures becomes painful (can't reproduce state sequences), OR when we need analytics on download behavior patterns.

**Migration path:**
1. Add `DownloadEvent` Codable enum alongside existing DownloadRecord
2. Add `events: [Data]` field to DownloadRecord (JSON-encoded events)
3. Write events on every state change (alongside updating stateRaw)
4. Initially dual-write: state field (for UI queries) + event log (for debugging)
5. Once stable: derive state from events, remove stateRaw
6. Add log compaction (keep only last N events per download + summary)

**Estimated effort:** 2-3 days for dual-write, 1 day to flip to event-derived state.

---

## Deferred: Domain Event Bus

**What:** Typed pub/sub system for cross-cutting concerns. `DownloadCompleted` event triggers Spotlight indexing, notification, auto-next-episode, storage recalculation — without direct coupling.

**Why defer:** The app uses no pub/sub today. Every ViewModel pulls data directly from repositories. Introducing an event bus for one feature while the rest uses pull-based observation creates inconsistency.

**Why it's better:**
- Zero coupling between subsystems (downloads doesn't import spotlight, notifications, etc.)
- Easy to add new reactions (just subscribe) without modifying existing code
- Testable in isolation (verify event was published, not that 5 side effects happened)
- Natural fit for features that span multiple screens (download state affects DetailView, HomeView, DownloadsView)

**Trigger to implement:** When 3+ ViewModels need to react to the same state change (e.g., download completes → DownloadsView updates, DetailView shows badge, HomeView shows "available offline"), OR when adding a new subscriber requires modifying the publisher.

**Migration path:**
1. Define `DomainEvent` protocol + concrete events
2. Implement `DomainEventBus` as `@Observable @MainActor` (consistent with existing patterns)
3. Publisher: DownloadManager publishes events after state changes
4. Subscribers: ViewModels subscribe in their init
5. Migrate existing cross-view updates (e.g., favorites changes affecting multiple views) to event bus
6. Eventually: all inter-feature communication goes through events

**Estimated effort:** 1 day for infrastructure, 1 day per feature migration.

---

## Deferred: Property-Based Testing

**What:** Instead of manually writing each state transition test, generate random event sequences and verify invariants always hold ("no sequence of N actions produces an invalid state").

**Why defer:** Swift ecosystem doesn't have a mature PBT library with good DX in 2026. Custom generators are possible but add maintenance burden. Swift Testing's `@Test(arguments:)` with exhaustive parameterized tests covers the same ground for our finite state machine.

**Why it's better:**
- Finds edge cases humans don't think of
- Tests invariants rather than specific cases
- Shrinks failing cases to minimal reproduction
- Higher confidence with fewer hand-written tests

**Trigger to implement:** When a state machine bug escapes to production that parameterized tests missed, OR when a good Swift PBT library emerges (swift-quickcheck, swift-hypothesis, etc.).

**Migration path:**
1. Adopt PBT library
2. Define generators for DownloadEvent sequences
3. Define invariants: "state is always valid", "event log always reconstructs current state", "completed downloads always have a file path"
4. Run with large iteration count (10,000+ sequences)
5. Keep existing parameterized tests as regression suite

**Estimated effort:** 1-2 days including generator development.

---

## Deferred: Live Activities + Dynamic Island

**What:** Download progress shown on Lock Screen and Dynamic Island without opening the app.

**Why defer:** Requires Widget Extension target (separate process, limited API, different lifecycle). ActivityKit has specific data size limits. Mixing this into core download architecture adds scope and complexity to the initial implementation.

**Why it's better:**
- User sees download progress without opening app
- Professional feel (same as Apple Music, Netflix, Safari downloads)
- Dynamic Island compact view shows progress at a glance

**Trigger to implement:** After core download engine is stable and tested (Phase 1-2 complete).

**Migration path:**
1. Add Widget Extension target to project.yml
2. Create `DownloadActivityAttributes` (title, progress, speed, ETA)
3. DownloadManager starts/updates/ends Activity on state changes
4. Share data via App Groups (download progress struct)
5. ActivityKit UI: compact (icon + %), expanded (title + bar + speed)

**Estimated effort:** 2-3 days including target setup and UI.

---

## Deferred: Spotlight Indexing

**What:** Downloaded content appears in iOS Spotlight search. User searches "Breaking Bad" → sees downloaded episodes directly.

**Why defer:** Low complexity but adds scope to initial implementation. Should come after downloads are stable.

**Why it's better:**
- Discoverability: user finds offline content without opening app
- iOS integration: feels native, professional
- Minimal code: CSSearchableItem with title + thumbnail

**Trigger to implement:** After Phase 2 (UI complete and working).

**Migration path:**
1. On download complete: create `CSSearchableItem` with title, thumbnail, contentDescription
2. Set `CSSearchableItemAttributeSet` with media metadata
3. Handle `NSUserActivity` from Spotlight tap → navigate to downloaded content
4. On download delete: remove from index via `CSSearchableIndex.default().deleteSearchableItems`

**Estimated effort:** 0.5-1 day.

---

## Deferred: Hermetic Test Environment (TestWorld)

**What:** Single `TestWorld` object that creates a complete isolated universe: in-memory SwiftData, mock file system, test clock, controllable network monitor, mock HTTP server. Every test gets a fresh world with zero shared state.

**Why defer:** Existing test pattern uses direct protocol injection (pass MockDownloadRepository to ViewModel). This works and is consistent with the rest of the test suite. TestWorld is more ergonomic at scale but overkill for ~150 tests.

**Why it's better:**
- Zero test pollution (impossible to leak state between tests)
- One-line setup: `let world = TestWorld.create()`
- Controllable time, network, disk — deterministic tests
- Reusable across all features (not just downloads)

**Trigger to implement:** When test count exceeds 300, OR when flaky tests appear due to shared state, OR when setting up test dependencies becomes boilerplate-heavy (>10 lines per test).

**Migration path:**
1. Create `DownloadTesting` module (or folder if still monolithic)
2. Define `TestWorld` struct composing all test doubles
3. Add `TestClock` protocol + implementation (controllable time)
4. Add `InMemoryFileStorage` (no disk I/O in tests)
5. Migrate existing tests one suite at a time
6. Eventually: `TestWorld` becomes app-wide, not download-specific

**Estimated effort:** 2 days for infrastructure, 1 day per test suite migration.

---

## Deferred: Deterministic Test Clock

**What:** Injectable `Clock` protocol so all time-dependent logic (retry backoff, link expiry detection, ETA calculation) can be tested without real delays.

**Why defer:** For the initial implementation, we can test time-dependent behavior with short timeouts and `Task.yield()`. Not ideal but functional. The clock abstraction adds a protocol parameter to every function that uses time.

**Why it's better:**
- Tests run instantly regardless of timeout/backoff duration
- Deterministic: no flaky tests from timing races
- Can test "30 minutes passed and link expired" without waiting 30 minutes
- Enables precise ETA testing

**Trigger to implement:** When any time-dependent test becomes flaky, OR when testing exponential backoff requires actual waiting.

**Migration path:**
1. Define `protocol AppClock: Sendable { var now: Date { get }; func sleep(for: Duration) async throws }`
2. Create `LiveClock` (production) and `TestClock` (controllable)
3. Inject clock into DownloadManager, CircuitBreaker, RateLimiter
4. Tests advance clock explicitly: `clock.advance(by: .seconds(60))`

**Estimated effort:** 1 day.

---

## Deferred: Full Adaptive Scheduling

**What:** Download concurrency and priority dynamically adjust based on device state (charging, thermal, battery level, network quality, active streaming).

**Why defer:** Initial implementation uses simple rules: max 3 concurrent, pause on cellular unless confirmed, throttle to 1 while streaming. This covers 90% of scenarios. Full adaptive scheduling (thermal monitoring, battery level thresholds, bandwidth estimation) adds complexity without immediate user-visible benefit.

**Why it's better:**
- Downloads are invisible to user (never causes lag, overheating, or battery drain)
- Aggressive when device is idle+charging (downloads complete faster overnight)
- Conservative when device is in use (zero impact on streaming quality)
- Professional: same behavior as iOS system updates

**Trigger to implement:** When users report battery drain from downloads, OR thermal throttling during playback + download.

**Migration path:**
1. Add `ProcessInfo.thermalState` observation
2. Add `UIDevice.batteryState` + `batteryLevel` observation
3. Compose `DeviceContext` struct from all signals
4. Policy function maps context → (maxConcurrent, priority, shouldPause)
5. DownloadManager queries policy on every context change

**Estimated effort:** 1-2 days.

---

## Deferred: App-Wide Resilience Patterns

**What:** Circuit breaker, exponential backoff, and rate limiting applied to ALL external API calls (TMDB, Torrentio, RealDebrid, OpenSubtitles), not just downloads.

**Why defer:** The download module introduces these patterns in isolation. The rest of the app retries linearly (PlayerViewModel tries up to 20 streams). Applying resilience app-wide requires refactoring HTTPClient and all API clients.

**Why it's better:**
- Consistent failure handling across the entire app
- No hammering of failing APIs from any feature
- Graceful degradation everywhere (not just downloads)
- Shared infrastructure (one CircuitBreaker implementation reused)

**Trigger to implement:** After downloads are stable, when refactoring HTTPClient or API clients for any other reason.

**Migration path:**
1. Extract CircuitBreaker and RateLimiter from download module into shared `Debridflix/Data/Resilience/`
2. Add `ResilientHTTPClient` wrapper that applies circuit breaker per-host
3. Migrate API clients one at a time (RealDebrid first, then TMDB, then Torrentio)
4. Remove custom retry logic from PlayerViewModel (replaced by resilient client)

**Estimated effort:** 2-3 days for full migration.

---

## Deferred: Data Consistency Reconciliation Layer

**What:** On every app launch, verify that SwiftData records and file system are in sync. Detect and heal: orphaned files (no record), missing files (record says complete but file gone), size mismatches.

**Why defer:** Initial implementation handles the common cases inline (check file exists before marking playable, clean up file on delete). A dedicated reconciliation pass is defense-in-depth for edge cases (iOS purging files under storage pressure, crash between file write and DB update).

**Why it's better:**
- Self-healing: no permanently broken state
- Handles iOS edge cases (file eviction, app offload/reinstall)
- Confidence: the system eventually converges to correct state

**Trigger to implement:** When users report "downloaded" items that won't play (file missing), OR after any crash-related bug in the download flow.

**Migration path:**
1. Create `ConsistencyReconciler` protocol + implementation
2. Query all DownloadRecords with state=completed
3. For each: verify file exists at path, verify file size matches record
4. Orphaned files (no matching record): delete
5. Missing files (record but no file): mark record as failed
6. Run on `DebridflixApp.init` (after SwiftData container setup)

**Estimated effort:** 0.5-1 day.

---

## Summary: Implementation Sequence

```
NOW (Downloads v1)          SOON (Post-stable)         LATER (Major refactor)
─────────────────────       ────────────────────       ─────────────────────
actor DownloadManager       Live Activities            SPM Modularization
DownloadStateMachine        Spotlight Indexing          Event Sourcing
SwiftData DownloadRecord    Test Clock                 Domain Event Bus
Background URLSession       Consistency Reconciler     App-Wide Resilience
IntegrityVerifier           Full Adaptive Scheduling   Hermetic TestWorld
Circuit Breaker (local)                                Property-Based Testing
NWPathMonitor
ContentSource refactor
```

## Consequences

- Downloads ship with solid architecture that fits the existing codebase
- Technical debt is documented and prioritized, not forgotten
- Each deferred item has a clear trigger condition — we don't refactor speculatively
- The download module serves as a pilot for patterns (actors, resilience) that can later be adopted app-wide
- No architectural inconsistency: new patterns are isolated and justified by domain needs
