import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import '../logic/math_tex_sanitizer.dart';
import 'math_inline_text.dart';

/// Indique si une ligne Markdown est un séparateur d'en-tête GFM (`|---|---|` ou `|---|:---`).
bool isMarkdownTableSeparatorLine(String line) {
  final trimmed = line.trim();
  if (!trimmed.contains('|') || !trimmed.contains('-')) return false;
  return RegExp(r'^\|?\s*:?-{2,}:?\s*(?:\|\s*:?-{2,}:?\s*)*\|?$').hasMatch(trimmed);
}

/// Découpe une ligne de tableau Markdown sans casser les barres verticales `|`
/// situées à l'intérieur d'une formule mathématique `$ ... $` (ex: `$\ln|x|$`).
/// Supporte aussi les lignes sans `|` final ou avec espaces finaux et montants `$15`.
List<String> splitMarkdownTableCells(String line) {
  final trimmed = line.trim();
  final cells = <String>[];
  final current = StringBuffer();
  var inDisplayMath = false;

  for (var i = 0; i < trimmed.length; i++) {
    final ch = trimmed[i];
    final next = i + 1 < trimmed.length ? trimmed[i + 1] : '';

    if (ch == r'\' && next.isNotEmpty) {
      current.write(ch);
      current.write(next);
      i++;
      continue;
    }
    if (ch == r'$' && next == r'$') {
      inDisplayMath = !inDisplayMath;
      current.write(r'$$');
      i++;
      continue;
    }
    if (!inDisplayMath && ch == r'$') {
      final mathMatch = MathTexSanitizer.inlineMathPattern.matchAsPrefix(trimmed, i);
      if (mathMatch != null) {
        current.write(mathMatch.group(0)!);
        i = mathMatch.end - 1;
        continue;
      }
    }
    if (ch == '|' && !inDisplayMath) {
      cells.add(current.toString().trim());
      current.clear();
      continue;
    }
    current.write(ch);
  }
  cells.add(current.toString().trim());

  var start = 0;
  var end = cells.length;
  if (end > 1 && trimmed.startsWith('|') && cells.first.isEmpty) {
    start = 1;
  }
  if (end - start > 1 && trimmed.endsWith('|') && cells.last.isEmpty) {
    end--;
  }
  return cells.sublist(start, end);
}

/// Tableau Markdown GFM avec défilement horizontal et rendu TeX dans chaque cellule.
class MarkdownTableBlock extends StatelessWidget {
  const MarkdownTableBlock({
    super.key,
    required this.tableLines,
    required this.baseStyle,
    required this.color,
    required this.size,
  });

  final List<String> tableLines;
  final TextStyle baseStyle;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final rows = <List<String>>[];
    for (final line in tableLines) {
      if (isMarkdownTableSeparatorLine(line)) continue;
      final cells = splitMarkdownTableCells(line);
      if (cells.isNotEmpty) rows.add(cells);
    }
    if (rows.isEmpty) return const SizedBox.shrink();

    final colCount = rows.fold<int>(
      0,
      (prev, row) => row.length > prev ? row.length : prev,
    );
    if (colCount == 0) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.border, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 280),
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: const TableBorder(
              horizontalInside: BorderSide(color: AppPalette.border),
            ),
            children: [
              for (int r = 0; r < rows.length; r++)
                TableRow(
                  decoration: BoxDecoration(
                    color: r == 0 ? AppPalette.panel : AppPalette.panelRaised,
                  ),
                  children: [
                    for (int c = 0; c < colCount; c++)
                      _buildCell(c < rows[r].length ? rows[r][c] : '', r == 0),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCell(String cellText, bool isHeader) {
    final style = isHeader
        ? AppTypography.label.copyWith(
            color: AppPalette.ink,
            fontSize: size - 1,
            fontWeight: FontWeight.w900,
          )
        : baseStyle.copyWith(fontSize: size - 1);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: MathInlineText(
        text: cellText,
        options: (
          baseStyle: style,
          mathColor: color,
          fontSize: size - 1,
          textAlign: TextAlign.start,
          maxLines: null,
        ),
      ),
    );
  }
}
