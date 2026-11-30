import 'package:flutter/material.dart';

class AppScrollbar extends StatefulWidget {
  const AppScrollbar({super.key, required this.builder});

  final Widget Function(BuildContext, ScrollController) builder;

  @override
  State<AppScrollbar> createState() => _AppScrollbarState();
}

class _AppScrollbarState extends State<AppScrollbar> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
    child: Scrollbar(
      controller: _controller,
      thumbVisibility: true,
      interactive: true,
      thickness: 6,
      radius: const Radius.circular(3),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(end: 12),
        child: widget.builder(context, _controller),
      ),
    ),
  );
}
