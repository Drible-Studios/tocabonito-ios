# ADR-0006: Android Port Strategy — Fully Native Kotlin

## Status
Accepted

## Date
2026-06-27

## Context

TocaBonito is a Real-Debrid streaming app currently implemented as a native iOS app (Swift/SwiftUI). We want to expand to Android to reach a broader audience.

Three strategies were evaluated:

1. **Cross-platform framework** (KMP, Flutter, React Native) — share business logic, native UI
2. **Shared core library** (KMP/C++) with native shells
3. **Two fully native apps** (Swift + Kotlin) with shared specifications

### What we evaluated

- The iOS app's shareable business logic is minimal (~190 lines: StreamSorter 50 + StreamMetadataParser 137). The full Domain layer is ~640 lines (entities, protocols, repository interfaces) but these are type definitions that must be rewritten idiomatically per platform anyway. The real complexity lives in platform integrations: download management (642 lines), media playback, persistence, and cloud sync (842 lines).
- Netflix abandoned cross-platform (React Native, 2015-2018) because platform-specific bugs and UX compromises exceeded code-sharing savings. They now maintain fully native apps with shared architecture patterns via internal documentation.
- Spotify uses a monorepo with native apps; Airbnb moved to separate native apps post-React Native.
- The shared "business logic" (stream sorting, metadata parsing) does not justify the abstraction cost of a cross-platform layer.

## Decision

**Fully native Android app in Kotlin**, with feature parity maintained through shared specifications in a dedicated repository.

No code is shared between platforms. Consistency is maintained through:
- Shared API contracts (response schemas, endpoint documentation)
- Shared feature specifications (behavior, edge cases, acceptance criteria)
- Shared ADRs (architectural decisions that apply to both platforms)

## Consequences

### Positive
- Each platform uses best-in-class tools (Compose, Media3, Room vs SwiftUI, AVPlayer, SwiftData)
- No abstraction tax — platform idioms are used directly
- Independent release cadence per platform if needed
- Bugs are platform-isolated, not framework-propagated

### Negative
- Features must be implemented twice
- Behavioral drift is possible if specs are incomplete
- Higher total code volume

### Mitigations
- Specs repo is the source of truth for feature behavior
- Both apps reference the same spec before implementation begins
- Automated contract tests verify API response shapes on both platforms
