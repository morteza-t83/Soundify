import 'package:flutter/widgets.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'app_dependencies.dart';
import 'soundify_app.dart';

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.example.soundify.playback',
    androidNotificationChannelName: 'Soundify playback',
    androidNotificationOngoing: true,
  );
  runApp(SoundifyApp(dependencies: AppDependencies()));
}
