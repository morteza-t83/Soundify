# 020 — Add fullscreen equalizer presets

**Spec:** §4 · **Depends on:** 018

- Show a small set of presets, such as **Normal**, **Bass Boost**, and **Treble Boost**. On supported devices, switching presets audibly changes the sound.
- Start each signed-in playback session with **Normal**. Do not persist the selected preset.
- On a device where presets cannot be applied, disable the equalizer controls and explain why. Normal playback remains available. There are no per-band sliders.
