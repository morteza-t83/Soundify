import 'package:flutter/material.dart';

import 'app_dependencies.dart';

class SoundifyApp extends StatefulWidget {
  const SoundifyApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<SoundifyApp> createState() => _SoundifyAppState();
}

class _SoundifyAppState extends State<SoundifyApp> {
  @override
  void dispose() {
    widget.dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Soundify',
      home: Scaffold(body: Center(child: Text('Soundify'))),
    );
  }
}
