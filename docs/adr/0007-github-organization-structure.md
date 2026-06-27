# ADR-0007: GitHub Organization Structure

## Status
Accepted

## Date
2026-06-27

## Context

With two native apps (iOS and Android) and shared specifications, we need a repository structure that supports:
- Feature parity tracking across platforms
- Independent platform development
- Shared source of truth for API contracts and feature behavior

## Decision

Create a GitHub Organization `Drible-Studios` with three repositories:

| Repository | Purpose |
|------------|---------|
| `Drible-Studios/tocabonito-ios` | iOS app (Swift/SwiftUI) — migrated from current repo |
| `Drible-Studios/tocabonito-android` | Android app (Kotlin/Compose) |
| `Drible-Studios/tocabonito-specs` | API contracts, feature specs, shared ADRs, glossary |

### Naming
- Org: `Drible-Studios`
- App name: TocaBonito (both platforms)
- Bundle ID (iOS): existing
- Application ID (Android): `studios.drible.tocabonito`

### Repo visibility
- `tocabonito-ios` and `tocabonito-android`: public
- `tocabonito-specs`: private (secrets managed via environment variables and GitHub Secrets)

### Cross-repo coordination
- GitHub Projects (org-level) for feature tracking across both apps
- Feature specs merged to `tocabonito-specs` BEFORE implementation begins on either platform
- ADRs that affect both platforms live in `tocabonito-specs/adr/`
- ADRs specific to one platform live in that platform's repo

## Consequences

- Clear separation of concerns
- Specs repo acts as coordination layer without coupling codebases
- Git history per platform is clean and searchable
- Can add CI independently per platform
- Org-level project boards enable "feature X: iOS ✓, Android ✗" tracking
