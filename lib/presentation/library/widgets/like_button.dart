import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../application/library/stores/favorites_store.dart';
import '../../l10n/app_localizations.dart';

class LikeButton extends StatelessWidget {
  const LikeButton({super.key, required this.trackId});
  final String trackId;

  @override
  Widget build(BuildContext context) {
    final store = context.watch<FavoritesStore>();
    final strings = AppLocalizations.of(context)!;
    final liked = store.isLiked(trackId);
    return IconButton(
      tooltip: liked ? strings.unlikeTrack : strings.likeTrack,
      icon: Icon(liked ? Icons.favorite : Icons.favorite_border),
      color: liked ? Theme.of(context).colorScheme.primary : null,
      onPressed: store.isPending(trackId)
          ? null
          : () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await store.setLiked(trackId, !liked);
              } catch (_) {
                if (messenger.mounted) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(strings.favoriteActionError)),
                  );
                }
              }
            },
    );
  }
}
