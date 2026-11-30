import 'package:flutter/foundation.dart';

import '../../../application/library/services/playlist_service.dart';
import '../../../core/models/playlist.dart';

class PlaylistDetailViewModel extends ChangeNotifier {
  PlaylistDetailViewModel(this._service, this.id);
  final PlaylistService _service;
  final int id;
  PlaylistDetail? detail;
  bool isLoading = false;
  bool hasError = false;
  bool _disposed = false;
  Future<void> load() async {
    if (_disposed || isLoading) return;
    isLoading = true;
    hasError = false;
    notifyListeners();
    try {
      final result = await _service.getPlaylist(id);
      if (!_disposed) detail = result;
    } catch (_) {
      if (!_disposed) hasError = true;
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
