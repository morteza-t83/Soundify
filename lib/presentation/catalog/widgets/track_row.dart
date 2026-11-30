import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/models/track.dart';

class TrackRow extends StatelessWidget {
  const TrackRow({super.key, required this.track, this.action, this.onTap});
  final Track track;
  final Widget? action;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final minutes = NumberFormat('0', locale).format(track.duration.inMinutes);
    final seconds = NumberFormat(
      '00',
      locale,
    ).format(track.duration.inSeconds % 60);
    return ListTile(
      onTap: onTap,
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          track.coverUrl,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const SizedBox(
            width: 56,
            height: 56,
            child: Icon(Icons.music_note),
          ),
        ),
      ),
      title: Text(track.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(track.artist), Text(track.album)],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Text('$minutes:$seconds'), ?action],
      ),
      isThreeLine: true,
    );
  }
}
