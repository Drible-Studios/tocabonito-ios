# ADR 0001: AVPlayer minimal setup without buffer configuration

## Status

Accepted

## Context

Video playback failed on physical device (iPhone 16 Pro, iOS 18). AVPlayer reported `timeControlStatus = .playing` but rendered no video frames. The player item never reached `readyToPlay` — duration stayed at 0:00/0:00.

Multiple approaches were tried and failed:
- `automaticallyWaitsToMinimizeStalling = false` + `playImmediately(atRate:)` — player item never loaded
- `preferredForwardBufferDuration = 5` — same result
- Custom `AVPlayerLayer` via `UIViewRepresentable` — same result
- `AVPlayerViewController` via `UIViewControllerRepresentable` — same result

All failed identically: AVPlayer's internal clock started (status "playing") but no media data was loaded.

A bare-minimum test with Apple's public HLS sample confirmed the issue was in player configuration, not URLs or rendering:

```swift
let player = AVPlayer(url: testURL)
player.play()  // works
```

## Decision

Use `AVPlayer(url:)` + `.play()` with zero additional configuration. No `preferredForwardBufferDuration`, no `automaticallyWaitsToMinimizeStalling`, no `playImmediately(atRate:)`.

Use SwiftUI's `VideoPlayer(player:)` for rendering — it handles `AVPlayerViewController` lifecycle correctly within SwiftUI's view system.

## Consequences

- Playback starts after AVPlayer's default buffering (a few seconds for HLS)
- No control over buffer strategy — AVPlayer decides when to start
- Seek, time observation, and progress tracking still work normally on the active player
- If future requirements need buffer tuning, test EACH setting individually against a known-good URL on a physical device before combining
