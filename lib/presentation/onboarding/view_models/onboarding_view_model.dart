import 'package:flutter/foundation.dart';

import '../../../application/appearance/stores/appearance_store.dart';

class OnboardingViewModel extends ChangeNotifier {
  OnboardingViewModel(this._appearanceStore, this._completeOnboarding) {
    _appearanceStore.addListener(notifyListeners);
  }

  final AppearanceStore _appearanceStore;
  final Future<void> Function() _completeOnboarding;
  bool _isSaving = false;
  bool _saveFailed = false;
  bool _disposed = false;

  bool get isSaving => _isSaving;
  bool get saveFailed => _saveFailed;
  bool get canComplete => !_isSaving && !_appearanceStore.isSavingLanguage;

  Future<void> complete() async {
    if (_disposed || !canComplete) return;
    _isSaving = true;
    _saveFailed = false;
    notifyListeners();

    try {
      await _completeOnboarding();
    } catch (_) {
      if (!_disposed) _saveFailed = true;
    } finally {
      if (!_disposed) {
        _isSaving = false;
        notifyListeners();
      }
    }
  }

  void clearSaveError() {
    if (!_saveFailed) return;
    _saveFailed = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _appearanceStore.removeListener(notifyListeners);
    super.dispose();
  }
}
