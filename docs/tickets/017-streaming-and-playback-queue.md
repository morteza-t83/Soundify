# 017 — Stream tracks and control the playback queue

**Spec:** §§1, 4 · **Depends on:** 011, 012, 013, 015

- Application's `PlaybackStore` owns the session-scoped playback state and queue, exposed through Provider. Keep the playback engine contract and its `just_audio` implementation in Data. One player streams the URL returned for each track; views do not call the plugin directly. Seeking works with HTTP byte-range streams (`206 Partial Content`).
- Starting a track from Home, Search, a playlist, or Favorites builds the queue from that source list’s currently loaded tracks, in displayed order, and starts at the selected track. Playback never loads extra list pages.
- Play/pause, next/previous, and seeking work. Playback advances automatically and stops at the end of the queue.
- A stream failure stops playback and preserves the track and queue. **Retry** starts that track again from the beginning without skipping to the next one.
