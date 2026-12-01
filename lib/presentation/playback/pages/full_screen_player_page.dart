import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../application/playback/stores/playback_store.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/track_cover.dart';
import '../widgets/equalizer_preset_selector.dart';

class FullScreenPlayerPage extends StatelessWidget {
  const FullScreenPlayerPage({super.key});

  String _formatTime(Duration time, String locale) {
    final minutes = NumberFormat('0', locale).format(time.inMinutes);
    final seconds = NumberFormat('00', locale).format(time.inSeconds % 60);
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final store = context.watch<PlaybackStore>();
    final track = store.currentTrack;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final duration = store.duration.inMilliseconds.clamp(0, 1 << 53).toDouble();
    final position = store.position.inMilliseconds
        .clamp(0, duration)
        .toDouble();
    return Scaffold(
      appBar: AppBar(title: Text(strings.nowPlaying)),
      body: SafeArea(
        child: track == null
            ? Center(child: Text(strings.noTrackPlaying))
            : LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      TrackCover(
                        url: track.coverUrl,
                        size: (constraints.maxWidth - 48).clamp(0, 320),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        track.title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(track.artist, textAlign: TextAlign.center),
                      Text(track.album, textAlign: TextAlign.center),
                      if (store.isLoading) ...[
                        const SizedBox(height: 16),
                        const LinearProgressIndicator(),
                      ],
                      Slider(
                        label: _formatTime(store.position, locale),
                        semanticFormatterCallback: (value) => _formatTime(
                          Duration(milliseconds: value.round()),
                          locale,
                        ),
                        value: position,
                        max: duration > 0 ? duration : 1,
                        onChanged:
                            store.hasError || store.isLoading || duration <= 0
                            ? null
                            : (value) => store.seek(
                                Duration(milliseconds: value.round()),
                              ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatTime(
                              Duration(milliseconds: position.round()),
                              locale,
                            ),
                          ),
                          Text(_formatTime(store.duration, locale)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            tooltip: strings.previousTrack,
                            onPressed: store.hasPrevious
                                ? store.previous
                                : null,
                            icon: const Icon(Icons.skip_previous),
                          ),
                          IconButton.filled(
                            iconSize: 40,
                            tooltip: store.isPlaying
                                ? strings.pause
                                : strings.play,
                            onPressed: store.hasError || store.isLoading
                                ? null
                                : store.isPlaying
                                ? store.pause
                                : store.play,
                            icon: Icon(
                              store.isPlaying ? Icons.pause : Icons.play_arrow,
                            ),
                          ),
                          IconButton(
                            tooltip: strings.nextTrack,
                            onPressed: store.hasNext ? store.next : null,
                            icon: const Icon(Icons.skip_next),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.equalizer),
                        label: Text(strings.equalizer),
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          useSafeArea: true,
                          showDragHandle: true,
                          builder: (context) => ChangeNotifierProvider.value(
                            value: store,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const EqualizerPresetSelector(),
                                  const SizedBox(height: 16),
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: Text(
                                      MaterialLocalizations.of(context)
                                          .closeButtonLabel,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (store.hasError) ...[
                        const SizedBox(height: 16),
                        Text(
                          strings.playbackError,
                          textAlign: TextAlign.center,
                        ),
                        FilledButton.icon(
                          onPressed: store.retry,
                          icon: const Icon(Icons.refresh),
                          label: Text(strings.retry),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
