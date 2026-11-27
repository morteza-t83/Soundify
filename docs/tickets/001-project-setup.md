# 001 — Set up the Android app and shared API client

**Spec:** §§1, 6 · **Depends on:** None

- The Flutter/Dart app runs on Android and uses one shared Dio client with base URL `https://soundify.easyfound.ir/api/v1`, configured timeouts, and consistent API error handling. The API’s interactive documentation is at `https://soundify.easyfound.ir/docs`.
- The client has an authentication interceptor that applies bearer auth to authenticated requests when a session token is available. Refresh behavior is covered by ticket 005.
- Provider holds shared app state as features are added. Form inputs and the current search query stay local to their pages. The app uses the versioned API and has no guest mode, offline downloads, or persistent offline catalog.
- Follow the [implementation design](../implementation-design.md). Organize `lib/` by layer, then feature and responsibility. Use the responsibility folder even for one file and create no empty folders. Keep startup, route definitions and guards, and constructor-based dependency wiring in `app/`; limit `core/` to shared infrastructure and pure cross-layer models.
- Views keep simple local UI state and use a page-scoped ViewModel only for coordinated page behavior. UI-initiated API and storage operations go through Application to Data. Keep repository contracts and implementations together in Data; Application uses the contracts and `app/` wires the implementations. Keep DTOs and mappers in separate responsibility folders. The interceptor receives its token and refresh dependencies through injection.

## Implementation order

Source: [`spec.md`](../spec.md). Implement in numbered order. Dependencies are direct prerequisites; tickets without a dependency on one another can run in parallel once their prerequisites are ready. Each ticket’s acceptance criteria can be checked independently after those prerequisites are in place, using controlled API responses where appropriate. Unit tests are the only automated test type; tickets 005, 008, 012, and 015 specify minimum coverage. Ticket 021 covers verification on a physical device.
