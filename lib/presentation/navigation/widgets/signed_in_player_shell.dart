import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/playback/stores/playback_store.dart';
import '../../playback/widgets/mini_player.dart';

class SignedInPlayerShell extends StatelessWidget {
  const SignedInPlayerShell({
    super.key,
    required this.child,
    required this.onOpenPlayer,
    this.bottomNavigationBar,
  });

  final Widget child;
  final VoidCallback onOpenPlayer;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(child: child),
      Selector<PlaybackStore, bool>(
        selector: (_, store) => store.currentTrack != null,
        builder: (_, hasTrack, _) => hasTrack
            ? SafeArea(
                top: false,
                bottom: bottomNavigationBar == null,
                child: MiniPlayer(onOpenPlayer: onOpenPlayer),
              )
            : const SizedBox.shrink(),
      ),
      ?bottomNavigationBar,
    ],
  );
}
