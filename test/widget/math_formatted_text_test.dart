import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_expression_evaluator.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_formatted_text.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_graph_card.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_tex_sanitizer.dart';
import 'package:nerdsbattle_app/design_system/widgets/mermaid_flow_card.dart';
import 'package:nerdsbattle_app/subjects/data/course_summary.dart';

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

  test('MathTexSanitizer gère tous les cas complexes découverts en production', () {
    // 1. \neq et \nu ne sont jamais coupés par \n
    final sanitizedDoc = MathTexSanitizer.sanitizeMarkdownDocument(
      r'Soit $x\neq 0$ et $c = \lambda \times \nu$ dans $m \in \mathbb{N}\setminus \{-1\\}$.',
    );
    expect(sanitizedDoc.contains('\n'), isFalse);

    // 2. La prose française mixte n'est jamais englobée dans un unique $...$
    final mixed = MathTexSanitizer.prepareMathInText(
      r'Soit f(x) = x^2 + 3x et \Delta = b^2 - 4ac.',
    );
    expect(mixed.startsWith(r'$Soit'), isFalse);
    expect(mixed.contains(r'$x^2$'), isTrue);
    expect(mixed.contains(r'$\Delta = b^2 - 4ac$'), isTrue);

    // 3. Monnaie ($67 ... $35.000) jamais traitée comme formule KaTeX
    const currency =
        r'Le PIB est passé de $67 en 1953 à $35.000 en 2024.';
    expect(MathTexSanitizer.prepareMathInText(currency), currency);

    // 4. Nettoyage KaTeX avancé : \sideset, unités N·m², indices doublés, 60\\°C, \{1}
    expect(
      MathTexSanitizer.cleanTeX(r'\sideset{^{A}}{_{Z}}{X}'),
      r'{^{A}}_{Z}X',
    );
    expect(
      MathTexSanitizer.cleanTeX(r'9 \times 10^9 \, \text{N·m²/C²}'),
      r'9 \times 10^9 \, \text{N}\cdot\text{m}^2\text{/C}^2',
    );
    expect(
      MathTexSanitizer.cleanTeX(r'P_A_{1}(B)'),
      r'P_{A_{1}}(B)',
    );
    expect(
      MathTexSanitizer.cleanTeX(r'T \geq 60\\°C'),
      r'T \geq 60^{\circ}C',
    );
    expect(
      MathTexSanitizer.cleanTeX(r'm \in \mathbb{N}\\{1}'),
      r'm \in \mathbb{N}\{1\}',
    );
    expect(
      MathTexSanitizer.prepareMathInText(r'\\( \vec{F} = q \vec{v} \\)'),
      r'$ \vec{F} = q \vec{v} $',
    );
  });

  testWidgets('MathFormattedText rend italique, tableaux avec |x|, systèmes et MathGraphCard 320px sans overflow',
      (tester) async {
    const complexDoc = r'''
## 1. Étude de $$\vec{u}$$ et *italique*

| Fonction | Primitive | Condition |
|---|---|---|
| $\frac{1}{x}$ | $\ln|x| + C$ | $x\neq 0$ |

$$\begin{cases} x + y = 10 \\\\ x - y = 2 \end{cases}$$

```mathgraph
{"title": "Courbe de décroissance radioactive très longue", "xRange": [0, 5], "functions": [{"name": "Concentration en soluté f(x)", "expression": "C_0 e^{-\\lambda x}", "color": "#2457D6"}]}
```
''';

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: SingleChildScrollView(
              child: MathFormattedText(text: complexDoc),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(Table), findsOneWidget);
    expect(find.byType(MathGraphCard), findsOneWidget);
  });

  test('MathTexSanitizer et CourseSummary décodent les cours Supabase doublement échappés', () {
    const rawSupabaseLesson =
        r'## 1. Mesure d\x27un angle orienté\n\nL\x27angle $$(\\vec{u}, \\vec{v})$$ vérifie $x \\neq 0$.\nPour tout $k \\in \\mathbb{Z}$ :<br/>\n- Premier point clé important\n- Second point clé important\n\n```mathgraph\n{\n  \"type\": \"function\",\n  \"title\": \"Tangente\",\n  \"xRange\": [0, 4],\n  \"yRange\": [0, 8],\n  \"functions\": [{ \"expression\": \"x^2\", \"color\": \"#2457D6\", \"name\": \"f(x)=x²\" }]\n}\n```';

    final sanitized = MathTexSanitizer.sanitizeMarkdownDocument(rawSupabaseLesson);
    expect(sanitized.contains(r'\nPour'), isFalse);
    expect(sanitized.contains(r'\"type\"'), isFalse);
    expect(sanitized.contains('<br'), isFalse);
    expect(sanitized.contains(r'\neq'), isTrue);
    expect(sanitized.contains('\nPour tout'), isTrue);

    final summary = CourseSummary.fromJson({
      'slug': 'angles-orientes',
      'title': 'Angles orientés',
      'subject_id': 'maths',
      'level_id': 'premiere',
      'lesson': rawSupabaseLesson,
    });
    expect(summary.keyPoints, hasLength(2));
    expect(summary.keyPoints.first, 'Premier point clé important');
    expect(MathExpressionEvaluator.evaluate('2*x^2 - 1', 3), closeTo(17.0, 1e-6));
  });

  testWidgets('MathFormattedText rend pie, histogram, points mathgraph et mermaid sans crash à 320px',
      (tester) async {
    const richCourse = r'''
## 1. Graphiques et schémas

```mathgraph
{"type":"pie","title":"Secteurs PIB","segments":[{"label":"Services","value":60,"color":"#f59e0b"},{"label":"Industrie","value":40,"color":"#3b82f6"}]}
```

```mathgraph
{"type":"histogram","title":"Revenus","bars":[{"label":"A","value":85,"color":"#3b82f6"},{"label":"B","value":15,"color":"#ef4444"}]}
```

```mermaid
graph TD
    A[Texte original] --> B[Lecture globale]
    B --> C[Résumé final]
```
''';

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: SingleChildScrollView(
              child: MathFormattedText(text: richCourse),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(MathGraphCard), findsNWidgets(2));
    expect(find.byType(MermaidFlowCard), findsOneWidget);
  });
}
