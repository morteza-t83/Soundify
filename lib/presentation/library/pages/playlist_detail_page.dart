import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/library/services/playlist_service.dart';
import '../../catalog/widgets/track_row.dart';
import '../../l10n/app_localizations.dart';
import '../view_models/playlist_detail_view_model.dart';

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
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(detail.playlist.description),
                ),
                for (final track in detail.tracks) TrackRow(track: track),
                if (detail.tracks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(s.noTracks),
                  ),
              ],
              if (_model.isLoading)
                const Center(child: CircularProgressIndicator()),
              if (_model.hasError) ...[
                Text(s.playlistLoadError),
                TextButton(onPressed: _model.load, child: Text(s.retry)),
              ],
            ],
          ),
        );
      },
    );
  }
}
