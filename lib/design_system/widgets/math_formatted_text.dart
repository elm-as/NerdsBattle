import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'math_graph_card.dart';
import 'math_markdown_blocks.dart';
import 'math_markdown_table.dart';
import 'math_span_parser.dart';
import 'math_tex_sanitizer.dart';
import 'mermaid_flow_card.dart';

/// Composant complet de rendu mathématique (KaTeX/TeX) et Markdown académique.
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
  static String normalizeDelimiters(String input) =>
      MathTexSanitizer.normalizeDelimiters(input);
  static bool isRawMath(String input) =>
      MathTexSanitizer.isRawMathExpression(input);
  static String prepareMathText(String input) =>
      MathTexSanitizer.prepareMathInText(input);

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();

    final baseStyle = textStyle ??
        AppTypography.body.copyWith(
          color: AppPalette.ink,
          fontSize: fontSize ?? 15,
        );
    final resolvedColor = mathColor ?? baseStyle.color ?? AppPalette.ink;
    final resolvedSize = fontSize ?? baseStyle.fontSize ?? 15;
    final sanitized = MathTexSanitizer.sanitizeMarkdownDocument(text);

    if (maxLines == null && sanitized.contains('\n')) {
      return _buildMarkdownDocument(
        sanitized,
        baseStyle,
        (color: resolvedColor, size: resolvedSize),
      );
    }
    return _buildParagraph(
      sanitized,
      baseStyle,
      (color: resolvedColor, size: resolvedSize),
    );
  }

  Widget _buildMarkdownDocument(
    String doc,
    TextStyle baseStyle,
    ({Color color, double size}) styleMetrics,
  ) {
    final lines = doc.split('\n');
    final children = <Widget>[];
    int i = 0;

    while (i < lines.length) {
      final rawLine = lines[i];
      final indent = rawLine.length - rawLine.trimLeft().length;
      final line = rawLine.trim();

      if (line.isEmpty) {
        children.add(const SizedBox(height: 6));
        i++;
        continue;
      }

      if (RegExp(r'^([-*_])\1{2,}$').hasMatch(line)) {
        children.add(const Divider(color: AppPalette.border, height: 18));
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
          switch (lang) {
            'mathgraph' => MathGraphCard(rawCode: codeContent),
            'mermaid' => MermaidFlowCard(rawCode: codeContent),
            _ => MarkdownCodeBlock(code: codeContent, language: lang),
          },
        );
        continue;
      }

      if (_isStandaloneDisplayBlockLine(line)) {
        final tex = line.substring(2, line.length - 2);
        children.add(
          MarkdownBlockMathCard(
            tex: cleanTeX(tex),
            color: styleMetrics.color,
            size: styleMetrics.size,
          ),
        );
        i++;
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
        children.add(
          MarkdownBlockMathCard(
            tex: cleanTeX(mathLines.join(' ')),
            color: styleMetrics.color,
            size: styleMetrics.size,
          ),
        );
        continue;
      }

      if (line.startsWith('|') && line.endsWith('|')) {
        final tableLines = <String>[];
        while (i < lines.length && lines[i].trim().startsWith('|')) {
          tableLines.add(lines[i].trim());
          i++;
        }
        children.add(
          MarkdownTableBlock(
            tableLines: tableLines,
            baseStyle: baseStyle,
            color: styleMetrics.color,
            size: styleMetrics.size,
          ),
        );
        continue;
      }

      if (line.startsWith('#')) {
        children.add(_buildHeading(line, styleMetrics.size));
        i++;
        continue;
      }

      if (line.startsWith('>')) {
        children.add(
          MarkdownBlockquoteCard(
            child: _buildParagraph(
              line.replaceFirst(RegExp(r'^>\s*'), '').trim(),
              baseStyle.copyWith(fontStyle: FontStyle.italic),
              styleMetrics,
            ),
          ),
        );
        i++;
        continue;
      }

      if (line.startsWith('- ') || line.startsWith('* ')) {
        children.add(
          MarkdownBulletItem(
            indentLevel: indent >= 2 ? 1 : 0,
            child: _buildParagraph(line.substring(2).trim(), baseStyle, styleMetrics),
          ),
        );
        i++;
        continue;
      }

      final orderedMatch = RegExp(r'^(\d+)\.\s+(.+)$').firstMatch(line);
      if (orderedMatch != null) {
        children.add(
          MarkdownOrderedItem(
            numLabel: orderedMatch.group(1)!,
            size: styleMetrics.size,
            child: _buildParagraph(orderedMatch.group(2)!, baseStyle, styleMetrics),
          ),
        );
        i++;
        continue;
      }

      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: _buildParagraph(line, baseStyle, styleMetrics),
        ),
      );
      i++;
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
  }

  bool _isStandaloneDisplayBlockLine(String trimmed) {
    if (!trimmed.startsWith(r'$$') || !trimmed.endsWith(r'$$') || trimmed.length < 4) {
      return false;
    }
    final inner = trimmed.substring(2, trimmed.length - 2);
    return !inner.contains(r'$$');
  }

  Widget _buildHeading(String line, double size) {
    final match = RegExp(r'^(#{1,4})\s+(.+)$').firstMatch(line);
    final level = match?.group(1)?.length ?? 2;
    final content =
        match?.group(2)?.trim() ?? line.replaceFirst(RegExp(r'^#+\s*'), '');
    final headingColor = level <= 2 ? AppPalette.duoBlue : AppPalette.ink;
    final headingSize =
        level == 1 ? size + 3 : (level == 2 ? size + 2 : size + 0.8);

    final paragraph = _buildParagraph(
      content,
      AppTypography.title.copyWith(
        fontSize: headingSize,
        fontWeight: FontWeight.w800,
        color: headingColor,
      ),
      (color: headingColor, size: headingSize),
    );

    if (level <= 2) {
      return Container(
        margin: const EdgeInsets.only(top: 14, bottom: 7),
        padding: const EdgeInsets.only(left: 10, top: 2, bottom: 4),
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: AppPalette.duoBlue, width: 3.5)),
        ),
        child: paragraph,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: paragraph,
    );
  }

  Widget _buildParagraph(
    String raw,
    TextStyle baseStyle,
    ({Color color, double size}) styleMetrics,
  ) {
    final formatted = prepareMathText(raw);
    final spans = buildRichMathSpans(
      input: formatted,
      baseStyle: baseStyle,
      styleMetrics: styleMetrics,
    );
    return Text.rich(
      TextSpan(children: spans),
      textAlign: textAlign,
      softWrap: true,
      maxLines: maxLines,
      overflow: maxLines != null ? TextOverflow.ellipsis : TextOverflow.clip,
    );
  }
}
