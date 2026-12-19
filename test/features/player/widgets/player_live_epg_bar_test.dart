import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv_player/features/epg/data/epg_xml_repository.dart';
import 'package:iptv_player/features/player/widgets/player_live_epg_bar.dart';

void main() {
  testWidgets('renders nothing when there are no programs', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PlayerLiveEpgBar(programs: []),
        ),
      ),
    );

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(ListView), findsNothing);
  });

  testWidgets('sorts programs and shows the current program', (tester) async {
    final now = DateTime.now();
    final previous = EpgProgramItem(
      title: 'Previous',
      startFormatted: '09:00',
      start: now.subtract(const Duration(hours: 2)),
      stop: now.subtract(const Duration(hours: 1)),
    );
    final current = EpgProgramItem(
      title: 'Current',
      startFormatted: '10:00',
      start: now.subtract(const Duration(minutes: 30)),
      stop: now.add(const Duration(minutes: 30)),
    );
    final next = EpgProgramItem(
      title: 'Next',
      startFormatted: '11:00',
      start: now.add(const Duration(hours: 1)),
      stop: now.add(const Duration(hours: 2)),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlayerLiveEpgBar(programs: [next, previous, current]),
        ),
      ),
    );

    expect(find.text('Current'), findsNWidgets(2));
    expect(find.text('AGORA'), findsOneWidget);
    expect(find.text('A SEGUIR'), findsOneWidget);
    expect(find.text('MAIS TARDE'), findsOneWidget);
    expect(find.textContaining('min restantes'), findsOneWidget);
    expect(find.textContaining('em '), findsOneWidget);
    expect(find.byType(ListView), findsOneWidget);
    expect(
      tester
          .widget<SizedBox>(
            find.byWidgetPredicate(
              (widget) => widget is SizedBox && widget.height == 88,
            ),
          )
          .height,
      88,
    );

    final progress = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );
    expect(progress.value, greaterThan(0.49));
    expect(progress.value, lessThan(0.52));
  });

  testWidgets('long program titles do not overflow timeline cards', (
    tester,
  ) async {
    final now = DateTime.now();
    final program = EpgProgramItem(
      title:
          'A very long program title that should wrap to two lines without overflowing its card',
      startFormatted: '10:00',
      start: now.subtract(const Duration(minutes: 30)),
      stop: now.add(const Duration(minutes: 30)),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlayerLiveEpgBar(programs: [program]),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
