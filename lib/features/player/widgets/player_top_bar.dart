import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:iptv_player/core/widgets/tv_focusable.dart';

/// Barra superior do player: botão de voltar + título do canal/filme.
/// Retorna um `Positioned` já pronto para entrar direto no Stack.
class PlayerTopBar extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  final VoidCallback? onSwitchTabTap;
  final VoidCallback? onChannelsTap;

  const PlayerTopBar({
    super.key,
    required this.title,
    required this.onBack,
    this.onSwitchTabTap,
    this.onChannelsTap,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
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
            if (onSwitchTabTap != null)
              IconButton(
                icon: const Icon(Icons.dashboard, color: Colors.white),
                tooltip: 'Ao Vivo / Filmes / Séries',
                onPressed: onSwitchTabTap,
              ),
            if (onChannelsTap != null)
              TvFocusable(
                onTap: onChannelsTap!,
                child: IconButton(
                  icon: const Icon(Icons.list, color: Colors.white),
                  tooltip: 'Canais',
                  onPressed: onChannelsTap,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
