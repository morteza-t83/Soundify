import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/library/services/playlist_service.dart';
import '../../../core/models/playlist.dart';
import '../../l10n/app_localizations.dart';
import '../../scrolling/widgets/app_scrollbar.dart';
import '../dialogs/playlist_editor_dialog.dart';
import '../view_models/playlists_view_model.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key, required this.onOpenPlaylist});
  final ValueChanged<int> onOpenPlaylist;
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  late final _model = PlaylistsViewModel(context.read<PlaylistService>())
    ..loadMore();
  final Set<int> _deleting = {};
  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  Future<void> _edit([Playlist? playlist]) async {
    final saved = await showDialog<Playlist>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PlaylistEditorDialog(playlist: playlist),
    );
    if (mounted && saved != null) _model.applySaved(saved);
  }

  Future<void> _delete(Playlist playlist) async {
    final s = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.deletePlaylistConfirmation),
        content: Text(playlist.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.deletePlaylist),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _deleting.add(playlist.id));
    try {
      await context.read<PlaylistService>().deletePlaylist(playlist.id);
      if (mounted) _model.remove(playlist.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.playlistActionError)));
      }
    } finally {
      if (mounted) setState(() => _deleting.remove(playlist.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          TabBar(
            tabs: [
              Tab(text: s.playlists),
              Tab(text: s.favorites),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                ListenableBuilder(
                  listenable: _model,
                  builder: (context, _) => AppScrollbar(
                    builder: (context, scrollController) => ListView(
                      controller: scrollController,
                      primary: false,
                      children: [
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton.icon(
                            onPressed: _model.isLoading ? null : () => _edit(),
                            icon: const Icon(Icons.add),
                            label: Text(s.createPlaylist),
                          ),
                        ),
                        for (final playlist in _model.playlists)
                          ListTile(
                            title: Text(playlist.name),
                            subtitle: Text(playlist.description),
                            onTap: () => widget.onOpenPlaylist(playlist.id),
                            trailing: _deleting.contains(playlist.id)
                                ? const CircularProgressIndicator()
                                : PopupMenuButton<String>(
                                    onSelected: (action) => action == 'edit'
                                        ? _edit(playlist)
                                        : _delete(playlist),
                                    itemBuilder: (_) => [
                                      PopupMenuItem(
                                        value: 'edit',
                                        enabled: !_model.isLoading,
                                        child: Text(s.editPlaylist),
                                      ),
                                      PopupMenuItem(
                                        value: 'delete',
                                        enabled: !_model.isLoading,
                                        child: Text(s.deletePlaylist),
                                      ),
                                    ],
                                  ),
                          ),
                        if (_model.isLoading)
                          const Center(child: CircularProgressIndicator())
                        else if (_model.hasError) ...[
                          Text(s.playlistLoadError),
                          TextButton(
                            onPressed: _model.loadMore,
                            child: Text(s.retry),
                          ),
                        ] else ...[
                          if (_model.playlists.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Text(s.noPlaylists),
                            ),
                          if (_model.hasMore)
                            TextButton(
                              onPressed: _model.loadMore,
                              child: Text(s.loadMore),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                AppScrollbar(
                  builder: (context, scrollController) => LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      controller: scrollController,
                      primary: false,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(s.favoritesPending),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
