import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/design_system/data/math_graph_data.dart';
import 'package:nerdsbattle_app/design_system/logic/math_expression_evaluator.dart';
import 'package:nerdsbattle_app/design_system/logic/math_tex_sanitizer.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_formatted_text.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_graph_card.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_markdown_blocks.dart';
import 'package:nerdsbattle_app/design_system/widgets/math_markdown_table.dart';
import 'package:nerdsbattle_app/design_system/widgets/mermaid_flow_card.dart';
import 'package:nerdsbattle_app/quiz/data/official_curriculum_questions.dart';
import 'package:nerdsbattle_app/subjects/data/course_summary.dart';
import 'package:nerdsbattle_app/subjects/data/syllabus_repository.dart';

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
  expect(errors, isEmpty, reason: 'FlutterError at width $width: $errors');
  expect(tester.takeException(), isNull);
}

void _expectNoTexFallback() {
  expect(
    find.descendant(of: find.byType(TeXFormulaView), matching: find.byType(Text)),
    findsNothing,
    reason: 'TeXFormulaView hit onErrorFallback Text',
  );
}

void main() {
  group('Challenger Probe 1 — Sanitizer & Escapes & Idempotence', () {
    test(r'nu_0 / nu_e / neq0 in sanitizeMarkdownDocument preserves TeX and is idempotent', () {
      const inputs = [
        r'Soit $\nu_0 = 1$ et $\nu_e = 2$ et $x\neq0$.',
        r'Soit \\nu_0 = 1 et x \\neq0.',
        r'$$\begin{cases} x = 1 \\ \cos(x) = 0 \end{cases}$$',
        r'$$\begin{cases} x = 1 \\[10pt] y = 2 \end{cases}$$',
        r'$$\begin{aligned} a &= b \\\\ c &= d \end{aligned}$$',
      ];
      for (final raw in inputs) {
        final once = MathTexSanitizer.sanitizeMarkdownDocument(raw);
        final twice = MathTexSanitizer.sanitizeMarkdownDocument(once);
        expect(twice, once, reason: 'Not idempotent for: $raw');
      }
      expect(
        MathTexSanitizer.sanitizeMarkdownDocument(r'Soit $\nu_0 = 1$ et $\nu_e$'),
        r'Soit $\nu_0 = 1$ et $\nu_e$',
      );
    });

    test('fenced mathgraph JSON with literal \\n escape inside string is preserved', () {
      const doc = 'Intro\\n```mathgraph\n'
          r'{"title": "Ligne 1\nLigne 2", "type": "points", "points": [{"x": 1, "y": 2}]}'
          '\n```\\nFin';
      final sanitized = MathTexSanitizer.sanitizeMarkdownDocument(doc);
      final match = RegExp(r'```mathgraph\n([\s\S]*?)\n```').firstMatch(sanitized);
      expect(match, isNotNull);
      final spec = MathGraphSpec.tryParse(match!.group(1)!);
      expect(spec, isNotNull, reason: 'Sanitized mathgraph JSON broke: ${match.group(1)}');
      expect(sanitized, startsWith('Intro\n```mathgraph\n'));
      expect(sanitized, endsWith('\n```\nFin'));
    });

    test('prepareMathInText idempotence across adversarial inputs', () {
      const inputs = [
        r'Angle d\x27incidence $\theta$, \x22ok\x22, \u0027fin\u0027',
        r'De $67 en 1953 à $35.000 en 2024 et $x$ puis \mathbb{R}.',
        r'Code `x_1^2` et formule $2x + 1$ et \vec{\tau}.',
        r'\[x^2 + 1\] et \(y = 2\) et 60\\°C.',
        r'Comparer $10^{-3}$ et $3$ et $2x + 1$.',
        r'Soit \ce{CuSO4.5H2O} et \ce{Fe^{3+}} et \ce{^{14}_{6}C}.',
      ];
      for (final input in inputs) {
        final once = MathTexSanitizer.prepareMathInText(input);
        final twice = MathTexSanitizer.prepareMathInText(once);
        expect(twice, once, reason: 'prepareMathInText not idempotent for: $input');
      }
    });
  });

  group('Challenger Probe 2 — Chemistry & LaTeX rendering (no onErrorFallback)', () {
    testWidgets(r'renders chemistry \ce{...} variants without onErrorFallback', (tester) async {
      const chemCases = [
        r'$$\ce{CuSO4.5H2O}$$',
        r'$$\ce{Fe^{3+} + 3OH- -> Fe(OH)3}$$',
        r'$$\ce{SO4^{2-} + Ba^{2+} -> BaSO4}$$',
        r'$$\ce{^{14}_{6}C -> ^{14}_{7}N + e-}$$',
        r'$$\ce{H2O <- H+ + OH-}$$',
        r'$$\ce{H_2O}$$',
        r'$$\ce{^{14}_6C}$$',
      ];
      for (final c in chemCases) {
        await _pumpDoc(tester, c, width: 320);
        _expectNoTexFallback();
      }
    });

    testWidgets('renders unsupported environments, sideset, vectors, °C without onErrorFallback',
        (tester) async {
      const texCases = [
        r'$$\begin{align} x &= 1 \\ y &= 2 \end{align}$$',
        r'$$\begin{align*} a &= b \\ c &= d \end{align*}$$',
        r'$$\begin{eqnarray} a &=& b \\ c &=& d \end{eqnarray}$$',
        r'$$\begin{eqnarray*} a &= b \end{eqnarray*}$$',
        r'$$\begin{split} u &= v \\ w &= z \end{split}$$',
        r'$$\begin{gather} p = 1 \\ q = 2 \end{gather}$$',
        r'$$\begin{gather*} p = 1 \\ q = 2 \end{gather*}$$',
        r'$$\begin{gathered} p = 1 \\ q = 2 \end{gathered}$$',
        r'$$\sideset{^{14}}{_{6}}{C}$$',
        r'$$\vec{\tau} \in \mathbb{R}, \mathcal{C}_f, T = 60°C$$',
      ];
      for (final c in texCases) {
        await _pumpDoc(tester, c, width: 320);
        _expectNoTexFallback();
      }
    });
  });

  group('Challenger Probe 3 — Markdown edge cases', () {
    testWidgets('inline display math followed by prose does not swallow subsequent blocks',
        (tester) async {
      const doc = r'''
$$x^2$$ est strictement positif pour tout $x \neq 0$.

Paragraphe intermédiaire préservé.

$$y^2$$
''';
      await _pumpDoc(tester, doc, width: 320);
      _expectNoTexFallback();
      expect(find.textContaining('Paragraphe intermédiaire préservé', findRichText: true), findsOneWidget);
    });

    test('splitMarkdownTableCells handles currency \$ inside table rows', () {
      expect(splitMarkdownTableCells(r'| Livre | $15 | Cher |'), ['Livre', r'$15', 'Cher']);
      expect(
        splitMarkdownTableCells(r'| Livre | $15 | $P(A|B)$ | $x$ |'),
        ['Livre', r'$15', r'$P(A|B)$', r'$x$'],
      );
    });

    testWidgets('renders links with bold/math, nested bold-italic, code_var, tables without trailing pipe',
        (tester) async {
      const doc = r'''
# H1
## H2
### H3
#### H4
##### H5
###### H6

> Quote line 1
> Quote line 2

+ Plus bullet
  + Nested level 1
    - Nested level 2
1. First
2) Second

---

| Formule | Condition
|---|---
| $|x|$ | $P(A|B)$

Texte avec [lien **$x^2$**](https://example.com), **bold *italic***, __bold__, ~~strike~~, `code_var`, $67 en 1953 à $35.000 et $67 ... $x$ et $2x + 1$.
''';
      await _pumpDoc(tester, doc, width: 320);
      _expectNoTexFallback();
      expect(find.byType(Table), findsOneWidget);
      expect(find.textContaining('code_var', findRichText: true), findsOneWidget);
      expect(find.textContaining(r'$67', findRichText: true), findsWidgets);
    });
  });

  group('Challenger Probe 4 — MathExpressionEvaluator, MathGraph & Mermaid', () {
    test('MathExpressionEvaluator handles unary minus power precedence -x^2 and x^-2', () {
      expect(MathExpressionEvaluator.evaluate('-x^2', 2), closeTo(-4.0, 1e-9));
      expect(MathExpressionEvaluator.evaluate('-x^2 + 4', 2), closeTo(0.0, 1e-9));
      expect(MathExpressionEvaluator.evaluate('-x^{0.5}', 4), closeTo(-2.0, 1e-9));
      expect(MathExpressionEvaluator.evaluate('x^-2', 2), closeTo(0.25, 1e-9));
      expect(MathExpressionEvaluator.evaluate('x^{-2}', 2), closeTo(0.25, 1e-9));
      expect(MathExpressionEvaluator.evaluate('-2*x^-2', 2), closeTo(-0.5, 1e-9));
      expect(MathExpressionEvaluator.evaluate('2^-x^2', 2), closeTo(0.0625, 1e-9));
    });

    test('MathExpressionEvaluator handles tan(x), 1/x, e^{-x}, sequence n without breaking ln/sin/min', () {
      expect(MathExpressionEvaluator.evaluate('e^{-x}', 1), closeTo(math.exp(-1), 1e-9));
      expect(MathExpressionEvaluator.evaluate('1/x', 0), isNull);
      expect(MathExpressionEvaluator.evaluate('tan(x)', 0), closeTo(0.0, 1e-9));
      expect(
        MathExpressionEvaluator.evaluate(r'min(n, 2) + \ln(n) + \sin(n)', 1),
        closeTo(1.0 + math.sin(1), 1e-9),
      );
    });

    testWidgets('MathGraphCard handles invalid/empty JSON fallback and all graph types at 320px',
        (tester) async {
      const doc = '''
```mathgraph
not valid json
```

```mathgraph
```

```mathgraph
{"title": "Asymptotes", "type": "function", "xRange": [-3, 3], "yRange": [-4, 4], "functions": [{"name": "tan", "expression": "tan(x)"}, {"name": "inv", "expression": "1/x"}]}
```
''';
      await _pumpDoc(tester, doc, width: 320);
      expect(find.byType(MathGraphCard), findsNWidgets(3));
      _expectNoTexFallback();
    });

    testWidgets('MermaidFlowCard handles cycles, depth >= 3, chained edges, double-escaped single-line and \$...\$ labels at 320px',
        (tester) async {
      const doc = r'''
```mermaid
graph TD
  A["Racine $x_0$"] --> B["Branche 1"]
  A --> C["Branche 2"]
  B -.-> D["Niveau 2"] ==> E["Niveau 3"] -- "Cycle" --> A
  D -->|suite| F["Feuille $\Delta > 0$"]
```
''';
      await _pumpDoc(tester, doc, width: 320);
      expect(find.byType(MermaidFlowCard), findsOneWidget);
      _expectNoTexFallback();

      const doubleEscapedMermaid =
          r'Intro\n```mermaid\ngraph TD\n  A["Condition $x \\neq 0$"] --> B["Résultat"]\n```\nSuite';
      await _pumpDoc(tester, doubleEscapedMermaid, width: 320);
      expect(find.byType(MermaidFlowCard), findsOneWidget);
      expect(find.byType(MarkdownCodeBlock), findsNothing);
      expect(find.textContaining('Condition', findRichText: true), findsOneWidget);
      _expectNoTexFallback();
    });
  });

  group('Challenger Probe 5 — Full embedded courses & 25 curriculum questions', () {
    testWidgets('all embedded courses and all 25 official questions render cleanly at 320px',
        (tester) async {
      const repo = SyllabusRepository();
      for (final subject in ['maths', 'physique', 'svt', 'histoire', 'philosophie', 'francais']) {
        final courses = await repo.fetchCoursesForSubject(subject);
        expect(courses, isNotEmpty);
        for (final c in courses) {
          final hydrated = CourseSummary.fromJson({
            'slug': c.slug,
            'title': c.title,
            'subject_id': c.subjectId,
            'level_id': c.levelId,
            'summary': c.summary,
            'lesson': c.lesson,
          });
          await _pumpDoc(
            tester,
            '${hydrated.title}\n\n${hydrated.summary}\n\n${hydrated.lesson}\n\n${hydrated.keyPoints.join('\n')}',
            width: 320,
          );
          _expectNoTexFallback();
        }
      }

      for (final q in officialCurriculumQuestions) {
        await _pumpDoc(
          tester,
          '${q.prompt}\n\n${q.options.map((o) => '- $o').join('\n')}\n\n> ${q.explanation}',
          width: 320,
        );
        _expectNoTexFallback();
      }
    });
  });
}
