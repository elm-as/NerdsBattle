import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import '../logic/math_tex_sanitizer.dart';
import 'math_span_parser.dart';

/// Options typées pour configurer un paragraphe [MathInlineText] tout en gardant <= 3 paramètres.
typedef MathInlineOptions = ({
  TextStyle? baseStyle,
  Color? mathColor,
  double? fontSize,
  TextAlign textAlign,
  int? maxLines,
});

/// Rendu inline d'un paragraphe mixant prose Markdown et formules KaTeX.
/// Feuille de niveau intermédiaire rompant toute dépendance circulaire entre blocs et `MathFormattedText`.
class MathInlineText extends StatelessWidget {
  const MathInlineText({
    super.key,
    required this.text,
    this.options,
  });

  final String text;
  final MathInlineOptions? options;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();

    final baseStyle = options?.baseStyle ??
        AppTypography.body.copyWith(
          color: AppPalette.ink,
          fontSize: options?.fontSize ?? 15,
        );
    final resolvedColor = options?.mathColor ?? baseStyle.color ?? AppPalette.ink;
    final resolvedSize = options?.fontSize ?? baseStyle.fontSize ?? 15;
    final textAlign = options?.textAlign ?? TextAlign.start;
    final maxLines = options?.maxLines;

    final formatted = MathTexSanitizer.prepareMathInText(text);
    final spans = buildRichMathSpans(
      input: formatted,
      baseStyle: baseStyle,
      styleMetrics: (color: resolvedColor, size: resolvedSize),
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
