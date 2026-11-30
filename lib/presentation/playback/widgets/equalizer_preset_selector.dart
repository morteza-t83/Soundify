import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/playback/stores/playback_store.dart';
import '../../../core/models/equalizer_preset.dart';
import '../../l10n/app_localizations.dart';

class EqualizerPresetSelector extends StatelessWidget {
  const EqualizerPresetSelector({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<PlaybackStore>();
    final strings = AppLocalizations.of(context)!;
    return Column(
      children: [
        Text(strings.equalizer, style: Theme.of(context).textTheme.titleMedium),
        Wrap(
          spacing: 8,
          children: EqualizerPreset.values
              .map(
                (preset) => ChoiceChip(
                  label: Text(switch (preset) {
                    EqualizerPreset.normal => strings.equalizerNormal,
                    EqualizerPreset.bassBoost => strings.equalizerBassBoost,
                    EqualizerPreset.trebleBoost => strings.equalizerTrebleBoost,
                  }),
                  selected: store.equalizerPreset == preset,
                  onSelected:
                      store.equalizerSupported &&
                          !store.isApplyingEqualizer &&
                          !store.isLoading
                      ? (_) => store.selectEqualizerPreset(preset)
                      : null,
                ),
              )
              .toList(),
        ),
        if (!store.equalizerSupported && !store.isLoading)
          Text(strings.equalizerUnavailable, textAlign: TextAlign.center),
      ],
    );
  }
}
