import React from 'react';
import katex from 'katex';
import { ArrowDown, GitBranch } from 'lucide-react';
import { evaluateExpression } from '../logic/mathEvaluator';
import {
  edgeLabel,
  graphRoots,
  linearChain,
  parseMermaidGraph,
  type MermaidGraph,
} from '../logic/mermaidGraph';
import type { MathGraphSpec } from '../logic/mathGraphSpec';

export { parseMathGraphJson } from '../logic/mathGraphSpec';
export type { MathGraphSpec } from '../logic/mathGraphSpec';

function formatGraphLegendLabel(rawLabel: string): React.ReactNode {
  // Separate optional French prefix word (e.g. "Ellipse x²/9+y²/4=1" -> prefix "Ellipse", math "x²/9+y²/4=1")
  const match = rawLabel.match(/^([A-Za-zÀ-ÿ\s]{2,20}?)\s+([0-9a-zA-Z₀₁₂₃₄₅₆₇₈₉⁰¹²³⁴⁵⁶⁷⁸⁹_^{}()[\]+\-*/=.,]+)$/);
  const prefix = match ? match[1].trim() : '';
  const mathExpr = match ? match[2].trim() : rawLabel;

  // Convert Unicode superscripts/subscripts and simple fractions A/B to LaTeX
  const latex = mathExpr
    .replace(/⁰/g, '^0')
    .replace(/¹/g, '^1')
    .replace(/²/g, '^2')
    .replace(/³/g, '^3')
    .replace(/⁴/g, '^4')
    .replace(/ₙ/g, '_n')
    .replace(/₀/g, '_0')
    .replace(/₁/g, '_1')
    .replace(/₂/g, '_2')
    .replace(
      /\b([0-9a-zA-Z]+(?:_[0-9a-zA-Z]+)?(?:\^[0-9a-zA-Z_]+)?)\s*\/\s*([0-9a-zA-Z]+(?:_[0-9a-zA-Z]+)?(?:\^[0-9a-zA-Z_]+)?)\b/g,
      '\\frac{$1}{$2}'
    );

  if (/[=^_\\frac]/.test(latex)) {
    try {
      const html = katex.renderToString(latex, {
        displayMode: false,
        throwOnError: false,
      });
      return (
        <span className="inline-flex items-center gap-1.5">
          {prefix && <span>{prefix}</span>}
          <span dangerouslySetInnerHTML={{ __html: html }} />
        </span>
      );
    } catch {
      return rawLabel;
    }
  }
  return rawLabel;
}

function formatNumberTick(n: number): string {
  if (Math.abs(n) >= 1000000) return `${(n / 1000000).toFixed(1)}M`;
  if (Math.abs(n) >= 10000) return `${Math.round(n / 1000)}k`;
  if (Number.isInteger(n)) return String(n);
  return Number(n.toFixed(1)).toString();
}

export const MathGraphCard: React.FC<{ spec: MathGraphSpec }> = ({ spec }) => {
  const type = spec.type || 'points';
  const title = spec.title || 'Représentation graphique';

  // 1. PIE CHART
  if (type === 'pie' && Array.isArray(spec.segments) && spec.segments.length > 0) {
    const total = spec.segments.reduce((acc, s) => acc + Math.max(0, s.value), 0) || 1;
    let cumulativeAngle = -Math.PI / 2;
    const cx = 90;
    const cy = 90;
    const r = 68;

    return (
      <div className="my-4 p-4 rounded-2xl bg-[#FAF9F5] border-2 border-[#E4E2DC] space-y-3">
        <div className="font-display font-extrabold text-xs sm:text-sm text-[#111418]">
          {title}
        </div>
        <div className="flex flex-col sm:flex-row items-center gap-4">
          <svg viewBox="0 0 180 180" className="w-36 h-36 shrink-0">
            {spec.segments.map((seg, i) => {
              const frac = Math.max(0, seg.value) / total;
              const angle = frac * Math.PI * 2;
              const startX = cx + r * Math.cos(cumulativeAngle);
              const startY = cy + r * Math.sin(cumulativeAngle);
              const endX = cx + r * Math.cos(cumulativeAngle + angle);
              const endY = cy + r * Math.sin(cumulativeAngle + angle);
              const largeArc = angle > Math.PI ? 1 : 0;
              cumulativeAngle += angle;
              const color =
                seg.color ||
                ['#15803D', '#3B82F6', '#F59E0B', '#8B5CF6', '#EC4899'][i % 5];

              if (frac >= 0.999) {
                return <circle key={i} cx={cx} cy={cy} r={r} fill={color} />;
              }
              return (
                <path
                  key={i}
                  d={`M ${cx} ${cy} L ${startX} ${startY} A ${r} ${r} 0 ${largeArc} 1 ${endX} ${endY} Z`}
                  fill={color}
                  stroke="#FFFFFF"
                  strokeWidth="2"
                />
              );
            })}
            <circle cx={cx} cy={cy} r={28} fill="#FAF9F5" />
          </svg>

          <div className="flex-1 grid grid-cols-1 gap-1.5 w-full">
            {spec.segments.map((seg, i) => {
              const color =
                seg.color ||
                ['#15803D', '#3B82F6', '#F59E0B', '#8B5CF6', '#EC4899'][i % 5];
              const pct = Math.round((seg.value / total) * 100);
              return (
                <div
                  key={i}
                  className="flex items-center justify-between gap-2 px-3 py-1.5 rounded-xl bg-white border border-[#E4E2DC] text-xs"
                >
                  <div className="flex items-center gap-2 min-w-0">
                    <span
                      className="w-3 h-3 rounded-sm shrink-0"
                      style={{ backgroundColor: color }}
                    />
                    <span className="font-semibold text-[#111418] truncate">
                      {seg.label}
                    </span>
                  </div>
                  <span className="font-mono font-bold text-[#525866] shrink-0">
                    {seg.value} ({pct}%)
                  </span>
                </div>
              );
            })}
          </div>
        </div>
      </div>
    );
  }

  // 2. HISTOGRAM / BAR CHART
  if (type === 'histogram' && Array.isArray(spec.bars) && spec.bars.length > 0) {
    const maxVal =
      spec.yRange?.[1] ??
      Math.max(...spec.bars.map((b) => b.value), 1) * 1.15;

    return (
      <div className="my-4 p-4 rounded-2xl bg-[#FAF9F5] border-2 border-[#E4E2DC] space-y-3">
        <div className="flex items-center justify-between gap-2">
          <span className="font-display font-extrabold text-xs sm:text-sm text-[#111418]">
            {title}
          </span>
          {spec.yLabel && (
            <span className="text-[11px] font-mono text-[#64748B]">
              {spec.yLabel}
            </span>
          )}
        </div>

        <div className="space-y-2 pt-1">
          {spec.bars.map((bar, idx) => {
            const pct = Math.min(100, Math.max(4, (bar.value / maxVal) * 100));
            const color =
              bar.color && bar.color !== '#000000'
                ? bar.color
                : ['#15803D', '#3B82F6', '#F59E0B', '#8B5CF6', '#EF4444', '#64748B'][
                    idx % 6
                  ];
            return (
              <div key={idx} className="space-y-1">
                <div className="flex items-center justify-between text-xs">
                  <span className="font-semibold text-[#1E293B] truncate">
                    {bar.label}
                  </span>
                  <span className="font-mono font-bold text-[#111418]">
                    {bar.value}
                  </span>
                </div>
                <div className="w-full h-3 bg-white border border-[#E4E2DC] rounded-full overflow-hidden">
                  <div
                    className="h-full rounded-full"
                    style={{ width: `${pct}%`, backgroundColor: color }}
                  />
                </div>
              </div>
            );
          })}
        </div>
      </div>
    );
  }

  // 3. CARTESIAN 2D PLOT (points, function, sequence)
  const width = 360;
  const height = 240;
  const padLeft = 42;
  const padRight = 20;
  const padTop = 20;
  const padBottom = 34;
  const plotW = width - padLeft - padRight;
  const plotH = height - padTop - padBottom;

  const [xMin, xMax] =
    type === 'sequence'
      ? spec.nRange ?? spec.xRange ?? [0, 10]
      : spec.xRange ?? [-5, 5];
  const [yMin, yMax] = spec.yRange ?? [-5, 5];

  const safeXSpan = Math.max(1e-6, xMax - xMin);
  const safeYSpan = Math.max(1e-6, yMax - yMin);

  const toSvgX = (x: number) => padLeft + ((x - xMin) / safeXSpan) * plotW;
  const toSvgY = (y: number) =>
    padTop + plotH - ((y - yMin) / safeYSpan) * plotH;

  // Generate 5 ticks on X and Y
  const xTicks = Array.from({ length: 5 }, (_, i) => xMin + (i * safeXSpan) / 4);
  const yTicks = Array.from({ length: 5 }, (_, i) => yMin + (i * safeYSpan) / 4);

  const zeroX = xMin <= 0 && xMax >= 0 ? toSvgX(0) : null;
  const zeroY = yMin <= 0 && yMax >= 0 ? toSvgY(0) : null;

  const allPoints = [...(spec.points ?? [])];
  if (spec.meanPoint && Number.isFinite(spec.meanPoint.x) && Number.isFinite(spec.meanPoint.y)) {
    allPoints.push(spec.meanPoint);
  }

  return (
    <div className="my-4 p-3.5 sm:p-4 rounded-2xl bg-[#FAF9F5] border-2 border-[#E4E2DC] space-y-2.5">
      <div className="flex items-center justify-between gap-2">
        <div className="font-display font-extrabold text-xs sm:text-sm text-[#111418]">
          {title}
        </div>
        {(spec.xLabel || spec.yLabel) && (
          <div className="text-[10px] font-mono text-[#64748B] shrink-0">
            {spec.xLabel ? `x: ${spec.xLabel}` : ''}
            {spec.xLabel && spec.yLabel ? ' · ' : ''}
            {spec.yLabel ? `y: ${spec.yLabel}` : ''}
          </div>
        )}
      </div>

      <div className="bg-white border border-[#E4E2DC] rounded-xl p-2 overflow-hidden">
        <svg
          viewBox={`0 0 ${width} ${height}`}
          className="w-full h-auto block select-none"
          role="img"
          aria-label={title}
        >
          <defs>
            <clipPath id={`clip-${title.replace(/[^a-zA-Z0-9]/g, '')}`}>
              <rect x={padLeft} y={padTop} width={plotW} height={plotH} />
            </clipPath>
          </defs>

          {/* Grid lines */}
          {xTicks.map((xt, i) => {
            const sx = toSvgX(xt);
            return (
              <g key={`gx-${i}`}>
                <line
                  x1={sx}
                  y1={padTop}
                  x2={sx}
                  y2={padTop + plotH}
                  stroke="#F1F5F9"
                  strokeWidth="1"
                />
                <text
                  x={sx}
                  y={height - 10}
                  textAnchor="middle"
                  fontSize="9"
                  fill="#64748B"
                  fontFamily="monospace"
                >
                  {formatNumberTick(xt)}
                </text>
              </g>
            );
          })}

          {yTicks.map((yt, i) => {
            const sy = toSvgY(yt);
            return (
              <g key={`gy-${i}`}>
                <line
                  x1={padLeft}
                  y1={sy}
                  x2={padLeft + plotW}
                  y2={sy}
                  stroke="#F1F5F9"
                  strokeWidth="1"
                />
                <text
                  x={padLeft - 6}
                  y={sy + 3}
                  textAnchor="end"
                  fontSize="9"
                  fill="#64748B"
                  fontFamily="monospace"
                >
                  {formatNumberTick(yt)}
                </text>
              </g>
            );
          })}

          {/* Border Box */}
          <rect
            x={padLeft}
            y={padTop}
            width={plotW}
            height={plotH}
            fill="none"
            stroke="#CBD5E1"
            strokeWidth="1"
          />

          {/* Zero Axes if inside range */}
          {zeroX !== null && (
            <line
              x1={zeroX}
              y1={padTop}
              x2={zeroX}
              y2={padTop + plotH}
              stroke="#94A3B8"
              strokeWidth="1.2"
            />
          )}
          {zeroY !== null && (
            <line
              x1={padLeft}
              y1={zeroY}
              x2={padLeft + plotW}
              y2={zeroY}
              stroke="#94A3B8"
              strokeWidth="1.2"
            />
          )}

          {/* Clipped Plot Area */}
          <g clipPath={`url(#clip-${title.replace(/[^a-zA-Z0-9]/g, '')})`}>
            {/* Continuous Functions */}
            {Array.isArray(spec.functions) &&
              spec.functions.map((fn, fIdx) => {
                const samples = 120;
                const dMin = fn.domain?.[0] ?? xMin;
                const dMax = fn.domain?.[1] ?? xMax;
                const color =
                  fn.color ||
                  ['#15803D', '#2563EB', '#D97706', '#9333EA'][fIdx % 4];
                const segments: string[] = [];
                let penDown = false;
                let prevY: number | null = null;

                for (let s = 0; s <= samples; s++) {
                  const xv = dMin + (s / samples) * (dMax - dMin);
                  const yv = evaluateExpression(fn.expression, xv);
                  if (
                    yv === null ||
                    yv < yMin - safeYSpan * 2 ||
                    yv > yMax + safeYSpan * 2
                  ) {
                    penDown = false;
                    continue;
                  }
                  // Asymptote verticale (1/x, tan x) : on lève le crayon au lieu de relier -∞ à +∞.
                  if (penDown && prevY !== null && Math.abs(yv - prevY) > safeYSpan) {
                    penDown = false;
                  }
                  prevY = yv;
                  const sx = toSvgX(xv).toFixed(1);
                  const sy = toSvgY(yv).toFixed(1);
                  segments.push(`${penDown ? 'L' : 'M'} ${sx} ${sy}`);
                  penDown = true;
                }

                return (
                  <path
                    key={`fn-${fIdx}`}
                    d={segments.join(' ')}
                    fill="none"
                    stroke={color}
                    strokeWidth="2.2"
                    strokeLinecap="round"
                  />
                );
              })}

            {/* Discrete Sequences */}
            {Array.isArray(spec.sequences) &&
              spec.sequences.map((seq, sIdx) => {
                const color =
                  seq.color ||
                  ['#15803D', '#2563EB', '#EF4444', '#8B5CF6'][sIdx % 4];
                const nStart = Math.ceil(xMin);
                const nEnd = Math.floor(xMax);
                const pts: Array<{ sx: number; sy: number }> = [];

                for (let n = nStart; n <= nEnd; n++) {
                  const yv = evaluateExpression(seq.expression, n);
                  if (yv !== null) {
                    pts.push({ sx: toSvgX(n), sy: toSvgY(yv) });
                  }
                }

                return (
                  <g key={`seq-${sIdx}`}>
                    {pts.length > 1 && (
                      <polyline
                        fill="none"
                        stroke={color}
                        strokeWidth="1.5"
                        strokeDasharray="3 3"
                        points={pts.map((p) => `${p.sx},${p.sy}`).join(' ')}
                      />
                    )}
                    {pts.map((p, pIdx) => (
                      <circle
                        key={pIdx}
                        cx={p.sx}
                        cy={p.sy}
                        r={3.5}
                        fill={color}
                        stroke="#FFFFFF"
                        strokeWidth="1"
                      />
                    ))}
                  </g>
                );
              })}

            {/* Connect points polygon/line if multiple weighted points (e.g. Barycentre triangle) */}
            {type !== 'sequence' && allPoints.length >= 3 && (
              <polygon
                points={allPoints
                  .slice(0, 3)
                  .map((p) => `${toSvgX(p.x)},${toSvgY(p.y)}`)
                  .join(' ')}
                fill="#15803D"
                fillOpacity="0.06"
                stroke="#15803D"
                strokeWidth="1.2"
                strokeDasharray="3 3"
              />
            )}

            {/* Plotted Points */}
            {allPoints.map((pt, idx) => {
              if (!Number.isFinite(pt.x) || !Number.isFinite(pt.y)) return null;
              const sx = toSvgX(pt.x);
              const sy = toSvgY(pt.y);
              const isG =
                pt.label?.startsWith('G') ||
                pt.color === 'red' ||
                pt.color === '#ff0000';
              const fill = isG ? '#DC2626' : pt.color || '#15803D';
              const radius = isG ? 5.5 : 4.2;

              return (
                <g key={`pt-${idx}`}>
                  <circle
                    cx={sx}
                    cy={sy}
                    r={radius}
                    fill={fill}
                    stroke="#FFFFFF"
                    strokeWidth="1.5"
                  />
                  {pt.label && (
                    <text
                      x={sx + 7}
                      y={sy - 6}
                      fontSize="10"
                      fontWeight="bold"
                      fill={isG ? '#B91C1C' : '#111418'}
                    >
                      {pt.label}
                      {pt.coefficient !== undefined
                        ? ` (coef ${pt.coefficient})`
                        : ''}
                    </text>
                  )}
                </g>
              );
            })}
          </g>
        </svg>
      </div>

      {/* Legend for Functions / Sequences */}
      {((spec.functions && spec.functions.length > 0) ||
        (spec.sequences && spec.sequences.length > 0)) && (
        <div className="flex flex-wrap gap-2 pt-0.5">
          {(spec.functions ?? []).map((fn, i) => {
            // Skip duplicate negative branch if author explicitly set name: "" or label: ""
            if (fn.name === '' || fn.label === '') {
              return null;
            }
            const rawLabel = (fn.name ?? fn.label ?? fn.expression).trim();
            if (!rawLabel) return null;

            const color =
              fn.color || ['#15803D', '#2563EB', '#D97706', '#9333EA'][i % 4];
            return (
              <span
                key={`leg-f-${i}`}
                className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-xl bg-white border border-[#E4E2DC] text-xs font-semibold text-[#111418]"
              >
                <span
                  className="w-2.5 h-2.5 rounded-full shrink-0"
                  style={{ backgroundColor: color }}
                />
                <span>{formatGraphLegendLabel(rawLabel)}</span>
              </span>
            );
          })}
          {(spec.sequences ?? []).map((seq, i) => {
            if (seq.name === '') return null;
            const rawLabel = (seq.name ?? seq.expression).trim();
            if (!rawLabel) return null;
            const color =
              seq.color || ['#15803D', '#2563EB', '#EF4444', '#8B5CF6'][i % 4];
            return (
              <span
                key={`leg-s-${i}`}
                className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-xl bg-white border border-[#E4E2DC] text-xs font-semibold text-[#111418]"
              >
                <span
                  className="w-2.5 h-2.5 rounded-full shrink-0"
                  style={{ backgroundColor: color }}
                />
                <span>{formatGraphLegendLabel(rawLabel)}</span>
              </span>
            );
          })}
        </div>
      )}
    </div>
  );
};

/**
 * Rend les schémas Mermaid `graph` / `flowchart` (chaîne d'étapes ou arbre) et `timeline`.
 */
export const MermaidDiagramCard: React.FC<{
  code: string;
  /** Rendu d'un libellé (formules `$...$` comprises) ; texte brut par défaut. */
  renderLabel?: (label: string) => React.ReactNode;
}> = ({ code, renderLabel = (t) => t }) => {
  const lines = code
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter(Boolean);

  if (lines[0]?.toLowerCase().startsWith('timeline')) {
    const titleLine = lines.find((l) => l.toLowerCase().startsWith('title '));
    const title = titleLine ? titleLine.slice(6).trim() : 'Chronologie';
    const periods: Array<{ period: string; items: string[] }> = [];

    for (const line of lines.slice(1)) {
      if (line.toLowerCase().startsWith('title ')) continue;
      if (!line.startsWith(':') && line.includes(':')) {
        const [p, firstItem] = line.split(':').map((s) => s.trim());
        periods.push({ period: p, items: firstItem ? [firstItem] : [] });
      } else if (line.startsWith(':') && periods.length > 0) {
        periods[periods.length - 1].items.push(line.slice(1).trim());
      }
    }

    return (
      <div className="my-4 p-4 rounded-2xl bg-[#FAF9F5] border-2 border-[#E4E2DC] space-y-3">
        <div className="font-display font-extrabold text-xs sm:text-sm text-[#111418]">
          {title}
        </div>
        <div className="space-y-2.5 border-l-2 border-[#15803D] pl-3.5 ml-1">
          {periods.map((p, idx) => (
            <div key={idx} className="space-y-0.5">
              <div className="font-mono text-xs font-extrabold text-[#15803D]">
                {p.period}
              </div>
              <div className="text-xs text-[#334155]">
                {p.items.join(' · ')}
              </div>
            </div>
          ))}
        </div>
      </div>
    );
  }

  // Schéma `graph` / `flowchart` : chaîne d'étapes ou arbre ramifié
  const graph = parseMermaidGraph(code);
  const label = (id: string) => renderLabel(graph.nodes.get(id) ?? id);

  if (graph.edges.length > 0) {
    const chain = linearChain(graph);
    return (
      <div className="my-4 rounded-2xl bg-[#FAF9F5] border-2 border-[#E4E2DC] overflow-hidden">
        <div className="flex items-center gap-2 px-4 py-2 border-b border-[#E4E2DC] bg-white">
          <GitBranch className="w-3.5 h-3.5 text-[#15803D]" aria-hidden />
          <span className="text-[11px] font-mono font-bold uppercase tracking-wider text-[#15803D]">
            Schéma de synthèse
          </span>
        </div>
        <div className="p-3.5 sm:p-4">
          {chain ? (
            <ol className="flex flex-col items-stretch">
              {chain.map((id, idx) => (
                <li key={id} className="flex flex-col items-center">
                  <div
                    className={`w-full flex items-center gap-2.5 px-3 py-2.5 rounded-xl border text-xs sm:text-sm font-semibold text-[#111418] ${
                      idx === 0 || idx === chain.length - 1
                        ? 'bg-[#F0FDF4] border-[#86EFAC]'
                        : 'bg-white border-[#E4E2DC]'
                    }`}
                  >
                    <span className="w-5 h-5 shrink-0 rounded-full bg-[#15803D] text-white text-[10px] font-mono font-bold flex items-center justify-center">
                      {idx + 1}
                    </span>
                    <span className="min-w-0 flex-1">{label(id)}</span>
                  </div>
                  {idx < chain.length - 1 && (
                    <EdgeConnector text={edgeLabel(graph, id, chain[idx + 1])} renderLabel={renderLabel} />
                  )}
                </li>
              ))}
            </ol>
          ) : (
            <div className="space-y-3">
              {graphRoots(graph).map((rootId) => (
                <MermaidBranch
                  key={rootId}
                  graph={graph}
                  nodeId={rootId}
                  depth={0}
                  visited={new Set()}
                  renderLabel={renderLabel}
                />
              ))}
            </div>
          )}
        </div>
      </div>
    );
  }

  return (
    <pre className="my-3 p-3.5 rounded-2xl bg-[#FAF9F5] border border-[#E4E2DC] font-mono text-xs text-[#1E293B] overflow-x-auto">
      {code}
    </pre>
  );
};

const EdgeConnector: React.FC<{ text?: string; renderLabel: (t: string) => React.ReactNode }> = ({
  text,
  renderLabel,
}) => (
  <div className="flex items-center gap-1.5 py-1 text-[#15803D]" aria-hidden={!text}>
    <ArrowDown className="w-4 h-4" />
    {text && (
      <span className="px-2 py-0.5 rounded-md bg-[#FEF9C3] border border-[#FDE68A] text-[11px] font-semibold text-[#713F12]">
        {renderLabel(text)}
      </span>
    )}
  </div>
);

const MAX_DEPTH = 6;

const MermaidBranch: React.FC<{
  graph: MermaidGraph;
  nodeId: string;
  depth: number;
  visited: Set<string>;
  edgeText?: string;
  renderLabel: (t: string) => React.ReactNode;
}> = ({ graph, nodeId, depth, visited, edgeText, renderLabel }) => {
  const nextVisited = new Set(visited).add(nodeId);
  // Un cycle (C --> A) ou une profondeur excessive arrête la descente.
  const kids = depth >= MAX_DEPTH ? [] : (graph.children.get(nodeId) ?? []).filter((k) => !nextVisited.has(k));
  const leaves = kids.filter((k) => !(graph.children.get(k) ?? []).some((g) => !nextVisited.has(g) && g !== k));
  const branches = kids.filter((k) => !leaves.includes(k));
  const isRoot = depth === 0;

  return (
    <div
      className={
        isRoot
          ? 'space-y-2.5'
          : `p-3 rounded-xl border space-y-2 ${depth % 2 ? 'bg-white border-[#E4E2DC]' : 'bg-[#FAF9F5] border-[#E4E2DC]'}`
      }
    >
      {edgeText && (
        <span className="inline-block px-2 py-0.5 rounded-md bg-[#FEF9C3] border border-[#FDE68A] text-[11px] font-semibold text-[#713F12]">
          {renderLabel(edgeText)}
        </span>
      )}
      <div
        className={
          isRoot
            ? 'px-3 py-2.5 rounded-xl bg-[#F0FDF4] border-2 border-[#15803D] text-center font-display font-extrabold text-xs sm:text-sm text-[#14532D]'
            : 'font-display font-extrabold text-xs sm:text-sm text-[#111418]'
        }
      >
        {renderLabel(graph.nodes.get(nodeId) ?? nodeId)}
      </div>
      {leaves.length > 0 && (
        <div className="flex flex-wrap gap-1.5">
          {leaves.map((leaf) => {
            const via = edgeLabel(graph, nodeId, leaf);
            return (
              <span
                key={leaf}
                className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg bg-[#F0FDF4] border border-[#BBF7D0] text-xs font-semibold text-[#14532D] max-w-full"
              >
                <span aria-hidden>→</span>
                {via && <span className="text-[#713F12]">{renderLabel(via)} :</span>}
                <span className="min-w-0">{renderLabel(graph.nodes.get(leaf) ?? leaf)}</span>
              </span>
            );
          })}
        </div>
      )}
      {branches.length > 0 && (
        <div className={isRoot ? 'space-y-2' : 'space-y-2 pl-2 border-l-2 border-[#BBF7D0]'}>
          {branches.map((child) => (
            <MermaidBranch
              key={child}
              graph={graph}
              nodeId={child}
              depth={depth + 1}
              visited={nextVisited}
              edgeText={edgeLabel(graph, nodeId, child)}
              renderLabel={renderLabel}
            />
          ))}
        </div>
      )}
    </div>
  );
};
