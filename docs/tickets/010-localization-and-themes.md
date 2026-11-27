# 010 — Localize the app and persist appearance choices

**Spec:** §§1, 5 · **Depends on:** 002, 008

- Extend the language settings introduced in ticket 002 to the rest of the app, including a way to change language after onboarding.
- Support light and dark themes, following the device appearance by default. Apply manual theme choices immediately and persist them across full launches.
- Use the app-scoped appearance store via Provider and route preference reads and writes through Application to Data. Screens, dialogs, and states use the same language, direction, and theme settings. Ticket 021 verifies this across the completed app.
