import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/library/services/playlist_service.dart';
import '../../l10n/app_localizations.dart';
import '../../scrolling/widgets/app_scrollbar.dart';
import '../view_models/playlists_view_model.dart';

class PlaylistDestinationDialog extends StatefulWidget {
  const PlaylistDestinationDialog({super.key, required this.trackId});
  final String trackId;
  @override
  State<PlaylistDestinationDialog> createState() =>
      _PlaylistDestinationDialogState();
}

class _PlaylistDestinationDialogState extends State<PlaylistDestinationDialog> {
  late final _model = PlaylistsViewModel(context.read<PlaylistService>())
    ..loadMore();
  bool _saving = false;
  String? _message;
  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Future<void> _add(int id) async {
    final strings = AppLocalizations.of(context)!;
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      final result = await context.read<PlaylistService>().addTrack(
        id,
        widget.trackId,
      );
      if (!mounted) return;
      setState(
        () => _message = result == PlaylistTrackAddition.added
            ? strings.trackAddedToPlaylist
            : strings.alreadyInPlaylist,
      );
    } catch (_) {
      if (mounted) setState(() => _message = strings.playlistActionError);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(strings.addToPlaylist),
      content: SizedBox(
        width: 440,
        height: 360,
        child: ListenableBuilder(
          listenable: _model,
          builder: (context, _) => AppScrollbar(
            builder: (context, scrollController) => ListView(
              controller: scrollController,
              primary: false,
              children: [
                if (_message != null) Text(_message!),
                if (_saving) const LinearProgressIndicator(),
                for (final playlist in _model.playlists)
                  ListTile(
                    title: Text(playlist.name),
                    enabled: !_saving,
                    onTap: () => _add(playlist.id),
                  ),
                if (_model.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (_model.hasError) ...[
                  Text(strings.playlistLoadError),
                  TextButton(
                    onPressed: _model.loadMore,
                    child: Text(strings.retry),
                  ),
                ] else ...[
                  if (_model.playlists.isEmpty) Text(strings.noPlaylists),
                  if (_model.hasMore)
                    TextButton(
                      onPressed: _model.loadMore,
                      child: Text(strings.loadMore),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.close),
        ),
      ],
    );
  }
}
