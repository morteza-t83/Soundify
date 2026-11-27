# 019 — Keep playback active in the Android background

**Spec:** §4 · **Depends on:** 005, 008, 017

- With `just_audio_background`, playback continues when minimized or locked. Both the Android media notification and lock-screen controls show artwork, artist, and title and support play/pause and track navigation for the same queue.
- Initialize `just_audio_background` in `app/bootstrap.dart` and keep playback integration behind the Data playback adapter.
- Explicit sign-out or confirmed session invalidation stops playback, clears the queue, and removes the media notification. Queue and position are not restored after a force-stop or reboot.
