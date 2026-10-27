import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/design_system/widgets/pressable_button.dart';

void main() {
  testWidgets('PressableButton affiche son texte et réagit au tap', (tester) async {
    var wasTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PressableButton(
            label: 'Jouer',
            onPressed: () => wasTapped = true,
          ),
        ),
      ),
    );

    expect(find.text('JOUER'), findsOneWidget);

    await tester.tap(find.text('JOUER'));
    await tester.pumpAndSettle();

    expect(wasTapped, isTrue);
  });

  testWidgets('PressableButton affiche un spinner en état de chargement', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PressableButton(
            label: 'Charger',
            isLoading: true,
            onPressed: null,
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('CHARGER'), findsNothing);
  });
}
