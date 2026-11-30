import '../../../application/playback/stores/playback_store.dart';
import '../../library/widgets/like_button.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/catalog/services/catalog_service.dart';
import '../../l10n/app_localizations.dart';
import '../view_models/track_search_view_model.dart';
import '../widgets/track_search_results.dart';
import '../../library/widgets/add_to_playlist_button.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final TrackSearchViewModel _model;

  @override
  void initState() {
    super.initState();
    _model = TrackSearchViewModel(context.read<CatalogService>());
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            onChanged: _model.updateQuery,
            decoration: InputDecoration(
              labelText: strings.search,
              hintText: strings.searchHint,
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
            ),
          ),
        ),
        Expanded(
          child: TrackSearchResults(
            model: _model,
            onTrackTap: (track) => context.read<PlaybackStore>().playQueue(
              _model.tracks,
              startIndex: _model.tracks.indexOf(track),
            ),
            actionBuilder: (track) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                LikeButton(trackId: track.id),
                AddToPlaylistButton(trackId: track.id),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
