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
    if (programs.isEmpty) {
      return const SizedBox.shrink();
    }

    final sortedPrograms = List<EpgProgramItem>.of(programs)
      ..sort((a, b) => a.start.compareTo(b.start));
    final now = DateTime.now();
    final current = sortedPrograms.firstWhere(
      (program) => now.isAfter(program.start) && now.isBefore(program.stop),
      orElse: () => sortedPrograms.first,
    );
    String formatTime(DateTime dateTime) =>
        '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    final indexOfCurrent = sortedPrograms.indexOf(current);

    final total = current.stop.difference(current.start).inSeconds;
    final elapsed = now.difference(current.start).inSeconds;
    final progress =
        total > 0 ? (elapsed / total).clamp(0.0, 1.0).toDouble() : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
              '${formatTime(current.start)} – ${formatTime(current.stop)}',
              style: const TextStyle(
                color: Colors.deepOrange,
                fontSize: 11,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: progress,
          backgroundColor: Colors.white24,
          color: accentColor,
          minHeight: 4,
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 88,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: sortedPrograms.length > 12 ? 12 : sortedPrograms.length,
            itemBuilder: (context, index) {
              final program = sortedPrograms[index];
              final isNow =
                  now.isAfter(program.start) && now.isBefore(program.stop);
              final isNext = !isNow && index == indexOfCurrent + 1;
              final statusLabel =
                  isNow ? 'AGORA' : (isNext ? 'A SEGUIR' : 'MAIS TARDE');
              final extra = isNow
                  ? '${program.stop.difference(now).inMinutes} min restantes'
                  : isNext
                      ? 'em ${program.start.difference(now).inMinutes} min'
                      : '';

              return Container(
                width: 150,
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isNow
                      ? const Color(0xFF7A3A00)
                      : (isNext
                          ? const Color(0xFF5F2E00)
                          : const Color(0xFF4A2500)),
                  borderRadius: BorderRadius.circular(8),
                  border: isNow
                      ? Border.all(color: Colors.deepOrange, width: 2)
                      : isNext
                          ? Border.all(
                              color: Colors.deepOrange.withValues(alpha: 0.55),
                              width: 1.5,
                            )
                          : Border.all(color: Colors.white12, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            statusLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isNow ? Colors.deepOrange : Colors.white70,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          formatTime(program.start),
                          style: const TextStyle(
                            color: Colors.deepOrange,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      program.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: isNow ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    if (extra.isNotEmpty)
                      Text(
                        extra,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 9,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
