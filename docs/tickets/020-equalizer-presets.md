# 020 — Add fullscreen equalizer presets

**Spec:** §4 · **Depends on:** 018

- Add an **Equalizer** button opening a simplified panel with **Normal**, **Pop**, **Rock**, **Classical**, **Jazz**, and **Dance**. Highlight the selected preset and display its curve with five vertical read-only frequency sliders. On supported devices, switching presets audibly changes the sound.
- Start each signed-in playback session with **Normal**. Do not persist the selected preset.
- On a device where presets cannot be applied, disable the equalizer controls and explain why. Normal playback remains available. Map preset curves to the device?s frequency bands and gain limits. Exclude manual slider changes, custom presets, Bass Boost, Virtualizer, and additional audio processing. Respect the current theme and RTL/LTR layout.
