/**
 * Évaluateur mathématique pur (descente récursive) pour les courbes `mathgraph`.
 * Aucun `eval` / `new Function` : seules la grammaire ci-dessous et une liste fermée
 * de fonctions sont acceptées. Porté de l'ancien MathExpressionEvaluator Flutter.
 *
 * Accepte : `2x+1`, `-x^2`, `x^-2`, `e^{-x}`, `\frac{1}{x}`, `\sqrt{x}`, `\ln(n)`,
 * `3(x+1)(x-1)`, `x²`, `x⁻¹`, `√(x+1)`, `|x|`, `min(n, 5)`, `Math.sin(x)`, `x**2`.
 * Variables : x, t, n. Constantes : pi / π, e.
 * Retourne `null` hors domaine (division par 0, ln(0), √(-1)) ou sur une syntaxe invalide.
 */

const SUPERSCRIPTS: Record<string, string> = {
  '⁰': '0', '¹': '1', '²': '2', '³': '3', '⁴': '4', '⁵': '5', '⁶': '6', '⁷': '7', '⁸': '8', '⁹': '9',
  '⁻': '-', '⁺': '+', 'ⁿ': 'n', 'ˣ': 'x', '⁽': '(', '⁾': ')',
};

const UNARY_FUNCTIONS: Record<string, (v: number) => number> = {
  sin: Math.sin,
  cos: Math.cos,
  tan: Math.tan,
  cot: (v) => 1 / Math.tan(v),
  arcsin: Math.asin,
  arccos: Math.acos,
  arctan: Math.atan,
  asin: Math.asin,
  acos: Math.acos,
  atan: Math.atan,
  sinh: Math.sinh,
  cosh: Math.cosh,
  tanh: Math.tanh,
  sqrt: (v) => (v < 0 ? NaN : Math.sqrt(v)),
  abs: Math.abs,
  exp: Math.exp,
  ln: (v) => (v <= 0 ? NaN : Math.log(v)),
  log: (v) => (v <= 0 ? NaN : Math.log10(v)),
  floor: Math.floor,
  ceil: Math.ceil,
  round: Math.round,
};
const BINARY_FUNCTIONS: Record<string, (a: number, b: number) => number> = {
  min: Math.min,
  max: Math.max,
  pow: Math.pow,
};
const VARIABLES = new Set(['x', 't', 'n']);

function readBraceArg(s: string, start: number): { value: string; next: number } | null {
  let i = start;
  while (i < s.length && s[i] === ' ') i++;
  if (i >= s.length) return null;
  if (s[i] !== '{') return { value: s[i], next: i + 1 };
  let depth = 0;
  for (let j = i; j < s.length; j++) {
    if (s[j] === '{') depth++;
    if (s[j] === '}' && --depth === 0) return { value: s.slice(i + 1, j), next: j + 1 };
  }
  return null;
}

function expandFrac(input: string): string {
  let s = input;
  for (let guard = 0; guard < 50 && s.includes('\\frac'); guard++) {
    const idx = s.indexOf('\\frac');
    const num = readBraceArg(s, idx + 5);
    if (!num) break;
    const den = readBraceArg(s, num.next);
    if (!den) break;
    s = `${s.slice(0, idx)}((${num.value})/(${den.value}))${s.slice(den.next)}`;
  }
  return s;
}

/** Remplace `|...|` (valeur absolue) par `abs(...)`, en appariant les barres de gauche à droite. */
function expandAbsBars(input: string): string {
  let s = input;
  for (let guard = 0; guard < 20; guard++) {
    const m = s.match(/\|([^|]+)\|/);
    if (!m || m.index === undefined) break;
    s = `${s.slice(0, m.index)}abs(${m[1]})${s.slice(m.index + m[0].length)}`;
  }
  return s;
}

export function normalizeExpression(raw: string): string {
  let s = raw.trim();
  if (!s) return '';
  // `y = ...` / `f(x) = ...` : on garde le membre de droite.
  s = s.replace(/^\s*(?:y|[a-zA-Z]\s*\(\s*[xtn]\s*\)|[a-zA-Z]_?\{?n\}?)\s*=\s*/, '');
  s = s.replace(/[⁰¹²³⁴⁵⁶⁷⁸⁹⁻⁺ⁿˣ⁽⁾]+/g, (run) => `^(${[...run].map((c) => SUPERSCRIPTS[c]).join('')})`);
  s = s
    .replace(/×|·/g, '*')
    .replace(/÷/g, '/')
    .replace(/[−–]/g, '-')
    .replace(/π/g, ' pi ')
    .replace(/√/g, ' sqrt ')
    .replace(/Math\./g, '')
    .replace(/\*\*/g, '^')
    .replace(/\\left\s*\(|\\left\s*\[/g, '(')
    .replace(/\\right\s*\)|\\right\s*\]/g, ')')
    .replace(/\\left\s*\||\\right\s*\|/g, '|')
    .replace(/\\(?:cdot|times)/g, '*')
    .replace(/\\div/g, '/')
    .replace(/\\pi\b/g, ' pi ')
    .replace(/\\[dt]frac/g, '\\frac')
    .replace(/\\,|\\;|\\!|\\ /g, ' ')
    .replace(/\\mathrm\{e\}/g, 'e');
  s = expandFrac(s);
  s = s.replace(/\\sqrt\s*\{/g, 'sqrt{');
  s = s.replace(/\\([a-zA-Z]+)/g, '$1 ');
  s = s.replace(/\{/g, '(').replace(/\}/g, ')').replace(/\[/g, '(').replace(/\]/g, ')');
  s = expandAbsBars(s);
  return s.replace(/\s+/g, ' ').trim();
}

class Parser {
  private pos = 0;
  constructor(private readonly src: string, private readonly x: number) {}

  run(): number {
    const v = this.addSub();
    this.ws();
    return this.pos === this.src.length ? v : NaN;
  }

  private ws() {
    while (this.src[this.pos] === ' ') this.pos++;
  }

  private addSub(): number {
    let left = this.mulDiv();
    for (;;) {
      this.ws();
      const ch = this.src[this.pos];
      if (ch === '+') {
        this.pos++;
        left += this.mulDiv();
      } else if (ch === '-') {
        this.pos++;
        left -= this.mulDiv();
      } else return left;
    }
  }

  private mulDiv(): number {
    let left = this.unary();
    for (;;) {
      this.ws();
      const ch = this.src[this.pos];
      if (ch === '*') {
        this.pos++;
        left *= this.unary();
      } else if (ch === '/') {
        this.pos++;
        const right = this.unary();
        if (Math.abs(right) < 1e-12) return NaN;
        left /= right;
      } else if (ch === '(' || (ch !== undefined && /[a-zA-Z0-9.]/.test(ch))) {
        left *= this.power(); // multiplication implicite : 2x, 3(x+1), (x+1)(x-1), x sin(x)
      } else return left;
    }
  }

  private unary(): number {
    this.ws();
    const ch = this.src[this.pos];
    if (ch === '+') {
      this.pos++;
      return this.unary();
    }
    if (ch === '-') {
      this.pos++;
      return -this.unary(); // -x^2 = -(x^2)
    }
    return this.power();
  }

  private power(): number {
    const base = this.primary();
    this.ws();
    if (this.src[this.pos] === '^') {
      this.pos++;
      return Math.pow(base, this.unary()); // x^-2, 2^3^2 = 2^(3^2)
    }
    return base;
  }

  private primary(): number {
    this.ws();
    const ch = this.src[this.pos];
    if (ch === undefined) return NaN;
    if (ch === '(') {
      this.pos++;
      const v = this.addSub();
      this.ws();
      if (this.src[this.pos] !== ')') return NaN;
      this.pos++;
      return v;
    }
    if (/[0-9.]/.test(ch)) {
      // `2e3` = notation scientifique ; `2e` / `2ex` = 2·e(·x).
      const tok = this.src.slice(this.pos).match(/^(?:\d+\.?\d*|\.\d+)(?:e[+-]?\d+)?/i)![0];
      this.pos += tok.length;
      return Number(tok);
    }
    if (/[a-zA-Z]/.test(ch)) return this.identifier();
    return NaN;
  }

  private identifier(): number {
    const word = this.src.slice(this.pos).match(/^[a-zA-Z]+/)![0];
    const lower = word.toLowerCase();
    // Nom connu le plus long en tête (`sinx` → sin x, `xe` → x·e).
    const fn = Object.keys(UNARY_FUNCTIONS)
      .concat(Object.keys(BINARY_FUNCTIONS), ['pi'])
      .filter((name) => lower.startsWith(name))
      .sort((a, b) => b.length - a.length)[0];
    if (fn) {
      this.pos += fn.length;
      if (fn === 'pi') return Math.PI;
      if (fn in BINARY_FUNCTIONS) return this.binaryCall(BINARY_FUNCTIONS[fn]);
      return UNARY_FUNCTIONS[fn](this.power());
    }
    this.pos += 1;
    const c = lower[0];
    if (VARIABLES.has(c)) return this.x;
    if (c === 'e') return Math.E;
    return NaN;
  }

  private binaryCall(fn: (a: number, b: number) => number): number {
    this.ws();
    if (this.src[this.pos] !== '(') return NaN;
    this.pos++;
    const a = this.addSub();
    this.ws();
    if (this.src[this.pos] !== ',') return NaN;
    this.pos++;
    const b = this.addSub();
    this.ws();
    if (this.src[this.pos] !== ')') return NaN;
    this.pos++;
    return fn(a, b);
  }
}

export function evaluateExpression(expression: string, value: number): number | null {
  const normalized = normalizeExpression(expression);
  if (!normalized) return null;
  try {
    const result = new Parser(normalized, value).run();
    return Number.isFinite(result) ? result : null;
  } catch {
    return null;
  }
}
