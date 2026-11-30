import '../../../application/playback/stores/playback_store.dart';
import '../../library/widgets/like_button.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/catalog/services/catalog_service.dart';
import '../../l10n/app_localizations.dart';
import '../../library/widgets/add_to_playlist_button.dart';
import '../../scrolling/widgets/app_scrollbar.dart';
import '../view_models/catalog_section_state.dart';
import '../view_models/home_view_model.dart';
import '../widgets/track_row.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final HomeViewModel _model;
  @override
  void initState() {
    super.initState();
    _model = HomeViewModel(context.read<CatalogService>())..load();
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return AppScrollbar(
      builder: (context, scrollController) => ListView(
        controller: scrollController,
        primary: false,
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          _CatalogSection(
            title: strings.featuredTracks,
            state: _model.featured,
          ),
          _CatalogSection(title: strings.allTracks, state: _model.allTracks),
        ],
      ),
    );
  }
}

class _CatalogSection extends StatelessWidget {
  const _CatalogSection({required this.title, required this.state});
  final String title;
  final CatalogSectionState state;
  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          for (final track in state.tracks)
            TrackRow(
              track: track,
              onTap: () => context.read<PlaybackStore>().playQueue(
                state.tracks,
                startIndex: state.tracks.indexOf(track),
              ),
              action: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LikeButton(trackId: track.id),
                  AddToPlaylistButton(trackId: track.id),
                ],
              ),
            ),
          if (state.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (state.hasError) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(strings.catalogLoadError),
            ),
            Center(
              child: TextButton(
                onPressed: state.loadMore,
                child: Text(strings.retry),
              ),
            ),
          ] else ...[
            if (state.tracks.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(strings.noTracks),
              ),
            if (state.hasMore)
              Center(
                child: TextButton(
                  onPressed: state.loadMore,
                  child: Text(strings.loadMore),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
