import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/battle/logic/battle_state.dart';
import 'package:nerdsbattle_app/battle/ui/battle_finished_view.dart';
import 'package:nerdsbattle_app/design_system/widgets/duo_top_bar.dart';
import 'package:nerdsbattle_app/leaderboard/data/leaderboard_entry.dart';
import 'package:nerdsbattle_app/leaderboard/logic/leaderboard_providers.dart';
import 'package:nerdsbattle_app/leaderboard/ui/leaderboard_screen.dart';
import 'package:nerdsbattle_app/profile/logic/profile_providers.dart';
import 'package:nerdsbattle_app/quiz/data/quiz_question.dart';

void main() {
  testWidgets('LeaderboardScreen gère 0 entrées sans RangeError (UI-01)',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leaderboardProvider.overrideWith((_) async => const []),
          currentProfileProvider.overrideWith((_) async => null),
        ],
        child: const MaterialApp(home: LeaderboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Classement en cours d\'ouverture'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LeaderboardScreen gère 2 entrées (< 3) sans RangeError (UI-01)',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leaderboardProvider.overrideWith(
            (_) async => const [
              LeaderboardEntry(
                id: '1',
                name: 'Aminata',
                elo: 1450,
                levelId: 'terminale',
                rank: 1,
              ),
              LeaderboardEntry(
                id: '2',
                name: 'Moussa',
                elo: 1320,
                levelId: 'terminale',
                rank: 2,
              ),
            ],
          ),
          currentProfileProvider.overrideWith((_) async => null),
        ],
        child: const MaterialApp(home: LeaderboardScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Aminata'), findsWidgets);
    expect(find.textContaining('Moussa'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DuoTopBar s\'adapte sous 320px sans overflow (UI-03)',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: DuoTopBar(
              streakDays: 14,
              elo: 1850,
              isPremium: false,
              currentSubject: 'Physique-Chimie',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('1850'), findsOneWidget);
  });

  testWidgets('BattleFinishedView affiche et déplie le tiroir d\'erreurs (UI-05)',
      (tester) async {
    const wrongQuestion = QuizQuestion(
      id: 'err-1',
      prompt: 'Quelle est la limite de sin(x)/x en 0 ?',
      options: ['0', '1', '+infini', 'Indéterminée'],
      correctIndex: 1,
      explanation: 'Limite usuelle fondamentale égale à 1.',
      subject: 'maths',
    );

    const finishedState = BattleState(
      status: BattleStatus.finished,
      mode: BattleMode.solo,
      questions: [wrongQuestion],
      currentIndex: 0,
      playerScore: 0,
      opponentScore: 0,
      opponentName: 'Entraînement',
      opponentElo: 1000,
      mistakes: [BattleMistake(question: wrongQuestion, selectedOptionIndex: 0)],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BattleFinishedView(
            state: finishedState,
            onPlayAgain: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Revoir mes erreurs (1)'), findsOneWidget);
    expect(find.text('Limite usuelle fondamentale égale à 1.'), findsNothing);

    await tester.tap(find.text('Revoir mes erreurs (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Quelle est la limite de sin(x)/x en 0 ?'), findsOneWidget);
    expect(find.text('Limite usuelle fondamentale égale à 1.'), findsOneWidget);
  });
}
