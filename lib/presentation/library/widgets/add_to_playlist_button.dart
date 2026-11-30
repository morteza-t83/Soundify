import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../dialogs/playlist_destination_dialog.dart';

class AddToPlaylistButton extends StatelessWidget {
  const AddToPlaylistButton({super.key, required this.trackId});
  final String trackId;
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context)!.addToPlaylist,
    icon: const Icon(Icons.playlist_add),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (_) => PlaylistDestinationDialog(trackId: trackId),
    ),
  );
}
