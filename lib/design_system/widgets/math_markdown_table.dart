import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'math_formatted_text.dart';

/// Découpe une ligne de tableau Markdown sans casser les barres verticales `|`
/// situées à l'intérieur d'une formule mathématique `$ ... $` (ex: `$\ln|x|$`).
List<String> splitMarkdownTableCells(String line) {
  final cells = <String>[];
  final current = StringBuffer();
  var inInlineMath = false;
  var inDisplayMath = false;

  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    final next = i + 1 < line.length ? line[i + 1] : '';

    if (ch == r'\' && next.isNotEmpty) {
      current.write(ch);
      current.write(next);
      i++;
      continue;
    }
    if (ch == r'$' && next == r'$' && !inInlineMath) {
      inDisplayMath = !inDisplayMath;
      current.write(r'$$');
      i++;
      continue;
    }
    if (ch == r'$' && !inDisplayMath) {
      inInlineMath = !inInlineMath;
      current.write(ch);
      continue;
    }
    if (ch == '|' && !inInlineMath && !inDisplayMath) {
      cells.add(current.toString().trim());
      current.clear();
      continue;
    }
    current.write(ch);
  }
  cells.add(current.toString().trim());

  if (cells.length >= 2 && cells.first.isEmpty && cells.last.isEmpty) {
    return cells.sublist(1, cells.length - 1);
  }
  return cells;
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
      if (RegExp(r'^\|\s*[-:]+').hasMatch(line)) continue;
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
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        child: MathFormattedText(
                          text: c < rows[r].length ? rows[r][c] : '',
                          textStyle: r == 0
                              ? AppTypography.label.copyWith(
                                  color: AppPalette.ink,
                                  fontSize: size - 1,
                                  fontWeight: FontWeight.w900,
                                )
                              : baseStyle.copyWith(fontSize: size - 1),
                          mathColor: color,
                          fontSize: size - 1,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bloc de code ou diagramme formaté dans les fiches de cours.
class MarkdownCodeBlock extends StatelessWidget {
  const MarkdownCodeBlock({
    super.key,
    required this.code,
    required this.language,
  });

  final String code;
  final String language;

  @override
  Widget build(BuildContext context) {
    final headerLabel =
        language == 'mermaid' ? 'SCHÉMA LOGIQUE' : language.toUpperCase();

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppPalette.panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppPalette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (headerLabel.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: const BoxDecoration(
                color: AppPalette.panelHighlight,
                border: Border(bottom: BorderSide(color: AppPalette.border)),
              ),
              child: Text(
                headerLabel,
                style: AppTypography.label.copyWith(
                  fontSize: 10,
                  color: AppPalette.inkSoft,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(
                code,
                style: AppTypography.number.copyWith(
                  fontSize: 12.5,
                  color: AppPalette.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
