import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'math_markdown_blocks.dart';
import 'math_tex_sanitizer.dart';

final RegExp _richTokenRegex = RegExp(
  r'(\$\$([\s\S]+?)\$\$'
  r'|\$(?:[^$\n\\]|\\.)+?\$(?!\d)'
  r'|\*\*\*((?:(?!\*\*\*).)+?)\*\*\*'
  r'|\*\*((?:(?!\*\*).)+?)\*\*'
  r'|(?<!\*)\*(?!\s)([^*\n]+?)(?<!\s)\*(?!\*)'
  r'|(?<![\w\\])_(?!\s)([^_\n]+?)(?<!\s)_(?![\w])'
  r'|`([^`\n]+)`)',
);

/// Découpe un paragraphe déjà normalisé en spans riches (TeX inline, gras, italique, code).
List<InlineSpan> buildRichMathSpans({
  required String input,
  required TextStyle baseStyle,
  required ({Color color, double size}) styleMetrics,
}) {
  final spans = <InlineSpan>[];
  int lastIndex = 0;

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
  if (full.startsWith(r'$$')) {
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: InlineMathSpanWidget(
        tex: MathTexSanitizer.cleanTeX(match.group(2) ?? ''),
        color: styleMetrics.color,
        size: styleMetrics.size,
        mathStyle: MathStyle.display,
      ),
    );
  }
  if (full.startsWith(r'$')) {
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: InlineMathSpanWidget(
        tex: MathTexSanitizer.cleanTeX(full.substring(1, full.length - 1)),
        color: styleMetrics.color,
        size: styleMetrics.size,
      ),
    );
  }
  if (match.group(3) != null) {
    return TextSpan(
      children: buildRichMathSpans(
        input: match.group(3)!,
        baseStyle: baseStyle.copyWith(
          fontWeight: FontWeight.w800,
          fontStyle: FontStyle.italic,
          color: baseStyle.color ?? AppPalette.ink,
        ),
        styleMetrics: styleMetrics,
      ),
    );
  }
  if (match.group(4) != null) {
    return TextSpan(
      children: buildRichMathSpans(
        input: match.group(4)!,
        baseStyle: baseStyle.copyWith(
          fontWeight: FontWeight.w800,
          color: baseStyle.color ?? AppPalette.ink,
        ),
        styleMetrics: styleMetrics,
      ),
    );
  }
  if (match.group(5) != null || match.group(6) != null) {
    return TextSpan(
      children: buildRichMathSpans(
        input: match.group(5) ?? match.group(6) ?? '',
        baseStyle: baseStyle.copyWith(fontStyle: FontStyle.italic),
        styleMetrics: styleMetrics,
      ),
    );
  }
  return TextSpan(
    text: match.group(7) ?? '',
    style: AppTypography.number.copyWith(
      fontSize: styleMetrics.size - 1,
      color: AppPalette.duoGreenShadow,
      backgroundColor: AppPalette.panel,
    ),
  );
}
