import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/design_system/widgets/progress_widgets.dart';

int _litDays(WidgetTester tester) => tester
    .widgetList<Icon>(find.byIcon(Icons.local_fire_department_rounded))
    .length;

Future<void> _pumpStrip(
  WidgetTester tester, {
  required int streakDays,
  required bool isTodayDone,
  required DateTime now,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: StreakWeekStrip(streakDays: streakDays, isTodayDone: isTodayDone, now: now),
      ),
    ),
  );
}

void main() {
  // Jeudi 3 décembre 2026.
  final thursday = DateTime(2026, 12, 3);

  testWidgets('Série jouée aujourd’hui : allume les N derniers jours jusqu’à aujourd’hui',
      (tester) async {
    await _pumpStrip(tester, streakDays: 3, isTodayDone: true, now: thursday);
    expect(_litDays(tester), 3); // mardi, mercredi, jeudi
  });

  testWidgets('Pas encore joué aujourd’hui : la flamme du jour reste éteinte',
      (tester) async {
    await _pumpStrip(tester, streakDays: 3, isTodayDone: false, now: thursday);
    expect(_litDays(tester), 2); // mardi, mercredi
  });

  testWidgets('Série plus longue que la semaine : bornée au lundi', (tester) async {
    await _pumpStrip(tester, streakDays: 30, isTodayDone: true, now: thursday);
    expect(_litDays(tester), 4); // lundi → jeudi
  });
}
