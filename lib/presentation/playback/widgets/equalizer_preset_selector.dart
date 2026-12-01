import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart' show NumberFormat;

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
                    EqualizerPreset.pop => strings.equalizerPop,
                    EqualizerPreset.rock => strings.equalizerRock,
                    EqualizerPreset.classical => strings.equalizerClassical,
                    EqualizerPreset.jazz => strings.equalizerJazz,
                    EqualizerPreset.dance => strings.equalizerDance,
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
        const SizedBox(height: 16),
        Text(strings.equalizerReadOnly, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(5, (index) {
              final gain = store.equalizerPreset.gains[index];
              final frequency = EqualizerPreset.frequencies[index];
              final locale = Localizations.localeOf(context).toLanguageTag();
              final frequencyLabel =
                  '${NumberFormat.decimalPattern(locale).format(frequency)} Hz';
              final gainLabel =
                  '${NumberFormat('+0;-0', locale).format(gain)} dB';
              return SizedBox(
                width: 72,
                child: Column(
                  children: [
                    Text(gainLabel, textDirection: TextDirection.ltr),
                    Semantics(
                      label: frequencyLabel,
                      value: gainLabel,
                      readOnly: true,
                      child: ExcludeSemantics(
                        child: SizedBox(
                          height: 160,
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: RotatedBox(
                              quarterTurns: 3,
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  disabledActiveTrackColor: Theme.of(context)
                                      .colorScheme
                                      .primary,
                                  disabledThumbColor: Theme.of(context)
                                      .colorScheme
                                      .primary,
                                ),
                                child: Slider(
                                  value: gain,
                                  min: -6,
                                  max: 6,
                                  onChanged: null,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Text(frequencyLabel, textDirection: TextDirection.ltr),
                  ],
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 16),
        if (!store.equalizerSupported && !store.isLoading)
          Text(strings.equalizerUnavailable, textAlign: TextAlign.center),
      ],
    );
  }
}
