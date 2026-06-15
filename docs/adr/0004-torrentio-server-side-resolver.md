# ADR 0004: Use Torrentio's server-side resolver instead of client-side RD resolution

## Status

Accepted (supersedes client-side addMagnet flow as primary path)

## Context

The app was calling Real-Debrid's API directly from the user's device (addMagnet → selectFiles → getTorrentInfo → unrestrictLink). This worked for some content but systematically failed for others — particularly popular movies where ALL non-4K streams returned HTTP 451 (DMCA/Unavailable For Legal Reasons).

Investigation revealed the 451 is **geo/IP-based**: the same API key, same torrent hash, works when called from Stremio on the TV. The difference is that Stremio never calls RD directly — Torrentio's server resolves it.

### How Stremio actually works:

1. Torrentio addon (configured with `realdebrid=API_KEY`) returns streams with a `url` field pointing to: `https://torrentio.strem.fun/resolve/realdebrid/{apiKey}/{infoHash}/{cachedInfo}/{fileIndex}/{filename}`
2. Stremio makes a GET request to that URL
3. Torrentio's server (European IP) does addMagnet → selectFiles → unrestrictLink server-side
4. Returns HTTP 302 redirect to the final RD download URL
5. Stremio follows the redirect and plays the direct download URL (using mpv/VLC which handle MKV natively)

Our app was ignoring the `url` field entirely and extracting `infoHash` from it to resolve client-side — defeating the purpose of the server-side resolver.

### DMCA detection via redirect target

When a stream is DMCA-blocked, Torrentio returns 302 to `https://torrentio.strem.fun/videos/failed_infringement_v2.mp4` instead of an error code. The app detects this by checking if the redirect target host is NOT `real-debrid.com` and treats it as unavailable.

### Torrentio source code analysis (2026-06-14)

From `torrentio-scraper/addon/moch/realdebrid.js`:
- The resolver ALWAYS returns the direct download URL (302 redirect)
- HLS transcode code exists but is **commented out** (`isBrowser && response.streamable`)
- No way to request HLS from Torrentio directly — must call RD transcode API ourselves

## Decision

1. **Primary path:** When a stream has a `url` field (resolver URL from Torrentio), use it — GET the URL, capture the 302 redirect location.
2. **Format check:** If the download URL is a native container (.mp4/.mov/.m4v), play directly. If MKV, extract the file ID from the URL path and call RD's transcode API for HLS.
3. **DMCA detection:** If redirect goes to a non-RD host, throw `HTTPError.unavailable`.
4. **Fallback:** If resolver or transcode fails, fall back to client-side RD resolution (addMagnet flow). If that also fails (451 from Brazil), skip to next stream.
5. **Include 4K streams:** 4K transcode now works on RD (tested 2026-06-14). If it fails for a specific file, the retry loop skips it.

## Consequences

- Playback works for content previously blocked by geo-based DMCA (the original bug).
- Resolution is fast (single HTTP GET + redirect + transcode API call).
- MKV files play via HLS transcode with some buffering latency (on-the-fly generation from RD's European servers).
- Native format files (.mp4) play directly without transcode — zero additional latency.
- DMCA-blocked streams are detected and skipped automatically (both Torrentio-level redirect detection and RD-level 451).
- Seeking forward in transcoded HLS is limited — RD returns 503 for untranscoded segments.
- The client-side RD flow (RealDebridClient.resolveStream) is preserved as fallback — no code deleted.
- Long-term: VLCKit integration will eliminate transcode entirely (play direct MKV download URL like Stremio).
