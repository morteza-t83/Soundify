import '../../../application/playback/stores/playback_store.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/library/stores/favorites_store.dart';
import '../../catalog/widgets/track_row.dart';
import '../../l10n/app_localizations.dart';
import '../../scrolling/widgets/app_scrollbar.dart';
import 'add_to_playlist_button.dart';
import 'like_button.dart';

class FavoritesTab extends StatefulWidget {
  const FavoritesTab({super.key});
  @override
  State<FavoritesTab> createState() => _FavoritesTabState();
}

class _FavoritesTabState extends State<FavoritesTab> {
  @override
  void initState() {
    super.initState();
    final store = context.read<FavoritesStore>();
    Future.microtask(() {
      if (mounted && !store.hasLoaded) store.loadMore();
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FavoritesStore>();
    final strings = AppLocalizations.of(context)!;
    return AppScrollbar(
      builder: (context, scrollController) => ListView(
        controller: scrollController,
        primary: false,
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          for (final track in store.tracks)
            TrackRow(
              track: track,
              onTap: () => context.read<PlaybackStore>().playQueue(
                store.tracks,
                startIndex: store.tracks.indexOf(track),
              ),
              action: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LikeButton(trackId: track.id),
                  AddToPlaylistButton(trackId: track.id),
                ],
              ),
            ),
          if (store.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (store.hasError) ...[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(strings.favoritesLoadError),
            ),
            Center(
              child: TextButton(
                onPressed: store.loadMore,
                child: Text(strings.retry),
              ),
            ),
          ] else ...[
            if (store.tracks.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(strings.noFavorites),
              ),
            if (store.hasMore)
              Center(
                child: TextButton(
                  onPressed: store.loadMore,
                  child: Text(strings.loadMoreTracks),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
