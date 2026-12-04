import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import '../logic/math_tex_sanitizer.dart';
import 'math_markdown_blocks.dart';

final RegExp _richTokenRegex = RegExp(
  r'(?<display>\$\$[\s\S]+?\$\$)'
  '|(?<inline>${MathTexSanitizer.inlineMathSource})'
  r'|(?<escDollar>\\\$)'
  r'|(?<boldItalic>\*\*\*(?:(?!\*\*\*(?!\*)).)+?\*\*\*(?!\*))'
  r'|(?<bold>\*\*(?:(?!\*\*(?!\*)).)+?\*\*(?!\*))'
  r'|(?<boldUnder>__(?:(?!__).)+?__)'
  r'|(?<strike>~~(?:(?!~~).)+?~~)'
  r'|(?<italic>(?<!\*)\*(?!\s)[^*\n]+?(?<!\s)\*(?!\*))'
  r'|(?<italicUnder>(?<![\w\\])_(?!\s)[^_\n]+?(?<!\s)_(?![\w]))'
  r'|(?<code>`[^`\n]+`)'
  r'|(?<link>\[[^\]\n]+\]\([^)\s]+\))',
);

final RegExp _markdownLinkRegex = RegExp(r'^\[([^\]\n]+)\]\(([^)\s]+)\)$');

/// Découpe un paragraphe déjà normalisé en spans riches
/// (TeX inline/display, `\$`, gras, italique, barré, code inline, liens).
List<InlineSpan> buildRichMathSpans({
  required String input,
  required TextStyle baseStyle,
  required ({Color color, double size}) styleMetrics,
}) {
  final spans = <InlineSpan>[];
  var lastIndex = 0;

  for (final match in _richTokenRegex.allMatches(input)) {
    if (match.start > lastIndex) {
      spans.add(
        TextSpan(text: input.substring(lastIndex, match.start), style: baseStyle),
      );
    }
    spans.add(
      _resolveMatchedSpan(
        match: match,
        baseStyle: baseStyle,
        styleMetrics: styleMetrics,
      ),
    );
    lastIndex = match.end;
  }

  if (lastIndex < input.length) {
    spans.add(TextSpan(text: input.substring(lastIndex), style: baseStyle));
  }
  return spans;
}

InlineSpan _resolveMatchedSpan({
  required RegExpMatch match,
  required TextStyle baseStyle,
  required ({Color color, double size}) styleMetrics,
}) {
  final full = match.group(0)!;
  if (match.namedGroup('display') != null) {
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: InlineMathSpanWidget(
        tex: MathTexSanitizer.cleanTeX(full.substring(2, full.length - 2)),
        color: styleMetrics.color,
        size: styleMetrics.size,
        mathStyle: MathStyle.display,
      ),
    );
  }
  if (match.namedGroup('inline') != null) {
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: InlineMathSpanWidget(
        tex: MathTexSanitizer.cleanTeX(full.substring(1, full.length - 1)),
        color: styleMetrics.color,
        size: styleMetrics.size,
      ),
    );
  }
  if (match.namedGroup('escDollar') != null) {
    return TextSpan(text: r'$', style: baseStyle);
  }
  return _resolveFormattedSpan(full, match, (base: baseStyle, metrics: styleMetrics));
}

InlineSpan _resolveFormattedSpan(
  String full,
  RegExpMatch match,
  ({TextStyle base, ({Color color, double size}) metrics}) ctx,
) {
  if (match.namedGroup('boldItalic') != null) {
    return TextSpan(
      children: buildRichMathSpans(
        input: full.substring(3, full.length - 3),
        baseStyle: ctx.base.copyWith(
          fontWeight: FontWeight.w800,
          fontStyle: FontStyle.italic,
          color: ctx.base.color ?? AppPalette.ink,
        ),
        styleMetrics: ctx.metrics,
      ),
    );
  }
  if (match.namedGroup('bold') != null || match.namedGroup('boldUnder') != null) {
    return TextSpan(
      children: buildRichMathSpans(
        input: full.substring(2, full.length - 2),
        baseStyle: ctx.base.copyWith(
          fontWeight: FontWeight.w800,
          color: ctx.base.color ?? AppPalette.ink,
        ),
        styleMetrics: ctx.metrics,
      ),
    );
  }
  if (match.namedGroup('strike') != null) {
    return TextSpan(
      children: buildRichMathSpans(
        input: full.substring(2, full.length - 2),
        baseStyle: ctx.base.copyWith(decoration: TextDecoration.lineThrough),
        styleMetrics: ctx.metrics,
      ),
    );
  }
  if (match.namedGroup('italic') != null || match.namedGroup('italicUnder') != null) {
    return TextSpan(
      children: buildRichMathSpans(
        input: full.substring(1, full.length - 1),
        baseStyle: ctx.base.copyWith(fontStyle: FontStyle.italic),
        styleMetrics: ctx.metrics,
      ),
    );
  }
  if (match.namedGroup('link') != null) {
    final linkMatch = _markdownLinkRegex.firstMatch(full);
    final label = linkMatch?.group(1) ?? full;
    return TextSpan(
      children: buildRichMathSpans(
        input: label,
        baseStyle: ctx.base.copyWith(
          color: AppPalette.duoBlue,
          decoration: TextDecoration.underline,
          fontWeight: FontWeight.w700,
        ),
        styleMetrics: (color: AppPalette.duoBlue, size: ctx.metrics.size),
      ),
    );
  }
  return TextSpan(
    text: full.substring(1, full.length - 1),
    style: AppTypography.number.copyWith(
      fontSize: ctx.metrics.size - 1,
      color: AppPalette.duoGreenShadow,
      backgroundColor: AppPalette.panel,
    ),
  );
}
