import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'math_graph_card.dart';
import 'math_tex_sanitizer.dart';

/// Composant complet de rendu mathématique (KaTeX/TeX) et Markdown académique (inspiré de `MathText.jsx` + `MarkdownRenderer.jsx`).
class MathFormattedText extends StatelessWidget {
  const MathFormattedText({
    super.key,
    required this.text,
    this.textStyle,
    this.mathColor,
    this.fontSize,
    this.textAlign = TextAlign.start,
    this.maxLines,
  });

  final String text;
  final TextStyle? textStyle;
  final Color? mathColor;
  final double? fontSize;
  final TextAlign textAlign;
  final int? maxLines;

  static String cleanTeX(String raw) => MathTexSanitizer.cleanTeX(raw);
  static String normalizeDelimiters(String input) => MathTexSanitizer.normalizeDelimiters(input);
  static bool isRawMath(String input) => MathTexSanitizer.isRawMathExpression(input);
  static String prepareMathText(String input) => MathTexSanitizer.prepareMathInText(input);

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();

    final baseStyle = textStyle ?? AppTypography.body.copyWith(color: AppPalette.ink, fontSize: fontSize ?? 15);
    final resolvedColor = mathColor ?? baseStyle.color ?? AppPalette.ink;
    final resolvedSize = fontSize ?? baseStyle.fontSize ?? 15;
    final sanitized = MathTexSanitizer.sanitizeMarkdownDocument(text);

    if (maxLines == null && sanitized.contains('\n')) {
      return _buildMarkdownDocument(sanitized, baseStyle, resolvedColor, resolvedSize);
    }
    return _buildParagraph(sanitized, baseStyle, resolvedColor, resolvedSize);
  }

  Widget _buildMarkdownDocument(String doc, TextStyle baseStyle, Color color, double size) {
    final lines = doc.split('\n');
    final children = <Widget>[];
    int i = 0;

    while (i < lines.length) {
      final rawLine = lines[i];
      final line = rawLine.trim();

      if (line.isEmpty) {
        children.add(const SizedBox(height: 6));
        i++;
        continue;
      }

      if (line.startsWith('```')) {
        final lang = line.substring(3).trim().toLowerCase();
        final codeLines = <String>[];
        i++;
        while (i < lines.length && !lines[i].trim().startsWith('```')) {
          codeLines.add(lines[i]);
          i++;
        }
        if (i < lines.length) i++;
        final codeContent = codeLines.join('\n');
        children.add(
          lang == 'mathgraph'
              ? MathGraphCard(rawCode: codeContent)
              : _buildCodeBlock(codeContent, lang),
        );
        continue;
      }

      if (line.startsWith(r'$$') && (!line.endsWith(r'$$') || line == r'$$')) {
        final mathLines = <String>[line.substring(2)];
        i++;
        while (i < lines.length && !lines[i].trim().endsWith(r'$$')) {
          mathLines.add(lines[i]);
          i++;
        }
        if (i < lines.length) {
          final endLine = lines[i].trim();
          mathLines.add(endLine.substring(0, endLine.length - 2));
          i++;
        }
        children.add(_buildBlockMath(cleanTeX(mathLines.join(' ')), color, size));
        continue;
      }

      if (line.startsWith('|') && line.endsWith('|')) {
        final tableLines = <String>[];
        while (i < lines.length && lines[i].trim().startsWith('|')) {
          tableLines.add(lines[i].trim());
          i++;
        }
        children.add(_buildMarkdownTable(tableLines, baseStyle, color, size));
        continue;
      }

      if (line.startsWith('#')) {
        children.add(_buildHeading(line, size));
        i++;
        continue;
      }

      if (line.startsWith('> ')) {
        children.add(_buildBlockquote(line.substring(2).trim(), baseStyle, color, size));
        i++;
        continue;
      }

      if (line.startsWith('- ') || line.startsWith('* ')) {
        children.add(_buildBulletItem(line.substring(2).trim(), baseStyle, color, size));
        i++;
        continue;
      }

      final orderedMatch = RegExp(r'^(\d+)\.\s+(.+)$').firstMatch(line);
      if (orderedMatch != null) {
        children.add(_buildOrderedItem(orderedMatch.group(1)!, orderedMatch.group(2)!, baseStyle, color, size));
        i++;
        continue;
      }

      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: _buildParagraph(line, baseStyle, color, size),
        ),
      );
      i++;
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }

  Widget _buildHeading(String line, double size) {
    final match = RegExp(r'^(#{1,4})\s+(.+)$').firstMatch(line);
    final level = match?.group(1)?.length ?? 2;
    final content = match?.group(2)?.trim() ?? line.replaceFirst(RegExp(r'^#+\s*'), '');
    final headingColor = level <= 2 ? AppPalette.duoBlue : AppPalette.ink;
    final headingSize = level == 1 ? size + 3 : (level == 2 ? size + 2 : size + 1);
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 5),
      child: _buildParagraph(content, AppTypography.title.copyWith(fontSize: headingSize, fontWeight: FontWeight.w800, color: headingColor), headingColor, headingSize),
    );
  }

  Widget _buildBlockquote(String content, TextStyle baseStyle, Color color, double size) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppPalette.successSurface.withValues(alpha: 0.6),
        borderRadius: const BorderRadius.horizontal(right: Radius.circular(10)),
        border: const Border(left: BorderSide(color: AppPalette.duoGreen, width: 3.5)),
      ),
      child: _buildParagraph(content, baseStyle.copyWith(fontStyle: FontStyle.italic), color, size),
    );
  }

  Widget _buildBulletItem(String content, TextStyle baseStyle, Color color, double size) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(margin: const EdgeInsets.only(top: 7), width: 6, height: 6, decoration: const BoxDecoration(color: AppPalette.duoGreen, shape: BoxShape.circle)),
          const SizedBox(width: 9),
          Expanded(child: _buildParagraph(content, baseStyle, color, size)),
        ],
      ),
    );
  }

  Widget _buildOrderedItem(String numLabel, String content, TextStyle baseStyle, Color color, double size) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 22, child: Text('$numLabel.', style: AppTypography.number.copyWith(color: AppPalette.duoGreenShadow, fontSize: size, fontWeight: FontWeight.w900))),
          Expanded(child: _buildParagraph(content, baseStyle, color, size)),
        ],
      ),
    );
  }

  Widget _buildCodeBlock(String code, String lang) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppPalette.panel, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppPalette.border)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Text(code, style: AppTypography.number.copyWith(fontSize: 13, color: AppPalette.ink)),
      ),
    );
  }

  Widget _buildMarkdownTable(List<String> tableLines, TextStyle baseStyle, Color color, double size) {
    final rows = <List<String>>[];
    for (final line in tableLines) {
      if (RegExp(r'^\|\s*[-:]+').hasMatch(line)) continue;
      final parts = line.split('|');
      final cells = parts.sublist(1, parts.length - 1).map((c) => c.trim()).toList();
      if (cells.isNotEmpty) rows.add(cells);
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    final colCount = rows.first.length;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: AppPalette.panelRaised, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppPalette.border, width: 1.5)),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 280),
          child: Table(
            defaultColumnWidth: const IntrinsicColumnWidth(),
            border: const TableBorder(horizontalInside: BorderSide(color: AppPalette.border)),
            children: [
              for (int r = 0; r < rows.length; r++)
                TableRow(
                  decoration: BoxDecoration(color: r == 0 ? AppPalette.panel : AppPalette.panelRaised),
                  children: [
                    for (int c = 0; c < colCount; c++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: _buildParagraph(
                          c < rows[r].length ? rows[r][c] : '',
                          r == 0 ? AppTypography.label.copyWith(color: AppPalette.ink, fontSize: size - 1, fontWeight: FontWeight.w900) : baseStyle.copyWith(fontSize: size - 1),
                          color,
                          size - 1,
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

  Widget _buildParagraph(String raw, TextStyle baseStyle, Color color, double size) {
    final formatted = prepareMathText(raw);
    if (formatted.startsWith(r'$$') && formatted.endsWith(r'$$') && formatted.length >= 4) {
      final formula = formatted.substring(2, formatted.length - 2);
      if (!formula.contains(r'$$')) {
        return _buildBlockMath(cleanTeX(formula), color, size);
      }
    }

    final spans = _parseRichSpans(formatted, baseStyle, color, size);
    return Text.rich(
      TextSpan(children: spans),
      textAlign: textAlign,
      softWrap: true,
      maxLines: maxLines,
      overflow: maxLines != null ? TextOverflow.ellipsis : TextOverflow.clip,
    );
  }

  List<InlineSpan> _parseRichSpans(String input, TextStyle baseStyle, Color color, double size) {
    final spans = <InlineSpan>[];
    final tokenRegex = RegExp(r'(\$\$([\s\S]+?)\$\$|\$((?:[^$\\]|\\.)+?)\$|\*\*([^*]+)\*\*|`([^`]+)`)');
    int lastIndex = 0;

    for (final match in tokenRegex.allMatches(input)) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(text: input.substring(lastIndex, match.start), style: baseStyle));
      }
      final full = match.group(0)!;
      if (full.startsWith(r'$$')) {
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: _buildBlockMath(cleanTeX(match.group(2) ?? ''), color, size),
        ));
      } else if (full.startsWith(r'$')) {
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: _buildInlineMath(cleanTeX(match.group(3) ?? ''), color, size),
        ));
      } else if (full.startsWith('**')) {
        final boldStyle = baseStyle.copyWith(fontWeight: FontWeight.w800, color: AppPalette.ink);
        spans.addAll(_parseRichSpans(match.group(4) ?? '', boldStyle, color, size));
      } else if (full.startsWith('`')) {
        spans.add(TextSpan(
          text: match.group(5) ?? '',
          style: AppTypography.number.copyWith(fontSize: size - 1, color: AppPalette.duoGreenShadow, backgroundColor: AppPalette.panel),
        ));
      }
      lastIndex = match.end;
    }

    if (lastIndex < input.length) {
      spans.add(TextSpan(text: input.substring(lastIndex), style: baseStyle));
    }
    return spans;
  }

  Widget _buildInlineMath(String tex, Color color, double size) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: _renderTeX(tex, color, size, MathStyle.text)),
    );
  }

  Widget _buildBlockMath(String tex, Color color, double size) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: AppPalette.canvas, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppPalette.border)),
      alignment: Alignment.center,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: _renderTeX(tex, color, size * 1.08, MathStyle.display),
      ),
    );
  }

  Widget _renderTeX(String tex, Color color, double size, MathStyle style) {
    return Math.tex(
      tex,
      textStyle: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.w600),
      mathStyle: style,
      onErrorFallback: (_) => Text(
        tex,
        style: TextStyle(color: color, fontSize: size, fontFamily: AppTypography.numberFamily),
      ),
    );
  }
}
