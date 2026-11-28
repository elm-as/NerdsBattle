import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'math_markdown_table.dart';

/// Rendu visuel structuré des schémas `mermaid` (`graph TD` / `LR`) présents
/// dans les fiches de cours : nœud racine, branches principales et sous-points.
class MermaidFlowCard extends StatelessWidget {
  const MermaidFlowCard({super.key, required this.rawCode});

  final String rawCode;

  static final _edgeRegex = RegExp(
    r'([A-Za-z0-9_]+)(?:\[([^\]]+)\]|\(([^)]+)\)|\{([^}]+)\})?\s*--[>-]+\s*(?:\|([^|]+)\|\s*)?([A-Za-z0-9_]+)(?:\[([^\]]+)\]|\(([^)]+)\)|\{([^}]+)\})?',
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
          Container(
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
          ),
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
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 2),
              child: Icon(Icons.south_rounded, size: 16, color: AppPalette.duoBlue),
            ),
        ],
      ],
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
          child: Text(
            graph.nodes[rootId] ?? rootId,
            textAlign: TextAlign.center,
            style: AppTypography.title.copyWith(
              fontSize: 13.5,
              color: AppPalette.duoBlueShadow,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        const SizedBox(height: 10),
        for (final branchId in branches) ...[
          _BranchNodeCard(
            title: graph.nodes[branchId] ?? branchId,
            leaves: (graph.childrenByParent[branchId] ?? const [])
                .map((id) => graph.nodes[id] ?? id)
                .toList(),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  _ParsedMermaid _parseGraph(String raw) {
    final nodes = <String, String>{};
    final childrenByParent = <String, List<String>>{};
    final incomingIds = <String>{};

    for (final line in raw.split('\n')) {
      final clean = line.trim().replaceAll(';', '');
      if (clean.isEmpty ||
          clean.startsWith('graph ') ||
          clean.startsWith('flowchart ') ||
          clean.startsWith('style ') ||
          clean.startsWith('classDef ')) {
        continue;
      }
      final match = _edgeRegex.firstMatch(clean);
      if (match == null) continue;

      final fromId = match.group(1)!;
      final fromLabel = _cleanLabel(match.group(2) ?? match.group(3) ?? match.group(4));
      final toId = match.group(6)!;
      final toLabel = _cleanLabel(match.group(7) ?? match.group(8) ?? match.group(9));

      if (fromLabel != null) nodes[fromId] = fromLabel;
      nodes.putIfAbsent(fromId, () => fromId);
      if (toLabel != null) nodes[toId] = toLabel;
      nodes.putIfAbsent(toId, () => toId);

      incomingIds.add(toId);
      final list = childrenByParent.putIfAbsent(fromId, () => <String>[]);
      if (!list.contains(toId)) list.add(toId);
    }

    return _ParsedMermaid(
      nodes: nodes,
      childrenByParent: childrenByParent,
      incomingIds: incomingIds,
    );
  }

  String? _cleanLabel(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim().replaceAll('"', '');
    return trimmed.isEmpty ? null : trimmed;
  }
}

class _ParsedMermaid {
  const _ParsedMermaid({
    required this.nodes,
    required this.childrenByParent,
    required this.incomingIds,
  });

  final Map<String, String> nodes;
  final Map<String, List<String>> childrenByParent;
  final Set<String> incomingIds;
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
            child: Text(
              label,
              style: AppTypography.body.copyWith(
                color: AppPalette.ink,
                fontSize: 12.5,
                fontWeight: isEndpoint ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BranchNodeCard extends StatelessWidget {
  const _BranchNodeCard({required this.title, required this.leaves});

  final String title;
  final List<String> leaves;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppPalette.canvas,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.title.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppPalette.ink,
            ),
          ),
          if (leaves.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final leaf in leaves)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppPalette.panelRaised,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppPalette.border),
                    ),
                    child: Text(
                      leaf,
                      style: AppTypography.body.copyWith(
                        fontSize: 11.5,
                        color: AppPalette.inkSoft,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
