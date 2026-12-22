import 'package:flutter/material.dart';
import '../../../core/widgets/auto_scroll_row.dart';
import '../../../core/widgets/focusable_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../epg/data/epg_models.dart';
import '../../epg/data/epg_time_parser.dart';

class NowOnTvItem {
  final String channelName;
  final String? channelLogo;
  final String? streamId;
  final EpgProgramItem? program;

  NowOnTvItem({
    required this.channelName,
    this.channelLogo,
    this.streamId,
    this.program,
  });
}

class NowOnTvRow extends StatelessWidget {
  final List<NowOnTvItem> items;
  final void Function(NowOnTvItem) onTap;

  const NowOnTvRow({
    super.key,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Agora na TV'),
        AutoScrollRow(
          height: 240,
          itemCount: items.length,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          itemBuilder: (_, i) {
            final item = items[i];
            final program = item.program;
            if (program == null) return const SizedBox.shrink();
            final progress = _progress(program);
            return FocusableCard(
              width: 190,
              height: 240,
              title: item.channelName,
              subtitle: program.title,
              onTap: () => onTap(item),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (item.channelLogo != null &&
                            item.channelLogo!.isNotEmpty)
                          Image.network(
                            item.channelLogo!,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.live_tv,
                              color: Colors.white54,
                              size: 42,
                            ),
                          )
                        else
                          const Icon(
                            Icons.live_tv,
                            color: Colors.white54,
                            size: 42,
                          ),
                        Positioned(
                          top: 6,
                          left: 6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE53935),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'AO VIVO',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          program.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFF5F1EA),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if ((program.description ?? '').isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            program.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFB9A995),
                              fontSize: 9,
                            ),
                          ),
                        ],
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 3,
                            backgroundColor: const Color(0xFF2A211C),
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFFFF6D1A),
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${EpgTimeParser.formatHour(program.localStart)} - ${EpgTimeParser.formatHour(program.localStop)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFB9A995),
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  double _progress(EpgProgramItem? program) {
    if (program == null) return 0;
    final now = DateTime.now();
    final start = program.localStart;
    final stop = program.localStop;
    final total = stop.difference(start).inSeconds;
    if (total <= 0) return 0;
    final elapsed = now.difference(start).inSeconds;
    return (elapsed / total).clamp(0.0, 1.0);
  }
}

