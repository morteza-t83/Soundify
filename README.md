# Soundify

Soundify is a Flutter app for Android. To run it, install Flutter with Dart 3.13.5 or later, set up the Android SDK, and connect an Android device or start an emulator.

## Run from the command line

From the project root:

```sh
flutter pub get
flutter run --dart-define-from-file=config.json
```

Set `SOUNDIFY_API_BASE_URL` in [`config.json`](config.json) to a versioned HTTPS API URL, including `/api/v1` where applicable. Without the flag, `flutter run` uses `https://soundify.easyfound.ir/api/v1`. The setting is compiled into the app, so stop and rerun after changing it.

The same flag works for an Android build:

```sh
flutter build apk --dart-define-from-file=config.json
```

## Run from Android Studio

1. Open the project root in Android Studio with the Flutter plugin installed.
2. Go to **Run → Edit Configurations** and create or select a **Flutter** configuration.
3. Set the Dart entrypoint to `lib/main.dart`.
4. In **Additional run args**, enter `--dart-define-from-file=config.json`. If the run configuration uses a different working directory, use the absolute path to `config.json` instead.
5. Select an Android device or emulator and run the configuration.
