import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import 'signed_in_player_shell.dart';

class SignedInShell extends StatelessWidget {
  const SignedInShell({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
    required this.onOpenProfile,
    required this.pages,
    required this.onOpenPlayer,
  });

  final VoidCallback onOpenPlayer;
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onOpenProfile;
  final List<Widget> pages;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final titles = [strings.home, strings.search, strings.library];
    return SignedInPlayerShell(
      onOpenPlayer: onOpenPlayer,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onTabSelected,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: strings.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.search),
            label: strings.search,
          ),
          NavigationDestination(
            icon: const Icon(Icons.library_music_outlined),
            selectedIcon: const Icon(Icons.library_music),
            label: strings.library,
          ),
        ],
      ),
      child: Scaffold(
        appBar: AppBar(
          title: Text(titles[selectedIndex]),
          actions: [
            IconButton(
              onPressed: onOpenProfile,
              tooltip: strings.profile,
              icon: const Icon(Icons.account_circle_outlined),
            ),
          ],
        ),
        body: IndexedStack(index: selectedIndex, children: pages),
      ),
    );
  }
}
