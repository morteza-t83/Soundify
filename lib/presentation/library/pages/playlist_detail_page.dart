import '../../../application/playback/stores/playback_store.dart';
import '../../../application/catalog/services/catalog_service.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/library/services/playlist_service.dart';
import '../../../application/library/stores/favorites_store.dart';
import '../../catalog/dialogs/track_details_dialog.dart';
import '../../catalog/widgets/track_row.dart';
import '../../l10n/app_localizations.dart';
import '../view_models/playlist_detail_view_model.dart';
import '../dialogs/playlist_track_picker_dialog.dart';

enum _TrackAction { details, remove }

class PlaylistDetailPage extends StatefulWidget {
  const PlaylistDetailPage({super.key, required this.id});
  final int id;
  @override
  State<PlaylistDetailPage> createState() => _PlaylistDetailPageState();
}

class _PlaylistDetailPageState extends State<PlaylistDetailPage> {
  late final _model = PlaylistDetailViewModel(
    context.read<PlaylistService>(),
    widget.id,
  )..load();
  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Future<void> _remove(String trackId) async {
    final strings = AppLocalizations.of(context)!;
    try {
      await _model.removeTrack(trackId);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.playlistActionError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: _model,
      builder: (context, _) {
        final detail = _model.detail;
        return Scaffold(
          appBar: AppBar(title: Text(detail?.playlist.name ?? s.playlists)),
          body: ListView(
            children: [
              if (detail != null) ...[
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: _model.isLoading || _model.isMutating
                        ? null
                        : () => showDialog<void>(
                            context: context,
                            builder: (_) => PlaylistTrackPickerDialog(
                              onAdd: _model.addTrack,
                              catalogService: context.read<CatalogService>(),
                            ),
                          ),
                    icon: const Icon(Icons.playlist_add),
                    label: Text(s.addTracks),
                  ),
                ),
                if (_model.isMutating) const LinearProgressIndicator(),
                if (detail.playlist.description.trim().isNotEmpty)
                  Container(
                    margin: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.playlistDescription,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          detail.playlist.description,
                          style: Theme.of(context).textTheme.bodyLarge
                              ?.copyWith(height: 1.5),
                        ),
                      ],
                    ),
                  ),
                for (final track in detail.tracks)
                  TrackRow(
                    track: track,
                    onTap: () => context.read<PlaybackStore>().playQueue(
                      detail.tracks,
                      startIndex: detail.tracks.indexOf(track),
                    ),
                    action: PopupMenuButton<_TrackAction>(
                      onSelected: (action) {
                        switch (action) {
                          case _TrackAction.details:
                            final catalog = context.read<CatalogService>();
                            final favorites = context.read<FavoritesStore>();
                            showDialog<void>(
                              context: context,
                              builder: (_) => ChangeNotifierProvider.value(
                                value: favorites,
                                child: TrackDetailsDialog(
                                  trackId: track.id,
                                  catalogService: catalog,
                                ),
                              ),
                            );
                          case _TrackAction.remove:
                            _remove(track.id);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: _TrackAction.details,
                          child: Text(s.trackDetails),
                        ),
                        PopupMenuItem(
                          value: _TrackAction.remove,
                          enabled: !_model.isLoading && !_model.isMutating,
                          child: Text(s.removeFromPlaylist),
                        ),
                      ],
                    ),
                  ),
                if (detail.tracks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    child: Text(
                      s.noTracks,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
              if (_model.isLoading)
                const Center(child: CircularProgressIndicator()),
              if (_model.hasError) ...[
                Text(s.playlistLoadError),
                TextButton(
                  onPressed: _model.isMutating ? null : _model.load,
                  child: Text(s.retry),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
