import 'package:flutter/foundation.dart';

import '../../../application/catalog/services/catalog_service.dart';
import '../../../core/models/track.dart';

class TrackDetailsViewModel extends ChangeNotifier {
  TrackDetailsViewModel(this._catalog, this._id);
  final CatalogService _catalog;
  final String _id;
  Track? track;
  bool isLoading = false;
  bool hasError = false;
  bool _disposed = false;

  Future<void> load() async {
    if (_disposed || isLoading || track != null) return;
    isLoading = true;
    hasError = false;
    notifyListeners();
    try {
      final result = await _catalog.getTrack(_id);
      if (_disposed) return;
      track = result;
    } catch (_) {
      if (_disposed) return;
      hasError = true;
    } finally {
      if (!_disposed) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
