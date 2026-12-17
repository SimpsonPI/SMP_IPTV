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

    final total = current.stop.difference(current.start).inSeconds;
    final elapsed = now.difference(current.start).inSeconds;
    final progress =
        total > 0 ? (elapsed / total).clamp(0.0, 1.0).toDouble() : 0.0;
    final startTime =
        '${current.start.hour.toString().padLeft(2, '0')}:${current.start.minute.toString().padLeft(2, '0')}';
    final stopTime =
        '${current.stop.hour.toString().padLeft(2, '0')}:${current.stop.minute.toString().padLeft(2, '0')}';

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
              '$startTime – $stopTime',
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
              final isNow = program == current;

              return Container(
                width: 150,
                margin: const EdgeInsets.only(right: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF662E00),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isNow ? accentColor : Colors.white12,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      program.startFormatted,
                      style: const TextStyle(
                        color: Colors.deepOrange,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Flexible(
                      child: Text(
                        program.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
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
    );
  }
}
