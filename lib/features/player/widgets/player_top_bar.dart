import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';

class PlayerTopBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const PlayerTopBar({
    super.key,
    required this.title,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    return Positioned(
      top: topInset > 0 ? topInset : 12,
      left: 20,
      right: 20,
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xDD16110D),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: const Color(0xFF2A211C)),
                  ),
                  child: TvFocusable(
                    onTap: onBack,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back,
                          color: Color(0xFFF5F1EA)),
                      onPressed: onBack,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFF5F1EA),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

