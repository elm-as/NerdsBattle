import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/design_system/widgets/duo_top_bar.dart';
import 'package:nerdsbattle_app/home/ui/duo_mascot_card.dart';
import 'package:nerdsbattle_app/home/ui/duo_path_node.dart';

void main() {
  testWidgets('DuoTopBar affiche les pilules de statut Duolingo', (tester) async {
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
  });

  testWidgets('DuoPathNode affiche les états actif et complété avec interaction', (tester) async {
    var wasTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DuoPathNode(
            type: DuoNodeType.active,
            title: 'Duel d\'Arène',
            speechBubble: 'Start !',
            onTap: () => wasTapped = true,
          ),
        ),
      ),
    );

    expect(find.text('START !'), findsOneWidget);
    expect(find.text('Duel d\'Arène'), findsOneWidget);

    await tester.tap(find.byType(GestureDetector).first);
    await tester.pump(const Duration(milliseconds: 100));

    expect(wasTapped, isTrue);
  });

  testWidgets('DuoMascotCard encourage l\'élève avec le coach NerdOwi', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DuoMascotCard(
            streakDays: 5,
            duelsToday: 1,
            chestClaimed: false,
          ),
        ),
      ),
    );

    expect(find.text('NERDOWI'), findsOneWidget);
    expect(find.textContaining('Plus que 2 duels'), findsOneWidget);
  });
}
