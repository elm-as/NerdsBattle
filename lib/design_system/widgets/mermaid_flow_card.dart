import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import '../logic/math_tex_sanitizer.dart';
import 'math_inline_text.dart';
import 'math_markdown_blocks.dart';

/// Rendu visuel structuré des schémas `mermaid` (`graph TD` / `LR` / `flowchart`)
/// supportant connecteurs (`-->`, `-.->`, `==>`, `-- texte -->`), formes variées,
/// arêtes chaînées, labels d'arêtes, profondeur récursive et formules `$...$`.
class MermaidFlowCard extends StatelessWidget {
  const MermaidFlowCard({super.key, required this.rawCode});

  final String rawCode;

  static const _shapePairs = [
    ('[[', ']]'),
    ('((', '))'),
    ('([', '])'),
    ('{{', '}}'),
    ('[', ']'),
    ('(', ')'),
    ('{', '}'),
  ];

  static final _idRegex = RegExp(r'^[A-Za-z0-9_]+');
  static final _labeledArrowRegexes = [
    RegExp(r'^\s*--\s*([^-\n>|]+?)\s*-->\s*'),
    RegExp(r'^\s*-\.\s*([^.\n>|]+?)\s*\.->\s*'),
    RegExp(r'^\s*==\s*([^=\n>|]+?)\s*==>\s*'),
  ];
  static final _plainArrowRegex = RegExp(
    r'^\s*(?:-->|-.->|==>|---|-\.-|===)\s*(?:\|([^|\n]+)\|\s*)?',
  );

  @override
  Widget build(BuildContext context) {
    final parsed = _parseGraph(rawCode);
    if (parsed.nodes.isEmpty || parsed.childrenByParent.isEmpty) {
      return MarkdownCodeBlock(code: rawCode.trim(), language: 'mermaid');
    }

    final roots = parsed.nodes.keys
        .where((id) => !parsed.incomingIds.contains(id))
        .toList();
    final rootId = roots.isNotEmpty ? roots.first : parsed.nodes.keys.first;
    final primaryBranches = parsed.childrenByParent[rootId] ?? const <String>[];

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.border, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(),
          Padding(
            padding: const EdgeInsets.all(14),
            child: _isLinearChain(parsed, rootId)
                ? _buildLinearFlow(parsed, rootId)
                : _buildBranchingTree(parsed, rootId, primaryBranches),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: const BoxDecoration(
        color: AppPalette.panel,
        border: Border(bottom: BorderSide(color: AppPalette.border)),
      ),
      child: Row(
        children: [
          const Icon(Icons.account_tree_rounded, size: 16, color: AppPalette.duoBlue),
          const SizedBox(width: 8),
          Text(
            'SCHÉMA DE SYNTHÈSE',
            style: AppTypography.label.copyWith(
              color: AppPalette.ink,
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  bool _isLinearChain(_ParsedMermaid graph, String rootId) {
    final firstChildren = graph.childrenByParent[rootId] ?? const [];
    if (firstChildren.length != 1) return false;
    for (final children in graph.childrenByParent.values) {
      if (children.length > 1) return false;
    }
    return true;
  }

  Widget _buildLinearFlow(_ParsedMermaid graph, String rootId) {
    final ordered = <String>[];
    final visited = <String>{};
    String? current = rootId;
    while (current != null && visited.add(current)) {
      ordered.add(current);
      final next = graph.childrenByParent[current];
      current = (next != null && next.isNotEmpty) ? next.first : null;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < ordered.length; i++) ...[
          _StepFlowNode(
            index: i + 1,
            label: graph.nodes[ordered[i]] ?? ordered[i],
            isEndpoint: i == 0 || i == ordered.length - 1,
          ),
          if (i < ordered.length - 1)
            _buildLinearConnector(
              graph.edgeLabels['${ordered[i]}->${ordered[i + 1]}'],
            ),
        ],
      ],
    );
  }

  Widget _buildLinearConnector(String? edgeLabel) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.south_rounded, size: 16, color: AppPalette.duoBlue),
          if (edgeLabel != null) ...[
            const SizedBox(width: 6),
            Flexible(child: _EdgeLabelBadge(label: edgeLabel)),
          ],
        ],
      ),
    );
  }

  Widget _buildBranchingTree(
    _ParsedMermaid graph,
    String rootId,
    List<String> branches,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: AppPalette.infoSurface,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: AppPalette.duoBlue, width: 1.5),
          ),
          child: MathInlineText(
            text: graph.nodes[rootId] ?? rootId,
            options: (
              baseStyle: AppTypography.title.copyWith(
                fontSize: 13.5,
                color: AppPalette.duoBlueShadow,
                fontWeight: FontWeight.w900,
              ),
              mathColor: AppPalette.duoBlueShadow,
              fontSize: 13.5,
              textAlign: TextAlign.center,
              maxLines: null,
            ),
          ),
        ),
        const SizedBox(height: 10),
        for (final branchId in branches) ...[
          _BranchNodeCard(
            graph: graph,
            nodeId: branchId,
            edgeLabel: graph.edgeLabels['$rootId->$branchId'],
            visited: {rootId},
            depth: 1,
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  _ParsedMermaid _parseGraph(String raw) {
    final normalizedRaw = (!raw.contains('\n') && raw.contains(r'\n'))
        ? MathTexSanitizer.unescapeDoubleEscapedBlock(raw)
        : raw;
    final nodes = <String, String>{};
    final childrenByParent = <String, List<String>>{};
    final edgeLabels = <String, String>{};
    final incomingIds = <String>{};

    for (final rawLine in normalizedRaw.split('\n')) {
      final clean = rawLine.trim().replaceAll(';', '');
      if (_shouldSkipLine(clean)) continue;
      _parseLineEdges(
        clean,
        (
          nodes: nodes,
          childrenByParent: childrenByParent,
          edgeLabels: edgeLabels,
          incomingIds: incomingIds,
        ),
      );
    }

    return _ParsedMermaid(
      nodes: nodes,
      childrenByParent: childrenByParent,
      edgeLabels: edgeLabels,
      incomingIds: incomingIds,
    );
  }

  bool _shouldSkipLine(String clean) {
    if (clean.isEmpty || clean.startsWith('%%')) return true;
    const directives = [
      'graph ',
      'flowchart ',
      'style ',
      'classDef ',
      'class ',
      'subgraph',
      'end',
      'linkStyle ',
      'click ',
    ];
    return directives.any(clean.startsWith);
  }

  void _parseLineEdges(
    String line,
    ({
      Map<String, String> nodes,
      Map<String, List<String>> childrenByParent,
      Map<String, String> edgeLabels,
      Set<String> incomingIds,
    }) acc,
  ) {
    var fromNode = _readNodeToken(line, 0);
    if (fromNode == null) return;
    _registerNode(acc.nodes, fromNode.id, fromNode.label);

    var cursor = fromNode.nextPos;
    while (cursor < line.length) {
      final edge = _readEdgeConnector(line, cursor);
      if (edge == null) break;
      final toNode = _readNodeToken(line, edge.nextPos);
      if (toNode == null) break;

      _registerNode(acc.nodes, toNode.id, toNode.label);
      acc.incomingIds.add(toNode.id);
      final list = acc.childrenByParent.putIfAbsent(fromNode!.id, () => <String>[]);
      if (!list.contains(toNode.id)) list.add(toNode.id);
      if (edge.label != null) {
        acc.edgeLabels['${fromNode.id}->${toNode.id}'] = edge.label!;
      }

      fromNode = toNode;
      cursor = toNode.nextPos;
    }
  }

  void _registerNode(Map<String, String> nodes, String id, String? label) {
    if (label != null) nodes[id] = label;
    nodes.putIfAbsent(id, () => id);
  }

  ({String id, String? label, int nextPos})? _readNodeToken(String line, int pos) {
    var i = pos;
    while (i < line.length && line[i] == ' ') {
      i++;
    }
    final idMatch = _idRegex.firstMatch(line.substring(i));
    if (idMatch == null) return null;

    final id = idMatch.group(0)!;
    final afterId = i + id.length;
    for (final pair in _shapePairs) {
      if (!line.startsWith(pair.$1, afterId)) continue;
      final closeIdx = _findShapeClose(line, afterId + pair.$1.length, pair.$2);
      if (closeIdx == -1) continue;
      final rawLabel = line.substring(afterId + pair.$1.length, closeIdx);
      return (id: id, label: _cleanLabel(rawLabel), nextPos: closeIdx + pair.$2.length);
    }
    return (id: id, label: null, nextPos: afterId);
  }

  int _findShapeClose(String line, int start, String closer) {
    var inQuotes = false;
    for (var i = start; i <= line.length - closer.length; i++) {
      if (line[i] == '"' && (i == 0 || line[i - 1] != r'\')) {
        inQuotes = !inQuotes;
        continue;
      }
      if (!inQuotes && line.startsWith(closer, i)) return i;
    }
    return -1;
  }

  ({String? label, int nextPos})? _readEdgeConnector(String line, int pos) {
    final rest = line.substring(pos);
    for (final regex in _labeledArrowRegexes) {
      final match = regex.firstMatch(rest);
      if (match != null) {
        return (label: _cleanLabel(match.group(1)), nextPos: pos + match.end);
      }
    }
    final plain = _plainArrowRegex.firstMatch(rest);
    if (plain != null) {
      return (label: _cleanLabel(plain.group(1)), nextPos: pos + plain.end);
    }
    return null;
  }

  String? _cleanLabel(String? raw) {
    if (raw == null) return null;
    var trimmed = raw.trim();
    if (trimmed.length >= 2 && trimmed.startsWith('"') && trimmed.endsWith('"')) {
      trimmed = trimmed.substring(1, trimmed.length - 1).trim();
    }
    trimmed = trimmed.replaceAll(r'\"', '"');
    return trimmed.isEmpty ? null : trimmed;
  }
}

class _ParsedMermaid {
  const _ParsedMermaid({
    required this.nodes,
    required this.childrenByParent,
    required this.edgeLabels,
    required this.incomingIds,
  });

  final Map<String, String> nodes;
  final Map<String, List<String>> childrenByParent;
  final Map<String, String> edgeLabels;
  final Set<String> incomingIds;
}

class _EdgeLabelBadge extends StatelessWidget {
  const _EdgeLabelBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppPalette.infoSurface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppPalette.border),
      ),
      child: MathInlineText(
        text: label,
        options: (
          baseStyle: AppTypography.label.copyWith(
            fontSize: 10,
            color: AppPalette.duoBlueShadow,
            fontWeight: FontWeight.w800,
          ),
          mathColor: AppPalette.duoBlueShadow,
          fontSize: 10,
          textAlign: TextAlign.center,
          maxLines: 1,
        ),
      ),
    );
  }
}

class _StepFlowNode extends StatelessWidget {
  const _StepFlowNode({
    required this.index,
    required this.label,
    required this.isEndpoint,
  });

  final int index;
  final String label;
  final bool isEndpoint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: isEndpoint ? AppPalette.successSurface : AppPalette.canvas,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isEndpoint ? AppPalette.duoGreen : AppPalette.border,
          width: 1.3,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isEndpoint ? AppPalette.duoGreen : AppPalette.duoBlue,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '$index',
              style: AppTypography.number.copyWith(
                color: AppPalette.onAccent,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: MathInlineText(
              text: label,
              options: (
                baseStyle: AppTypography.body.copyWith(
                  color: AppPalette.ink,
                  fontSize: 12.5,
                  fontWeight: isEndpoint ? FontWeight.w800 : FontWeight.w600,
                ),
                mathColor: AppPalette.ink,
                fontSize: 12.5,
                textAlign: TextAlign.start,
                maxLines: null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BranchNodeCard extends StatelessWidget {
  const _BranchNodeCard({
    required this.graph,
    required this.nodeId,
    required this.visited,
    required this.depth,
    this.edgeLabel,
  });

  final _ParsedMermaid graph;
  final String nodeId;
  final Set<String> visited;
  final int depth;
  final String? edgeLabel;

  @override
  Widget build(BuildContext context) {
    final title = graph.nodes[nodeId] ?? nodeId;
    final nextVisited = {...visited, nodeId};
    final children = depth >= 6
        ? const <String>[]
        : (graph.childrenByParent[nodeId] ?? const <String>[])
            .where((id) => !nextVisited.contains(id))
            .toList();

    final hasDeepDescendants = children.any(
      (id) => (graph.childrenByParent[id] ?? const []).any((g) => !nextVisited.contains(g)),
    );

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: depth.isOdd ? AppPalette.canvas : AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (edgeLabel != null) ...[
            _EdgeLabelBadge(label: edgeLabel!),
            const SizedBox(height: 5),
          ],
          MathInlineText(
            text: title,
            options: (
              baseStyle: AppTypography.title.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppPalette.ink,
              ),
              mathColor: AppPalette.ink,
              fontSize: 13,
              textAlign: TextAlign.start,
              maxLines: null,
            ),
          ),
          if (children.isNotEmpty) ...[
            const SizedBox(height: 6),
            if (hasDeepDescendants)
              _buildNestedCards(children, nextVisited)
            else
              _buildLeafWrap(children),
          ],
        ],
      ),
    );
  }

  Widget _buildNestedCards(List<String> children, Set<String> nextVisited) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final childId in children) ...[
          _BranchNodeCard(
            graph: graph,
            nodeId: childId,
            edgeLabel: graph.edgeLabels['$nodeId->$childId'],
            visited: nextVisited,
            depth: depth + 1,
          ),
          const SizedBox(height: 6),
        ],
      ],
    );
  }

  Widget _buildLeafWrap(List<String> children) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final leafId in children) _buildLeafPill(leafId),
      ],
    );
  }

  Widget _buildLeafPill(String leafId) {
    final edge = graph.edgeLabels['$nodeId->$leafId'];
    final label = graph.nodes[leafId] ?? leafId;
    final display = edge != null ? '$edge : $label' : label;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppPalette.border),
      ),
      child: MathInlineText(
        text: display,
        options: (
          baseStyle: AppTypography.body.copyWith(
            fontSize: 11.5,
            color: AppPalette.inkSoft,
          ),
          mathColor: AppPalette.inkSoft,
          fontSize: 11.5,
          textAlign: TextAlign.start,
          maxLines: null,
        ),
      ),
    );
  }
}
