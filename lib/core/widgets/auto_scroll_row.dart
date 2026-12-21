import 'dart:async';
import 'package:flutter/material.dart';

class AutoScrollRow extends StatefulWidget {
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double height;
  final double separatorWidth;
  final double speed; // pixels por segundo
  final EdgeInsetsGeometry padding;

  const AutoScrollRow({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.height,
    this.separatorWidth = 12,
    this.speed = 30,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  @override
  State<AutoScrollRow> createState() => _AutoScrollRowState();
}

class _AutoScrollRowState extends State<AutoScrollRow> {
  final ScrollController _controller = ScrollController();
  Timer? _timer;
  bool _userInteracting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      if (!mounted || _userInteracting) return;
      if (!_controller.hasClients) return;
      final max = _controller.position.maxScrollExtent;
      if (max <= 0) return;
      final next = _controller.offset + (widget.speed * 0.04);
      if (next >= max) {
        _controller.jumpTo(0);
      } else {
        _controller.jumpTo(next);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.itemCount == 0) return const SizedBox.shrink();
    return SizedBox(
      height: widget.height,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n is ScrollStartNotification && n.dragDetails != null) {
            _userInteracting = true;
          } else if (n is ScrollEndNotification) {
            _userInteracting = false;
          }
          return false;
        },
        child: ListView.separated(
          controller: _controller,
          scrollDirection: Axis.horizontal,
          padding: widget.padding,
          itemCount: widget.itemCount,
          separatorBuilder: (_, __) => SizedBox(width: widget.separatorWidth),
          itemBuilder: widget.itemBuilder,
        ),
      ),
    );
  }
}
