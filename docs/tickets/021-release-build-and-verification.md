# 021 — Build and verify the release on a physical Android phone

**Spec:** §6 · **Depends on:** 006, 007, 009, 010, 014, 016, 019, 020

- Run the unit test suite and verify it includes the minimum coverage specified in tickets 005, 008, 012, and 015.
- Build an optimized `app-release.apk` for `arm64-v8a`. Install and verify that release APK on a physical `arm64-v8a` Android phone.
- Exercise password and biometric sign-in; online streaming and seeking; automatic next-track playback; retry after stream failure; and playback while minimized and locked. Verify play/pause and track navigation separately on both the media notification and the lock screen. On a supported phone, confirm that changing equalizer presets audibly changes the sound.
- Verify the mandatory account, catalog, playlist, favorite, and network-state flows against their ticket criteria. Check language direction, themes, and persisted choices throughout the completed app.
