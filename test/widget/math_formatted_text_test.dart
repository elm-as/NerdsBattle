import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_formatted_text.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_graph_card.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_tex_sanitizer.dart';

void main() {
  testWidgets('MathFormattedText rend correctement le texte simple sans planter', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MathFormattedText(text: 'Quelle est la valeur de x ?'),
        ),
      ),
    );

    expect(find.text('Quelle est la valeur de x ?'), findsOneWidget);
  });

  testWidgets('MathFormattedText gère les formules inline avec délimiteurs \$', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: MathFormattedText(text: r'Calculer $\int_1^2 3 \, dx$'),
        ),
      ),
    );

    expect(find.byType(MathFormattedText), findsOneWidget);
  });

  test('MathTexSanitizer enveloppe les commandes LaTeX orphelines même en présence d\'autres \$', () {
    const raw = r'Un système linéaire dans \mathbb{R} \times \mathbb{R} d’inconnues $x$ et $y$.';
    final prepared = MathTexSanitizer.prepareMathInText(raw);
    expect(prepared.contains(r'$\mathbb{R} \times \mathbb{R}$'), isTrue);
    expect(prepared.contains(r'$x$'), isTrue);
    expect(prepared.contains(r'$y$'), isTrue);
  });

  test('MathTexSanitizer restaure les séquences altérées par JSON (\\times, \\neq, \\\\,)', () {
    const corrupted = 'Produit A \times B avec a\neq 0 et \\\\, dx';
    final cleaned = MathTexSanitizer.cleanTeX(corrupted);
    expect(cleaned.contains(r'\times'), isTrue);
    expect(cleaned.contains(r'\neq'), isTrue);
  });

  testWidgets('MathFormattedText rend les blocs mathgraph, tableaux GFM et listes ordonnées', (tester) async {
    const markdown = '''
## 1. Étude de fonction
Voici un tableau récapitulatif :
| Cas | Solution |
|---|---|
| 1 | Unique dans \$\\mathbb{R}\$ |

1. **Première étape** : poser \$X = \\ln x\$

```mathgraph
{"title": "Courbe représentative", "xRange": [0, 5], "functions": [{"name": "f(x)", "expression": "e^{-x}", "color": "#7FB045"}]}
```
''';

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: MathFormattedText(text: markdown),
          ),
        ),
      ),
    );

    expect(find.byType(MathGraphCard), findsOneWidget);
    expect(find.byType(Table), findsOneWidget);
  });
}
