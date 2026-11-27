import 'package:flutter/widgets.dart';

import 'app_dependencies.dart';
import 'soundify_app.dart';

void bootstrap() {
  runApp(
    SoundifyApp(dependencies: AppDependencies(readAccessToken: () => null)),
  );
}
