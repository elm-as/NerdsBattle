import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/design_system/data/math_graph_data.dart';
import 'package:nerdsbattle_app/design_system/logic/math_expression_evaluator.dart';
import 'package:nerdsbattle_app/design_system/logic/math_tex_sanitizer.dart';
import 'package:nerdsbattle_app/design_system/logic/math_unicode_normalizer.dart';
import 'package:nerdsbattle_app/quiz/data/official_curriculum_questions.dart';
import 'package:nerdsbattle_app/subjects/data/course_summary.dart';

void main() {
  group('MathTexSanitizer — échappements, blocs protégés, chimie & environnements', () {
    test(r'décode \x27/\x22/\u0027 avant \times (sans transformer \x27 en \times 27)', () {
      const input = r'Angle d\x27incidence $\theta$, citation \x22ok\x22, produit $2\x 3$ et \u0027fin\u0027';
      final prepared = MathTexSanitizer.prepareMathInText(input);
      expect(prepared, contains("Angle d'incidence"));
      expect(prepared, contains('"ok"'));
      expect(prepared, contains("'fin'"));
      expect(prepared, isNot(contains('27')));
      expect(MathTexSanitizer.cleanTeX(r'2\x 3'), r'2\times  3');
      expect(MathTexSanitizer.cleanTeX(r'd\x27un'), "d'un");
    });

    test('protège les blocs fenced (mathgraph/code) et le code inline `...`', () {
      const rawDoc = r'Texte avec `subject_id` et `x^2` et \"guillemets\".\n'
          r'```mathgraph\n'
          r'{"title": "Courbe \"test\"<br/>", "functions": [{"expression": "C_0 e^{-\\lambda x}"}]}\n'
          r'```\n'
          r'Fin avec \\vec{u}.';

      final doc = MathTexSanitizer.sanitizeMarkdownDocument(rawDoc);
      expect(doc, contains('`subject_id`'));
      expect(doc, contains('`x^2`'));
      expect(doc, contains('"guillemets"'));
      expect(doc, contains(r'{"title": "Courbe \"test\"<br/>", "functions": [{"expression": "C_0 e^{-\\lambda x}"}]}'));
      expect(doc, contains(r'Fin avec \vec{u}.'));

      const inlineCode = r'Comparer `subject_id` et `x^2` avec \mathbb{R}.';
      final prepared = MathTexSanitizer.prepareMathInText(inlineCode);
      expect(prepared, contains('`subject_id`'));
      expect(prepared, contains('`x^2`'));
      expect(prepared, contains(r'$\mathbb{R}$'));
    });

    test('remplace <br/> par " ; " dans les tableaux GFM et par \\n hors tableaux', () {
      const rawDoc = '| Cas | Détail |\n'
          '|---|---|\n'
          '| A | Ligne 1<br/>Ligne 2<br />Ligne 3 |\n'
          'Paragraphe 1<br/>Paragraphe 2';

      final doc = MathTexSanitizer.sanitizeMarkdownDocument(rawDoc);
      expect(doc, contains('| A | Ligne 1 ; Ligne 2 ; Ligne 3 |'));
      expect(doc, contains('Paragraphe 1\nParagraphe 2'));
    });

    test(r'traduit \ce{...} avec accolades imbriquées et <=> vers TeX standard', () {
      expect(
        MathTexSanitizer.cleanTeX(r'\ce{Fe^{3+}}'),
        r'\text{Fe}^{3+}',
      );
      expect(
        MathTexSanitizer.cleanTeX(r'\ce{^{14}_{6}C}'),
        r'{}^{14}_{6}\text{C}',
      );
      expect(
        MathTexSanitizer.cleanTeX(r'\ce{SO4^{2-}}'),
        r'\text{SO}_4^{2-}',
      );
      expect(
        MathTexSanitizer.cleanTeX(r'\ce{CH3COOH + H2O <=> CH3COO- + H3O+}'),
        r'\text{CH}_3\text{COOH} + \text{H}_2\text{O} \rightleftharpoons \text{CH}_3\text{COO}^- + \text{H}_3\text{O}^+',
      );
    });

    test('normalise align, align*, split, eqnarray, gather et gathered pour flutter_math_fork', () {
      expect(
        MathTexSanitizer.cleanTeX(r'\begin{align} a &= b \\ c &= d \end{align}'),
        r'\begin{aligned} a &= b \\ c &= d \end{aligned}',
      );
      expect(
        MathTexSanitizer.cleanTeX(r'\begin{align*} x &= 1 \end{align*}'),
        r'\begin{aligned} x &= 1 \end{aligned}',
      );
      expect(
        MathTexSanitizer.cleanTeX(r'\begin{split} y &= x^2 \end{split}'),
        r'\begin{aligned} y &= x^2 \end{aligned}',
      );
      expect(
        MathTexSanitizer.cleanTeX(r'\begin{eqnarray} a &=& b \\ c &=& d \end{eqnarray}'),
        r'\begin{array}{rcl} a &=& b \\ c &=& d \end{array}',
      );
      expect(
        MathTexSanitizer.cleanTeX(r'\begin{eqnarray*} a &= b \end{eqnarray*}'),
        r'\begin{aligned} a &= b \end{aligned}',
      );
      expect(
        MathTexSanitizer.cleanTeX(r'\begin{gather} a = 1 \\ b = 2 \end{gather}'),
        r'\begin{array}{c} a = 1 \\ b = 2 \end{array}',
      );
      expect(
        MathTexSanitizer.cleanTeX(r'\begin{gathered} u_n \end{gathered}'),
        r'\begin{array}{c} u_n \end{array}',
      );
    });

    test(r'préserve \\[10pt] et les sauts de ligne \\ dans les matrices', () {
      const mat = r'\begin{cases} x + y = 1 \\[10pt] \cos(x) = 0 \end{cases}';
      expect(MathTexSanitizer.normalizeDelimiters(mat), mat);
      expect(MathTexSanitizer.cleanTeX(mat), mat);

      expect(
        MathTexSanitizer.normalizeDelimiters(r'\[x^2 + 1\] et \(y = 2\)'),
        r'$$x^2 + 1$$ et $y = 2$',
      );
    });

    test(r'applique la garde monétaire ($67 ... $x$) sans casser $2x + 1$, $10^{-3}$, $3$', () {
      const mixedCurrency = r'De $67 en 1953 jusqu’à $x$ en 2024.';
      final matches = MathTexSanitizer.inlineMathPattern
          .allMatches(mixedCurrency)
          .map((m) => m.group(0))
          .toList();
      expect(matches, [r'$x$']);

      const validMath = r'Calculer $2x + 1$, puis $10^{-3}$ et $3$.';
      final validMatches = MathTexSanitizer.inlineMathPattern
          .allMatches(validMath)
          .map((m) => m.group(0))
          .toList();
      expect(validMatches, [r'$2x + 1$', r'$10^{-3}$', r'$3$']);
    });

    test('restaure les séquences de contrôle corrompues et l’idempotence sur tout le corpus', () {
      final restored = MathTexSanitizer.restoreCorruptedControlEscapes(
        '\nexists x, \tbinom{n}{k}, \tfrac{1}{2}, \textstyle \tanh(x), \x08oldsymbol{u}, \x08ot, \x08igcap, \x08igcup, \x0Cbox{A}',
      );
      expect(restored, contains(r'\nexists'));
      expect(restored, contains(r'\tbinom'));
      expect(restored, contains(r'\tfrac'));
      expect(restored, contains(r'\textstyle'));
      expect(restored, contains(r'\tanh'));
      expect(restored, contains(r'\boldsymbol'));
      expect(restored, contains(r'\bot'));
      expect(restored, contains(r'\bigcap'));
      expect(restored, contains(r'\bigcup'));
      expect(restored, contains(r'\fbox'));

      final withPunct = MathTexSanitizer.prepareMathInText(
        r'Voir [\vec{u}] et «\mathbb{R}».',
      );
      expect(withPunct, contains(r'[$\vec{u}$]'));
      expect(withPunct, contains(r'«$\mathbb{R}$»'));

      const complexDoc = r'## Cours\nSoit $67 et $2x+1$ avec \ce{Fe^{3+}}.\n'
          '| A | B |\n|---|---|\n| 1 | x<br/>y |\n'
          '```mathgraph\n{"title":"a \\neq b"}\n```';
      final once = MathTexSanitizer.sanitizeMarkdownDocument(complexDoc);
      expect(MathTexSanitizer.sanitizeMarkdownDocument(once), once);

      final prepOnce = MathTexSanitizer.prepareMathInText(r'Soit \vec{u} \in \mathbb{R}');
      expect(MathTexSanitizer.prepareMathInText(prepOnce), prepOnce);

      for (final q in officialCurriculumQuestions) {
        final pOnce = MathTexSanitizer.prepareMathInText(q.prompt);
        expect(MathTexSanitizer.prepareMathInText(pOnce), pOnce, reason: q.id);
        final eOnce = MathTexSanitizer.prepareMathInText(q.explanation);
        expect(MathTexSanitizer.prepareMathInText(eOnce), eOnce, reason: q.id);
      }
    });

    test('encapsule les séquences vectorielles serrées, équations Unicode et coordonnées des cours Supabase', () {
      const vecLine =
          r'**Coordonnées** : M(x,y,z) tel que \overrightarrow{OM} = x\vec{i}+y\vec{j}+z\vec{k}';
      final vecPrepared = MathTexSanitizer.prepareMathInText(vecLine);
      expect(vecPrepared, contains(r'$\overrightarrow{OM} = x\vec{i}+y\vec{j}+z\vec{k}$'));
      expect(MathTexSanitizer.prepareMathInText(vecPrepared), vecPrepared);

      const tightDotLine = r'\vec{u}_D·\vec{n}' '\'' r'=2-3+2=1≠0';
      final tightPrepared = MathTexSanitizer.prepareMathInText(tightDotLine);
      expect(tightPrepared, startsWith(r'$'));
      expect(tightPrepared, isNot(contains(r'$\vec{u}$_D')));
      expect(MathTexSanitizer.prepareMathInText(tightPrepared), tightPrepared);

      final relParens = MathTexSanitizer.prepareMathInText(r'(\approx 60\%) et (\geq 3)');
      expect(relParens, contains(r'($\approx 60\%$)'));
      expect(relParens, contains(r'($\geq 3$)'));

      final pointLine = MathTexSanitizer.prepareMathInText(
        "L'équation de la tangente à la conique en un point M₀(x₀,y₀) s'obtient par «dédoublement» :",
      );
      expect(pointLine, contains(r'$M₀(x₀,y₀)$'));
      expect(MathTexSanitizer.prepareMathInText(pointLine), pointLine);

      final ellipseLine = MathTexSanitizer.prepareMathInText(
        'Ellipse x²/a²+y²/b²=1 : xx₀/a²+yy₀/b²=1',
      );
      expect(ellipseLine, contains(r'Ellipse $\frac{x²}{a²}+\frac{y²}{b²}=1$'));
      expect(ellipseLine, contains(r'$\frac{xx₀}{a²}+\frac{yy₀}{b²}=1$'));
      expect(MathTexSanitizer.prepareMathInText(ellipseLine), ellipseLine);

      final parabolaLine = MathTexSanitizer.prepareMathInText(
        'Parabole y²=2px : yy₀=p(x+x₀)',
      );
      expect(parabolaLine, contains(r'Parabole $y²=2px$ : $yy₀=p(x+x₀)$'));
      expect(MathTexSanitizer.prepareMathInText(parabolaLine), parabolaLine);

      // Garde-fous : prose, unités, chimie et devises inchangées
      const prose = "Densité = Nombre d'habitants / Superficie (en km²) et 97 000 km²";
      expect(MathTexSanitizer.prepareMathInText(prose), prose);
      const chem = 'Eau (H₂O), méthane (CH₄) et sel Na⁺ + Cl⁻';
      expect(MathTexSanitizer.prepareMathInText(chem), chem);
    });

    test(r'décode \\n doublement échappés sans créer $\n$ et extrait les points clés du cours', () {
      const doubleEscapedLesson =
          r"## 1. Définition d'un système linéaire\n\n"
          r'Un système linéaire dans \mathbb{R} \times \mathbb{R} est de la forme :\n'
          r'$$\begin{cases} a_1 x + b_1 y = c_1 \\ a_2 x + b_2 y = c_2 \end{cases}$$\n'
          r'où $a_1, b_1, c_1, a_2, b_2, c_2$ sont des réels.\\n\\n'
          r'## 2. Méthodes de résolution algébrique\\n\\n'
          r'**Méthode de substitution** :\\n'
          r"1. Exprimer une inconnue en fonction de l'autre.\\n"
          r'2. Remplacer cette expression.\\n'
          r'Pour $x = 1$,\\ on a $y = 2$.';

      final sanitized = MathTexSanitizer.sanitizeMarkdownDocument(doubleEscapedLesson);
      expect(sanitized, isNot(contains(r'\n')));
      expect(sanitized, isNot(contains(r'\\n')));
      expect(sanitized, contains(r'a_1 x + b_1 y = c_1 \\ a_2 x + b_2 y = c_2'));
      expect(sanitized, contains('Pour \$x = 1\$, on a \$y = 2\$.'));
      expect(MathTexSanitizer.sanitizeMarkdownDocument(sanitized), sanitized);

      expect(MathTexSanitizer.prepareMathInText(r'Titre\n'), isNot(contains(r'$\n$')));

      final summary = CourseSummary.fromJson({
        'slug': 'systemes-lineaires',
        'title': 'Systèmes linéaires',
        'summary': 'Résumé court du chapitre.',
        'lesson': doubleEscapedLesson,
      });
      expect(summary.lesson, isNot(contains(r'\n')));
      expect(summary.keyPoints, isNotEmpty);
      expect(summary.keyPoints.first, contains("Exprimer une inconnue"));
    });

    test('enveloppe les ensembles Unicode isolés (ℝ x ℝ, ℝ², ℝ*) en LaTeX de manière idempotente', () {
      final prepared = MathTexSanitizer.prepareMathInText('Systèmes linéaires dans ℝ x ℝ et ℝ²');
      expect(prepared, contains(r'$ℝ × ℝ$'));
      expect(prepared, contains(r'$ℝ²$'));
      expect(MathTexSanitizer.prepareMathInText(prepared), prepared);
      expect(normalizeUnicodeMathInTeX('ℝ × ℝ'), r'\mathbb{R} \times  \mathbb{R}');
    });
  });

  group('MathUnicodeNormalizer', () {
    test('normalise indices, exposants, radicaux, grecques et opérateurs scientifiques', () {
      expect(normalizeUnicodeMathInTeX('uₙ₊₁ = xᵢ² + a⁽ⁿ⁾'), r'u_{n+1} = x_{i}^{2} + a^{(n)}');
      expect(normalizeUnicodeMathInTeX('√(x+1) + √2'), r'\sqrt{x+1} + \sqrt{2}');
      expect(normalizeUnicodeMathInTeX('∑ δᵢ = ∫ ∂f/∂x'), r'\sum  \delta _{i} = \int  \partial f/\partial x');
      expect(normalizeUnicodeMathInTeX('Γ Λ Π Σ ∏ ∇ ¬ ∧ ∨ ⊕ ⊗ ≡ ≢ ∝ ≪ ≫ ⊆ ⊇ ∖ ↦ ↔ ⟶ ⟹ ⟺ ℓ ℏ ″'),
          contains(r'\Gamma '));
      expect(normalizeUnicodeMathInTeX('⟹ ⟺ ℓ ℏ ″'), r"\Longrightarrow  \Longleftrightarrow  \ell  \hbar  ''");
    });
  });

  group('MathExpressionEvaluator', () {
    test('évalue accolades LaTeX, fonctions TeX, n de suite et division par zéro', () {
      expect(MathExpressionEvaluator.evaluate('e^{-x}', 0), closeTo(1.0, 1e-9));
      expect(MathExpressionEvaluator.evaluate('e^{-x}', 1), closeTo(math.exp(-1), 1e-9));
      expect(MathExpressionEvaluator.evaluate('x^{2}', -3), closeTo(9.0, 1e-9));
      expect(MathExpressionEvaluator.evaluate(r'\sin(x)', math.pi / 2), closeTo(1.0, 1e-9));
      expect(MathExpressionEvaluator.evaluate(r'\ln(x)', math.e), closeTo(1.0, 1e-9));
      expect(MathExpressionEvaluator.evaluate(r'\frac{1}{x}', 2), closeTo(0.5, 1e-9));

      // Identifiant n ne doit pas casser ln, sin, tan, min, max
      expect(MathExpressionEvaluator.evaluate(r'\ln(n) + \sin(n) + \tan(0)', 1), closeTo(math.sin(1), 1e-9));
      expect(MathExpressionEvaluator.evaluate('min(n, 5) + max(n, 10)', 3), closeTo(13.0, 1e-9));

      // Discontinuités / hors domaine -> null
      expect(MathExpressionEvaluator.evaluate('1/x', 0), isNull);
      expect(MathExpressionEvaluator.evaluate(r'\ln(x)', 0), isNull);
      expect(MathExpressionEvaluator.evaluate(r'\sqrt{x}', -1), isNull);
    });
  });

  group('MathGraphSpec', () {
    test(r'tryDecodeJson préserve \neq et \\lambda sur JSON valide et gère le repli double-échappé', () {
      const validJson = r'{"title": "Domaine $x \\neq 0$", "xRange": [-2, 2], "functions": [{"expression": "C_0 e^{-\\lambda x}"}]}';
      final direct = MathGraphSpec.tryDecodeJson(validJson);
      expect(direct, isNotNull);
      expect(direct!['title'], r'Domaine $x \neq 0$');
      expect((direct['functions'] as List).first['expression'], r'C_0 e^{-\lambda x}');

      const doubleEscaped = r'{\"title\": \"Courbe $x \\neq 1$\",\n\"xRange\": [0, 4]}';
      final fallback = MathGraphSpec.tryDecodeJson(doubleEscaped);
      expect(fallback, isNotNull);
      expect(fallback!['title'], r'Courbe $x \neq 1$');
    });

    test('parse histogram.classes et sequence.values correctement', () {
      final hist = MathGraphSpec.tryParse('''
{
  "type": "histogram",
  "title": "Notes",
  "histogram": {
    "classes": [
      {"min": 0, "max": 10, "value": 4, "color": "#2457D6"},
      {"min": 10, "max": 20, "value": 12, "color": "#7FB045"}
    ]
  }
}
''');
      expect(hist, isNotNull);
      expect(hist!.type, 'histogram');
      expect(hist.histogramClasses.length, 2);
      expect(hist.xRange, (0.0, 20.0));
      expect(hist.yRange.$2, greaterThan(12.0));

      final seq = MathGraphSpec.tryParse('''
{
  "type": "sequence",
  "title": "Suite u_n",
  "startIndex": 1,
  "values": [2, 4, 8, 16]
}
''');
      expect(seq, isNotNull);
      expect(seq!.type, 'sequence');
      expect(seq.points.length, 4);
      expect(seq.points.first.x, 1.0);
      expect(seq.points.first.y, 2.0);
      expect(seq.points.last.x, 4.0);
      expect(seq.points.last.y, 16.0);

      expect(parseGraphHexColor('#ABC', Colors.black), const Color(0xFFAABBCC));
    });
  });
}
