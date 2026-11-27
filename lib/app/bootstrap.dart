import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import 'app_dependencies.dart';
import 'soundify_app.dart';

void bootstrap() {
  runApp(
    Provider<AppDependencies>(
      lazy: false,
      create: (_) => AppDependencies(readAccessToken: () => null),
      dispose: (_, dependencies) => dependencies.dispose(),
      child: const SoundifyApp(),
    ),
  );
}
