import 'package:flutter/material.dart';

import '../../../core/models/track.dart';
import '../../l10n/app_localizations.dart';
import '../../scrolling/widgets/app_scrollbar.dart';
import '../view_models/track_search_view_model.dart';
import 'track_row.dart';

class TrackSearchResults extends StatelessWidget {
  const TrackSearchResults({
    super.key,
    required this.model,
    required this.actionBuilder,
    this.onTrackTap,
  });
  final TrackSearchViewModel model;
  final ValueChanged<Track>? onTrackTap;
  final Widget Function(Track) actionBuilder;
  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) => AppScrollbar(
        builder: (context, scrollController) => ListView(
          controller: scrollController,
          primary: false,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            for (final track in model.tracks)
              TrackRow(
                track: track,
                action: actionBuilder(track),
                onTap: onTrackTap == null ? null : () => onTrackTap!(track),
              ),
            if (!model.canSearch)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(strings.searchPrompt),
              )
            else if (model.isLoading)
              const Center(child: CircularProgressIndicator())
            else if (model.hasError) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(strings.catalogLoadError),
              ),
              Center(
                child: TextButton(
                  onPressed: model.loadMore,
                  child: Text(strings.retry),
                ),
              ),
            ] else ...[
              if (model.tracks.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(strings.noSearchResults),
                ),
              if (model.hasMore)
                Center(
                  child: TextButton(
                    onPressed: model.loadMore,
                    child: Text(strings.loadMore),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
