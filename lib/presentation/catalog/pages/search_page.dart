import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/catalog/services/catalog_service.dart';
import '../../l10n/app_localizations.dart';
import '../view_models/track_search_view_model.dart';
import '../widgets/track_row.dart';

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
          child: ListenableBuilder(
            listenable: _model,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.only(bottom: 16),
              children: [
                for (final track in _model.tracks) TrackRow(track: track),
                if (!_model.canSearch)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(strings.searchMinimum),
                  )
                else if (_model.isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (_model.hasError) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(strings.catalogLoadError),
                  ),
                  Center(
                    child: TextButton(
                      onPressed: _model.loadMore,
                      child: Text(strings.retry),
                    ),
                  ),
                ] else ...[
                  if (_model.tracks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(strings.noSearchResults),
                    ),
                  if (_model.hasMore)
                    Center(
                      child: TextButton(
                        onPressed: _model.loadMore,
                        child: Text(strings.loadMore),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
