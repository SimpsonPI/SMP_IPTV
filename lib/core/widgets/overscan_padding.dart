import 'package:flutter/material.dart';
import 'package:iptv_player/core/utils/tv_detector.dart';

class OverscanPadding extends StatelessWidget {
  final Widget child;
  const OverscanPadding({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    if (!TvDetector.isTv) return child;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: child,
    );
  }
}
