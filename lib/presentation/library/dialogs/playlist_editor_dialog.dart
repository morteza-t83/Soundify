import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/library/services/playlist_service.dart';
import '../../../core/models/playlist.dart';
import '../../l10n/app_localizations.dart';
import '../../scrolling/widgets/app_scrollbar.dart';

class PlaylistEditorDialog extends StatefulWidget {
  const PlaylistEditorDialog({super.key, this.playlist});
  final Playlist? playlist;
  @override
  State<PlaylistEditorDialog> createState() => _PlaylistEditorDialogState();
}

class _PlaylistEditorDialogState extends State<PlaylistEditorDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.playlist?.name);
  late final _description = TextEditingController(
    text: widget.playlist?.description,
  );
  bool _saving = false;
  bool _error = false;
  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = false;
    });
    try {
      final result = await context.read<PlaylistService>().savePlaylist(
        id: widget.playlist?.id,
        name: _name.text,
        description: _description.text,
      );
      if (mounted) Navigator.of(context).pop(result);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: Text(
          widget.playlist == null ? s.createPlaylist : s.editPlaylist,
        ),
        content: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  enabled: !_saving,
                  decoration: InputDecoration(labelText: s.playlistName),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? s.playlistNameRequired
                      : null,
                ),
                AppScrollbar(
                  builder: (context, scrollController) => TextFormField(
                    controller: _description,
                    scrollController: scrollController,
                    enabled: !_saving,
                    decoration: InputDecoration(
                      labelText: s.playlistDescription,
                    ),
                    minLines: 1,
                    maxLines: 4,
                    keyboardType: TextInputType.multiline,
                  ),
                ),
                if (_error) Text(s.playlistActionError),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? s.pleaseWait : s.save),
          ),
        ],
      ),
    );
  }
}
