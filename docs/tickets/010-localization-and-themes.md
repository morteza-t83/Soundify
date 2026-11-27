# 010 — Localize the app and persist appearance choices

**Spec:** §§1, 5 · **Depends on:** 002, 008

- English renders left to right and Persian right to left. Default to the device language, falling back to English for unsupported languages.
- Light and dark themes are supported, with the device appearance used by default. Manual language and theme choices apply in the app and persist across full launches.
- Keep language and theme state app-scoped via Provider. Route preference reads and writes through Application to Data.
- Subsequent screens, dialogs, and states use the same language, direction, and theme settings. Ticket 021 verifies this across the completed app.
