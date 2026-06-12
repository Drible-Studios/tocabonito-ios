# ADR 0002: HLS transcode with source filtering (no 4K, prefer H.264)

## Status

Accepted

## Context

Real-Debrid provides cached torrent files (typically MKV with H.264 or H.265 video). AVPlayer cannot play MKV containers natively. RD offers a transcode API that converts files to playable formats:

- `apple` — HLS (.m3u8) segments
- `liveMP4` — progressive MP4 stream
- `dash` — DASH (.mpd) — not supported by AVPlayer
- `h264WebM` — WebM — not supported by AVPlayer

Testing revealed:
- **liveMP4 does not work** — the progressive transcode stream lacks a moov atom at the start (it's generated on-the-fly), so AVPlayer cannot determine codec/duration and never starts playback
- **HLS works** — same format as Apple's sample streams; AVPlayer downloads the manifest then segments independently
- **4K transcode fails** — re-encoding 4K HEVC to H.264 on-the-fly is too CPU-intensive for RD's servers; streams either timeout or never generate segments
- **1080p H.264 sources transcode fastest** — no re-encoding needed, just remuxing to HLS segments

Additionally, ~60% of sources on popular titles are DMCA-blocked on Real-Debrid (returns HTTP 503). Sources with higher seeders are less likely to be blocked.

## Decision

1. **Use HLS (`apple.full`)** as the transcode format, fallback to liveMP4
2. **Filter out 4K sources** from Torrentio results entirely
3. **Sort sources**: 1080p first, H.264 before H.265, then by seeders descending
4. **Limit displayed sources to top 10** after filtering and sorting

## Consequences

- Users cannot play 4K content (would require VLCKit to play MKV directly without transcode)
- First source in the list is almost always playable (high seeders + H.264 + 1080p)
- Rate limiting from RD is reduced (fewer failed attempts before finding a working source)
- HLS provides native seeking and buffering behavior via AVPlayer
- If 4K support is needed later, adding VLCKit (~30MB binary size) would allow playing direct downloads without any transcode dependency
