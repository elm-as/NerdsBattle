/**
 * Lecture pure des blocs ```mathgraph (JSON) en spécification de graphique.
 * Tolère le JSON doublement échappé et les petites expressions arithmétiques non quotées,
 * et ramène les variantes de l'ancienne app (histogram.classes, values) au format commun.
 */

export interface MathGraphSpec {
  type?: 'points' | 'function' | 'sequence' | 'histogram' | 'pie' | string;
  title?: string;
  xRange?: [number, number];
  yRange?: [number, number];
  nRange?: [number, number];
  xLabel?: string;
  yLabel?: string;
  showGrid?: boolean;
  showAxes?: boolean;
  points?: Array<{
    x: number;
    y: number;
    label?: string;
    coefficient?: number;
    color?: string;
    size?: number;
  }>;
  meanPoint?: {
    x: number;
    y: number;
    label?: string;
    color?: string;
    size?: number;
  };
  connectPoints?: boolean;
  lines?: Array<{
    x1?: number;
    y1?: number;
    x2?: number;
    y2?: number;
    slope?: number;
    intercept?: number;
    color?: string;
    label?: string;
    dashed?: boolean;
  }>;
  circles?: Array<{
    cx?: number;
    cy?: number;
    x?: number;
    y?: number;
    r?: number;
    radius?: number;
    color?: string;
    label?: string;
  }>;
  functions?: Array<{
    expression: string;
    color?: string;
    name?: string;
    label?: string;
    domain?: [number, number];
  }>;
  verticalLines?: Array<number | { x: number; label?: string; color?: string }>;
  horizontalLines?: Array<number | { y: number; label?: string; color?: string }>;
  sequences?: Array<{
    expression: string;
    color?: string;
    name?: string;
  }>;
  bars?: Array<{
    label: string;
    value: number;
    color?: string;
  }>;
  segments?: Array<{
    label: string;
    value: number;
    color?: string;
  }>;
  /** Format de l'ancienne app : classes `[min ; max[` d'un histogramme. */
  histogram?: { classes?: Array<{ min: number; max: number; value: number; color?: string }> };
  /** Format de l'ancienne app : termes d'une suite `u_startIndex, u_startIndex+1, ...`. */
  values?: Array<number | { x?: number; n?: number; index?: number; y?: number; value?: number; label?: string; color?: string }>;
  startIndex?: number;
}

/** Évalue `: (99+130)/6` (valeur JSON non quotée) sans `eval` : chiffres et opérateurs seulement. */
function evaluateArithmetic(expr: string): number | null {
  const src = expr.replace(/\s+/g, '');
  let pos = 0;
  const num = (): number => {
    if (src[pos] === '(') {
      pos++;
      const v = add();
      if (src[pos] !== ')') return NaN;
      pos++;
      return v;
    }
    if (src[pos] === '-') {
      pos++;
      return -num();
    }
    const m = src.slice(pos).match(/^\d+(?:\.\d+)?|^\.\d+/);
    if (!m) return NaN;
    pos += m[0].length;
    return Number(m[0]);
  };
  const mul = (): number => {
    let v = num();
    while (src[pos] === '*' || src[pos] === '/') {
      const op = src[pos++];
      const r = num();
      v = op === '*' ? v * r : v / r;
    }
    return v;
  };
  const add = (): number => {
    let v = mul();
    while (src[pos] === '+' || src[pos] === '-') {
      const op = src[pos++];
      const r = mul();
      v = op === '+' ? v + r : v - r;
    }
    return v;
  };
  const v = add();
  return pos === src.length && Number.isFinite(v) ? v : null;
}

function foldArithmetic(json: string): string {
  return json.replace(/:\s*(\([0-9+\-*/.\s()]+\)(?:\s*[*/]\s*[0-9.]+)?)/g, (match, expr: string) => {
    const v = evaluateArithmetic(expr);
    return v === null ? match : `: ${Number(v.toFixed(4))}`;
  });
}

function tryParseObject(candidate: string): Record<string, unknown> | null {
  try {
    const parsed = JSON.parse(candidate);
    return parsed && typeof parsed === 'object' && !Array.isArray(parsed) ? parsed : null;
  } catch {
    return null;
  }
}

/** JSON valide d'abord (préserve `\\neq`, `\"`), puis replis : expressions, `\"`, retours à la ligne. */
export function decodeGraphJson(raw: string): Record<string, unknown> | null {
  const trimmed = raw.trim();
  if (!trimmed) return null;
  const folded = foldArithmetic(trimmed);
  const unescapedQuotes = folded.replace(/\\"/g, '"');
  return (
    tryParseObject(trimmed) ??
    tryParseObject(folded) ??
    tryParseObject(unescapedQuotes) ??
    // Retours à la ligne réels dans une chaîne JSON (texte déséchappé en amont).
    tryParseObject(unescapedQuotes.replace(/\r?\n/g, ' '))
  );
}

function isNum(v: unknown): v is number {
  return typeof v === 'number' && Number.isFinite(v);
}

function toNum(v: unknown): number | null {
  if (isNum(v)) return v;
  if (typeof v === 'string' && v.trim() !== '' && Number.isFinite(Number(v))) return Number(v);
  return null;
}

function validRange(r: unknown): r is [number, number] {
  return Array.isArray(r) && r.length >= 2 && isNum(r[0]) && isNum(r[1]) && r[1] > r[0];
}

/** Ramène les formats alternatifs au format rendu par MathGraphCard. */
export function normalizeGraphSpec(input: MathGraphSpec): MathGraphSpec {
  const spec: MathGraphSpec = { ...input };
  if (spec.xRange && !validRange(spec.xRange)) delete spec.xRange;
  if (spec.yRange && !validRange(spec.yRange)) delete spec.yRange;

  // Histogramme par classes → barres libellées `[min ; max[`.
  const classes = spec.histogram?.classes;
  if ((!spec.bars || spec.bars.length === 0) && Array.isArray(classes)) {
    const bars = classes
      .filter((c) => isNum(c?.min) && isNum(c?.max) && isNum(c?.value))
      .map((c) => ({ label: `[${c.min} ; ${c.max}[`, value: c.value, color: c.color }));
    if (bars.length) {
      spec.bars = bars;
      spec.type = 'histogram';
    }
  }

  // Suite donnée par ses termes → points (n, u_n).
  if ((!spec.points || spec.points.length === 0) && Array.isArray(spec.values) && spec.values.length) {
    const count = spec.values.length;
    const range = spec.nRange ?? spec.xRange;
    const start =
      toNum(spec.startIndex) ??
      (range && Math.round(range[1] - range[0]) + 1 === count ? Math.round(range[0]) : 0);
    const points: NonNullable<MathGraphSpec['points']> = [];
    spec.values.forEach((item, i) => {
      if (isNum(item)) {
        points.push({ x: start + i, y: item });
        return;
      }
      if (!item || typeof item !== 'object') return;
      const y = toNum(item.y ?? item.value);
      if (y === null) return;
      const x = toNum(item.x ?? item.n ?? item.index) ?? start + i;
      points.push({ x, y, label: item.label, color: item.color });
    });
    if (points.length) {
      spec.points = points;
      if (!spec.type) spec.type = 'sequence';
    }
  }

  // Bornes déduites des points quand l'auteur ne les donne pas.
  const pts = spec.points ?? [];
  if (pts.length && spec.type === 'sequence' && !spec.nRange && !spec.xRange) {
    const xs = pts.map((p) => p.x);
    const lo = Math.min(...xs);
    const hi = Math.max(...xs);
    spec.nRange = hi > lo ? [lo, hi] : [lo - 1, hi + 1];
  }
  if (pts.length && spec.type === 'sequence' && !spec.yRange) {
    const ys = pts.map((p) => p.y);
    const lo = Math.min(0, ...ys);
    const hi = Math.max(...ys);
    if (hi > lo) {
      const pad = (hi - lo) * 0.15;
      spec.yRange = [lo < 0 ? lo - pad : 0, hi + pad];
    }
  }
  return spec;
}

export function parseMathGraphJson(raw: string): MathGraphSpec | null {
  const data = decodeGraphJson(raw);
  return data ? normalizeGraphSpec(data as MathGraphSpec) : null;
}
