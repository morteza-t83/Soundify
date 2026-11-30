# Soundify notification customization

Vendored from `just_audio_background` 0.0.1-beta.17, published by ryanheise.com:
https://pub.dev/packages/just_audio_background/versions/0.0.1-beta.17

The only source change removes `MediaControl.stop` from the notification controls
in `_broadcastState`. Previous, Play/Pause, and Next retain their upstream order
and availability. Playback, stop handling, session cleanup, and compact action
index calculation retain upstream behavior. The upstream MIT license is in LICENSE.

When upgrading, compare the vendored source with the new upstream release and
reapply this single control-list change if still needed.
