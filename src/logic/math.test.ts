/**
 * Non-régression de l'affichage maths : corpus repris de l'ancienne app Flutter
 * (test/unit/math_sanitizer_and_graph_test.dart, branche archive/flutter)
 * + les manques relevés lors de la migration vers la version web.
 */
import test from 'node:test';
import assert from 'node:assert/strict';
import katex from 'katex';
import 'katex/contrib/mhchem';
import {
  cleanTeX,
  inlineMathMatches,
  isHorizontalRule,
  isTableLine,
  isTableSeparator,
  matchHeading,
  normalizeDelimiters,
  normalizeEnvironments,
  parseInline,
  prepareMarkdownDocument,
  prepareMarkdownText,
  restoreCorruptedControlEscapes,
  splitCellLines,
  splitMathSegments,
  splitTableRow,
  type InlineNode,
} from './mathMarkdown';
import { evaluateExpression } from './mathEvaluator';
import { parseMathGraphJson } from './mathGraphSpec';
import { edgeLabel, graphRoots, linearChain, parseMermaidGraph } from './mermaidGraph';

const close = (actual: number | null, expected: number, eps = 1e-9) => {
  assert.notEqual(actual, null);
  assert.ok(Math.abs((actual as number) - expected) < eps, `${actual} ≠ ${expected}`);
};

/** KaTeX rend sans erreur (pas de `katex-error` dans le HTML). */
const rendersCleanly = (tex: string, displayMode = false) => {
  const html = katex.renderToString(tex, { throwOnError: false, displayMode });
  assert.ok(!html.includes('katex-error'), `KaTeX refuse : ${tex}`);
};

// ---------------------------------------------------------------------------
// Garde monétaire
// ---------------------------------------------------------------------------

test('garde monétaire : $67 ... $x$ ne capture que $x$', () => {
  assert.deepEqual(inlineMathMatches('De $67 en 1953 jusqu’à $x$ en 2024.'), ['$x$']);
});

test('garde monétaire : formules courtes et nombres restent des formules', () => {
  assert.deepEqual(inlineMathMatches('Calculer $2x + 1$, puis $10^{-3}$ et $3$.'), [
    '$2x + 1$',
    '$10^{-3}$',
    '$3$',
  ]);
});

test('garde monétaire : montants « 67 $ » et \\$ échappé ne deviennent pas des formules', () => {
  assert.deepEqual(inlineMathMatches('Le livre coûte 67 $ et le stylo 12 $.'), []);
  assert.deepEqual(inlineMathMatches('Prix : \\$5 puis $x^2$'), ['$x^2$']);
  assert.deepEqual(inlineMathMatches('Soit 2 $y$ unités'), ['$y$']);
});

test('le $ dans du code inline ne déclenche pas de formule', () => {
  const segs = splitMathSegments('Tapez `echo $HOME` puis lisez $x$.');
  assert.deepEqual(
    segs.map((s) => s.kind),
    ['text', 'code', 'text', 'math', 'text']
  );
  assert.equal(segs[1].value, 'echo $HOME');
});

// ---------------------------------------------------------------------------
// Échappements, délimiteurs, environnements
// ---------------------------------------------------------------------------

test('restaure les séquences de contrôle corrompues par un JSON.parse', () => {
  const restored = restoreCorruptedControlEscapes(
    '\nexists x, \tbinom{n}{k}, \tfrac{1}{2}, \textstyle \tanh(x), \x08oldsymbol{u}, \x08ot, \x08igcap, \x08igcup, \x0Cbox{A}, \x0Crac{1}{2}, \rightarrow, \times'
  );
  for (const cmd of [
    '\\nexists', '\\tbinom', '\\tfrac', '\\textstyle', '\\tanh', '\\boldsymbol', '\\bot',
    '\\bigcap', '\\bigcup', '\\fbox', '\\frac', '\\rightarrow', '\\times',
  ]) {
    assert.ok(restored.includes(cmd), `manque ${cmd}`);
  }
});

test('\\[..\\] et \\(..\\) deviennent $$ et $, sans toucher \\\\[10pt]', () => {
  assert.equal(normalizeDelimiters('\\[x^2 + 1\\] et \\(y = 2\\)'), '$$x^2 + 1$$ et $y = 2$');
  const mat = '\\begin{cases} x + y = 1 \\\\[10pt] \\cos(x) = 0 \\end{cases}';
  assert.equal(normalizeDelimiters(mat), mat);
  assert.equal(cleanTeX(mat), mat);
});

test('normalise align, align*, split, eqnarray, gather, gathered', () => {
  const cases: Array<[string, string]> = [
    ['\\begin{align} a &= b \\\\ c &= d \\end{align}', '\\begin{aligned} a &= b \\\\ c &= d \\end{aligned}'],
    ['\\begin{align*} x &= 1 \\end{align*}', '\\begin{aligned} x &= 1 \\end{aligned}'],
    ['\\begin{split} y &= x^2 \\end{split}', '\\begin{aligned} y &= x^2 \\end{aligned}'],
    ['\\begin{eqnarray} a &=& b \\\\ c &=& d \\end{eqnarray}', '\\begin{array}{rcl} a &=& b \\\\ c &=& d \\end{array}'],
    ['\\begin{eqnarray*} a &= b \\end{eqnarray*}', '\\begin{aligned} a &= b \\end{aligned}'],
    ['\\begin{gather} a = 1 \\\\ b = 2 \\end{gather}', '\\begin{array}{c} a = 1 \\\\ b = 2 \\end{array}'],
    ['\\begin{gathered} u_n \\end{gathered}', '\\begin{array}{c} u_n \\end{array}'],
  ];
  for (const [input, expected] of cases) {
    assert.equal(normalizeEnvironments(input), expected);
    rendersCleanly(expected); // rendu inline aussi
  }
});

test('un environnement écrit hors $ est enveloppé (inline sur une ligne, $$ sinon)', () => {
  assert.equal(
    prepareMarkdownText('Le système \\begin{cases} x=1 \\\\ y=2 \\end{cases} est résolu.'),
    'Le système $\\begin{cases} x=1 \\\\ y=2 \\end{cases}$ est résolu.'
  );
  const multi = prepareMarkdownText('On a :\n\\begin{align}\na &= b\n\\end{align}\nFin.');
  assert.ok(multi.includes('\n$$\\begin{align}\na &= b\n\\end{align}$$\n'));
  // déjà dans $$ : inchangé
  const inside = '$$\\begin{align} a &= b \\end{align}$$';
  assert.equal(prepareMarkdownText(inside), inside);
});

test('\\\\int doublement échappé → \\int, saut de ligne \\\\ préservé', () => {
  assert.equal(prepareMarkdownText('$\\\\int_0^1 f$'), '$\\int_0^1 f$');
  assert.equal(cleanTeX('a \\\\ b'), 'a \\\\ b');
  assert.equal(cleanTeX('a \\\\\\text{b}'), 'a \\\\ \\text{b}');
});

test('chimie : \\ce et \\pu rendus par KaTeX (mhchem)', () => {
  rendersCleanly('\\ce{CH3COOH + H2O <=> CH3COO- + H3O+}');
  rendersCleanly('\\ce{Fe^{3+}}');
  rendersCleanly('\\ce{^{14}_{6}C}');
  rendersCleanly('\\ce{SO4^{2-}}');
  rendersCleanly('\\pu{3.2 mol.L-1}');
});

// ---------------------------------------------------------------------------
// Document complet : fences protégés, \n échappés, idempotence
// ---------------------------------------------------------------------------

test('protège les blocs ```mathgraph : JSON intact, \\\\lambda conservé', () => {
  const doc =
    'Texte avec `subject_id` et \\"guillemets\\".\\n```mathgraph\\n' +
    '{"title": "Courbe", "functions": [{"expression": "C_0 e^{-\\\\lambda x}"}]}\\n```\\nFin avec \\\\vec{u}.';
  const out = prepareMarkdownDocument(doc);
  assert.ok(out.includes('{"title": "Courbe", "functions": [{"expression": "C_0 e^{-\\\\lambda x}"}]}'));
  assert.ok(out.includes('"guillemets"'));
  assert.ok(out.includes('Fin avec \\vec{u}.'));
  assert.ok(out.includes('`subject_id`'));
});

test('décode \\n et \\\\n échappés sans casser \\neq ni les matrices', () => {
  const lesson =
    "## 1. Définition\\n\\nUn système $\\begin{cases} a_1 x = c_1 \\\\ a_2 x = c_2 \\end{cases}$ avec $a \\neq 0$.\\\\n\\\\n## 2. Méthodes";
  const out = prepareMarkdownDocument(lesson);
  assert.ok(!out.includes('\\n#'));
  assert.ok(out.includes('a_1 x = c_1 \\\\ a_2 x = c_2'));
  assert.ok(out.includes('$a \\neq 0$'));
  assert.ok(out.includes('\n## 2. Méthodes'));
});

test('<br/> : saut de ligne hors tableau, gardé (puis découpé) dans une cellule', () => {
  const doc = prepareMarkdownDocument('| Cas | Détail |\n|---|---|\n| A | L1<br/>L2<br />L3 |\nP1<br/>P2');
  assert.ok(doc.includes('P1\nP2'));
  const row = doc.split('\n')[2];
  assert.deepEqual(splitCellLines(splitTableRow(row)[1]), ['L1', 'L2', 'L3']);
});

test('idempotence : préparer deux fois = préparer une fois', () => {
  const corpus = [
    '## Cours\\nSoit $67 et $2x+1$ avec $\\ce{Fe^{3+}}$.\n| A | B |\n|---|---|\n| 1 | x<br/>y |\n```mathgraph\n{"title":"a \\\\neq b"}\n```',
    'Soit \\[x^2\\] et \\(y\\) puis \\begin{cases} a \\\\ b \\end{cases}.',
    'Montant : 12 $ et `code $x`',
  ];
  for (const doc of corpus) {
    const once = prepareMarkdownDocument(doc);
    assert.equal(prepareMarkdownDocument(once), once);
  }
});

// ---------------------------------------------------------------------------
// Tableaux
// ---------------------------------------------------------------------------

test('tableau : $|x|$ et \\| ne coupent pas les colonnes', () => {
  assert.deepEqual(splitTableRow('| $|x|$ | valeur absolue |'), ['$|x|$', 'valeur absolue']);
  assert.deepEqual(splitTableRow('| a \\| b | c |'), ['a | b', 'c']);
  assert.deepEqual(splitTableRow('| $\\|u\\|$ | norme |'), ['$\\|u\\|$', 'norme']);
});

test('tableau : ligne sans | final, montants en $, cellule vide', () => {
  assert.deepEqual(splitTableRow('| x | f(x)'), ['x', 'f(x)']);
  assert.deepEqual(splitTableRow('| 67 $ | 12 $ |'), ['67 $', '12 $']);
  assert.deepEqual(splitTableRow('| a |  | c |'), ['a', '', 'c']);
  assert.ok(isTableLine('| x | f(x)'));
  assert.ok(!isTableLine('|x'));
  assert.ok(isTableSeparator('|---|:---:|'));
  assert.ok(isTableSeparator('| --- | ---: |'));
  assert.ok(!isTableSeparator('| a | b |'));
});

// ---------------------------------------------------------------------------
// Markdown inline et bloc
// ---------------------------------------------------------------------------

const kinds = (nodes: InlineNode[]): string[] =>
  nodes.map((n) => ('children' in n ? `${n.kind}(${kinds(n.children).join(',')})` : n.kind));

test('gras / italique / gras-italique contenant des formules', () => {
  assert.deepEqual(kinds(parseInline('**Soit $x$ réel**')), ['strong(text,math,text)']);
  assert.deepEqual(kinds(parseInline('***Important*** et *ici*')), ['strongEm(text)', 'text', 'em(text)']);
});

test('un * dans une formule ou une multiplication ne devient pas de l’italique', () => {
  assert.deepEqual(kinds(parseInline('On a $a*b*c$ ici')), ['text', 'math', 'text']);
  assert.deepEqual(kinds(parseInline('3 * 4 * 5 = 60')), ['text']);
});

test('liens : http(s) et internes acceptés, javascript: refusé', () => {
  const nodes = parseInline('Voir [le cours](https://exemple.org/a) et [ici](/courses/x)');
  const links = nodes.filter((n) => n.kind === 'link') as Array<Extract<InlineNode, { kind: 'link' }>>;
  assert.deepEqual(links.map((l) => l.href), ['https://exemple.org/a', '/courses/x']);
  const bad = parseInline('[piège](javascript:alert(1))');
  assert.ok(!bad.some((n) => n.kind === 'link'));
});

test('le prétraitement ne touche pas le code inline', () => {
  const nodes = parseInline('Comparer `x^2` et x²', (plain) => plain.replace(/x²/g, '$x^2$'));
  assert.deepEqual(kinds(nodes), ['text', 'code', 'text', 'math']);
  assert.deepEqual(nodes[1], { kind: 'code', value: 'x^2' });
});

test('titres H1 à H6 et séparateurs', () => {
  assert.deepEqual(matchHeading('#### Remarque'), { level: 4, text: 'Remarque' });
  assert.deepEqual(matchHeading('###### Note ##'), { level: 6, text: 'Note' });
  assert.equal(matchHeading('#hashtag'), null);
  assert.ok(isHorizontalRule('---'));
  assert.ok(isHorizontalRule('* * *'));
  assert.ok(!isHorizontalRule('- item'));
});

// ---------------------------------------------------------------------------
// Évaluateur mathgraph
// ---------------------------------------------------------------------------

test('évaluateur : accolades LaTeX, fonctions TeX, n de suite', () => {
  close(evaluateExpression('e^{-x}', 0), 1);
  close(evaluateExpression('e^{-x}', 1), Math.exp(-1));
  close(evaluateExpression('x^{2}', -3), 9);
  close(evaluateExpression('\\sin(x)', Math.PI / 2), 1);
  close(evaluateExpression('\\ln(x)', Math.E), 1);
  close(evaluateExpression('\\frac{1}{x}', 2), 0.5);
  close(evaluateExpression('\\ln(n) + \\sin(n) + \\tan(0)', 1), Math.sin(1));
  close(evaluateExpression('min(n, 5) + max(n, 10)', 3), 13);
});

test('évaluateur : signes, exposants, multiplication implicite, Unicode', () => {
  close(evaluateExpression('-x^2', 3), -9);
  close(evaluateExpression('x^-2', 2), 0.25);
  close(evaluateExpression('2x+1', 3), 7);
  close(evaluateExpression('3(x+1)(x-1)', 2), 9);
  close(evaluateExpression('x²', 4), 16);
  close(evaluateExpression('x⁻¹', 4), 0.25);
  close(evaluateExpression('√(x+1)', 3), 2);
  close(evaluateExpression('|x|', -3), 3);
  close(evaluateExpression('Math.sin(x) + x**2', 0), 0);
  close(evaluateExpression('log(x)', 100), 2);
  close(evaluateExpression('2e^x', 0), 2);
  close(evaluateExpression('f(x) = 0.5x - 1', 4), 1);
  close(evaluateExpression('\\sqrt{x}', 9), 3);
  close(evaluateExpression('\\tan(x)', Math.PI / 4), 1, 1e-9);
});

test('évaluateur : hors domaine et syntaxe invalide → null (jamais d’exécution de code)', () => {
  assert.equal(evaluateExpression('1/x', 0), null);
  assert.equal(evaluateExpression('\\ln(x)', 0), null);
  assert.equal(evaluateExpression('\\sqrt{x}', -1), null);
  assert.equal(evaluateExpression('(x+1', 1), null);
  assert.equal(evaluateExpression('alert(1)', 1), null);
  assert.equal(evaluateExpression('constructor.constructor("return 1")()', 1), null);
});

// ---------------------------------------------------------------------------
// Spécification mathgraph
// ---------------------------------------------------------------------------

test('mathgraph : JSON valide lu tel quel (\\\\neq, \\" préservés), repli double-échappé', () => {
  const direct = parseMathGraphJson(
    '{"title": "Domaine $x \\\\neq 0$ \\"ok\\"", "xRange": [-2, 2], "functions": [{"expression": "C_0 e^{-\\\\lambda x}"}]}'
  );
  assert.equal(direct?.title, 'Domaine $x \\neq 0$ "ok"');
  assert.equal(direct?.functions?.[0].expression, 'C_0 e^{-\\lambda x}');
  const fallback = parseMathGraphJson('{\\"title\\": \\"Courbe\\", \\"xRange\\": [0, 4]}');
  assert.equal(fallback?.title, 'Courbe');
});

test('mathgraph : histogramme par classes → barres', () => {
  const hist = parseMathGraphJson(
    '{"type":"histogram","title":"Notes","histogram":{"classes":[{"min":0,"max":10,"value":4},{"min":10,"max":20,"value":12,"color":"#7FB045"}]}}'
  );
  assert.deepEqual(hist?.bars, [
    { label: '[0 ; 10[', value: 4, color: undefined },
    { label: '[10 ; 20[', value: 12, color: '#7FB045' },
  ]);
});

test('mathgraph : suite donnée par values + startIndex → points et bornes', () => {
  const seq = parseMathGraphJson('{"type":"sequence","title":"u_n","startIndex":1,"values":[2,4,8,16]}');
  assert.deepEqual(seq?.points?.map((p) => [p.x, p.y]), [[1, 2], [2, 4], [3, 8], [4, 16]]);
  assert.deepEqual(seq?.nRange, [1, 4]);
  assert.equal(seq?.yRange?.[0], 0);
  assert.ok((seq?.yRange?.[1] ?? 0) > 16);
});

test('mathgraph : expressions arithmétiques non quotées évaluées sans eval', () => {
  const spec = parseMathGraphJson('{"points":[{"x": (99+130)/6, "y": (2*3)}]}');
  assert.equal(spec?.points?.[0].x, Number(((99 + 130) / 6).toFixed(4)));
  assert.equal(spec?.points?.[0].y, 6);
});

// ---------------------------------------------------------------------------
// Mermaid
// ---------------------------------------------------------------------------

test('mermaid : toutes les flèches, libellés d’arêtes et guillemets', () => {
  const g = parseMermaidGraph(
    [
      'graph TD',
      'A["Fonction $f$"] -->|dérivable| B(Dérivée)',
      'A -.-> C{Signe ?}',
      'C == positif ==> D[Croissante]',
      'C -- négatif --> E[Décroissante]',
      'B --- F',
      'classDef red fill:#f00',
    ].join('\n')
  );
  assert.equal(g.nodes.get('A'), 'Fonction $f$');
  assert.equal(g.nodes.get('C'), 'Signe ?');
  assert.equal(edgeLabel(g, 'A', 'B'), 'dérivable');
  assert.equal(edgeLabel(g, 'C', 'D'), 'positif');
  assert.equal(edgeLabel(g, 'C', 'E'), 'négatif');
  assert.deepEqual(g.children.get('A'), ['B', 'C']);
  assert.deepEqual(g.children.get('B'), ['F']);
  assert.equal(g.edges.find((e) => e.to === 'C')?.style, 'dotted');
  assert.equal(g.edges.find((e) => e.to === 'D')?.style, 'thick');
  assert.deepEqual(graphRoots(g), ['A']);
});

test('mermaid : arêtes enchaînées, profondeur ≥ 3 et chaîne linéaire', () => {
  const g = parseMermaidGraph('flowchart LR\n  A[Énoncé] --> B[Hypothèses] --> C[Calcul] -- donc --> D[Conclusion];');
  assert.deepEqual(linearChain(g), ['A', 'B', 'C', 'D']);
  assert.equal(edgeLabel(g, 'C', 'D'), 'donc');
});

test('mermaid : cycles sans boucle infinie, ; dans un libellé', () => {
  const cyc = parseMermaidGraph('graph TD\nA --> B\nB --> C\nC --> A');
  assert.deepEqual(graphRoots(cyc), ['A']);
  assert.deepEqual(linearChain(cyc), ['A', 'B', 'C']);
  const semi = parseMermaidGraph('graph TD; A["x ; y"] --> B; B --> C');
  assert.equal(semi.nodes.get('A'), 'x ; y');
  assert.deepEqual(semi.children.get('B'), ['C']);
});

test('mermaid : arbre ramifié non linéaire', () => {
  const g = parseMermaidGraph('graph TD\nR --> A\nR --> B\nA --> A1\nA --> A2');
  assert.equal(linearChain(g), null);
  assert.deepEqual(g.children.get('R'), ['A', 'B']);
});
