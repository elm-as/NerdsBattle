/**
 * Analyse pure des schémas Mermaid `graph` / `flowchart` (TD, LR...).
 * Porté de l'ancien MermaidFlowCard Flutter : connecteurs `-->`, `-.->`, `==>`, `---`,
 * libellés `-- texte -->` et `-->|texte|`, arêtes enchaînées `A --> B --> C`,
 * formes `[ ]`, `( )`, `{ }`, `(( ))`, `([ ])`, `[[ ]]`, `{{ }}`, libellés entre guillemets.
 */

export interface MermaidGraph {
  /** Libellé par identifiant, dans l'ordre d'apparition. */
  nodes: Map<string, string>;
  edges: Array<{ from: string; to: string; label?: string; style: 'solid' | 'dotted' | 'thick' }>;
  children: Map<string, string[]>;
  incoming: Set<string>;
}

const SHAPES: Array<[string, string]> = [
  ['[[', ']]'],
  ['((', '))'],
  ['([', '])'],
  ['[(', ')]'],
  ['{{', '}}'],
  ['[/', '/]'],
  ['[\\', '\\]'],
  ['[', ']'],
  ['(', ')'],
  ['{', '}'],
  ['>', ']'],
];

const DIRECTIVES = /^(?:graph|flowchart|classDef|class|style|linkStyle|click|subgraph|end|direction)\b/i;

const LABELED_ARROWS: Array<[RegExp, MermaidGraph['edges'][number]['style']]> = [
  [/^\s*--\s*([^\-\n>|][^\n>|]*?)\s*-{2,}>\s*/, 'solid'],
  [/^\s*-\.\s*([^.\n>|][^\n>|]*?)\s*\.+->\s*/, 'dotted'],
  [/^\s*==\s*([^=\n>|][^\n>|]*?)\s*={2,}>\s*/, 'thick'],
];
const PLAIN_ARROW = /^\s*(-{2,}>|-\.+->|={2,}>|-{3,}|-\.+-|={3,}|--o|--x)\s*(?:\|([^|\n]+)\|\s*)?/;

function cleanLabel(raw: string | undefined): string | undefined {
  if (raw === undefined) return undefined;
  let s = raw.trim();
  if (s.length >= 2 && ((s.startsWith('"') && s.endsWith('"')) || (s.startsWith("'") && s.endsWith("'")))) {
    s = s.slice(1, -1);
  }
  s = s.replace(/<br\s*\/?>/gi, ' ').replace(/#quot;/g, '"').trim();
  return s || undefined;
}

function readNode(line: string, pos: number): { id: string; label?: string; next: number } | null {
  const rest = line.slice(pos);
  const lead = rest.match(/^\s*/)![0].length;
  const idMatch = rest.slice(lead).match(/^[A-Za-z0-9_À-ſ]+/);
  if (!idMatch) return null;
  const id = idMatch[0];
  const afterId = pos + lead + id.length;
  for (const [open, close] of SHAPES) {
    if (!line.startsWith(open, afterId)) continue;
    const bodyStart = afterId + open.length;
    // Libellé entre guillemets : la fermeture est cherchée après le guillemet final.
    let searchFrom = bodyStart;
    const q = line[bodyStart];
    if (q === '"') {
      const endQuote = line.indexOf('"', bodyStart + 1);
      if (endQuote !== -1) searchFrom = endQuote + 1;
    }
    const closeIdx = line.indexOf(close, searchFrom);
    if (closeIdx === -1) continue;
    return { id, label: cleanLabel(line.slice(bodyStart, closeIdx)), next: closeIdx + close.length };
  }
  return { id, next: afterId };
}

function readConnector(
  line: string,
  pos: number
): { label?: string; style: MermaidGraph['edges'][number]['style']; next: number } | null {
  const rest = line.slice(pos);
  for (const [re, style] of LABELED_ARROWS) {
    const m = rest.match(re);
    if (m) return { label: cleanLabel(m[1]), style, next: pos + m[0].length };
  }
  const m = rest.match(PLAIN_ARROW);
  if (!m) return null;
  const style = m[1].includes('.') ? 'dotted' : m[1].startsWith('=') ? 'thick' : 'solid';
  return { label: cleanLabel(m[2]), style, next: pos + m[0].length };
}

/** `A --> B; B --> C` : coupe sur `;` seulement hors libellés (crochets, parenthèses, guillemets, `|...|`). */
function splitStatements(line: string): string[] {
  const out: string[] = [];
  let depth = 0;
  let quote = false;
  let pipe = false;
  let cur = '';
  for (const ch of line) {
    if (ch === '"') quote = !quote;
    else if (!quote && ch === '|') pipe = !pipe;
    else if (!quote && !pipe && '[({'.includes(ch)) depth++;
    else if (!quote && !pipe && '])}'.includes(ch)) depth = Math.max(0, depth - 1);
    if (ch === ';' && depth === 0 && !quote && !pipe) {
      out.push(cur);
      cur = '';
    } else cur += ch;
  }
  out.push(cur);
  return out;
}

export function parseMermaidGraph(code: string): MermaidGraph {
  const graph: MermaidGraph = { nodes: new Map(), edges: [], children: new Map(), incoming: new Set() };
  const register = (id: string, label?: string) => {
    if (label !== undefined) graph.nodes.set(id, label);
    else if (!graph.nodes.has(id)) graph.nodes.set(id, id);
  };

  const raw = !code.includes('\n') && code.includes('\\n') ? code.replace(/\\n/g, '\n') : code;
  for (const rawLine of raw.split(/\r?\n/).flatMap(splitStatements)) {
    const line = rawLine.trim();
    if (!line || line.startsWith('%%') || DIRECTIVES.test(line)) continue;

    let from = readNode(line, 0);
    if (!from) continue;
    register(from.id, from.label);
    let pos = from.next;
    // Arêtes enchaînées : A --> B -- oui --> C
    for (;;) {
      const conn = readConnector(line, pos);
      if (!conn) break;
      const to = readNode(line, conn.next);
      if (!to) break;
      register(to.id, to.label);
      graph.edges.push({ from: from.id, to: to.id, label: conn.label, style: conn.style });
      const list = graph.children.get(from.id) ?? [];
      if (!list.includes(to.id)) list.push(to.id);
      graph.children.set(from.id, list);
      if (to.id !== from.id) graph.incoming.add(to.id);
      from = to;
      pos = to.next;
    }
  }
  return graph;
}

export function edgeLabel(graph: MermaidGraph, from: string, to: string): string | undefined {
  return graph.edges.find((e) => e.from === from && e.to === to)?.label;
}

/** Racines : nœuds sans arête entrante ; à défaut (graphe cyclique), le premier nœud. */
export function graphRoots(graph: MermaidGraph): string[] {
  const roots = [...graph.nodes.keys()].filter((id) => !graph.incoming.has(id) && graph.children.has(id));
  if (roots.length) return roots;
  const first = graph.nodes.keys().next();
  return first.done ? [] : [first.value];
}

/**
 * Chaîne linéaire (A → B → C, un seul successeur partout) depuis une racine unique :
 * renvoie l'ordre des étapes, sinon `null`. Un cycle arrête la chaîne.
 */
export function linearChain(graph: MermaidGraph): string[] | null {
  const roots = graphRoots(graph);
  if (roots.length !== 1) return null;
  for (const kids of graph.children.values()) if (kids.length > 1) return null;
  const order: string[] = [];
  const seen = new Set<string>();
  let current: string | undefined = roots[0];
  while (current !== undefined && !seen.has(current)) {
    seen.add(current);
    order.push(current);
    current = graph.children.get(current)?.[0];
  }
  return order.length > 1 ? order : null;
}
