import 'package:flutter/material.dart';

import '../../../application/catalog/services/catalog_service.dart';
import '../../../application/library/services/playlist_service.dart';
import '../../catalog/view_models/track_search_view_model.dart';
import '../../catalog/widgets/track_search_results.dart';
import '../../l10n/app_localizations.dart';

class PlaylistTrackPickerDialog extends StatefulWidget {
  const PlaylistTrackPickerDialog({
    super.key,
    required this.onAdd,
    required this.catalogService,
  });
  final CatalogService catalogService;
  final Future<PlaylistTrackAddition> Function(String) onAdd;
  @override
  State<PlaylistTrackPickerDialog> createState() =>
      _PlaylistTrackPickerDialogState();
}

class _PlaylistTrackPickerDialogState extends State<PlaylistTrackPickerDialog> {
  late final _search = TrackSearchViewModel(widget.catalogService);
  bool _saving = false;
  String? _message;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _add(String id) async {
    final strings = AppLocalizations.of(context)!;
    setState(() {
      _saving = true;
      _message = null;
    });
    try {
      final result = await widget.onAdd(id);
      if (mounted) {
        setState(
          () => _message = result == PlaylistTrackAddition.added
              ? strings.trackAddedToPlaylist
              : strings.alreadyInPlaylist,
        );
      }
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
      title: Text(strings.addTracks),
      content: SizedBox(
        width: 560,
        height: 440,
        child: Column(
          children: [
            TextField(
              onChanged: _search.updateQuery,
              decoration: InputDecoration(
                labelText: strings.search,
                hintText: strings.searchHint,
                prefixIcon: const Icon(Icons.search),
              ),
            ),
            if (_message != null) Text(_message!),
            if (_saving) const LinearProgressIndicator(),
            Expanded(
              child: TrackSearchResults(
                model: _search,
                actionBuilder: (track) => IconButton(
                  tooltip: strings.addToPlaylist,
                  icon: const Icon(Icons.add),
                  onPressed: _saving ? null : () => _add(track.id),
                ),
              ),
            ),
          ],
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
