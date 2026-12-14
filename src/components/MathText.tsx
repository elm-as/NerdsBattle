import React from 'react';
import katex from 'katex';
import 'katex/contrib/mhchem'; // \ce{...} et \pu{...} (chimie)
import {
  MathGraphCard,
  MermaidDiagramCard,
  parseMathGraphJson,
} from './MathGraphCard';
import {
  cleanTeX,
  isHorizontalRule,
  isTableLine,
  isTableSeparator,
  matchHeading,
  parseInline,
  prepareMarkdownDocument,
  prepareMarkdownText,
  splitCellLines,
  splitTableRow,
  type InlineNode,
} from '../logic/mathMarkdown';

interface MathTextProps {
  text: string;
  className?: string;
  block?: boolean;
}

const UNICODE_SUPERSCRIPTS: Record<string, string> = {
  'ᵃ': '^a',
  'ᵇ': '^b',
  'ᶜ': '^c',
  'ᵈ': '^d',
  'ᵉ': '^e',
  'ᶠ': '^f',
  'ᵍ': '^g',
  'ʰ': '^h',
  'ⁱ': '^i',
  'ʲ': '^j',
  'ᵏ': '^k',
  'ˡ': '^l',
  'ᵐ': '^m',
  'ᵒ': '^o',
  'ᵖ': '^p',
  'ʳ': '^r',
  'ˢ': '^s',
  'ᵗ': '^t',
  'ᵘ': '^u',
  'ᵛ': '^v',
  'ʷ': '^w',
  'ˣ': '^x',
  'ʸ': '^y',
  'ᶻ': '^z',
  'ᴬ': '^A',
  'ᴮ': '^B',
  'ᴰ': '^D',
  'ᴱ': '^E',
  'ᴳ': '^G',
  'ᴴ': '^H',
  'ᴵ': '^I',
  'ᴶ': '^J',
  'ᴷ': '^K',
  'ᴸ': '^L',
  'ᴹ': '^M',
  'ᴺ': '^N',
  'ᴼ': '^O',
  'ᴾ': '^P',
  'ᴿ': '^R',
  'ᵀ': '^T',
  'ᵁ': '^U',
  'ᵂ': '^W',
  '⁽': '^(',
  '⁾': '^)',
  '⁼': '^=',
  '⁰': '^0',
  '¹': '^1',
  '²': '^2',
  '³': '^3',
  '⁴': '^4',
  '⁵': '^5',
  '⁶': '^6',
  '⁷': '^7',
  '⁸': '^8',
  '⁹': '^9',
  'ⁿ': '^n',
  '⁺': '^+',
  '⁻': '^-',
};

const UNICODE_SUBSCRIPTS: Record<string, string> = {
  'ₕ': '_h',
  'ₖ': '_k',
  'ₗ': '_l',
  'ₛ': '_s',
  'ₜ': '_t',
  'ᵣ': '_r',
  'ᵤ': '_u',
  'ᵥ': '_v',
  'ₔ': '_e',
  '₍': '_(',
  '₎': '_)',
  '₊': '_+',
  '₋': '_-',
  '₌': '_=',
  '₀': '_0',
  '₁': '_1',
  '₂': '_2',
  '₃': '_3',
  '₄': '_4',
  '₅': '_5',
  '₆': '_6',
  '₇': '_7',
  '₈': '_8',
  '₉': '_9',
  'ᵢ': '_i',
  'ⱼ': '_j',
  'ₙ': '_n',
  'ₘ': '_m',
  'ₐ': '_a',
  'ₑ': '_e',
  'ₒ': '_o',
  'ₓ': '_x',
  'ₚ': '_p',
};

const UNICODE_MATH_SYMBOLS: Record<string, string> = {
  '⇒': ' \\Rightarrow ',
  '⇔': ' \\Leftrightarrow ',
  '→': ' \\to ',
  '↦': ' \\mapsto ',
  '≤': ' \\le ',
  '≥': ' \\ge ',
  '≠': ' \\neq ',
  '≈': ' \\approx ',
  '±': '\\pm ',
  '×': ' \\times ',
  '÷': ' \\div ',
  '·': ' \\cdot ',
  '∞': '\\infty ',
  '∑': '\\sum ',
  '∏': '\\prod ',
  '∫': '\\int ',
  '∆': '\\Delta ',
  'Δ': '\\Delta ',
  'α': '\\alpha ',
  'β': '\\beta ',
  'γ': '\\gamma ',
  'δ': '\\delta ',
  'ε': '\\varepsilon ',
  'θ': '\\theta ',
  'λ': '\\lambda ',
  'μ': '\\mu ',
  'π': '\\pi ',
  'ρ': '\\rho ',
  'σ': '\\sigma ',
  'τ': '\\tau ',
  'φ': '\\varphi ',
  'ω': '\\omega ',
  'Ω': '\\Omega ',
  '∈': ' \\in ',
  'Φ': '\\Phi ',
  'ψ': '\\psi ',
  'Ψ': '\\Psi ',
  'Γ': '\\Gamma ',
  'Λ': '\\Lambda ',
  'Σ': '\\Sigma ',
  'Π': '\\Pi ',
  'Θ': '\\Theta ',
  'η': '\\eta ',
  'ζ': '\\zeta ',
  'ξ': '\\xi ',
  'κ': '\\kappa ',
  'ν': '\\nu ',
  'χ': '\\chi ',
  '½': '\\tfrac{1}{2}',
  '¼': '\\tfrac{1}{4}',
  '¾': '\\tfrac{3}{4}',
  '⅓': '\\tfrac{1}{3}',
  '≡': ' \\equiv ',
  '∘': ' \\circ ',
  '≪': ' \\ll ',
  '≫': ' \\gg ',
  '−': '-',
  '∥': ' \\parallel ',
  '⊥': ' \\perp ',
  '∠': '\\angle ',
  '∉': ' \\notin ',
  '⊂': ' \\subset ',
  '⊆': ' \\subseteq ',
  '∪': ' \\cup ',
  '∩': ' \\cap ',
  '∅': '\\emptyset ',
  '∀': '\\forall ',
  '∃': '\\exists ',
  'ℝ': '\\mathbb{R}',
  'ℂ': '\\mathbb{C}',
  'ℕ': '\\mathbb{N}',
  'ℤ': '\\mathbb{Z}',
  'ℚ': '\\mathbb{Q}',
};

/**
 * Converts a plain/Unicode mathematical expression (e.g. "x²/a²+y²/b²=1", "xx₀/a²+yy₀/b²=1",
 * "y²=3(x²-10x+21)=3[(x-5)²-4]", "MAᵢ² = \overrightarrow{MA_i}·\overrightarrow{MA_i}")
 * into clean KaTeX-ready LaTeX syntax without corrupting existing LaTeX macros like \left or \right.
 */
const UNIT_NUM = /^(?:m|km|cm|mm|kg|g|mg|J|kJ|mol|N|W|V|A|C|L|mL|Pa|rad|tr)$/;
const UNIT_DEN = /^(?:s|h|min|mol|L|kg|g|m|km|K|s\^2|m\^2|m\^3|an)$/;

/** « m/s », « km/h », « J/kg » : une unité, pas une fraction. */
function isUnitRatio(num: string, den: string): boolean {
  return UNIT_NUM.test(num) && UNIT_DEN.test(den);
}

const SUP_CHARS = Object.keys(UNICODE_SUPERSCRIPTS).join('');
const SUB_CHARS = Object.keys(UNICODE_SUBSCRIPTS).join('');
const escapeClass = (chars: string) => chars.replace(/[\]\\^-]/g, '\\$&');
const SUP_RUN = new RegExp(`[${escapeClass(SUP_CHARS)}]{2,}`, 'g');
const SUB_RUN = new RegExp(`[${escapeClass(SUB_CHARS)}]{2,}`, 'g');

export function convertPlainMathToLatex(expr: string): string {
  let out = expr.trim();

  // Strip surrounding $ if already present
  if (out.startsWith('$$') && out.endsWith('$$')) {
    out = out.slice(2, -2).trim();
  } else if (out.startsWith('$') && out.endsWith('$')) {
    out = out.slice(1, -1).trim();
  }

  // v_max → v_{max}, u_12 → u_{12} (avant la conversion des indices Unicode)
  out = out.replace(/_([a-zA-Z]{2,}|\d{2,})(?![a-zA-Z0-9])/g, '_{$1}');

  // Suites d'exposants ou d'indices Unicode : un seul groupe (10⁻¹⁴ → 10^{-14}).
  out = out
    .replace(SUP_RUN, (m) => `^{${[...m].map((c) => UNICODE_SUPERSCRIPTS[c].slice(1)).join('')}}`)
    .replace(SUB_RUN, (m) => `_{${[...m].map((c) => UNICODE_SUBSCRIPTS[c].slice(1)).join('')}}`);

  // Replace Unicode superscripts
  for (const [u, latex] of Object.entries(UNICODE_SUPERSCRIPTS)) {
    out = out.split(u).join(latex);
  }

  // Replace Unicode subscripts
  for (const [u, latex] of Object.entries(UNICODE_SUBSCRIPTS)) {
    out = out.split(u).join(latex);
  }

  // Replace Unicode math symbols and Greek letters
  for (const [u, latex] of Object.entries(UNICODE_MATH_SYMBOLS)) {
    out = out.split(u).join(latex);
  }

  // Clean up spaces before subscript/superscript when Greek symbol had trailing space (e.g. "\alpha _i" -> "\alpha_i")
  out = out.replace(/(\\[a-zA-Z]+)\s+([_^])/g, '$1$2');

  // Convert √(...) or √x to \sqrt{...}
  out = out
    .replace(/√\(([^)]+)\)/g, '\\sqrt{$1}')
    .replace(/√\[([^\]]+)\]/g, '\\sqrt{$1}')
    .replace(/√([0-9a-zA-Z_^{}+-]+)/g, '\\sqrt{$1}');

  // Convert algebraic fractions like (x-5)^2/4, x^2/a^2, xx_0/a^2, yy_0/b^2, MF/MH, c/a, p/2, ±a/e
  // 1) Parenthesized numerator: (A)/B -> \frac{A}{B}
  out = out.replace(
    /\(([^()]+)\)(\^[0-9a-zA-Z_]+)?\s*\/\s*(\([^()]+\)(?:\^[0-9a-zA-Z_]+)?|[0-9a-zA-Z_]+(?:\^[0-9a-zA-Z_]+)?)/g,
    (_m, numInner, numExp, den) => {
      const cleanDen =
        den.startsWith('(') && den.endsWith(')') ? den.slice(1, -1) : den;
      const num = numExp ? `(${numInner})${numExp}` : numInner;
      return `\\frac{${num}}{${cleanDen}}`;
    }
  );

  // 2) Simple algebraic numerator/denominator: x^2/a^2, xx_0/a^2, y^2/4, MF/MH, c/a, p/2
  out = out.replace(
    /(?<![\\\w]|\d[.,])(\\[a-zA-Z]+(?![{a-zA-Z])|[0-9a-zA-Z]+(?:_[0-9a-zA-Z]+)?(?:\^[0-9a-zA-Z_]+)?)\s*\/\s*(\\(?!sqrt)[a-zA-Z]+(?![{a-zA-Z])|[0-9a-zA-Z]+(?:_[0-9a-zA-Z]+)?(?:\^[0-9a-zA-Z_]+)?)\b(?![.,]\d)/g,
    (m: string, num: string, den: string) => (isUnitRatio(num, den) ? m : `\\frac{${num}}{${den}}`)
  );

  // Double indice (« n_CO₂ » → n_{CO_2}, « Z_1 » en indice → _{Z_1}).
  for (let k = 0; k < 3; k++) {
    out = out.replace(
      /_(\{[^{}]+\}|[A-Za-z0-9])_(\{[^{}]+\}|[A-Za-z0-9])/g,
      (_m, a: string, b: string) => `_{${a.replace(/^\{|\}$/g, '')}_${b}}`
    );
  }
  out = out
    // sin(x), ln 2 : fonctions en romain
    .replace(/(?<![\\a-zA-Z])(arcsin|arccos|arctan|sin|cos|tan|ln|log|exp|lim|max|min|det)(?=\s*[(\d\\A-Za-z<>=])/g, '\\$1 ')
    .replace(/(?<![\\a-zA-Z])card(?=\s*[(\\A-Z])/g, '\\operatorname{card}')
    // séparateur de milliers
    .replace(/\uE000/g, '\\,')
    // a^(m+n) → a^{m+n}, 10^-11 → 10^{-11}, x^12 → x^{12}
    .replace(/\^\(([^()]+)\)/g, '^{$1}')
    .replace(/\^(-?\d{2,}|-\d|-[a-z])/g, '^{$1}')
    // k ∈ N → k ∈ ℕ (ensembles usuels)
    .replace(/\\(in|notin|subset|subseteq|times)\s*([NZQRC])(?![a-zA-Z])(\^\*|\*)?/g, (_m, op, set, star) => `\\${op} \\mathbb{${set}}${star ? '^*' : ''}`)
    // a | b (divise) entre deux termes, hors \left| ... \right|
    .replace(/(?<![\\a-zA-Z])([0-9a-zA-Z)])\s*\|\s*(?=[0-9a-zA-Z(])/g, (m, a: string, _o, all: string) =>
      (all.match(/\|/g) ?? []).length === 1 ? `${a} \\mid ` : m
    )
    // « 20 m² » : petit espace entre un nombre et son unité
    .replace(/(\d)\s+([a-zA-Z])(?![a-zA-Z])/g, '$1\\,$2')
    // congruence « a ≡ b [n] » : petit espace avant le modulo
    .replace(/\s+(\[[^\]]+\])/g, '\\ $1')
    // deux groupes juxtaposés « (a-b) (n>0) »
    .replace(/\)\s+\(/g, ')\\ \\ (')
    // « 23 = 5 × 4 + 3 (q = 4, r = 3) » : précision entre parenthèses, détachée
    .replace(/([0-9a-zA-Z}])\s+\((?=[^()]*=[^()]*,[^()]*\))/g, '$1\\quad (');
  return out.replace(/\s{2,}/g, ' ').trim();
}

// ---------------------------------------------------------------------------
// Détection des formules écrites sans $ au milieu d'une phrase
// ---------------------------------------------------------------------------

const MATH_FUNCTIONS = /^(?:cos|sin|tan|cot|arcsin|arccos|arctan|cosh|sinh|tanh|ln|log|exp|lim|max|min|sup|inf|det|arg|mod|pgcd|ppcm|sqrt|Re|Im|card|ch|sh|th)$/;
const FRENCH_SHORT = /^(?:si|et|ou|on|le|la|de|du|un|en|au|il|je|tu|ne|se|ce|sa|ma|ta|me|te|à|où|a|y|l|d|n|s|c|qu|ni|es|est|va|vu|eu|lu|bu|nu|os|an|ai|as|oh|ok|no|to|of|in|is|it|at|be|by|do|go|he|if|my|or|so|up|us|we|am|an|par|sur|pour|avec|dans|car|donc|sont|une|les|des|aux|alors|que|qui|soit|tout|tous)$/i;
const OPERATOR_TOKEN = /^(?:=|≡|≤|≥|≠|<|>|≈|⇒|⇔|→|↦|\+|-|−|\*|×|÷|·|∘|∈|∉|⊂|∪|∩|\||±|\/|:=|\\[a-zA-Z]+)$/;
const RELATION = /[=≡≤≥≠<>≈⇒⇔∈∉⊂]|\\(?:le|ge|leq|geq|neq|equiv|in|approx|to|Rightarrow|Leftrightarrow)(?![a-zA-Z])/;
const SCRIPT_CHARS = escapeClass(SUP_CHARS + SUB_CHARS).replace(/[()=+]/g, '');
const STRONG_MATH = new RegExp(`[_^\\\\≡∘∈∉√∑∫∏∞${SCRIPT_CHARS}]|\\d[a-zA-Z]|[a-zA-Z]\\d|[+\\-*/×=<>≤≥≠|]`);
const SCRIPTED_TOKEN = new RegExp(`[∑∏∫]?[0-9a-zA-ZαβγδθλμπσωΔΓ]+(?:[${SCRIPT_CHARS}]+)+`, 'g');
const GREEK = /[αβγδεζηθκλμνξπρστφχψωΓΔΘΛΞΠΣΦΨΩ½¼¾⅓]/;
const SCRIPT_OR_COMMAND = new RegExp(`[_^√${SCRIPT_CHARS}]|\\\\[a-zA-Z]`);

/** Mot (au sens « séparé par des espaces ») qui ressemble à un morceau de formule. */
function mathTokenKind(raw: string): 'op' | 'math' | 'short' | 'prose' {
  const tok = raw.replace(/[,;:!?.]+$/, '').replace(/^['"«“‘]+(?=\S)/, '');
  if (!tok) return 'prose';
  if (/^(?:cos|sin|tan|ln|log|exp|lim|arccos|arcsin|arctan|det)$/.test(tok)) return 'math';
  if (tok.includes('](') || /https?:/.test(tok) || /^-{2,}>?$|->|=>|<-/.test(tok)) return 'prose';
  if (OPERATOR_TOKEN.test(tok)) return 'op';
  if (/n°|°\d/.test(tok)) return 'prose';
  if (/^[A-Z]{1,3}'*$/.test(tok)) return 'short'; // AB, A'B', ABC
  // Mots de 3 lettres minuscules ou plus (hors fonctions et commandes LaTeX) : c'est du texte.
  const letters = tok.replace(/\\[a-zA-Z]+/g, ' ');
  const words = letters.match(/[a-zA-Zàâäéèêëîïôöùûüç]{3,}/g) ?? [];
  if (words.some((w) => !MATH_FUNCTIONS.test(w) && /[a-zàâäéèêëîïôöùûüç]{3,}/.test(w))) return 'prose';
  // Mot capitalisé (« Est », « Un ») ou mots composés (« Sud-Est », « UE-OACPS »).
  if (/(?:^|[^A-Za-z\\_])[A-ZÀ-Ý][a-zà-ÿ]{2,}/.test(letters)) return 'prose';
  if (/^[A-Za-zÀ-ÿ]+(?:-[A-Za-zÀ-ÿ]+)+$/.test(tok) || /^[A-Z]{2,}-\d+$/.test(tok)) return 'prose';
  const bare = tok.replace(/^[([{]+|[)\]}]+$/g, '');
  // « [n] », « (n>0) », « [0,1] » : un groupe entre crochets ou parenthèses.
  if (/^[([].*[)\]]$/.test(tok) && bare) return 'math';
  if (/^[a-zA-Z]'{1,2}$/.test(tok)) return 'math'; // u', f''
  if (FRENCH_SHORT.test(bare)) return /^[a-zA-Z]$/.test(bare) ? 'short' : 'prose';
  if ((/^[A-Za-z]$/.test(bare) || GREEK.test(bare) && bare.length <= 2) || /^\d+(?:[.,]\d+)?(?:°|\\?%)?$/.test(bare)) return 'short';
  if (/^[−-]?∞$/.test(bare)) return 'short';
  if (/^(?:[A-Z][a-z]?|[a-z]{2})$/.test(bare)) return 'short'; // Ke, Ec, ka, mv
  if (STRONG_MATH.test(tok) || /[()[\]]/.test(tok) || GREEK.test(tok)) return 'math';
  return 'prose';
}

/** Une suite de mots retenue est-elle vraiment une formule ? */
function looksLikeFormula(run: string): boolean {
  if (!/[0-9A-Za-zα-ωΔ]/.test(run) || /^[A-Za-z]$/.test(run)) return false;
  // Fourchettes : 2016-2017, (6-7), 10-15 %, 6-8 km/s, 26-27°C
  if (/^\(?\d{1,4}\s*[-–]\s*\d{1,4}(?!\d)/.test(run) && !RELATION.test(run) && !/[+×*÷]/.test(run)) return false;
  if (RELATION.test(run)) return true;
  if (SCRIPT_OR_COMMAND.test(run.replace(/\\%/g, ''))) return true;
  if (GREEK.test(run) && /[/+\-*×·]/.test(run)) return true; // π/2, 2πr
  // Opérations : il faut un terme de chaque côté (« a+b », « 2 × 3 »), pas « km/s » seul.
  if (/^[a-z0-9]\|[a-z0-9]$/.test(run)) return true; // a|b : « a divise b »
  return /[0-9a-zA-Z)\]]\s*[+\-*×÷∘·]\s*[0-9a-zA-Z(\[]/.test(run);
}

function wrapRunsInPlainText(raw: string): string {
  // « 50 000 » reste un seul nombre (espace fine dans la formule).
  const part = raw.replace(/(?<![\d,.])(\d{1,3})((?: \d{3})+)(?![\d])/g, (_m, a: string, b: string) => a + b.replace(/ /g, '\uE000'));
  const tokens = part.split(/(\s+)/);
  const kinds = tokens.map((t, idx) => (idx % 2 === 1 ? 'space' : mathTokenKind(t)));
  const isMathy = (idx: number) => {
    const k = kinds[idx];
    if (k === 'math' || k === 'op') return true;
    if (k !== 'short') return false;
    // Lettre ou nombre seul : seulement à côté d'un opérateur.
    return kinds[idx - 2] === 'op' || kinds[idx + 2] === 'op';
  };
  let out = '';
  let i = 0;
  while (i < tokens.length) {
    if (i % 2 === 1 || !tokens[i] || !isMathy(i)) {
      out += tokens[i];
      i++;
      continue;
    }
    let j = i;
    while (j + 2 < tokens.length && isMathy(j + 2)) j += 2;
    // Pas d'opérateur seul en bord de formule (« t = temps » → rien, « ⇒ x < 60 » → « x < 60 »).
    let start = i;
    let end = j;
    while (start <= end && kinds[start] === 'op') start += 2;
    while (end >= start && kinds[end] === 'op') end -= 2;
    // Une parenthèse ouverte dans la formule et jamais fermée : on coupe avant.
    let depth = 0;
    let lastBalanced = start - 2;
    for (let k = start; k <= end; k += 2) {
      for (const ch of tokens[k]) depth += ch === '(' || ch === '[' ? 1 : ch === ')' || ch === ']' ? -1 : 0;
      if (depth <= 0) lastBalanced = k;
      if (depth < 0) break;
    }
    if (depth > 0) end = lastBalanced;
    while (end >= start && kinds[end] === 'op') end -= 2;
    if (start > end) {
      out += tokens.slice(i, j + 1).join('');
      i = j + 1;
      continue;
    }
    out += tokens.slice(i, start).join('');
    {
      let run = tokens.slice(start, end + 1).join('');
      let trail = run.match(/[,;:!?.]+$/)?.[0] ?? '';
      run = run.slice(0, run.length - trail.length);
      // « O₂) » : parenthèse fermante sans ouvrante, elle reste dans le texte.
      while (/[)\]]$/.test(run) && (run.match(/[([]/g) ?? []).length < (run.match(/[)\]]/g) ?? []).length) {
        trail = run.slice(-1) + trail;
        run = run.slice(0, -1);
      }
      out += looksLikeFormula(run)
        ? `$${convertPlainMathToLatex(run).replace(/(?<!\\)%/g, '\\%')}$${trail}`
        : run + trail;
    }
    out += tokens.slice(end + 1, j + 1).join('');
    i = j + 1;
  }
  return out.replace(/\uE000/g, '\u202F');
}

/**
 * Repère les suites de mots qui forment une formule (« z_M = 1+i/2 », « a≡b [n] »,
 * « M = h ∘ r(P) ») et les entoure de $...$ pour que KaTeX les mette en forme.
 * Le gras et l'italique Markdown servent de frontières.
 */
export function wrapMathRuns(text: string): string {
  return text
    .split(/(\$[^$\n]+\$)/g)
    .map((part) => {
      if (part.startsWith('$') && part.endsWith('$') && part.length > 1) return part;
      return part
        .split(/(\*\*|__|(?<![*\w])\*(?=\S)|(?<=\S)\*(?![*\w]))/)
        .map((piece, idx) => (idx % 2 === 1 ? piece : wrapRunsInPlainText(piece)))
        .join('');
    })
    .join('');
}

/**
 * Checks whether an un-delimited string is a standalone mathematical calculation/equation
 * (contains no lowercase French prose words of 3+ letters outside math function names).
 */
export function isStandaloneMathCalculation(str: string): boolean {
  const s = str.trim();
  if (!s || s.length > 180 || s.includes('$')) return false;
  if (
    s.startsWith('#') ||
    s.startsWith('>') ||
    s.startsWith('|') ||
    s.startsWith('- ') ||
    s.startsWith('* ')
  ) {
    return false;
  }

  // Must contain a mathematical relation or operator (=, ⇒, ⇔, ≤, ≥, ≠, \overrightarrow)
  const hasMathRelation =
    /[=⇒⇔≤≥≠]/.test(s) ||
    /\\(?:overrightarrow|vec|frac|sum|int|sqrt|le|ge|neq|Rightarrow|Leftrightarrow)/.test(
      s
    );
  if (!hasMathRelation) return false;

  // Strip out existing $...$, LaTeX commands, and standard math function names
  const stripped = s
    .replace(/\$[^$]+\$/g, ' ')
    .replace(/\\[a-zA-Z]+/g, ' ')
    .replace(
      /\b(?:cos|sin|tan|cot|arcsin|arccos|arctan|cosh|sinh|tanh|ln|log|exp|lim|max|min|sup|inf|det|arg|mod|pgcd|ppcm|sqrt|cte)\b/gi,
      ' '
    );

  // Reject if any lowercase French prose words of 3+ letters remain (e.g. "axe", "ou", "avec", "pour", "conique", "hyperbole")
  // Note: case-sensitive so uppercase geometric points like "MA", "MG", "MF", "MH", "ABC" are allowed!
  const lowercaseProseWords = stripped.match(
    /[a-zàâäéèêëîïôöùûüç]{2,}/g
  );
  if (lowercaseProseWords && lowercaseProseWords.length > 0) {
    // Allow 2-letter variable products like "xx", "yy", "px", "py", "ab", "dx", "dt", "dy"
    const nonMathWords = lowercaseProseWords.filter(
      (w) => !/^(?:xx|yy|zz|px|py|ax|by|cx|dy|ab|bc|ac|dx|dt|du|dv|dr|uv)$/i.test(w)
    );
    if (nonMathWords.length > 0) return false;
  }

  // Also reject capitalized French words of 4+ letters (e.g. "Ellipse", "Parabole", "Foyer", "Sommet", "Directrice")
  const capitalizedWords = stripped.match(
    /[A-ZÀÂÄÉÈÊËÎÏÔÖÙÛÜÇ][a-zàâäéèêëîïôöùûüç]{2,}/g
  );
  if (capitalizedWords && capitalizedWords.length > 0) {
    return false;
  }

  return true;
}

/**
 * Automatically wraps bare LaTeX commands AND plain/Unicode inline math expressions
 * outside $...$ and $$...$$ in inline $...$ delimiters so KaTeX renders them cleanly.
 */
export function wrapBareLatexOutsideMath(input: string): string {
  // Split by existing $$...$$ and $...$ so we never touch already-delimited math
  const segments = input.split(/(\$\$[\s\S]+?\$\$|\$[^$\n]+\$)/g);

  return segments
    .map((seg) => {
      if (seg.startsWith('$') && seg.endsWith('$')) {
        return seg;
      }

      let out = seg;

      // 1. Wrap bare \frac{...}{...}
      out = out.replace(
        /\\frac\s*\{[^{}]+\}\s*\{[^{}]+\}/g,
        (m) => `$${m}$`
      );

      // 2. Wrap bare single-argument macros like \overrightarrow{MA_i}, \vec{0}, \sqrt{x}, \overline{AB}, \widehat{ABC}
      out = out.replace(
        /\\(?:overrightarrow|overleftarrow|overline|underline|widehat|widetilde|vec|sqrt|text|mathbf|mathbb|mathcal|mathrm|hat|bar|tilde|dot|ddot)\s*\{[^{}]+\}(?:\^[0-9a-zA-Z_]+|_[0-9a-zA-Z]+|[⁰¹²³⁴⁵⁶⁷⁸⁹₀₁₂₃₄₅₆₇₈₉ᵢⱼₖₙₘ])*/g,
        (m) => `$${convertPlainMathToLatex(m)}$`
      );

      // 3. Wrap inline plain/Unicode equations & algebraic formulas inside sentences/bullets/tables:
      // e.g. "x²/a²+y²/b²=1", "xx₀/a²+yy₀/b²=1", "y²=2px", "yy₀=p(x+x₀)", "c² = a² - b²", "x = ±a/e", "0 < e < 1"
      out = out
        .split(/(\$[^$\n]+\$)/g)
        .map((part) => {
          if (part.startsWith('$') && part.endsWith('$')) return part;

          // 3a. Formules écrites sans $ au milieu d'une phrase
          let p = wrapMathRuns(part);

          // 3b. Coordinate points and indexed/exponentiated tokens like M₀(x₀,y₀), F(p/2, 0), F'(-c,0), (±a,0), MAᵢ², x², y₀
          p = p
            .split(/(\$[^$\n]+\$)/g)
            .map((sub) => {
              if (sub.startsWith('$') && sub.endsWith('$')) return sub;
              return sub
                // Point with coordinates: M₀(x₀,y₀), F(c,0), F'(-c,0), F(p/2, 0), O(0,0)
                .replace(
                  /\b([A-Z][₀₁₂₃₄₅₆₇₈₉ᵢⱼₖₙₘ']*)\s*\(\s*([^()]+\s*,\s*[^()]+)\s*\)/g,
                  (_m, ptName, coords) =>
                    /[a-zà-ÿ]{3,}/.test(coords.replace(/\\[a-zA-Z]+/g, '')) ? _m :
                    `$${convertPlainMathToLatex(`${ptName}(${coords})`)}$`
                )
                // Standalone coordinate pair with ± or fractions: (±a,0), (0,±b)
                .replace(
                  /\(\s*(±[0-9a-zA-Z_^{}/+-]+|[0-9a-zA-Z_^{}/+-]+)\s*,\s*(±[0-9a-zA-Z_^{}/+-]+|[0-9a-zA-Z_^{}/+-]+)\s*\)/g,
                  (m) => {
                    if (/[±²³₀₁₂₃₄₅₆₇₈₉ᵢₙ/]/.test(m)) {
                      return `$${convertPlainMathToLatex(m)}$`;
                    }
                    return m;
                  }
                )
                // Tokens containing Unicode superscripts or subscripts (e.g. MAᵢ², x², y₀, αᵢ, ∑αᵢ)
                .replace(
                  SCRIPTED_TOKEN,
                  // « diagonale² » ou « cm² » collé à un mot : on laisse le texte tel quel.
                  (m) => (/[a-z]{4,}/.test(m) ? m : `$${convertPlainMathToLatex(m)}$`)
                );
            })
            .join('');

          return p;
        })
        .join('');

      // 4. Wrap bare standalone LaTeX symbols if any remain outside $...$
      const parts = out.split(/(\$[^$\n]+\$)/g);
      return parts
        .map((p) => {
          if (p.startsWith('$') && p.endsWith('$')) return p;
          return p.replace(
            /\\(?:alpha|beta|gamma|delta|epsilon|varepsilon|zeta|eta|theta|vartheta|iota|kappa|lambda|mu|nu|xi|pi|rho|sigma|tau|upsilon|phi|varphi|chi|psi|omega|Gamma|Delta|Theta|Lambda|Xi|Pi|Sigma|Upsilon|Phi|Psi|Omega|infty|approx|neq|ne|leq|le|geq|ge|pm|mp|times|div|cdot|circ|bullet|star|partial|nabla|forall|exists|nexists|in|notin|subset|subseteq|supset|supseteq|cup|cap|emptyset|varnothing|Rightarrow|Leftarrow|Leftrightarrow|implies|iff|to|rightarrow|leftarrow|mapsto|sum|prod|int|oint)\b/g,
            (m) => `$${m}$`
          );
        })
        .join('');
    })
    .join('');
}

const KATEX_OPTIONS = { throwOnError: false, strict: 'ignore' as const, trust: false, errorColor: '#17142A' };

function renderKatex(latex: string, displayMode: boolean): string | null {
  try {
    const tex = cleanTeX(latex).replace(/(?<!\\)\$/g, '').trim();
    return katex.renderToString(tex, { ...KATEX_OPTIONS, displayMode });
  } catch {
    return null;
  }
}

const DisplayFormula: React.FC<{ latex: string }> = ({ latex }) => {
  const source = convertPlainMathToLatex(latex);
  const html = renderKatex(source, true);
  if (html === null) {
    return (
      <code className="block my-2 p-2 bg-[#F7F6FB] rounded text-xs font-mono">{source}</code>
    );
  }
  return (
    <span
      className="block my-2.5 py-3 px-4 rounded-xl bg-[#F7F6FB] border border-[#E6E4EE] overflow-x-auto text-center"
      dangerouslySetInnerHTML={{ __html: html }}
    />
  );
};

const InlineFormula: React.FC<{ latex: string }> = ({ latex }) => {
  const html = renderKatex(latex, false);
  if (html === null) {
    return (
      <code className="px-1 py-0.5 bg-[#F7F6FB] rounded text-xs font-mono">{latex}</code>
    );
  }
  return (
    <span
      className="inline-block align-baseline mx-0.5"
      dangerouslySetInnerHTML={{ __html: html }}
    />
  );
};

function renderInlineNodes(nodes: InlineNode[], keyPrefix: string): React.ReactNode[] {
  return nodes.map((node, idx) => {
    const key = `${keyPrefix}-${idx}`;
    switch (node.kind) {
      case 'text':
        return <React.Fragment key={key}>{node.value}</React.Fragment>;
      case 'math':
        return <InlineFormula key={key} latex={node.value} />;
      case 'display':
        return <DisplayFormula key={key} latex={node.value} />;
      case 'code':
        return (
          <code
            key={key}
            className="px-1.5 py-0.5 rounded-md bg-[#ECEBF2] border border-[#E6E4EE] font-mono text-xs text-[#17142A]"
          >
            {node.value}
          </code>
        );
      case 'strong':
        return (
          <strong key={key} className="font-bold text-[#17142A]">
            {renderInlineNodes(node.children, key)}
          </strong>
        );
      case 'em':
        return (
          <em key={key} className="italic text-[#17142A]">
            {renderInlineNodes(node.children, key)}
          </em>
        );
      case 'strongEm':
        return (
          <strong key={key} className="font-bold italic text-[#17142A]">
            {renderInlineNodes(node.children, key)}
          </strong>
        );
      case 'link': {
        const external = /^https?:\/\//i.test(node.href);
        return (
          <a
            key={key}
            href={node.href}
            className="font-semibold text-[#5B3DF5] underline decoration-[#86EFAC] underline-offset-2 hover:text-[#4327D9]"
            {...(external ? { target: '_blank', rel: 'noopener noreferrer' } : {})}
          >
            {renderInlineNodes(node.children, key)}
          </a>
        );
      }
    }
  });
}

/** Texte inline : Markdown (gras, italique, liens, code) + formules `$...$` / `$$...$$`. */
function renderInline(segment: string, keyPrefix: string): React.ReactNode[] {
  return renderInlineNodes(parseInline(segment, wrapBareLatexOutsideMath), keyPrefix);
}

const HEADING_STYLES: Record<number, string> = {
  1: 'font-display text-lg sm:text-xl font-extrabold tracking-tight text-[#17142A] pt-4 first:pt-0',
  2: 'font-display text-base sm:text-lg font-extrabold tracking-tight text-[#17142A] pt-4 pb-1 first:pt-0 border-b border-[#ECEBF2]',
  3: 'font-display text-sm sm:text-base font-bold text-[#17142A] pt-3 first:pt-0 flex items-center gap-2',
  4: 'font-display text-sm font-bold text-[#17142A] pt-2 first:pt-0',
  5: 'text-sm font-semibold text-[#4A4660] pt-2 first:pt-0',
  6: 'text-xs font-semibold uppercase tracking-wider text-[#6A6680] pt-2 first:pt-0',
};

const MermaidLabel = (label: string) => <MathText text={label} />;

export const MathText: React.FC<MathTextProps> = ({
  text,
  className = '',
  block = false,
}) => {
  if (!text) return null;

  if (!block) {
    return (
      <span className={className}>{renderInline(prepareMarkdownText(text), 'inline')}</span>
    );
  }

  // Mode bloc : Markdown + LaTeX + mathgraph + Mermaid
  const lines = prepareMarkdownDocument(text).split('\n');
  const elements: React.ReactNode[] = [];
  let i = 0;

  while (i < lines.length) {
    const trimmed = lines[i].trim();

    if (!trimmed) {
      i++;
      continue;
    }

    // 0. Blocs ``` : mathgraph, mermaid, code
    if (trimmed.startsWith('```')) {
      const lang = trimmed.slice(3).trim().toLowerCase();
      const codeLines: string[] = [];
      i++;
      while (i < lines.length && !lines[i].trim().startsWith('```')) {
        codeLines.push(lines[i]);
        i++;
      }
      const codeBody = codeLines.join('\n').trim();

      if (lang === 'mathgraph' || (lang === '' && codeBody.startsWith('{'))) {
        const spec = parseMathGraphJson(codeBody);
        if (spec) {
          elements.push(<MathGraphCard key={`graph-${i}`} spec={spec} />);
          i++;
          continue;
        }
      }

      if (lang === 'mermaid') {
        elements.push(
          <MermaidDiagramCard key={`mermaid-${i}`} code={codeBody} renderLabel={MermaidLabel} />
        );
        i++;
        continue;
      }

      elements.push(
        <pre
          key={`pre-${i}`}
          className="my-3 p-3.5 rounded-2xl bg-[#F7F6FB] border border-[#E6E4EE] font-mono text-xs text-[#17142A] overflow-x-auto leading-relaxed"
        >
          {codeBody}
        </pre>
      );
      i++;
      continue;
    }

    // 1. Formule $$...$$ sur une ou plusieurs lignes
    if (trimmed.startsWith('$$')) {
      let mathBlock = trimmed;
      if (!trimmed.endsWith('$$') || trimmed === '$$') {
        i++;
        while (i < lines.length) {
          mathBlock += '\n' + lines[i];
          if (lines[i].trim().endsWith('$$')) break;
          i++;
        }
      }
      elements.push(<div key={`math-block-${i}`}>{renderInline(mathBlock, `mb-${i}`)}</div>);
      i++;
      continue;
    }

    // 2. Séparateur ---
    if (isHorizontalRule(trimmed)) {
      elements.push(<hr key={`hr-${i}`} className="my-4 border-t-2 border-dashed border-[#E6E4EE]" />);
      i++;
      continue;
    }

    // 3. Titres # à ######
    const heading = matchHeading(trimmed);
    if (heading) {
      const Tag = (`h${Math.min(6, heading.level + 1)}`) as 'h2' | 'h3' | 'h4' | 'h5' | 'h6';
      elements.push(
        <Tag key={`h-${i}`} className={HEADING_STYLES[heading.level]}>
          {heading.level === 3 && <span className="w-1.5 h-1.5 rounded-full bg-[#5B3DF5] shrink-0" />}
          <span>{renderInline(heading.text, `h-${i}`)}</span>
        </Tag>
      );
      i++;
      continue;
    }

    // 4. Citation / encadré (> ...)
    if (trimmed.startsWith('>')) {
      const quoteLines: string[] = [];
      while (i < lines.length && lines[i].trim().startsWith('>')) {
        quoteLines.push(lines[i].trim().replace(/^>\s?/, ''));
        i++;
      }
      elements.push(
        <blockquote
          key={`quote-${i}`}
          className="my-2.5 p-3.5 sm:p-4 rounded-2xl bg-[#F4F1FF] border-l-4 border-[#5B3DF5] text-sm text-[#2E2A45] space-y-1.5"
        >
          {quoteLines.map((ql, qIdx) => (
            <div key={qIdx} className="leading-relaxed">
              {renderInline(ql, `quote-${i}-${qIdx}`)}
            </div>
          ))}
        </blockquote>
      );
      continue;
    }

    // 5. Tableau GFM (| a | b |), | final facultatif, `$|x|$` et `\|` gérés
    if (isTableLine(trimmed)) {
      const tableRows: string[][] = [];
      while (i < lines.length && isTableLine(lines[i])) {
        if (!isTableSeparator(lines[i])) tableRows.push(splitTableRow(lines[i]));
        i++;
      }
      if (tableRows.length > 0) {
        const [headerRow, ...bodyRows] = tableRows;
        const width = Math.max(...tableRows.map((r) => r.length));
        const pad = (row: string[]) => [...row, ...Array(width - row.length).fill('')];
        const renderCell = (cell: string, key: string) =>
          splitCellLines(cell).map((cellLine, lIdx) => (
            <React.Fragment key={`${key}-${lIdx}`}>
              {lIdx > 0 && <br />}
              {renderInline(cellLine, `${key}-${lIdx}`)}
            </React.Fragment>
          ));
        elements.push(
          <div key={`table-${i}`} className="my-3 overflow-x-auto rounded-2xl border border-[#E6E4EE]">
            <table className="w-full text-left border-collapse text-xs sm:text-sm">
              <thead>
                <tr className="bg-[#F7F6FB] border-b-2 border-[#E6E4EE]">
                  {pad(headerRow).map((cell, cIdx) => (
                    <th key={cIdx} className="py-2.5 px-3.5 font-display font-bold text-[#17142A]">
                      {renderCell(cell, `th-${i}-${cIdx}`)}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody className="divide-y divide-[#E6E4EE] bg-white">
                {bodyRows.map((row, rIdx) => (
                  <tr key={rIdx} className="hover:bg-[#F7F6FB]/60">
                    {pad(row).map((cell, cIdx) => (
                      <td key={cIdx} className="py-2.5 px-3.5 text-[#4A4660] leading-relaxed">
                        {renderCell(cell, `td-${i}-${rIdx}-${cIdx}`)}
                      </td>
                    ))}
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        );
      }
      continue;
    }

    // 6. Liste à puces (- ... / * ...)
    if (/^[-*+]\s+/.test(trimmed)) {
      const items: string[] = [];
      while (i < lines.length && /^[-*+]\s+/.test(lines[i].trim())) {
        items.push(lines[i].trim().replace(/^[-*+]\s+/, ''));
        i++;
      }
      elements.push(
        <ul key={`ul-${i}`} className="space-y-2 my-2 pl-1">
          {items.map((item, idx) => (
            <li
              key={idx}
              className="flex items-start gap-2.5 text-sm sm:text-base text-[#17142A] leading-relaxed"
            >
              <span className="w-1.5 h-1.5 rounded-full bg-[#5B3DF5] mt-2 shrink-0" />
              <div className="flex-1 min-w-0">{renderInline(item, `ul-${i}-${idx}`)}</div>
            </li>
          ))}
        </ul>
      );
      continue;
    }

    // 7. Liste numérotée (1. ... / 2) ...) : la numérotation d'origine est conservée
    if (/^\d+[.)]\s+/.test(trimmed)) {
      const items: Array<{ n: string; text: string }> = [];
      while (i < lines.length && /^\d+[.)]\s+/.test(lines[i].trim())) {
        const m = lines[i].trim().match(/^(\d+)[.)]\s+(.*)$/)!;
        items.push({ n: m[1], text: m[2] });
        i++;
      }
      elements.push(
        <ol key={`ol-${i}`} className="space-y-2 my-2 pl-1">
          {items.map((item, idx) => (
            <li
              key={idx}
              className="flex items-start gap-2.5 text-sm sm:text-base text-[#17142A] leading-relaxed"
            >
              <span className="font-mono text-xs font-bold text-[#5B3DF5] bg-[#F4F1FF] border border-[#DCD3FF] rounded-md px-1.5 py-0.5 mt-0.5 shrink-0">
                {item.n}
              </span>
              <div className="flex-1 min-w-0">{renderInline(item.text, `ol-${i}-${idx}`)}</div>
            </li>
          ))}
        </ol>
      );
      continue;
    }

    // 8a. Ligne qui n'est qu'une formule déjà délimitée, ex. « $K_a = \frac{...}{...}$. »
    const lone = trimmed.match(/^\$\$?([^$]+)\$\$?\s*[.,;]?$/);
    if (lone && /[=≡≤≥<>]|\\(?:frac|sum|int|lim)/.test(lone[1])) {
      elements.push(<DisplayFormula key={`lone-${i}`} latex={lone[1]} />);
      i++;
      continue;
    }

    // 8. Ligne de calcul seule (ex. « y²=3(x²-10x+21)=3[(x-5)²-4] »)
    if (isStandaloneMathCalculation(trimmed)) {
      elements.push(<DisplayFormula key={`calc-${i}`} latex={trimmed} />);
      i++;
      continue;
    }

    // 9. Ligne « libellé : calcul » (ex. « Développons : x²-2x+1+y²=... »)
    const colonMatch = trimmed.match(/^([^:]{2,50}):\s*(.+)$/);
    if (colonMatch && isStandaloneMathCalculation(colonMatch[2])) {
      elements.push(
        <div key={`lbl-calc-${i}`} className="space-y-1.5 my-2">
          <div className="text-sm sm:text-base font-semibold text-[#17142A]">
            {renderInline(`${colonMatch[1].trim()} :`, `lbl-${i}`)}
          </div>
          <DisplayFormula latex={colonMatch[2]} />
        </div>
      );
      i++;
      continue;
    }

    // 10. Paragraphe
    elements.push(
      <p key={`p-${i}`} className="text-sm sm:text-base text-[#17142A] leading-relaxed">
        {renderInline(trimmed, `p-${i}`)}
      </p>
    );
    i++;
  }

  return <div className={`space-y-3 ${className}`}>{elements}</div>;
};
