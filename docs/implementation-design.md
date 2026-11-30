# Soundify implementation design

Read this design and the relevant sections of [`spec.md`](spec.md) before implementing a ticket. The English spec is the source of truth for the app; this document records the agreed implementation conventions. API payloads are defined in [`soundify-api.json`](soundify-api.json).

## Layers and dependencies

Use lightweight, layer-first selective MVVM. Runtime calls from views follow `Presentation → Application → Data`, including simple API and storage reads. Presentation, Application, and Data may use Core; Data and Core do not import Presentation or Application.

| Location | Responsibility |
| --- | --- |
| `app/` | Startup, constructor-based dependency wiring, route definitions and guards, and creation of app and signed-in scopes. Initialize process-wide plugins such as `just_audio_background` here. |
| `presentation/` | Rendering, simple form validation, localized messages, and page-local UI state. The signed-in shell renders the selected tab, bottom navigation, and mini-player placement. It reports tab selections and player taps without importing the app router. |
| `application/` | Feature operations and rules, including session transitions, optimistic likes, and playback queue and recovery policy. It uses the contracts for Data repositories and platform adapters. |
| `data/` | API requests, DTO decoding, mapping, storage, and platform adapter contracts and implementations. Platform contracts expose Dart types and app models rather than plugin types. |
| `core/` | Pure cross-layer models, shared network infrastructure, and cross-layer request failures. Keep feature policy with its owner; do not add loose files or catch-all `utils/`, `helpers/`, or `common/` folders. |

Wire concrete repositories and platform adapters manually in `app/` by constructor injection. Provider exposes observable state to Presentation; repositories, adapters, and the interceptor do not look dependencies up through Provider or `BuildContext`. Keep the interceptor on the shared Dio client with the versioned base URL, timeouts, and consistent error handling. Inject only the token and refresh operations the interceptor needs.

Every repository has a separate contract in `data/<feature>/repositories/` beside its implementation. Application imports the contract; `app/` imports the implementation. Group operations by related data, not by screen or endpoint. Name implementations after their data source (`ApiCatalogRepository`, `ApiAuthRepository`); reserve `Dio` naming for actual HTTP wiring. This mandatory contract rule applies to repositories, not to every storage wrapper, mapper, or internal helper.

## File and type conventions

- Use layer → feature → responsibility. Use consistent feature names for the same capability across layers and the same responsibility folder names wherever they apply. Use the responsibility folder even for a single file, create it only when its first file is needed, and create no empty folders.
- Use `snake_case` filenames, `UpperCamelCase` type names, and `lowerCamelCase` members. Use verb-led operation names such as `listTracks`, `loadMore`, `setLiked`, and `playQueue`. Use `Page` for routable screens and `Dialog` for dialogs.
- **`Store`** means a shared, observable in-memory Application state owner with explicit commands and rules, not a persistence wrapper. `SessionStore` and `AppearanceStore` are app-scoped; `FavoritesStore` and `PlaybackStore` belong to the current signed-in scope and clear their state when it ends. Stores can extend Flutter's `ChangeNotifier` from `foundation`, but do not depend on Provider, widgets, routes, dialogs, or localized messages. Keep pure rules and models plain Dart and keep small state types beside their owner.
- **`Service`** exposes related Application operations without owning observable state. `CatalogService` groups catalog operations even when a call mainly delegates to a repository. Do not create a Service or use-case class for each endpoint.
- **`ViewModel`** coordinates observable state and asynchronous operations for a single page or dialog instance. It may also use `ChangeNotifier`. Keep simple state such as form input local, skip pass-through ViewModels, and do not copy shared Store state into a ViewModel. Search and the playlist picker use independent instances of `TrackSearchViewModel`.
- Put DTOs in `dtos/` and mappers in `mappers/`. A DTO decodes the wire format (for example, `TrackDto.fromJson`); a mapper converts it to a typed, immutable app model. Reuse DTOs for identical payload shapes. A DTO that never maps to an app model needs no mapper, and straightforward mappings do not need a generic mapper interface. Keep shared app models such as `Track` in `core/models/` and page-specific models in Presentation.

## Recurring implementation patterns

### Errors, lists, and asynchronous work

- Translate request failures into typed exceptions, preserving status, server code, and retry delay when available. Application interprets feature-specific outcomes; Presentation shows the localized error where the failed action belongs. Report a failure through either the operation's caller or its observable state, rather than both. Expected outcomes such as biometric cancellation are ordinary results.
- Distinguish initial loading, empty results, initial failure, and next-page failure. Use server pagination metadata to decide when to show **Load more**. On a later-page failure, keep the rows and let Retry request the same page. Share concrete list logic when it repeats; do not require a common base ViewModel.
- Trim outer whitespace and search only when the resulting query is non-empty. Wait 300 ms after the last edit before requesting server results; do not filter them again on the client. Invalidate work for the previous query as soon as the input changes, including during the new debounce window. Bind results, **Load more**, and Retry to the current query.
- Tie asynchronous results to the initiating query, signed-in session, or current playback item, as applicable. Discard stale completions before mutating state. Cancel timers and subscriptions on disposal; cancellation alone is not the stale-result guard.

### Session, account, and preferences

- Startup shows splash, checks persisted onboarding completion, and chooses the entry route. A saved token pair is not an unlocked session. For an eligible biometric unlock, check device status, prompt, then verify with authenticated `GET /users/me` before opening protected routes. Application owns the decision to proceed; Presentation displays the device warning and captures the user's choice. Automatic refresh never prompts.
- The interceptor handles bearer headers, eligible `401` responses, and at most one replay per request. `SessionStore` shares one refresh in flight, saves the rotated pair through Data, and coordinates token writes and clearing with session changes. A late `401` for a replaced token uses the current token of the same session. Refresh and logout themselves do not trigger refresh.
- Sign-out immediately ends local access. Send one best-effort logout with the tokens captured at sign-out. Refresh from an ended session cannot save tokens or replay old requests. Temporary refresh failures preserve the saved session and allow retry; a refresh `401` or `403` clears it without issuing logout.
- Keep registration verification and password recovery as distinct flows with shared resend timing rules: use `resend_after` when provided, otherwise use the spec's 60-second default after registration or a `429` without a wait time. Keep verification in memory. Reopen it after restart only for `account_not_verified` and do not send a code merely by opening it. Verification does not issue a session.
- Persist tokens only through secure storage; never persist the password. Use `SharedPreferences` for ordinary preferences such as onboarding and appearance. Keep catalog data in memory. Use English and Persian ARB files, directional layout, and Presentation formatting; theme and locale follow the device unless the user chooses an override.

### Playlists, likes, and playback

- Apply playlist mutations after server confirmation. Preserve server ordering from the response or reload playlist details when needed; details show the full list without pagination. `already_in_playlist` reports the duplicate without adding a row.
- `FavoritesStore` owns like state by track ID. Apply changes immediately, permit one pending change per track, accept `409 already_favorited` as confirmation when liking, and roll back other failures. Server responses seed like state without overwriting a newer local change. Playlist rows have no like control; opening track details fetches the track once and feeds its like status into the same shared rules, with missing `is_favorite` treated as `false`.
- Start playback with a snapshot of the source's loaded rows in displayed order and the selected index. `PlaybackStore` owns the queue policy; the Data adapter controls one player. The mini-player, fullscreen player, media notification, and lock screen use that player and queue. Playback does not fetch more catalog pages. On stream failure, retain the current track and queue, stop playback, and retry that track from the beginning without auto-skipping. Ending the session clears the queue and removes the media notification.
- Start every signed-in playback session with the Normal EQ preset; do not persist the selection. Apply supported presets through the same playback adapter. If unsupported, disable the EQ controls with an explanation and leave playback available.
- Use Flutter's `Navigator` with `app/` owning route decisions. Keep shared layout in the Presentation shell: position the mini-player above bottom navigation when present, at the bottom otherwise, and hide it on the fullscreen player.

Representative operations are `CatalogService.listTracks({int page = 1, String? query, String? artist})`, `TrackSearchViewModel.updateQuery(String query)`, `FavoritesStore.setLiked(String trackId, bool liked)`, and `PlaybackStore.playQueue(List<Track> tracks, {required int startIndex})`.

## Representative directory tree

This is the target organization as tickets add files, not a scaffold checklist.

```text
soundify/
├── android/
├── assets/images/soundify_logo.png
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── bootstrap.dart
│   │   ├── app_dependencies.dart
│   │   ├── soundify_app.dart
│   │   └── navigation/app_router.dart
│   ├── presentation/
│   │   ├── shell/
│   │   │   └── widgets/signed_in_shell.dart
│   │   ├── onboarding/
│   │   │   └── pages/
│   │   │       ├── splash_page.dart
│   │   │       └── onboarding_page.dart
│   │   ├── auth/
│   │   │   ├── pages/
│   │   │   │   ├── sign_in_page.dart
│   │   │   │   ├── registration_page.dart
│   │   │   │   ├── email_verification_page.dart
│   │   │   │   └── password_recovery_page.dart
│   │   │   ├── dialogs/device_security_warning_dialog.dart
│   │   │   └── view_models/
│   │   │       ├── email_verification_view_model.dart
│   │   │       └── password_recovery_view_model.dart
│   │   ├── profile/pages/profile_page.dart
│   │   ├── appearance/
│   │   │   ├── dialogs/appearance_settings_dialog.dart
│   │   │   └── themes/app_theme.dart
│   │   ├── catalog/
│   │   │   ├── pages/
│   │   │   │   ├── home_page.dart
│   │   │   │   └── search_page.dart
│   │   │   ├── view_models/
│   │   │   │   ├── home_view_model.dart
│   │   │   │   └── track_search_view_model.dart
│   │   │   ├── dialogs/track_details_dialog.dart
│   │   │   └── widgets/track_row.dart
│   │   ├── library/
│   │   │   ├── pages/
│   │   │   │   ├── library_page.dart
│   │   │   │   └── playlist_detail_page.dart
│   │   │   ├── view_models/playlist_detail_view_model.dart
│   │   │   ├── dialogs/
│   │   │   │   ├── playlist_editor_dialog.dart
│   │   │   │   └── playlist_track_picker_dialog.dart
│   │   │   └── widgets/
│   │   │       ├── playlists_tab.dart
│   │   │       └── favorites_tab.dart
│   │   ├── playback/
│   │   │   ├── pages/full_screen_player_page.dart
│   │   │   └── widgets/
│   │   │       ├── mini_player.dart
│   │   │       └── equalizer_preset_selector.dart
│   │   └── l10n/
│   │       ├── app_en.arb
│   │       └── app_fa.arb
│   ├── application/
│   │   ├── onboarding/services/onboarding_service.dart
│   │   ├── auth/
│   │   │   ├── stores/session_store.dart
│   │   │   └── services/
│   │   │       ├── account_service.dart
│   │   │       ├── biometric_sign_in_service.dart
│   │   │       └── device_security_service.dart
│   │   ├── appearance/stores/appearance_store.dart
│   │   ├── catalog/services/catalog_service.dart
│   │   ├── library/
│   │   │   ├── services/playlist_service.dart
│   │   │   └── stores/favorites_store.dart
│   │   └── playback/stores/playback_store.dart
│   ├── data/
│   │   ├── auth/
│   │   │   ├── adapters/
│   │   │   │   ├── biometric_authenticator.dart
│   │   │   │   └── local_auth_biometric_authenticator.dart
│   │   │   ├── repositories/
│   │   │   │   ├── auth_repository.dart
│   │   │   │   └── api_auth_repository.dart
│   │   │   ├── dtos/
│   │   │   │   ├── token_pair_dto.dart
│   │   │   │   └── user_profile_dto.dart
│   │   │   ├── mappers/
│   │   │   │   ├── token_pair_mapper.dart
│   │   │   │   └── user_profile_mapper.dart
│   │   │   └── storage/secure_token_storage.dart
│   │   ├── preferences/storage/
│   │   │   ├── appearance_preferences.dart
│   │   │   └── onboarding_preferences.dart
│   │   ├── catalog/
│   │   │   ├── repositories/
│   │   │   │   ├── catalog_repository.dart
│   │   │   │   └── api_catalog_repository.dart
│   │   │   ├── dtos/track_dto.dart
│   │   │   └── mappers/track_mapper.dart
│   │   ├── library/
│   │   │   ├── repositories/
│   │   │   │   ├── favorites_repository.dart
│   │   │   │   ├── api_favorites_repository.dart
│   │   │   │   ├── playlist_repository.dart
│   │   │   │   └── api_playlist_repository.dart
│   │   │   ├── dtos/playlist_dto.dart
│   │   │   └── mappers/playlist_mapper.dart
│   │   └── playback/adapters/
│   │       ├── playback_engine.dart
│   │       └── just_audio_playback_engine.dart
│   └── core/
│       ├── models/
│       │   ├── track.dart
│       │   ├── playlist.dart
│       │   ├── page_result.dart
│       │   ├── token_pair.dart
│       │   └── user_profile.dart
│       ├── network/
│       │   ├── dio_client.dart
│       │   └── auth_interceptor.dart
│       └── errors/request_failure.dart
├── test/
│   ├── application/
│   │   ├── auth/stores/session_store_test.dart
│   │   ├── library/stores/favorites_store_test.dart
│   │   └── playback/stores/playback_store_test.dart
│   ├── core/network/auth_interceptor_test.dart
│   └── presentation/catalog/view_models/track_search_view_model_test.dart
├── docs/
│   ├── spec.md
│   ├── spec.fa.md
│   ├── soundify-api.json
│   ├── implementation-design.md
│   └── tickets/
├── analysis_options.yaml
├── l10n.yaml
├── pubspec.yaml
└── README.md
```

## Verification and delivery

Use `dart format`, `flutter analyze`, and `flutter test` as the standard checks. Unit tests are the only automated test type; mirror production paths under `test/`. Exercise behavior through public operations, with controlled responses and virtual time rather than the live API or real delays. Use fakes for substitutable dependencies; test interceptor behavior with the real Dio client and interceptor over a controlled `HttpClientAdapter`.

Cover the required cases in tickets `005`, `008`, `012`, and `015`: a single refresh for concurrent eligible `401`s with at most one replay each; completion after sign-out without saving or replaying; stale search responses; and rollback of a failed like. Add coverage where needed for behaviors such as a later-page retry, a confirmed `409` like, and playback recovery.

Use [ticket 021](tickets/021-release-build-and-verification.md) for physical `arm64-v8a` Android verification, including biometrics, seeking, background media controls, audible EQ, and appearance. Use [ticket 022](tickets/022-submission-package.md) for the verified APK, source, README, phone recording, and submission links.
