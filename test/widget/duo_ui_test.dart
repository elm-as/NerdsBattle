import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/battle/ui/battle_option_card.dart';
import 'package:nerdsbattle_app/design_system/widgets/app_brand_assets.dart';
import 'package:nerdsbattle_app/design_system/widgets/duo_top_bar.dart';
import 'package:nerdsbattle_app/design_system/widgets/pressable_button.dart';
import 'package:nerdsbattle_app/design_system/widgets/tactile_card.dart';
import 'package:nerdsbattle_app/home/ui/arena_hero_card.dart';
import 'package:nerdsbattle_app/subjects/data/course_summary.dart';
import 'package:nerdsbattle_app/subjects/data/subjects_registry.dart';
import 'package:nerdsbattle_app/subjects/ui/course_path_card.dart';

void main() {
  testWidgets('DuoTopBar affiche la matière, la série, l\'Elo et le statut VIP sans cœurs factices', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DuoTopBar(
            streakDays: 7,
            elo: 1350,
            isPremium: true,
            currentSubject: 'Maths',
          ),
        ),
      ),
    );

    expect(find.text('Maths'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    expect(find.text('1350'), findsOneWidget);
    expect(find.text('VIP'), findsOneWidget);
    expect(find.byType(BrandLogo), findsOneWidget);
    expect(find.byType(RankCrestBadge), findsOneWidget);
  });

  testWidgets('ArenaHeroCard affiche une matière au nom long sans débordement et déclenche le duel', (tester) async {
    var duelLaunched = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ArenaHeroCard(
            subjectId: 'svt',
            subjectName: 'Sciences de la Vie et de la Terre',
            subjectIcon: Icons.biotech_rounded,
            onLaunchRanked: () => duelLaunched = true,
          ),
        ),
      ),
    );

    expect(find.text('Sciences de la Vie et de la Terre'), findsOneWidget);
    expect(find.text('DUEL CLASSÉ 1V1'), findsOneWidget);

    await tester.tap(find.byType(PressableButton));
    await tester.pump(const Duration(milliseconds: 100));

    expect(duelLaunched, isTrue);
  });

  testWidgets('TactileCard, CoursePathCard et BattleOptionCard fonctionnent au tap sans erreur', (tester) async {
    var cardTapped = false;
    var optionTapped = false;

    const sampleCourse = CourseSummary(
      slug: 'limites-et-continuite',
      title: 'Limites et continuité',
      subjectId: 'maths',
      levelId: 'terminale',
      summary: 'Étude des limites en terminale.',
      lesson: 'Contenu complet',
      keyPoints: ['Théorème des valeurs intermédiaires'],
      examPitfalls: [],
      estimatedMinutes: 15,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TactileCard(
                onTap: () => cardTapped = true,
                child: const Text('Carte tactile'),
              ),
              CoursePathCard(
                index: 0,
                isLast: false,
                course: sampleCourse,
                subject: SubjectsRegistry.findById('maths'),
                levelLabel: 'Terminale C',
                onTap: () {},
              ),
              BattleOptionCard(
                index: 0,
                text: 'Vrai',
                isSelected: true,
                isAnswered: true,
                isCorrect: true,
                onTap: () => optionTapped = true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('01'), findsOneWidget);
    expect(find.text('Limites et continuité'), findsOneWidget);
    expect(find.text('Fiche + Quiz'), findsOneWidget);
    expect(find.text('A'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

    await tester.tap(find.text('Carte tactile'));
    await tester.pumpAndSettle();
    expect(cardTapped, isTrue);

    await tester.tap(find.text('Vrai'));
    await tester.pumpAndSettle();
    expect(optionTapped, isFalse);
  });
}
