import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';

class PlayerLiveEpgBar extends StatelessWidget {
  final List<EpgProgramItem> programs;
  final Color accentColor;

  const PlayerLiveEpgBar({
    super.key,
    required this.programs,
    this.accentColor = Colors.deepOrange,
  });

  @override
  Widget build(BuildContext context) {
    if (programs.isEmpty) return const SizedBox.shrink();

    final sorted = List<EpgProgramItem>.of(programs)
      ..sort((a, b) => a.start.compareTo(b.start));
    final now = DateTime.now();
    final current = sorted.firstWhere(
      (p) => now.isAfter(p.start) && now.isBefore(p.stop),
      orElse: () => sorted.first,
    );
    final idx = sorted.indexOf(current);
    final next = (idx + 1 < sorted.length) ? sorted[idx + 1] : null;

    String fmt(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

    final total = current.stop.difference(current.start).inSeconds;
    final elapsed = now.difference(current.start).inSeconds;
    final progress =
        total > 0 ? (elapsed / total).clamp(0.0, 1.0).toDouble() : 0.0;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Faixa "Você está assistindo / A seguir"
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: accentColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'AGORA',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Você está assistindo',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 10,
                                ),
                              ),
                              Text(
                                current.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Row(
                      children: [
                        const Text(
                          'A seguir:',
                          style: TextStyle(
                            color: Colors.deepOrange,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            next?.title ?? '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Título + horário
              Row(
                children: [
                  Expanded(
                    child: Text(
                      current.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${fmt(current.start)} – ${fmt(current.stop)}',
                    style: const TextStyle(
                      color: Colors.deepOrange,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.white24,
                  color: accentColor,
                  minHeight: 3,
                ),
              ),
              const SizedBox(height: 10),
              // Lista horizontal translúcida
              SizedBox(
                height: 78,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: sorted.length > 12 ? 12 : sorted.length,
                  itemBuilder: (context, i) {
                    final p = sorted[i];
                    final isNow = now.isAfter(p.start) && now.isBefore(p.stop);
                    final isNext = !isNow && i == idx + 1;
                    final label =
                        isNow ? 'AGORA' : (isNext ? 'A SEGUIR' : 'MAIS TARDE');
                    final extra = isNow
                        ? '${p.stop.difference(now).inMinutes} min restantes'
                        : isNext
                            ? 'em ${p.start.difference(now).inMinutes} min'
                            : '';

                    return Container(
                      width: 140,
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isNow
                            ? accentColor.withValues(alpha: 0.28)
                            : Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isNow
                              ? accentColor
                              : Colors.white.withValues(alpha: 0.10),
                          width: isNow ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isNow ? accentColor : Colors.white70,
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                              Text(
                                fmt(p.start),
                                style: TextStyle(
                                  color: isNow ? accentColor : Colors.white54,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            p.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight:
                                  isNow ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                          if (extra.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                extra,
                                style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 8,
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
