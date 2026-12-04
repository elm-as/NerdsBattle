import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/design_system/logic/math_tex_sanitizer.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_formatted_text.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_graph_card.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_markdown_blocks.dart';
import 'package:nerdsbattle_app/design_system/widgets/mermaid_flow_card.dart';
import 'package:nerdsbattle_app/quiz/data/official_curriculum_questions.dart';
import 'package:nerdsbattle_app/subjects/data/course_summary.dart';
import 'package:nerdsbattle_app/subjects/data/subjects_registry.dart';
import 'package:nerdsbattle_app/subjects/data/syllabus_repository.dart';
import 'package:nerdsbattle_app/subjects/ui/course_path_card.dart';

Future<void> _pumpDoc(
  WidgetTester tester,
  String text, {
  double width = 320,
}) async {
  final errors = <FlutterErrorDetails>[];
  final prev = FlutterError.onError;
  FlutterError.onError = errors.add;
  try {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: width,
            child: SingleChildScrollView(child: MathFormattedText(text: text)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  } finally {
    FlutterError.onError = prev;
  }
  expect(errors, isEmpty, reason: 'FlutterError détectée pour largeur $width');
  expect(tester.takeException(), isNull);
}

void _expectNoTexFallback() {
  expect(
    find.descendant(of: find.byType(TeXFormulaView), matching: find.byType(Text)),
    findsNothing,
    reason: 'Un bloc TeX est tombé en onErrorFallback',
  );
}

void main() {
  testWidgets('MathFormattedText rend correctement le texte simple sans planter', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MathFormattedText(text: 'Quelle est la valeur de x ?')),
      ),
    );
    expect(find.text('Quelle est la valeur de x ?'), findsOneWidget);
  });

  testWidgets(r'MathFormattedText gère les formules inline avec délimiteurs $', (tester) async {
    await _pumpDoc(tester, r'Calculer $\int_1^2 3 \, dx$');
    expect(find.byType(MathFormattedText), findsOneWidget);
    _expectNoTexFallback();
  });

  test('MathTexSanitizer enveloppe les commandes LaTeX orphelines et restaure JSON', () {
    const raw = r'Un système linéaire dans \mathbb{R} \times \mathbb{R} d’inconnues $x$ et $y$.';
    final prepared = MathTexSanitizer.prepareMathInText(raw);
    expect(prepared.contains(r'$\mathbb{R} \times \mathbb{R}$'), isTrue);
    expect(prepared.contains(r'$x$'), isTrue);
    expect(prepared.contains(r'$y$'), isTrue);

    const corrupted = 'Produit A \times B avec a\neq 0 et \\\\, dx';
    final cleaned = MathTexSanitizer.cleanTeX(corrupted);
    expect(cleaned.contains(r'\times'), isTrue);
    expect(cleaned.contains(r'\neq'), isTrue);
  });

  test('MathTexSanitizer gère tous les cas complexes de production', () {
    final sanitizedDoc = MathTexSanitizer.sanitizeMarkdownDocument(
      r'Soit $x\neq 0$ et $c = \lambda \times \nu$ dans $m \in \mathbb{N}\setminus \{-1\\}$.',
    );
    expect(sanitizedDoc.contains('\n'), isFalse);

    final mixed = MathTexSanitizer.prepareMathInText(
      r'Soit f(x) = x^2 + 3x et \Delta = b^2 - 4ac.',
    );
    expect(mixed.startsWith(r'$Soit'), isFalse);
    expect(mixed.contains(r'$x^2$'), isTrue);
    expect(mixed.contains(r'$\Delta = b^2 - 4ac$'), isTrue);

    const currency = r'Le PIB est passé de $67 en 1953 à $35.000 en 2024.';
    expect(MathTexSanitizer.prepareMathInText(currency), currency);

    expect(MathTexSanitizer.cleanTeX(r'\sideset{^{A}}{_{Z}}{X}'), r'{^{A}}_{Z}X');
    expect(
      MathTexSanitizer.cleanTeX(r'9 \times 10^9 \, \text{N·m²/C²}'),
      r'9 \times 10^9 \, \text{N}\cdot\text{m}^2\text{/C}^2',
    );
    expect(MathTexSanitizer.cleanTeX(r'P_A_{1}(B)'), r'P_{A_{1}}(B)');
    expect(MathTexSanitizer.cleanTeX(r'T \geq 60\\°C'), r'T \geq 60^{\circ}C');
    expect(MathTexSanitizer.cleanTeX(r'm \in \mathbb{N}\\{1}'), r'm \in \mathbb{N}\{1\}');
    expect(MathTexSanitizer.prepareMathInText(r'\\( \vec{F} = q \vec{v} \\)'), r'$ \vec{F} = q \vec{v} $');
  });

  testWidgets('Rend tous les 6 cours embarqués à 320px et 412px sans overflow ni fallback TeX',
      (tester) async {
    const repo = SyllabusRepository();
    const slugs = [
      'equations-differentielles',
      'cinematique-dynamique',
      'genetique-brassages',
      'decolonisation-cote-divoire',
      'conscience-inconscient',
      'dissertation-methodologie-litteraire',
    ];

    for (final slug in slugs) {
      final course = await repo.findCourseBySlug(slug);
      expect(course, isNotNull);
      final combined = '${course!.title}\n\n${course.summary}\n\n${course.lesson}\n\n'
          '${course.keyPoints.join('\n')}\n\n${course.examPitfalls.join('\n')}';
      await _pumpDoc(tester, combined, width: 320);
      _expectNoTexFallback();
      await _pumpDoc(tester, combined, width: 412);
      _expectNoTexFallback();
    }
  });

  testWidgets('Rend toutes les 25 questions du programme officiel sans erreur ni fallback TeX',
      (tester) async {
    final buffer = StringBuffer();
    for (final q in officialCurriculumQuestions) {
      buffer.writeln('### ${q.id}');
      buffer.writeln(q.prompt);
      for (final opt in q.options) {
        buffer.writeln('- $opt');
      }
      buffer.writeln('> ${q.explanation}');
      buffer.writeln();
    }
    await _pumpDoc(tester, buffer.toString(), width: 320);
    _expectNoTexFallback();
  });

  testWidgets('Rend cours Supabase doublement échappé, blocs single-line, chimie, align/eqnarray/gather et \\begin nu',
      (tester) async {
    // 1. Blocs sur une seule ligne (sans \n)
    for (final single in [
      '## Titre unique',
      '> Citation unique',
      '- Puce unique',
      '1. Étape unique',
      '---',
      r'$$x^2 + 1$$',
    ]) {
      await _pumpDoc(tester, single);
    }
    expect(find.byType(MarkdownBlockMathCard), findsOneWidget);

    // 2. Payload Supabase double-échappé + chimie + environnements + $$ / ``` non fermés
    const supabasePayload =
        r'## 1. Chimie d\x27acide\n'
        r'Dans le cas \"réel\", $\\vec{F}$ vérifie :\n'
        r'\begin{aligned}' '\n'
        r'a &= b \\ c &= d' '\n'
        r'\end{aligned}' '\n\n'
        r'$$\ce{Fe^{3+}} + \ce{^{14}_{6}C} + \ce{SO4^{2-}} + \ce{CH3COOH + H2O <=> CH3COO- + H3O+}$$' '\n'
        r'$$\begin{align} x &= 1 \\ y &= 2 \end{align}$$' '\n'
        r'$$\begin{align*} u &= v \end{align*}$$' '\n'
        r'$$\begin{eqnarray} a &=& b \\ c &=& d \end{eqnarray}$$' '\n'
        r'$$\begin{gather} p = 1 \\ q = 2 \end{gather}$$' '\n'
        'Texte avec \$\$\n'
        'Paragraphe suivant préservé après délimiteur non fermé.\n'
        '```dart\n'
        'Fenced non fermé ne doit pas avaler la suite';

    final hydrated = CourseSummary.fromJson({
      'slug': 'chimie-test',
      'title': 'Chimie',
      'lesson': supabasePayload,
    });
    await _pumpDoc(tester, hydrated.lesson);
    _expectNoTexFallback();
    expect(find.byType(MarkdownBlockMathCard), findsWidgets);
    expect(find.textContaining('Paragraphe suivant préservé'), findsOneWidget);
    expect(find.textContaining('Fenced non fermé'), findsOneWidget);
  });

  testWidgets('Rend mathgraph (function e^{-x} & 1/x, points, sequence, histogram bars & classes, pie, \\neq)',
      (tester) async {
    const graphsDoc = r'''
```mathgraph
{"title": "Asymptote $x \neq 0$", "type": "function", "xRange": [-2, 2], "yRange": [-5, 5], "functions": [{"name": "f(x)", "expression": "1/x", "color": "#2457D6"}, {"name": "g(x)", "expression": "e^{-x}", "color": "#7FB045"}]}
```

```mathgraph
{"title": "Nuage", "type": "points", "points": [{"x": 1, "y": 2, "name": "A"}, {"x": 3, "y": 6, "name": "B"}]}
```

```mathgraph
{"title": "Suite par valeurs", "type": "sequence", "startIndex": 1, "values": [1, 4, 9]}
```

```mathgraph
{"title": "Suite par formule", "type": "sequence", "xRange": [1, 4], "functions": [{"name": "u_n", "expression": "2*n + 1"}]}
```

```mathgraph
{"title": "Histogramme barres", "type": "histogram", "bars": [{"label": "A", "value": 40}, {"label": "B", "value": 60}]}
```

```mathgraph
{"title": "Histogramme classes", "type": "histogram", "histogram": {"classes": [{"min": 0, "max": 10, "value": 5}, {"min": 10, "max": 20, "value": 15}]}}
```

```mathgraph
{"title": "Répartition", "type": "pie", "segments": [{"label": "Sciences", "value": 70}, {"label": "Lettres", "value": 30}]}
```
''';

    await _pumpDoc(tester, graphsDoc, width: 320);
    expect(find.byType(MathGraphCard), findsNWidgets(7));
    expect(find.byType(CustomPaint), findsWidgets);
    _expectNoTexFallback();
  });

  testWidgets(r'Rend mermaid (-.->, ==>, -- texte -->, |label|, chaînes, profondeur >= 3, guillemets et $...$)',
      (tester) async {
    const mermaidDoc = r'''
```mermaid
graph TD
  A["Fonction $f(x) = x^2$"] ==>|Dérivation| B(("f'(x) = 2x")) --> C[["Signe"]]
  B -.-> D(["Extremum"])
  D -- "Si $x = 0$" --> E{{"Minimum $0$"}}
  E --> F[Conclusion]
```

```mermaid
graph LR
  S1[Étape 1] --> S2[Étape 2] -->|suite| S3[Étape 3]
```
''';

    await _pumpDoc(tester, mermaidDoc, width: 320);
    expect(find.byType(MermaidFlowCard), findsNWidgets(2));
    expect(find.byType(MarkdownCodeBlock), findsNothing);
    expect(find.textContaining('Dérivation'), findsOneWidget);
    expect(find.textContaining('Conclusion'), findsOneWidget);
    expect(find.textContaining('Étape 3'), findsOneWidget);
    _expectNoTexFallback();
  });

  testWidgets('Rend tables GFM (<br/>, |x|, sans | final), blockquotes groupées, titres H1-H6, listes, inline riche et Unicode',
      (tester) async {
    const richDoc = r'''
# Titre H1
## Titre H2
### Titre H3
###### Titre H6

> Ligne de citation 1
>
> Ligne de citation 2 avec $uₙ = √(x+1)$

| Fonction | Primitive | Condition
|---|---|---|
| $\frac{1}{x}$ | $\ln|x| + C$<br/>$x \neq 0$ | Domaine $\mathbb{R}^*$

+ Puce plus
  - Puce imbriquée niveau 1
1) Liste parenthèse

- - -

Texte avec `snake_case` intact, **Soit $a * b$**, **Note : *important***, __gras__, ~~barré~~, [lien](https://nerdsbattle.ci), de $67 à $x$, $2x + 1$, et ∑ δᵢ.
''';

    await _pumpDoc(tester, richDoc, width: 320);
    expect(find.byType(Table), findsOneWidget);
    expect(find.byType(MarkdownBlockquoteCard), findsOneWidget);
    expect(find.byType(MarkdownHeadingContainer), findsNWidgets(4));
    expect(find.byType(MarkdownBulletItem), findsNWidgets(2));
    expect(find.byType(MarkdownOrderedItem), findsOneWidget);
    expect(find.byType(Divider), findsOneWidget);
    expect(find.textContaining('snake_case', findRichText: true), findsOneWidget);
    expect(find.textContaining('lien', findRichText: true), findsOneWidget);
    expect(find.textContaining('https://nerdsbattle.ci', findRichText: true), findsNothing);
    expect(find.textContaining(r'$67', findRichText: true), findsOneWidget);
    _expectNoTexFallback();
  });

  testWidgets('Rend les extraits vectoriels et coniques Supabase sans LaTeX brut ni équation non rendue',
      (tester) async {
    const regressionExcerpt = r'''
## 1. Repère de l'espace

Un repère orthonormé de l'espace est (O, \vec{i}, \vec{j}, \vec{k}) avec \vec{i}, \vec{j}, \vec{k} unitaires et orthogonaux deux à deux.

**Coordonnées** : M(x,y,z) tel que \overrightarrow{OM} = x\vec{i}+y\vec{j}+z\vec{k}

3) \vec{u}_D·\vec{n}'=2-3+2=1≠0 ⇒ pas perpendiculaire.

## 7. Courbures et tangentes

L'équation de la tangente à la conique en un point M₀(x₀,y₀) s'obtient par «dédoublement» :
- Ellipse x²/a²+y²/b²=1 : xx₀/a²+yy₀/b²=1
- Parabole y²=2px : yy₀=p(x+x₀)
''';

    await _pumpDoc(tester, regressionExcerpt, width: 320);
    await _pumpDoc(tester, regressionExcerpt, width: 412);
    expect(find.textContaining(r'\vec', findRichText: true), findsNothing);
    expect(find.textContaining(r'\overrightarrow', findRichText: true), findsNothing);
    expect(find.textContaining('x²/a²', findRichText: true), findsNothing);
    _expectNoTexFallback();
  });

  testWidgets(r'Rend un cours Supabase avec \\n doublement échappés sans $\n$ ni tableau cassé',
      (tester) async {
    const doubleEscapedCourse =
        r"## 1. Définition d'un système linéaire\\n\\n"
        r'Un système linéaire dans \mathbb{R} \times \mathbb{R} de la forme :\\n'
        r'$$\\begin{cases} a_1 x + b_1 y = c_1 \\\\ a_2 x + b_2 y = c_2 \\end{cases}$$\\n'
        r'où $a_1, b_1, c_1, a_2, b_2, c_2$ sont des réels.\\n\\n'
        r'## 2. Méthodes de résolution algébrique\\n\\n'
        r'1. Exprimer une inconnue.\\n'
        r'2. Remplacer cette expression.\\n\\n'
        r'## 3. Interprétation graphique\\n\\n'
        r'| Cas | Nature | Interprétation |\\n'
        r'|-----|--------|----------------|\\n'
        r'| 1 | Solution unique | Droites sécantes |';

    await _pumpDoc(tester, doubleEscapedCourse, width: 320);
    await _pumpDoc(tester, doubleEscapedCourse, width: 412);
    expect(find.byType(MarkdownHeadingContainer), findsNWidgets(3));
    expect(find.byType(MarkdownBlockMathCard), findsOneWidget);
    expect(find.byType(MarkdownOrderedItem), findsNWidgets(2));
    expect(find.byType(Table), findsOneWidget);
    expect(find.textContaining(r'\n', findRichText: true), findsNothing);
    _expectNoTexFallback();
  });

  testWidgets('CoursePathCard rend les titres ℝ x ℝ et \\mathbb{R} sans overflow à 320px et 412px',
      (tester) async {
    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) => errors.add(details);
    addTearDown(() => FlutterError.onError = previousOnError);

    final courses = [
      const CourseSummary(
        slug: 'sys-unicode',
        title: 'Systèmes linéaires dans ℝ x ℝ',
        subjectId: 'maths',
        levelId: 'terminale',
        summary: 'Résumé',
        lesson: 'Leçon',
        keyPoints: [],
        examPitfalls: [],
        estimatedMinutes: 10,
      ),
      const CourseSummary(
        slug: 'sys-tex',
        title: r'Systèmes linéaires dans \mathbb{R} \times \mathbb{R}',
        subjectId: 'maths',
        levelId: 'terminale',
        summary: 'Résumé',
        lesson: 'Leçon',
        keyPoints: [],
        examPitfalls: [],
        estimatedMinutes: 10,
      ),
    ];

    final maths = SubjectsRegistry.findById('maths');

    for (final width in [320.0, 412.0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: width,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  CoursePathCard(
                    index: 0,
                    course: courses[0],
                    subject: maths,
                    levelLabel: 'Terminale',
                    isLast: false,
                    onTap: () {},
                  ),
                  CoursePathCard(
                    index: 1,
                    course: courses[1],
                    subject: maths,
                    levelLabel: 'Terminale',
                    isLast: true,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    expect(errors, isEmpty);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Fiche + Quiz'), findsNWidgets(2));
    expect(find.textContaining('x ℝ', findRichText: true), findsNothing);
    _expectNoTexFallback();
  });
}
