import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/playback/stores/playback_store.dart';
import '../../l10n/app_localizations.dart';
import 'track_cover.dart';

class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, required this.onOpenPlayer});

  final VoidCallback onOpenPlayer;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PlaybackStore>();
    final track = store.currentTrack;
    if (track == null) return const SizedBox.shrink();
    final strings = AppLocalizations.of(context)!;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: ListTile(
        onTap: onOpenPlayer,
        leading: TrackCover(url: track.coverUrl, size: 48),
        title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
          store.hasError ? strings.playbackError : track.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: IconButton(
          tooltip: store.isPlaying ? strings.pause : strings.play,
          onPressed: store.hasError || store.isLoading
              ? null
              : store.isPlaying
              ? store.pause
              : store.play,
          icon: Icon(store.isPlaying ? Icons.pause : Icons.play_arrow),
        ),
      ),
    );
  }
}
