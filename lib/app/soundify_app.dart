import 'package:flutter/material.dart';

class SoundifyApp extends StatelessWidget {
  const SoundifyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Soundify',
      home: Scaffold(body: Center(child: Text('Soundify'))),
    );
  }
}
