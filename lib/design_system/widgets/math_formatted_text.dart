import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import '../logic/math_tex_sanitizer.dart';
import 'math_graph_card.dart';
import 'math_inline_text.dart';
import 'math_markdown_blocks.dart';
import 'math_markdown_table.dart';
import 'mermaid_flow_card.dart';

typedef _DocContext = ({
  TextStyle baseStyle,
  Color color,
  double size,
});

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

  static final _horizontalRuleRegex = RegExp(r'^([-*_])(?:\s*\1){2,}$');
  static final _headingRegex = RegExp(r'^(#{1,6})\s+(.+)$');
  static final _bulletRegex = RegExp(r'^[-*+]\s+(.+)$');
  static final _orderedRegex = RegExp(r'^(\d+)[.)]\s+(.+)$');
  static final _bareBeginEnvRegex = RegExp(r'^\\begin\{([a-zA-Z*]+)\}');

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

    if (maxLines == null &&
        (sanitized.contains('\n') || _isSingleLineBlock(sanitized))) {
      return _buildMarkdownDocument(
        sanitized,
        (baseStyle: baseStyle, color: resolvedColor, size: resolvedSize),
      );
    }

    return MathInlineText(
      text: sanitized,
      options: (
        baseStyle: baseStyle,
        mathColor: resolvedColor,
        fontSize: resolvedSize,
        textAlign: textAlign,
        maxLines: maxLines,
      ),
    );
  }

  bool _isSingleLineBlock(String doc) {
    final trimmed = doc.trim();
    if (trimmed.isEmpty) return false;
    return trimmed.startsWith('#') ||
        trimmed.startsWith('>') ||
        _bulletRegex.hasMatch(trimmed) ||
        _orderedRegex.hasMatch(trimmed) ||
        _horizontalRuleRegex.hasMatch(trimmed) ||
        _isStandaloneDisplayBlockLine(trimmed) ||
        trimmed.startsWith('```') ||
        (trimmed.startsWith('|') && trimmed.indexOf('|', 1) != -1) ||
        _bareBeginEnvRegex.hasMatch(trimmed);
  }

  Widget _buildMarkdownDocument(String doc, _DocContext ctx) {
    final lines = doc.split('\n');
    final children = <Widget>[];
    var i = 0;

    while (i < lines.length) {
      final step = _consumeDocumentBlock(lines, i, ctx);
      children.add(step.widget);
      i = step.nextIndex;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  ({Widget widget, int nextIndex}) _consumeDocumentBlock(
    List<String> lines,
    int i,
    _DocContext ctx,
  ) {
    final rawLine = lines[i];
    final indent = rawLine.length - rawLine.trimLeft().length;
    final line = rawLine.trim();

    if (line.isEmpty) {
      return (widget: const SizedBox(height: 6), nextIndex: i + 1);
    }
    if (_horizontalRuleRegex.hasMatch(line)) {
      return (
        widget: const Divider(color: AppPalette.border, height: 18),
        nextIndex: i + 1,
      );
    }

    return _tryConsumeFencedBlock(lines, i) ??
        _tryConsumeDisplayMathBlock(lines, i, ctx) ??
        _tryConsumeBareEnvBlock(lines, i, ctx) ??
        _tryConsumeTableBlock(lines, i, ctx) ??
        _tryConsumeBlockquote(lines, i, ctx) ??
        _consumeSingleLineBlock((line: line, indent: indent, index: i), ctx);
  }

  ({Widget widget, int nextIndex})? _tryConsumeFencedBlock(
    List<String> lines,
    int i,
  ) {
    final line = lines[i].trim();
    if (!line.startsWith('```')) return null;

    final closeIdx = _findLineIndex(lines, i + 1, (l) => l.startsWith('```'));
    if (closeIdx == -1) return null;

    final lang = line.substring(3).trim().toLowerCase();
    final codeContent = lines.sublist(i + 1, closeIdx).join('\n');
    final widget = switch (lang) {
      'mathgraph' => MathGraphCard(rawCode: codeContent),
      'mermaid' => MermaidFlowCard(rawCode: codeContent),
      _ => MarkdownCodeBlock(code: codeContent, language: lang),
    };
    return (widget: widget, nextIndex: closeIdx + 1);
  }

  ({Widget widget, int nextIndex})? _tryConsumeDisplayMathBlock(
    List<String> lines,
    int i,
    _DocContext ctx,
  ) {
    final line = lines[i].trim();
    if (_isStandaloneDisplayBlockLine(line)) {
      final tex = line.substring(2, line.length - 2);
      return (
        widget: MarkdownBlockMathCard(
          tex: cleanTeX(tex),
          color: ctx.color,
          size: ctx.size,
        ),
        nextIndex: i + 1,
      );
    }
    if (!line.startsWith(r'$$') || (line.length > 2 && line.substring(2).contains(r'$$'))) {
      return null;
    }

    final closeIdx = _findLineIndex(lines, i + 1, (l) => l.endsWith(r'$$'));
    if (closeIdx == -1) return null;

    final mathLines = <String>[
      line.substring(2),
      ...lines.sublist(i + 1, closeIdx),
    ];
    final endLine = lines[closeIdx].trim();
    mathLines.add(endLine.substring(0, endLine.length - 2));

    return (
      widget: MarkdownBlockMathCard(
        tex: cleanTeX(mathLines.join(' ')),
        color: ctx.color,
        size: ctx.size,
      ),
      nextIndex: closeIdx + 1,
    );
  }

  ({Widget widget, int nextIndex})? _tryConsumeBareEnvBlock(
    List<String> lines,
    int i,
    _DocContext ctx,
  ) {
    final line = lines[i].trim();
    final match = _bareBeginEnvRegex.firstMatch(line);
    if (match == null) return null;

    final endToken = '\\end{${match.group(1)!}}';
    if (line.contains(endToken)) {
      return (
        widget: MarkdownBlockMathCard(
          tex: cleanTeX(line),
          color: ctx.color,
          size: ctx.size,
        ),
        nextIndex: i + 1,
      );
    }

    final closeIdx = _findLineIndex(lines, i + 1, (l) => l.contains(endToken));
    if (closeIdx == -1) return null;

    final tex = lines.sublist(i, closeIdx + 1).join(' ');
    return (
      widget: MarkdownBlockMathCard(
        tex: cleanTeX(tex),
        color: ctx.color,
        size: ctx.size,
      ),
      nextIndex: closeIdx + 1,
    );
  }

  ({Widget widget, int nextIndex})? _tryConsumeTableBlock(
    List<String> lines,
    int i,
    _DocContext ctx,
  ) {
    final line = lines[i].trim();
    if (!line.startsWith('|')) return null;

    final hasSeparatorNext =
        i + 1 < lines.length && isMarkdownTableSeparatorLine(lines[i + 1]);
    if (!hasSeparatorNext && line.indexOf('|', 1) == -1) return null;

    final tableLines = <String>[];
    var cursor = i;
    while (cursor < lines.length && lines[cursor].trim().startsWith('|')) {
      tableLines.add(lines[cursor].trim());
      cursor++;
    }

    return (
      widget: MarkdownTableBlock(
        tableLines: tableLines,
        baseStyle: ctx.baseStyle,
        color: ctx.color,
        size: ctx.size,
      ),
      nextIndex: cursor,
    );
  }

  ({Widget widget, int nextIndex})? _tryConsumeBlockquote(
    List<String> lines,
    int i,
    _DocContext ctx,
  ) {
    if (!lines[i].trim().startsWith('>')) return null;

    final quoteLines = <String>[];
    var cursor = i;
    while (cursor < lines.length && lines[cursor].trim().startsWith('>')) {
      final stripped =
          lines[cursor].trim().replaceFirst(RegExp(r'^>\s?'), '').trim();
      quoteLines.add(stripped);
      cursor++;
    }

    final quoteStyle = ctx.baseStyle.copyWith(fontStyle: FontStyle.italic);
    final quoteChildren = _buildQuoteChildren(quoteLines, quoteStyle, ctx);
    return (
      widget: MarkdownBlockquoteCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: quoteChildren,
        ),
      ),
      nextIndex: cursor,
    );
  }

  List<Widget> _buildQuoteChildren(
    List<String> quoteLines,
    TextStyle quoteStyle,
    _DocContext ctx,
  ) {
    final widgets = <Widget>[];
    final paragraphBuffer = <String>[];

    void flushParagraph() {
      if (paragraphBuffer.isEmpty) return;
      widgets.add(
        _buildParagraph(
          paragraphBuffer.join(' '),
          quoteStyle,
          (color: ctx.color, size: ctx.size),
        ),
      );
      paragraphBuffer.clear();
    }

    for (final qLine in quoteLines) {
      if (qLine.isEmpty) {
        flushParagraph();
        widgets.add(const SizedBox(height: 5));
        continue;
      }
      paragraphBuffer.add(qLine);
    }
    flushParagraph();
    return widgets.isEmpty ? [const SizedBox.shrink()] : widgets;
  }

  ({Widget widget, int nextIndex}) _consumeSingleLineBlock(
    ({String line, int indent, int index}) item,
    _DocContext ctx,
  ) {
    final line = item.line;
    final indent = item.indent;
    final index = item.index;

    if (line.startsWith('#')) {
      return (widget: _buildHeading(line, ctx.size), nextIndex: index + 1);
    }

    final bulletMatch = _bulletRegex.firstMatch(line);
    if (bulletMatch != null) {
      return (
        widget: MarkdownBulletItem(
          indentLevel: indent ~/ 2,
          child: _buildParagraph(
            bulletMatch.group(1)!.trim(),
            ctx.baseStyle,
            (color: ctx.color, size: ctx.size),
          ),
        ),
        nextIndex: index + 1,
      );
    }

    final orderedMatch = _orderedRegex.firstMatch(line);
    if (orderedMatch != null) {
      return (
        widget: MarkdownOrderedItem(
          numLabel: orderedMatch.group(1)!,
          size: ctx.size,
          child: _buildParagraph(
            orderedMatch.group(2)!.trim(),
            ctx.baseStyle,
            (color: ctx.color, size: ctx.size),
          ),
        ),
        nextIndex: index + 1,
      );
    }

    return (
      widget: Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: _buildParagraph(
          line,
          ctx.baseStyle,
          (color: ctx.color, size: ctx.size),
        ),
      ),
      nextIndex: index + 1,
    );
  }

  int _findLineIndex(
    List<String> lines,
    int startIdx,
    bool Function(String trimmedLine) predicate,
  ) {
    for (var k = startIdx; k < lines.length; k++) {
      if (predicate(lines[k].trim())) return k;
    }
    return -1;
  }

  bool _isStandaloneDisplayBlockLine(String trimmed) {
    if (!trimmed.startsWith(r'$$') || !trimmed.endsWith(r'$$') || trimmed.length < 4) {
      return false;
    }
    final inner = trimmed.substring(2, trimmed.length - 2);
    return !inner.contains(r'$$');
  }

  Widget _buildHeading(String line, double size) {
    final match = _headingRegex.firstMatch(line);
    final level = match?.group(1)?.length ?? 2;
    final content =
        match?.group(2)?.trim() ?? line.replaceFirst(RegExp(r'^#+\s*'), '');
    final headingColor = level <= 2 ? AppPalette.duoBlue : AppPalette.ink;
    final headingSize = switch (level) {
      1 => size + 3,
      2 => size + 2,
      3 => size + 1,
      _ => size + 0.5,
    };

    return MarkdownHeadingContainer(
      level: level,
      child: _buildParagraph(
        content,
        AppTypography.title.copyWith(
          fontSize: headingSize,
          fontWeight: FontWeight.w800,
          color: headingColor,
        ),
        (color: headingColor, size: headingSize),
      ),
    );
  }

  Widget _buildParagraph(
    String raw,
    TextStyle baseStyle,
    ({Color color, double size}) styleMetrics,
  ) {
    return MathInlineText(
      text: raw,
      options: (
        baseStyle: baseStyle,
        mathColor: styleMetrics.color,
        fontSize: styleMetrics.size,
        textAlign: textAlign,
        maxLines: maxLines,
      ),
    );
  }
}
