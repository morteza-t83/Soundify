# 018 — Add the mini-player and fullscreen player

**Spec:** §§4, 5 · **Depends on:** 010, 017

- The mini-player remains available across signed-in screens while a track is playing or paused. The Presentation shell places it directly above bottom navigation where present and at the bottom otherwise.
- Tapping the bar opens the fullscreen player; tapping its play/pause button controls playback without navigation. The fullscreen player hides the mini-player and shares the same playback state.
- The fullscreen player shows cover art, play/pause, next/previous, a seek slider with elapsed and total time, and **Retry** when the current stream fails.
