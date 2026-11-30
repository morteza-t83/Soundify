import 'package:flutter/material.dart';

import '../../../application/catalog/services/catalog_service.dart';
import '../../l10n/app_localizations.dart';
import '../../library/widgets/like_button.dart';
import '../view_models/track_details_view_model.dart';
import '../widgets/track_row.dart';

class TrackDetailsDialog extends StatefulWidget {
  const TrackDetailsDialog({
    super.key,
    required this.trackId,
    required this.catalogService,
  });
  final String trackId;
  final CatalogService catalogService;

  @override
  State<TrackDetailsDialog> createState() => _TrackDetailsDialogState();
}

class _TrackDetailsDialogState extends State<TrackDetailsDialog> {
  late final _model = TrackDetailsViewModel(
    widget.catalogService,
    widget.trackId,
  )..load();

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return ListenableBuilder(
      listenable: _model,
      builder: (context, _) => AlertDialog(
        title: Text(strings.trackDetails),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_model.isLoading) const CircularProgressIndicator(),
                if (_model.hasError) ...[
                  Text(strings.trackDetailsLoadError),
                  TextButton(
                    onPressed: _model.load,
                    child: Text(strings.retry),
                  ),
                ],
                if (_model.track case final track?) ...[
                  TrackRow(track: track),
                  LikeButton(trackId: track.id),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(strings.close),
          ),
        ],
      ),
    );
  }
}
