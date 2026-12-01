# Soundify

Soundify is a Flutter app for Android. Use Flutter 3.47.7 with Dart 3.13.5, or a compatible stable release. Install Android Studio with its Flutter and Dart plugins, Android SDK Platform 36, the SDK command-line tools, platform tools, and NDK 28.2.13676358. Use a JDK supported by Gradle 9.3.1 and Android Gradle Plugin 9.1 (JDK 17 or newer). The minimum Android version is Android 7.0 (API 24). Connect an Android device with USB debugging enabled or configure an emulator.

## Run from the command line

From the project root:

```sh
flutter doctor --android-licenses
flutter doctor
flutter pub get
flutter run --dart-define-from-file=config.json
```

Set `SOUNDIFY_API_BASE_URL` in [`config.json`](config.json) to a versioned HTTPS API URL, including `/api/v1` where applicable. Without the flag, `flutter run` uses `https://soundify.easyfound.ir/api/v1`. The setting is compiled into the app, so stop and rerun after changing it.

A fresh clone can build both APK variants without private signing credentials:

```sh
flutter build apk --debug --target-platform android-arm64 --dart-define-from-file=config.json
flutter build apk --release --target-platform android-arm64 --dart-define-from-file=config.json
```

## Run from Android Studio

1. Open the project root in Android Studio with the Flutter plugin installed.
2. Go to **Run → Edit Configurations** and create or select a **Flutter** configuration.
3. Set the Dart entrypoint to `lib/main.dart`.
4. In **Additional run args**, enter `--dart-define-from-file=config.json`. If the run configuration uses a different working directory, use the absolute path to `config.json` instead.
5. Select an Android device or emulator and run the configuration.

## Release signing

Release signing is optional. When `android/key.properties` supplies all four properties below, release builds use that signing identity. Otherwise, release builds fall back to the Android debug key. Debug builds always use the debug key, which the Android tooling creates automatically.

To configure a stable identity for distribution, create a private upload key outside the repository. Run the following command and enter passwords interactively.

```sh
keytool -genkeypair -v -keystore /absolute/private/path/soundify-release.jks -alias soundify -keyalg RSA -keysize 2048 -validity 10000
```

Create the ignored file `android/key.properties` locally with these values. Use forward slashes in an absolute Windows path.

```properties
storeFile=/absolute/private/path/soundify-release.jks
storePassword=YOUR_PRIVATE_STORE_PASSWORD
keyAlias=soundify
keyPassword=YOUR_PRIVATE_KEY_PASSWORD
```

Keep the key and passwords backed up securely. Reuse this identity for application updates. The properties file and signing keys are excluded from Git. A complete configuration with an invalid key or password fails the build so signing mistakes remain visible. The debug command writes `build/app/outputs/flutter-apk/app-debug.apk`. The ARM64 release command above writes `build/app/outputs/flutter-apk/app-release.apk` with release shrinking and Flutter icon tree shaking enabled. Install it with `adb install -r build/app/outputs/flutter-apk/app-release.apk`.

## Automated checks

```sh
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test packages/just_audio_background/lib
flutter analyze
flutter test
```

From `android/`, run `./gradlew :app:testDebugUnitTest` (Windows uses `gradlew.bat`). Flutter generates the ignored Gradle wrapper and SDK paths during Android setup/build. Google Maven, Maven Central, the Flutter artifact repository and pub.dev must be reachable for a clean build. Dependency download failures require restoring repository access before retrying.

## Libraries

- `dio` provides API requests, interceptors, timeouts, and response handling.
- `provider` exposes shared application state.
- `flutter_secure_storage` stores token pairs securely.
- `shared_preferences` persists onboarding, appearance, biometric preferences, and the sign-out restoration guard.
- `local_auth` provides biometric authentication.
- `just_audio` streams audio and manages the playback queue.
- `just_audio_background` provides Android media service and notification controls. The local package is based on 0.0.1-beta.17 with the notification Stop control removed. Its README and MIT license are in `packages/just_audio_background/`.
- Flutter Material, `flutter_localizations`, and `intl` provide UI and English/Persian localization.
- Development uses `flutter_test`, `fake_async`, `flutter_lints`, `shared_preferences_platform_interface`, and native JUnit 4.

## Physical Android verification

Use a physical ARM64 phone to verify password and biometric sign-in, registration and recovery codes, sign-out cleanup, catalog/search and playlist/Favorites pagination, network failures and retries, seeking, queue advance, background and locked playback, notification controls, audible EQ changes, and persisted RTL/themes. Submission requires the verified APK, source, a 2?3 minute phone recording, and a plain-text file containing the deliverable links.
