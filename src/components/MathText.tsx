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
  'ₖ': '_k',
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
export function convertPlainMathToLatex(expr: string): string {
  let out = expr.trim();

  // Strip surrounding $ if already present
  if (out.startsWith('$$') && out.endsWith('$$')) {
    out = out.slice(2, -2).trim();
  } else if (out.startsWith('$') && out.endsWith('$')) {
    out = out.slice(1, -1).trim();
  }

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
    /\b([0-9a-zA-Z]+(?:_[0-9a-zA-Z]+)?(?:\^[0-9a-zA-Z_]+)?)\s*\/\s*([0-9a-zA-Z]+(?:_[0-9a-zA-Z]+)?(?:\^[0-9a-zA-Z_]+)?)\b/g,
    '\\frac{$1}{$2}'
  );

  return out.replace(/\s{2,}/g, ' ').trim();
}

/**
 * Checks whether an un-delimited string is a standalone mathematical calculation/equation
 * (contains no lowercase French prose words of 3+ letters outside math function names).
 */
export function isStandaloneMathCalculation(str: string): boolean {
  const s = str.trim();
  if (!s || s.length > 180) return false;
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

          // 3a. Equations/inequalities with =, ≤, ≥, ≠, <, >, ⇒, ⇔
          let p = part.replace(
            /(?:[0-9a-zA-Z₀₁₂₃₄₅₆₇₈₉ᵢⱼₖₙₘ⁰¹²³⁴⁵⁶⁷⁸⁹αβγδθλμπσωΔ∑∏∫±()[\]+\-*/.,']+\s*(?:=|≤|≥|≠|<|>|⇒|⇔)\s*)+[0-9a-zA-Z₀₁₂₃₄₅₆₇₈₉ᵢⱼₖₙₘ⁰¹²³⁴⁵⁶⁷⁸⁹αβγδθλμπσωΔ∑∏∫±()[\]+\-*/.,']+/g,
            (match) => {
              const trimmedMatch = match.trim();
              if (!isStandaloneMathCalculation(trimmedMatch)) {
                return match;
              }
              return `$${convertPlainMathToLatex(trimmedMatch)}$`;
            }
          );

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
                  /[∑∏∫]?[0-9a-zA-ZαβγδθλμπσωΔ]+(?:[₀₁₂₃₄₅₆₇₈₉ᵢⱼₖₙₘₐₑₒₓₚ⁰¹²³⁴⁵⁶⁷⁸⁹]+)+/g,
                  (m) => `$${convertPlainMathToLatex(m)}$`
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

const KATEX_OPTIONS = { throwOnError: false, strict: 'ignore' as const, trust: false };

function renderKatex(latex: string, displayMode: boolean): string | null {
  try {
    return katex.renderToString(cleanTeX(latex), { ...KATEX_OPTIONS, displayMode });
  } catch {
    return null;
  }
}

const DisplayFormula: React.FC<{ latex: string }> = ({ latex }) => {
  const source = convertPlainMathToLatex(latex);
  const html = renderKatex(source, true);
  if (html === null) {
    return (
      <code className="block my-2 p-2 bg-[#FAF9F5] rounded text-xs font-mono">{source}</code>
    );
  }
  return (
    <span
      className="block my-2.5 py-3 px-4 rounded-xl bg-[#FAF9F5] border border-[#E4E2DC] overflow-x-auto text-center"
      dangerouslySetInnerHTML={{ __html: html }}
    />
  );
};

const InlineFormula: React.FC<{ latex: string }> = ({ latex }) => {
  const html = renderKatex(latex, false);
  if (html === null) {
    return (
      <code className="px-1 py-0.5 bg-[#FAF9F5] rounded text-xs font-mono">{latex}</code>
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
            className="px-1.5 py-0.5 rounded-md bg-[#F3F2EE] border border-[#E4E2DC] font-mono text-xs text-[#111418]"
          >
            {node.value}
          </code>
        );
      case 'strong':
        return (
          <strong key={key} className="font-bold text-[#111418]">
            {renderInlineNodes(node.children, key)}
          </strong>
        );
      case 'em':
        return (
          <em key={key} className="italic text-[#1E293B]">
            {renderInlineNodes(node.children, key)}
          </em>
        );
      case 'strongEm':
        return (
          <strong key={key} className="font-bold italic text-[#111418]">
            {renderInlineNodes(node.children, key)}
          </strong>
        );
      case 'link': {
        const external = /^https?:\/\//i.test(node.href);
        return (
          <a
            key={key}
            href={node.href}
            className="font-semibold text-[#15803D] underline decoration-[#86EFAC] underline-offset-2 hover:text-[#166534]"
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
  1: 'font-display text-lg sm:text-xl font-extrabold tracking-tight text-[#111418] pt-4 first:pt-0',
  2: 'font-display text-base sm:text-lg font-extrabold tracking-tight text-[#111418] pt-4 pb-1 first:pt-0 border-b border-[#EFECE6]',
  3: 'font-display text-sm sm:text-base font-bold text-[#1E293B] pt-3 first:pt-0 flex items-center gap-2',
  4: 'font-display text-sm font-bold text-[#1E293B] pt-2 first:pt-0',
  5: 'text-sm font-semibold text-[#334155] pt-2 first:pt-0',
  6: 'text-xs font-semibold uppercase tracking-wider text-[#64748B] pt-2 first:pt-0',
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
          className="my-3 p-3.5 rounded-2xl bg-[#FAF9F5] border border-[#E4E2DC] font-mono text-xs text-[#1E293B] overflow-x-auto leading-relaxed"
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
      elements.push(<hr key={`hr-${i}`} className="my-4 border-t-2 border-dashed border-[#E4E2DC]" />);
      i++;
      continue;
    }

    // 3. Titres # à ######
    const heading = matchHeading(trimmed);
    if (heading) {
      const Tag = (`h${Math.min(6, heading.level + 1)}`) as 'h2' | 'h3' | 'h4' | 'h5' | 'h6';
      elements.push(
        <Tag key={`h-${i}`} className={HEADING_STYLES[heading.level]}>
          {heading.level === 3 && <span className="w-1.5 h-1.5 rounded-full bg-[#15803D] shrink-0" />}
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
          className="my-2.5 p-3.5 sm:p-4 rounded-2xl bg-[#F0FDF4] border-l-4 border-[#15803D] text-sm text-[#14532D] space-y-1.5"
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
          <div key={`table-${i}`} className="my-3 overflow-x-auto rounded-2xl border-2 border-[#E4E2DC]">
            <table className="w-full text-left border-collapse text-xs sm:text-sm">
              <thead>
                <tr className="bg-[#FAF9F5] border-b-2 border-[#E4E2DC]">
                  {pad(headerRow).map((cell, cIdx) => (
                    <th key={cIdx} className="py-2.5 px-3.5 font-display font-bold text-[#111418]">
                      {renderCell(cell, `th-${i}-${cIdx}`)}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody className="divide-y divide-[#E4E2DC] bg-white">
                {bodyRows.map((row, rIdx) => (
                  <tr key={rIdx} className="hover:bg-[#FAF9F5]/60">
                    {pad(row).map((cell, cIdx) => (
                      <td key={cIdx} className="py-2.5 px-3.5 text-[#334155] leading-relaxed">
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
              className="flex items-start gap-2.5 text-sm sm:text-base text-[#1E293B] leading-relaxed"
            >
              <span className="w-1.5 h-1.5 rounded-full bg-[#15803D] mt-2 shrink-0" />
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
              className="flex items-start gap-2.5 text-sm sm:text-base text-[#1E293B] leading-relaxed"
            >
              <span className="font-mono text-xs font-bold text-[#15803D] bg-[#F0FDF4] border border-[#BBF7D0] rounded-md px-1.5 py-0.5 mt-0.5 shrink-0">
                {item.n}
              </span>
              <div className="flex-1 min-w-0">{renderInline(item.text, `ol-${i}-${idx}`)}</div>
            </li>
          ))}
        </ol>
      );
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
          <div className="text-sm sm:text-base font-semibold text-[#1E293B]">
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
      <p key={`p-${i}`} className="text-sm sm:text-base text-[#1E293B] leading-relaxed">
        {renderInline(trimmed, `p-${i}`)}
      </p>
    );
    i++;
  }

  return <div className={`space-y-3 ${className}`}>{elements}</div>;
};
