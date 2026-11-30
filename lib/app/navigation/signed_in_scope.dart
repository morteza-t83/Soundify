import 'package:flutter/material.dart';

import '../../presentation/catalog/pages/home_page.dart';
import '../../presentation/catalog/pages/search_page.dart';
import '../../presentation/library/pages/library_page.dart';
import '../../presentation/navigation/widgets/signed_in_shell.dart';

class SignedInScope extends StatefulWidget {
  const SignedInScope({
    super.key,
    required this.onOpenProfile,
    required this.onOpenPlaylist,
    required this.onOpenPlayer,
  });

  final VoidCallback onOpenProfile;
  final VoidCallback onOpenPlayer;
  final ValueChanged<int> onOpenPlaylist;

  @override
  State<SignedInScope> createState() => _SignedInScopeState();
}

class _SignedInScopeState extends State<SignedInScope> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) => SignedInShell(
    selectedIndex: _selectedIndex,
    onOpenPlayer: widget.onOpenPlayer,
    onTabSelected: (index) => setState(() => _selectedIndex = index),
    onOpenProfile: widget.onOpenProfile,
    pages: [
      const HomePage(),
      const SearchPage(),
      LibraryPage(onOpenPlaylist: widget.onOpenPlaylist),
    ],
  );
}
