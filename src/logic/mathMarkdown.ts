/**
 * Préparation pure (sans React) du texte académique : Markdown + LaTeX.
 * Porté depuis l'ancien `MathTexSanitizer` Flutter (branche archive/flutter) :
 * garde monétaire, échappements JSON corrompus, environnements, tableaux, Markdown inline.
 */

// ---------------------------------------------------------------------------
// Formules inline `$...$` avec garde monétaire
// ---------------------------------------------------------------------------

/**
 * `$...$` qui n'est pas un montant :
 * - pas de `$` échappé (`\$`) ;
 * - `$67 en ...` (chiffres puis espace/ponctuation/fin) n'ouvre pas de formule ;
 * - `67 $ ...` (chiffre juste avant, espace/ponctuation juste après) n'ouvre pas de formule ;
 * - le `$` fermant n'est pas suivi d'un chiffre.
 */
export const INLINE_MATH_SOURCE = String.raw`(?<!(?:^|[^\\])(?:\\\\)*\\)\$(?!\d+(?:[.,]\d+)*(?:[.,;:!?)\]]|\s+(?![+\-*/=<>≤≥≠±×÷·\\])|$))(?!(?<=\d[  ]?\$)(?:[\s.,;:!?)\]|]|$))(?:[^$\n\\]|\\.)+?\$(?!\d)`;

const DISPLAY_MATH_SOURCE = String.raw`(?<!(?:^|[^\\])(?:\\\\)*\\)\$\$[\s\S]+?\$\$`;
const INLINE_CODE_SOURCE = '`[^`\\n]+`';

/** Code inline, puis `$$...$$`, puis `$...$` : l'ordre protège le `$` dans le code. */
const SEGMENT_SOURCE = `(${INLINE_CODE_SOURCE}|${DISPLAY_MATH_SOURCE}|${INLINE_MATH_SOURCE})`;

export function inlineMathMatches(text: string): string[] {
  return Array.from(text.matchAll(new RegExp(INLINE_MATH_SOURCE, 'g')), (m) => m[0]);
}

export type MathSegment =
  | { kind: 'text'; value: string }
  | { kind: 'code'; value: string }
  | { kind: 'math'; value: string }
  | { kind: 'display'; value: string };

/** Découpe une ligne en texte / code / formule inline / formule display. */
export function splitMathSegments(text: string): MathSegment[] {
  const out: MathSegment[] = [];
  let last = 0;
  for (const m of text.matchAll(new RegExp(SEGMENT_SOURCE, 'g'))) {
    const start = m.index ?? 0;
    if (start > last) out.push({ kind: 'text', value: text.slice(last, start) });
    const token = m[0];
    if (token.startsWith('`')) out.push({ kind: 'code', value: token.slice(1, -1) });
    else if (token.startsWith('$$')) out.push({ kind: 'display', value: token.slice(2, -2).trim() });
    else out.push({ kind: 'math', value: token.slice(1, -1).trim() });
    last = start + token.length;
  }
  if (last < text.length) out.push({ kind: 'text', value: text.slice(last) });
  return out;
}

/** Applique `fn` seulement aux portions hors code et hors formules. */
export function mapOutsideMath(text: string, fn: (plain: string) => string): string {
  let out = '';
  let last = 0;
  for (const m of text.matchAll(new RegExp(SEGMENT_SOURCE, 'g'))) {
    const start = m.index ?? 0;
    out += fn(text.slice(last, start)) + m[0];
    last = start + m[0].length;
  }
  return out + fn(text.slice(last));
}

// ---------------------------------------------------------------------------
// Échappements JSON corrompus (\t, \b, \f, \r, \n avalés par un JSON.parse)
// ---------------------------------------------------------------------------

/** Restaure `\times`, `\frac`, `\beta`, `\rightarrow`, `\neq`... altérés en caractères de contrôle. */
export function restoreCorruptedControlEscapes(raw: string): string {
  if (!raw) return '';
  return raw
    .replace(/\r\n/g, '\n')
    .replace(
      /\\?\t(imes|extstyle|extbf|extit|ext|heta|riangle|ilde|frac|binom|op|herefore|wohead|anh)/g,
      '\\t$1'
    )
    .replace(/\\?\t(an|au)(?![a-zA-Z])/g, '\\t$1')
    .replace(/\\?\to(?=[0-9+\-\s\\{(]|$)/g, '\\to')
    .replace(
      /\\?\x08(egin|eta|inom|igcup|igcap|ig|ar|oxed|ullet|matrix|mod|oldsymbol|ot)(?![a-zA-Z])/g,
      '\\b$1'
    )
    .replace(/\\?\x0C(rac|orall|lat|rown|box)/g, '\\f$1')
    .replace(/\\?\r(ightleftharpoons|ightarrow|ight|ho|angle|ceil|floor)/g, '\\r$1')
    .replace(
      /\\\s*\n\s*(eq|u|abla|otin|atural|eg|i|mid|parallel|cong|exists)(?![a-zA-Z])/g,
      '\\n$1'
    )
    .replace(/(?<=[\s*+/=({h\\]|\\times|\\cdot)\n\s*u(?![a-zA-Z])/g, '\\nu')
    .replace(/\n(eq|otin|abla|leq|geq|parallel|mid|exists)(?![a-zA-Z])/g, '\\n$1');
}

/** Décode `\x27`, `'`, `\x22`, `"` laissés par un double échappement. */
export function decodeHexEscapes(raw: string): string {
  return raw
    .replace(/\\+x27/gi, "'")
    .replace(/\\+u0027/gi, "'")
    .replace(/\\+x22/gi, '"')
    .replace(/\\+u0022/gi, '"');
}

/** `\n` littéraux (JSON échappé) → vrais retours, sans casser `\neq`, `\nu`, `\nabla`... */
export function decodeEscapedNewlines(raw: string): string {
  return raw.replace(
    /\\+(?:r\\+)?n(?!(?:eq|e|otin|u|abla|eg|leq|geq|atural|mid|parallel|i|less|gtr|rightarrow|Rightarrow|leftrightarrow|Leftrightarrow|supseteq|subseteq|ewline|oindent|onumber|ormalsize|ot|sim|cong|exists)(?![a-zA-Z]))/g,
    '\n'
  );
}

// ---------------------------------------------------------------------------
// Délimiteurs et antislashs doublés
// ---------------------------------------------------------------------------

/** `\[...\]` → `$$...$$` et `\(...\)` → `$...$`, sans toucher `\\[10pt]` ni `\\(`. */
export function normalizeDelimiters(input: string): string {
  return input
    .replace(/(?<!\\)((?:\\\\)*)\\\[([\s\S]+?)(?<!\\)((?:\\\\)*)\\\]/g, (_m, a, body, b) => `${a}$$${body}${b}$$`)
    .replace(/(?<!\\)((?:\\\\)*)\\\(([\s\S]+?)(?<!\\)((?:\\\\)*)\\\)/g, (_m, a, body, b) => `${a}$${body}${b}$`);
}

const ROW_SPACING = /^\[\s*-?\d+(?:\.\d+)?\s*(?:pt|em|ex|mm|cm|in|pc|bp|dd|cc|sp)\s*\]/;

/** `\\int` → `\int`, `\\{` → `\{`, en préservant `\\[10pt]` (espacement de ligne). */
export function collapseEscapedBackslashes(input: string): string {
  return input
    .replace(/(?<!\\)\\{3}([a-zA-Z]{2,})/g, '\\\\ \\$1') // `\\\text` = saut de ligne + `\text`
    .replace(/\\{4,}/g, '\\\\') // `\\\\` (saut de ligne doublement échappé) → `\\`
    .replace(/(?<!\\)\\\\([a-zA-Z]{2,})/g, '\\$1') // `\\int` → `\int`
    .replace(/(?<!\\)\\\\([,;!:{}[\]|%&#_])/g, (m, sym: string, offset: number, all: string) => {
      if (sym === '[' && ROW_SPACING.test(all.slice(offset + 2))) return m;
      return `\\${sym}`;
    });
}

// ---------------------------------------------------------------------------
// Environnements LaTeX
// ---------------------------------------------------------------------------

const UNSUPPORTED_ENV = /\\begin\{(align\*?|split|eqnarray\*?|gather\*?|gathered)\}([\s\S]*?)\\end\{\1\}/;

/** align/split/eqnarray/gather → aligned / array, rendus partout (inline compris) par KaTeX. */
export function normalizeEnvironments(tex: string): string {
  let out = tex;
  for (let guard = 0; guard < 20 && UNSUPPORTED_ENV.test(out); guard++) {
    out = out.replace(new RegExp(UNSUPPORTED_ENV.source, 'g'), (_m, env: string, body: string) => {
      if (env.startsWith('gather')) return `\\begin{array}{c}${body}\\end{array}`;
      if (env.startsWith('eqnarray')) {
        return /&[^&\n]*&/.test(body)
          ? `\\begin{array}{rcl}${body}\\end{array}`
          : `\\begin{aligned}${body}\\end{aligned}`;
      }
      return `\\begin{aligned}${body}\\end{aligned}`;
    });
  }
  return out;
}

/** Nettoyage d'une formule avant KaTeX. */
export function cleanTeX(raw: string): string {
  if (!raw) return '';
  return normalizeEnvironments(
    collapseEscapedBackslashes(decodeHexEscapes(restoreCorruptedControlEscapes(raw)))
  ).trim();
}

const ORPHAN_ENV = /\\begin\{([a-zA-Z*]+)\}[\s\S]*?\\end\{\1\}/g;

/** Enveloppe les `\begin{...}...\end{...}` écrits hors `$` : en `$$` sur leur propre ligne. */
export function wrapOrphanEnvironments(text: string): string {
  return mapOutsideMath(text, (plain) =>
    plain.replace(ORPHAN_ENV, (env) => (env.includes('\n') ? `\n$$${env}$$\n` : `$${env}$`))
  );
}

// ---------------------------------------------------------------------------
// Blocs de code ``` protégés
// ---------------------------------------------------------------------------

export type DocSegment = { isCode: boolean; text: string };

/** Sépare les blocs ``` (gardés intacts) du reste du document. */
export function splitFencedSegments(doc: string): DocSegment[] {
  const lines = doc.split('\n');
  const out: DocSegment[] = [];
  let plain: string[] = [];
  let i = 0;
  while (i < lines.length) {
    let close = -1;
    if (lines[i].trim().startsWith('```')) {
      for (let j = i + 1; j < lines.length; j++) {
        if (lines[j].trim().startsWith('```')) {
          close = j;
          break;
        }
      }
    }
    if (close === -1) {
      plain.push(lines[i]);
      i++;
      continue;
    }
    if (plain.length) out.push({ isCode: false, text: plain.join('\n') });
    plain = [];
    out.push({ isCode: true, text: lines.slice(i, close + 1).join('\n') });
    i = close + 1;
  }
  if (plain.length) out.push({ isCode: false, text: plain.join('\n') });
  return out;
}

const HTML_BREAK = /<br\s*\/?>/gi;

/** `<br/>` → retour à la ligne hors tableaux ; gardé dans les cellules (rendu en saut de ligne). */
function replaceHtmlBreaksOutsideTables(text: string): string {
  if (!text.includes('<')) return text;
  return text
    .split('\n')
    .map((line) => (line.trim().startsWith('|') ? line : line.replace(HTML_BREAK, '\n')))
    .join('\n');
}

/**
 * Prépare un document complet (mode bloc) : décode les échappements, normalise
 * délimiteurs et environnements, sans jamais toucher le contenu des blocs ```.
 * Idempotent : `prepareMarkdownDocument(prepareMarkdownDocument(x)) === prepareMarkdownDocument(x)`.
 */
export function prepareMarkdownDocument(raw: string): string {
  if (!raw) return '';
  const withFences = decodeEscapedNewlines(restoreCorruptedControlEscapes(raw));
  return splitFencedSegments(withFences)
    .map((seg) => (seg.isCode ? seg.text : prepareMarkdownText(seg.text)))
    .join('\n');
}

/** Même préparation pour un texte court (mode inline : énoncés, réponses...). */
export function prepareMarkdownText(raw: string): string {
  if (!raw) return '';
  let s = restoreCorruptedControlEscapes(raw);
  s = decodeEscapedNewlines(s);
  s = decodeHexEscapes(s).replace(/\\"/g, '"');
  s = replaceHtmlBreaksOutsideTables(s);
  s = normalizeDelimiters(s);
  s = collapseEscapedBackslashes(s);
  s = wrapOrphanEnvironments(s);
  return s;
}

// ---------------------------------------------------------------------------
// Tableaux GFM
// ---------------------------------------------------------------------------

/** Positions protégées (code et formules) : un `|` à l'intérieur ne sépare pas de colonne. */
function protectedRanges(line: string): Array<[number, number]> {
  return Array.from(line.matchAll(new RegExp(SEGMENT_SOURCE, 'g')), (m) => [
    m.index ?? 0,
    (m.index ?? 0) + m[0].length,
  ]);
}

/** Découpe une ligne de tableau ; tolère l'absence de `|` final, `\|` et `$|x|$`. */
export function splitTableRow(line: string): string[] {
  const t = line.trim();
  const ranges = protectedRanges(t);
  const cells: string[] = [];
  let current = '';
  let r = 0;
  for (let i = 0; i < t.length; i++) {
    while (r < ranges.length && ranges[r][1] <= i) r++;
    const inside = r < ranges.length && ranges[r][0] <= i && i < ranges[r][1];
    const ch = t[i];
    if (!inside && ch === '\\' && t[i + 1] === '|') {
      current += '|';
      i++;
      continue;
    }
    if (!inside && ch === '|') {
      cells.push(current);
      current = '';
      continue;
    }
    current += ch;
  }
  cells.push(current);
  if (t.startsWith('|')) cells.shift();
  if (cells.length > 1 && cells[cells.length - 1].trim() === '') cells.pop();
  return cells.map((c) => c.trim());
}

export function isTableLine(line: string): boolean {
  const t = line.trim();
  if (!t.startsWith('|') || t.length < 2) return false;
  return splitTableRow(t).length >= 1 && /\|/.test(t.slice(1));
}

export function isTableSeparator(line: string): boolean {
  const cells = splitTableRow(line);
  return cells.length > 0 && cells.every((c) => /^:?-{2,}:?$/.test(c.replace(/\s+/g, '')));
}

/** Sépare une cellule sur ses `<br/>`. */
export function splitCellLines(cell: string): string[] {
  return cell.split(HTML_BREAK).map((l) => l.trim());
}

// ---------------------------------------------------------------------------
// Markdown inline : gras, italique, liens + formules et code protégés
// ---------------------------------------------------------------------------

export type InlineNode =
  | { kind: 'text'; value: string }
  | { kind: 'code'; value: string }
  | { kind: 'math'; value: string }
  | { kind: 'display'; value: string }
  | { kind: 'strong' | 'em' | 'strongEm'; children: InlineNode[] }
  | { kind: 'link'; href: string; children: InlineNode[] };

const PLACEHOLDER = /(\d+)/g;

const STYLE_RE =
  /(\*\*\*(?=\S)[\s\S]+?(?<=\S)\*\*\*|\*\*(?=\S)[\s\S]+?(?<=\S)\*\*|(?<![\w*])\*(?=[^\s*])[^*\n]+?(?<=\S)\*(?![\w*])|\[[^\]\n]+\]\((?:https?:\/\/|\/)[^)\s]+\))/g;

/** Liens autorisés : http(s) et chemins internes uniquement (pas de `javascript:`). */
export function isSafeHref(href: string): boolean {
  return /^(?:https?:\/\/|\/(?!\/))/i.test(href);
}

/**
 * Analyse une ligne en arbre de nœuds inline. Les formules et le code sont extraits
 * d'abord (placeholders), donc un `*` ou un `|` dans `$...$` ne casse rien, et
 * `**Soit $x$**` reste en gras avec sa formule.
 */
export function parseInline(
  segment: string,
  preprocessText: (plain: string) => string = (s) => s
): InlineNode[] {
  const atoms: MathSegment[] = [];
  // Le prétraitement (formules Unicode → LaTeX) ne touche jamais le code inline.
  const preprocessed = segment
    .split(/(`[^`\n]+`)/g)
    .map((part) => (part.startsWith('`') && part.endsWith('`') && part.length > 2 ? part : preprocessText(part)))
    .join('');
  const masked = splitMathSegments(preprocessed)
    .map((seg) => {
      if (seg.kind === 'text') return seg.value;
      atoms.push(seg);
      return `${atoms.length - 1}`;
    })
    .join('');
  return parseStyled(masked, atoms);
}

function parseStyled(masked: string, atoms: MathSegment[]): InlineNode[] {
  const nodes: InlineNode[] = [];
  let last = 0;
  for (const m of masked.matchAll(STYLE_RE)) {
    const start = m.index ?? 0;
    if (start > last) nodes.push(...expandAtoms(masked.slice(last, start), atoms));
    const tok = m[0];
    if (tok.startsWith('***')) {
      nodes.push({ kind: 'strongEm', children: parseStyled(tok.slice(3, -3), atoms) });
    } else if (tok.startsWith('**')) {
      nodes.push({ kind: 'strong', children: parseStyled(tok.slice(2, -2), atoms) });
    } else if (tok.startsWith('*')) {
      nodes.push({ kind: 'em', children: parseStyled(tok.slice(1, -1), atoms) });
    } else {
      const link = tok.match(/^\[([^\]]+)\]\(([^)\s]+)\)$/)!;
      if (isSafeHref(link[2])) {
        nodes.push({ kind: 'link', href: link[2], children: parseStyled(link[1], atoms) });
      } else {
        nodes.push(...expandAtoms(tok, atoms));
      }
    }
    last = start + tok.length;
  }
  if (last < masked.length) nodes.push(...expandAtoms(masked.slice(last), atoms));
  return nodes;
}

function expandAtoms(text: string, atoms: MathSegment[]): InlineNode[] {
  const nodes: InlineNode[] = [];
  let last = 0;
  for (const m of text.matchAll(PLACEHOLDER)) {
    const start = m.index ?? 0;
    if (start > last) nodes.push({ kind: 'text', value: unescapeDollar(text.slice(last, start)) });
    nodes.push(atoms[Number(m[1])] as InlineNode);
    last = start + m[0].length;
  }
  if (last < text.length) nodes.push({ kind: 'text', value: unescapeDollar(text.slice(last)) });
  return nodes;
}

function unescapeDollar(text: string): string {
  return text.replace(/\\\$/g, '$');
}

// ---------------------------------------------------------------------------
// Titres et séparateurs
// ---------------------------------------------------------------------------

export function matchHeading(line: string): { level: number; text: string } | null {
  const m = line.trim().match(/^(#{1,6})\s+(.+?)\s*#*\s*$/);
  return m ? { level: m[1].length, text: m[2] } : null;
}

export function isHorizontalRule(line: string): boolean {
  return /^(?:-\s*){3,}$|^(?:\*\s*){3,}$|^(?:_\s*){3,}$/.test(line.trim());
}
