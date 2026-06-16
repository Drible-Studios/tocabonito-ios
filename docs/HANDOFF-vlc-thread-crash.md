# Handoff: VLC Thread Crash Investigation

## Focus for Next Session

Investigate and resolve the MobileVLCKit 3.7.3 threading violation that causes `doResetBuffers:` to be called off the main thread. The app works despite the warning, but it's a real threading issue that needs a proper fix.

## Current State

### What works now (fixed this session):
- **Track detection**: VLC audio/subtitle tracks are detected via fallback timer (3s after playback starts)
- **Auto-language selection**: Portuguese auto-selects when user picks PT filter (`Selected VLC audio track: Track 3 - [Portuguese] (index=3)`)
- **Track selection UI**: Button appears in player top-right, opens bottom sheet with audio/subtitle picker
- **App continues running** after the thread warning (not a fatal crash)

### The remaining problem:
```
Modifying properties of a view's layer off the main thread is not allowed:
  view <VLCOpenGLES2VideoView: 0x...>
  8   MobileVLCKit  -[VLCOpenGLES2VideoView doResetBuffers:] + 172
  9   libsystem_pthread.dylib  thread_start + 8
```

**Root cause**: MobileVLCKit 3.7.3 uses OpenGL ES for video rendering. When `play()` is called, VLC creates a dedicated render pthread that calls `doResetBuffers:` to allocate OpenGL renderbuffers. This method accesses the view's `CALayer` (via `EAGLContext renderbufferStorageFromDrawable:`) from the background thread, violating UIKit's main-thread requirement.

**Why we can't fix it from our code**: The thread is created and managed entirely inside MobileVLCKit. Regardless of when/how we set `player.drawable`, VLC's internal render thread will always call `doResetBuffers:` from its own pthread.

### What was already tried (didn't fix the thread issue):
1. Delay `play()` until drawable is ready — VLC still uses its own thread for buffer setup
2. Set drawable before play — same result
3. Set drawable after play with delay — same result
4. `CATransaction` to force layout before drawable assignment — VLC ignores it
5. `layoutIfNeeded()` on container — doesn't prevent VLC's thread behavior

## Investigation Directions

1. **MobileVLCKit 4.0+ / VLCKit-SPM**: Check if a newer version uses Metal instead of OpenGL ES (Metal rendering might not have this issue)
   - CocoaPods: `pod search MobileVLCKit`
   - GitHub: https://code.videolan.org/videolan/VLCKit
   - SPM support might exist in newer builds

2. **libvlc video callbacks**: MobileVLCKit wraps libvlc which has `libvlc_video_set_callbacks()` for custom rendering. If exposed in the ObjC wrapper, we could:
   - Disable VLC's built-in rendering (`--vout=dummy`)
   - Receive pixel buffers via callback
   - Render them ourselves with `AVSampleBufferDisplayLayer` or Metal

3. **VLC vout modules**: Try alternative video output modules via media options:
   - `media.addOption("--vout=coreanimation")` — might use CA instead of OpenGL
   - `media.addOption("--vout=ios")` — might have different threading
   - Check available modules in MobileVLCKit 3.7.3 source

4. **Alternative frameworks**:
   - `ffmpeg-kit` + Metal rendering (more control, no VLC threading issues)
   - `MPVKit` (mpv player wrapper for iOS)
   - Native `AVPlayer` with MKV demuxer (limited codec support)

## Key Files

| File | Role |
|------|------|
| `Debridflix/Presentation/Player/PlayerViewModel.swift` | VLC setup, track detection, playback control |
| `Debridflix/Presentation/Player/VLCVideoView.swift` | UIViewRepresentable wrapper for VLC drawable |
| `Debridflix/Presentation/Player/TrackManager.swift` | Audio/subtitle track parsing and selection |
| `Debridflix/Presentation/Player/TrackSelectionView.swift` | Bottom sheet UI for track picker |
| `Debridflix/Presentation/Player/PlayerView.swift` | Main player view with controls overlay |
| `Podfile` | `pod 'MobileVLCKit', '~> 3.6'` (resolves to 3.7.3) |

## Build & Deploy

```bash
# SSH to Maria's Mac is required for builds
ssh maria "echo ok"

# Sync + build + deploy to simulator
rsync -avz --delete --exclude='.build/' --exclude='DerivedData/' --exclude='.git/' --exclude='docs/' --exclude='.swiftpm/' --exclude='*.xcuserdata' /Users/JFUJIOK/projects/jeffujioka/realdebrid/ maria:~/projects/jeffujioka/realdebrid/

ssh maria "cd ~/projects/jeffujioka/realdebrid && xcodebuild -project Debridflix.xcodeproj -scheme Debridflix -configuration Debug -sdk iphonesimulator -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -derivedDataPath ~/projects/jeffujioka/realdebrid/DerivedData build"

ssh maria "xcrun simctl install booted ~/projects/jeffujioka/realdebrid/DerivedData/Build/Products/Debug-iphonesimulator/Debridflix.app && xcrun simctl launch booted com.jeffujioka.Debridflix"
```

## Git Status

Branch: `master` (ahead of `main`)

Recent commits:
```
0625f3c fix(player): resolve track detection, language filter, duplicate IDs, VLC thread crash
8202213 fix(player): retry track detection when VLC hasn't parsed yet + fix thread crash
4c0403d test(player): add preference auto-selection tests for TrackManager
```

Uncommitted changes: PlayerViewModel.swift, VLCVideoView.swift, TrackManager.swift, Debridflix.xcscheme (current session fixes for track detection + fallback timer)

## Suggested Skills

- `/maria-ssh` — connect to build machine
- `/maria-deploy-ios-sim` — build and deploy to iOS simulator for testing
- `/maria-test-ios-sim` — run unit tests on simulator

## Reference

- Memory: `/Users/JFUJIOK/.claude/projects/-Users-JFUJIOK-projects-jeffujioka-realdebrid/memory/`
- ADRs: `docs/adr/`
