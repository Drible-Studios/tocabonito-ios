# ADR 0002: HLS transcode for non-native containers (MKV → HLS)

## Status

Accepted (updated 2026-06-14 — 4K transcode now works, source filtering relaxed)

## Context

Real-Debrid provides cached torrent files (typically MKV with H.264 or H.265 video). AVPlayer cannot play MKV containers natively — regardless of the codec inside. RD offers a transcode API (`/streaming/transcode/{fileId}`) that converts files to playable formats:

- `apple` — HLS (.m3u8) segments ← **this is what we use**
- `liveMP4` — progressive MP4 stream (broken — no moov atom)
- `dash` — DASH (.mpd) — not supported by AVPlayer
- `h264WebM` — WebM — not supported by AVPlayer

### Transcode behavior (tested 2026-06-14)

- **HLS works for all resolutions including 4K HEVC** — RD's servers now handle 4K transcode (previously they timed out; this has been fixed server-side)
- **liveMP4 does not work** — lacks moov atom at start, AVPlayer cannot start playback
- **Segments are generated on-the-fly, sequentially only** — requesting segment 00050 when only 00000–00005 have been transcoded returns HTTP 503 after ~2min timeout
- **Seeking is limited** — forward seeks to untranscoded positions will stall/fail
- **1080p H.264 remux is fastest** — no re-encode needed, segments generate ~1.85x realtime from Europe

### How Stremio avoids this entirely

Stremio uses mpv/VLC/ExoPlayer which handle MKV natively. They play the direct download URL (`https://X.download.real-debrid.com/d/{id}/file.mkv`) with HTTP Range requests — no transcode, no buffering latency, full seek support. This is the correct long-term solution for our app (see roadmap below).

## Decision

1. **Use HLS (`apple.full`)** as the transcode format for non-native containers (.mkv, .avi, .wmv)
2. **Native containers (.mp4, .mov, .m4v) use the direct download URL** — no transcode needed
3. **Include 4K streams** — transcode works for 4K now; if it fails for a specific file, the retry loop skips it
4. **Sort sources**: H.264 first (remux-only = faster transcode), then by seeders descending
5. **Extract file ID from download URL path** (`/d/{fileId}/{filename}`) to call transcode API

## Consequences

- Playback works for all MKV content (1080p and 4K) via HLS transcode
- Buffering/stuttering occurs because segments are generated on-the-fly from RD's European servers to Brazil (~200ms RTT per segment)
- Seeking forward to untranscoded positions will fail (HTTP 503) — playback must be sequential from start
- File extension detection gates the path: native containers play instantly, MKV always goes through transcode

## Roadmap: VLCKit (eliminates transcode entirely)

Integrating MobileVLCKit (~30MB) would let us play the direct download URL for ALL formats — matching what Stremio does. Benefits:
- Zero transcode latency
- Full seek support (HTTP Range on direct URL)
- No dependency on RD's streaming servers
- 4K HEVC with HDR/DV plays natively

When VLCKit is added, the transcode path becomes dead code and can be removed.
