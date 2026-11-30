import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:soundify/application/appearance/stores/appearance_store.dart';
import 'package:soundify/data/preferences/storage/appearance_preferences.dart';
import 'package:soundify/presentation/onboarding/view_models/onboarding_view_model.dart';

void main() {
  late _ControlledAppearancePreferences preferences;
  late AppearanceStore appearanceStore;

  setUp(() {
    preferences = _ControlledAppearancePreferences();
    appearanceStore = AppearanceStore(preferences, const [Locale('fa')]);
    addTearDown(appearanceStore.dispose);
  });

  test('completion waits for language and rejects overlapping saves', () async {
    final pendingCompletion = Completer<void>();
    var completionCalls = 0;
    final viewModel = OnboardingViewModel(appearanceStore, () {
      completionCalls++;
      return pendingCompletion.future;
    });
    addTearDown(viewModel.dispose);

    final availability = <bool>[];
    viewModel.addListener(() => availability.add(viewModel.canComplete));
    final languageSave = appearanceStore.setLanguage(const Locale('fa'));
    await viewModel.complete();
    expect(completionCalls, 0);

    preferences.pendingSave.complete();
    await languageSave;
    final completion = viewModel.complete();
    expect(viewModel.isSaving, isTrue);
    await viewModel.complete();
    expect(completionCalls, 1);

    pendingCompletion.complete();
    await completion;
    expect(availability, [false, true, false, true]);
  });

  test('a failed completion can be retried', () async {
    var rejectSave = true;
    final viewModel = OnboardingViewModel(appearanceStore, () async {
      if (rejectSave) throw StateError('Write rejected');
    });
    addTearDown(viewModel.dispose);

    await viewModel.complete();
    expect(viewModel.saveFailed, isTrue);
    expect(viewModel.canComplete, isTrue);

    rejectSave = false;
    await viewModel.complete();
    expect(viewModel.saveFailed, isFalse);
  });

  test('a late failure does not update a disposed view model', () async {
    final pendingCompletion = Completer<void>();
    final viewModel = OnboardingViewModel(
      appearanceStore,
      () => pendingCompletion.future,
    );
    final completion = viewModel.complete();
    viewModel.dispose();
    pendingCompletion.completeError(StateError('Write rejected'));

    await completion;
    expect(viewModel.saveFailed, isFalse);
  });
}

final class _ControlledAppearancePreferences implements AppearancePreferences {
  final pendingSave = Completer<void>();

  @override
  Future<String?> readTheme() async => null;

  @override
  Future<void> saveTheme(String theme) async {}

  @override
  Future<String?> readLanguageCode() async => null;

  @override
  Future<void> saveLanguageCode(String languageCode) => pendingSave.future;
}
