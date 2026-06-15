# ADR 0001: AVPlayer setup with buffer tuning for HLS transcode

## Status

Accepted (updated 2026-06-14 — buffer configuration now required for on-the-fly transcode)

## Context

Video playback failed on physical device (iPhone 16 Pro, iOS 18). AVPlayer reported `timeControlStatus = .playing` but rendered no video frames. The player item never reached `readyToPlay` — duration stayed at 0:00/0:00.

Investigation revealed:
- `AVPlayer(url:)` with zero configuration works for pre-generated HLS (Apple samples)
- Real-Debrid's HLS transcode generates segments on-the-fly — first segment takes ~2.7s to become available
- Without buffer configuration, AVPlayer tries to play before enough data is available
- Setting `preferredForwardBufferDuration = 30` gives the player time to accumulate buffer before stalling

Additionally, RD's streaming server rejects requests with the default `AppleCoreMedia` User-Agent on some endpoints. Using `AVURLAsset` with a browser User-Agent resolves this.

## Decision

Use `AVURLAsset` with custom HTTP headers + `AVPlayerItem` with buffer configuration:

```swift
let asset = AVURLAsset(url: url, options: [
    "AVURLAssetHTTPHeaderFieldsKey": ["User-Agent": "Mozilla/5.0"]
])
let playerItem = AVPlayerItem(asset: asset)
playerItem.preferredForwardBufferDuration = 30
let avPlayer = AVPlayer(playerItem: playerItem)
avPlayer.automaticallyWaitsToMinimizeStalling = true
avPlayer.play()
```

Use SwiftUI's `VideoPlayer(player:)` for rendering.

## Consequences

- Playback starts after ~5-15 seconds of buffering (HLS segments are 5s each, need several buffered)
- Buffer tuning prevents stalling during sequential playback of on-the-fly transcode
- User-Agent header prevents server rejection
- Forward seeking to untranscoded positions will still fail (RD limitation, returns 503)
- When VLCKit is integrated (playing direct downloads), this buffer tuning becomes unnecessary — direct URL + Range requests have no segment-generation latency
