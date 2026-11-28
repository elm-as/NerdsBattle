import 'math_unicode_normalizer.dart';

/// Nettoyeur et préprocesseur LaTeX / Markdown académique inspiré de `MathText.jsx` et `MarkdownRenderer.jsx`.
/// Fonctions pures garantissant un rendu sans scories d'échappement JSON ni commandes TeX orphelines.
class MathTexSanitizer {
  const MathTexSanitizer._();

  /// Convertit les `\n` littéraux (JSON doublement échappé) sans toucher aux commandes TeX (`\neq`, `\nu`, `\notin`, `\nabla`, etc.).
  static final _escapedNewlineRegex = RegExp(
    r'(?<!\\)\\n(?!(?:eq|otin|u|abla|eg|leq|geq|atural|mid|parallel|i|rightarrow|Rightarrow|leftrightarrow|Leftrightarrow|supseteq|subseteq|ewline|oindent|onumber|ormalsize|ot|sim|cong)\b)',
  );
  static final _escapedQuoteRegex = RegExp(r'\\"');
  static final _htmlBreakRegex = RegExp(r'<br\s*/?>', caseSensitive: false);
  static final _escapedMultXRegex = RegExp(r'(?<=\d)\\+x(?=\s|$)');
  static final _rowBreakPlusCmdRegex = RegExp(r'(?<!\\)\\{3}([a-zA-Z]{2,})');
  static final _quadRowBreakRegex = RegExp(r'\\{4,}');
  static final _doubleBackslashCmdRegex = RegExp(r'\\{2,}([a-zA-Z]{2,})');
  static final _doubleBackslashSymRegex =
      RegExp(r'\\{2,}([,;:!|%$&#_{}()\[\]])');
  static final _strayBackslashBeforeScriptRegex = RegExp(r'\\+(?=\^|_|°)');

  static final _altDisplayRegex = RegExp(r'(?<!\\)\\+\[([\s\S]+?)(?<!\\)\\+\]');
  static final _altInlineRegex = RegExp(r'(?<!\\)\\+\(([\s\S]+?)(?<!\\)\\+\)');
  static final _mathSegmentSplitRegex = RegExp(
    r'(\$\$[\s\S]+?\$\$|\$(?:[^$\n\\]|\\.)+?\$(?!\d))',
  );

  static final _orphanEnvRegex = RegExp(
    r'\\begin\{([a-zA-Z*]+)\}[\s\S]*?\\end\{\1\}',
  );
  static final _orphanCommandSequenceRegex = RegExp(
    r'((?:[0-9]+(?:\.[0-9]+)?|[a-zA-Z])?\\[a-zA-Z]+(?:\{(?:[^{}]|\{[^{}]*\})*\})*(?:\x27)*(?:\s*(?:[\^_]\{?[^{}\s]+\}?|[+\-*/=<>≤≥≠±×÷·⇒⇔→]|\\times|\\cdot|\\in|\\notin|\\subset|\\cup|\\cap|\\setminus|\\circ|\\to|\\rightarrow|\\Rightarrow|\\Leftrightarrow|\\iff|\\leq|\\geq|\\neq|\\approx)\s*(?:\\[a-zA-Z]+(?:\{(?:[^{}]|\{[^{}]*\})*\})*|[a-zA-Z0-9]+(?:[\^_]\{?[^{}\s]+\}?|\{[^{}]*\})*(?:\x27)*))*)(?=[\s.,;:!?)]|$)',
  );
  static final _orphanSubSupRegex = RegExp(
    r'(\b[0-9a-zA-Z]+(?:\([a-zA-Z0-9,\s]+\))?[\^_](?:\{[^{}]+\}|[0-9a-zA-Z+\-]+)(?:\s*[=<>≤≥≠]\s*[0-9a-zA-Z+\-]+)?)',
  );

  static final _doubleSuperscriptRegex =
      RegExp(r'\^([+\-*a-zA-Z0-9])\^([+\-*a-zA-Z0-9])');
  static final _doubleSubscriptRegex =
      RegExp(r'_([a-zA-Z0-9])_(\{[^{}]+\}|[a-zA-Z0-9])');
  static final _sidesetRegex = RegExp(
    r'\\sideset\{((?:[^{}]|\{[^{}]*\})*)\}\{((?:[^{}]|\{[^{}]*\})*)\}\{((?:[^{}]|\{[^{}]*\})*)\}',
  );
  static final _unclosedEscapedSetRegex =
      RegExp(r'\\\{([^{}\s]+(?<!\\))\}');
  static final _topLevelCrRegex = RegExp(r'\\{2,}(?=\s|$)');

  static const _mathFuncWords = {
    'sin', 'cos', 'tan', 'ln', 'log', 'exp', 'lim', 'max', 'min',
    'sup', 'inf', 'mod', 'bar', 'arg', 'det', 'ker', 'dx', 'dy', 'dt',
  };

  /// Restaure les séquences LaTeX altérées par un déséchappement JSON (\t, \n, \r, \b, \f).
  static String restoreCorruptedControlEscapes(String raw) {
    if (raw.isEmpty) return '';
    return raw
        .replaceAll(r'\r\n', '\n')
        .replaceAllMapped(
          RegExp(r'\\?\t(imes|ext|heta|riangle|ilde|frac|op|herefore|wohead)'),
          (m) => '\\t${m[1]}',
        )
        .replaceAllMapped(
          RegExp(r'\\?\t(an|au)(?![a-zA-Z])'),
          (m) => '\\t${m[1]}',
        )
        .replaceAllMapped(
          RegExp(r'\\?\to(?=[0-9+\-\s\\{(]|$)'),
          (_) => r'\to',
        )
        .replaceAllMapped(
          RegExp(r'\\?\x08(egin|eta|inom|ig|ar|oxed|ullet|matrix|mod)(?![a-zA-Z])'),
          (m) => '\\b${m[1]}',
        )
        .replaceAllMapped(
          RegExp(r'\\?\x0C(rac|orall|lat|rown)'),
          (m) => '\\f${m[1]}',
        )
        .replaceAllMapped(
          RegExp(r'\\?\r(ightleftharpoons|ightarrow|ight|ho|angle|ceil|floor)'),
          (m) => '\\r${m[1]}',
        )
        .replaceAllMapped(
          RegExp(r'\\\s*\n\s*(eq|u|abla|otin|atural|eg|i|mid|parallel|cong)(?![a-zA-Z])'),
          (m) => '\\n${m[1]}',
        )
        .replaceAllMapped(
          RegExp(r'(?<=[\s*+/=({h\\]|\\times|\\cdot)\n\s*u(?=[}\s$+\-*/=),.]|$)'),
          (_) => r'\nu',
        )
        .replaceAllMapped(
          RegExp(r'\n(eq|otin|abla|leq|geq|parallel|mid)(?![a-zA-Z])'),
          (m) => '\\n${m[1]}',
        );
  }

  /// Réduit les antislashs doublés par l'échappement JSON sans détruire `\\` dans les matrices.
  static String collapseEscapedBackslashes(String raw) {
    if (raw.isEmpty) return '';
    return raw
        .replaceAll(_strayBackslashBeforeScriptRegex, '')
        .replaceAllMapped(_rowBreakPlusCmdRegex, (m) => '\\\\ \\${m[1]}')
        .replaceAll(_quadRowBreakRegex, r'\\')
        .replaceAllMapped(_doubleBackslashCmdRegex, (m) => '\\${m[1]}')
        .replaceAllMapped(_doubleBackslashSymRegex, (m) => '\\${m[1]}');
  }

  /// Nettoie une expression TeX interne avant passage à `Math.tex`.
  static String cleanTeX(String raw) {
    if (raw.isEmpty) return '';
    var s = restoreCorruptedControlEscapes(raw);
    s = collapseEscapedBackslashes(s);
    s = normalizeUnicodeMathInTeX(s);
    s = s
        .replaceAll(r'\iff', r'\Longleftrightarrow')
        .replaceAll(RegExp(r'\\x(?![a-zA-Z])'), r'\times ')
        .replaceAllMapped(_sidesetRegex, (m) => '{${m[1]}}${m[2]}${m[3]}')
        .replaceAllMapped(_unclosedEscapedSetRegex, (m) => '\\{${m[1]}\\}')
        .replaceAllMapped(_doubleSuperscriptRegex, (m) => '^{${m[1]}${m[2]}}')
        .replaceAllMapped(_doubleSubscriptRegex, (m) => '_{${m[1]}_${m[2]}}');

    if (!s.contains(r'\begin{')) {
      s = s.replaceAll(_topLevelCrRegex, r'\,');
    }
    return s.trim();
  }

  /// Normalise les délimiteurs LaTeX `\[...\]` et `\(...\)` en `$$...$$` et `$...$`.
  static String normalizeDelimiters(String input) {
    return input
        .replaceAllMapped(_altDisplayRegex, (m) => '\$\$${m[1]}\$\$')
        .replaceAllMapped(_altInlineRegex, (m) => '\$${m[1]}\$');
  }

  /// Détecte si une chaîne entière sans `$` est une formule mathématique pure (hors prose).
  static bool isRawMathExpression(String input) {
    final s = input.trim();
    if (s.isEmpty || s.contains('\n')) return false;
    final openBraces = '{'.allMatches(s).length;
    final closeBraces = '}'.allMatches(s).length;
    if (openBraces != closeBraces) return false;

    final stripped = s
        .replaceAll(RegExp(r'\\(?:text|mathrm)\{[^{}]*\}'), '')
        .replaceAll(RegExp(r'\\[a-zA-Z]+'), '');
    if (RegExp(r'[éèêëàâîïôùûçÉÈÊÀ?]').hasMatch(stripped)) return false;

    final proseWords = RegExp(r'\b[a-zA-Z]{2,}\b')
        .allMatches(stripped)
        .map((m) => m[0]!.toLowerCase())
        .where((w) => !_mathFuncWords.contains(w))
        .toList();
    if (proseWords.isNotEmpty) return false;

    final hasLatexCmd = RegExp(r'\\[a-zA-Z]+').hasMatch(s);
    final hasSubOrSup = RegExp(r'[\w\d]+[\^_]\{?[^\s}]+\}?').hasMatch(s);
    final hasOperator = RegExp(r'[=<>≤≥≠±×÷]').hasMatch(s);
    return hasLatexCmd || hasSubOrSup || hasOperator;
  }

  /// Prépare un segment de texte en enveloppant toutes les expressions TeX orphelines dans `$...$`.
  static String prepareMathInText(String input) {
    if (input.isEmpty) return '';
    var text = restoreCorruptedControlEscapes(input);
    text = text
        .replaceAll(_escapedQuoteRegex, '"')
        .replaceAll(_escapedMultXRegex, '×');
    text = collapseEscapedBackslashes(text);
    text = normalizeDelimiters(text);

    if (!text.contains(r'$') && isRawMathExpression(text)) {
      return '\$${text.trim()}\$';
    }

    return _applyOutsideMathSegments(text, _wrapOrphanMathInPlainSegment);
  }

  static String _applyOutsideMathSegments(
    String text,
    String Function(String plain) transform,
  ) {
    final buffer = StringBuffer();
    int lastEnd = 0;

    for (final match in _mathSegmentSplitRegex.allMatches(text)) {
      if (match.start > lastEnd) {
        buffer.write(transform(text.substring(lastEnd, match.start)));
      }
      buffer.write(match.group(0));
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      buffer.write(transform(text.substring(lastEnd)));
    }
    return buffer.toString();
  }

  static String _wrapOrphanMathInPlainSegment(String segment) {
    if (segment.isEmpty) return segment;
    var updated = _applyOutsideMathSegments(
      segment,
      (plain) => plain.replaceAllMapped(_orphanEnvRegex, (m) => '\$${m[0]}\$'),
    );

    updated = _applyOutsideMathSegments(
      updated,
      (plain) => plain.replaceAllMapped(_orphanCommandSequenceRegex, (m) {
        final token = m.group(0) ?? '';
        final trimmed = token.trim();
        if (trimmed.isEmpty) return token;
        final leading = token.substring(0, token.indexOf(trimmed));
        final trailing = token.substring(leading.length + trimmed.length);
        return '$leading\$$trimmed\$$trailing';
      }),
    );

    return _applyOutsideMathSegments(
      updated,
      (plain) => plain.replaceAllMapped(_orphanSubSupRegex, (m) => '\$${m[1]}\$'),
    );
  }

  /// Normalise défensivement un document Markdown complet (tables GFM, blocs TeX multilignes).
  static String sanitizeMarkdownDocument(String raw) {
    if (raw.isEmpty) return '';
    var s = restoreCorruptedControlEscapes(raw);
    s = s
        .replaceAll(r'\r\n', '\n')
        .replaceAll(_escapedNewlineRegex, '\n')
        .replaceAll(_escapedQuoteRegex, '"')
        .replaceAll(_escapedMultXRegex, '×')
        .replaceAll(_htmlBreakRegex, '\n');
    s = collapseEscapedBackslashes(s);
    s = normalizeDelimiters(s);

    final lines = s.split('\n');
    final cleaned = <String>[];
    bool inMultilineLatex = false;

    for (var line in lines) {
      if (line.contains(r'\begin{') && !line.contains(r'\end{')) {
        inMultilineLatex = true;
      } else if (line.contains(r'\end{')) {
        inMultilineLatex = false;
      }

      if (RegExp(r'^\s*\\+\s*$').hasMatch(line)) {
        cleaned.add('');
        continue;
      }

      if (RegExp(r'^\s*\|.*\|\s*\\+\s*$').hasMatch(line)) {
        line = line.replaceFirst(RegExp(r'\|\s*\\+\s*$'), '|');
      } else if (RegExp(r'\$\$\s*\\+\s*$').hasMatch(line)) {
        line = line.replaceFirst(RegExp(r'\$\$\s*\\+\s*$'), r'$$');
      } else if (!inMultilineLatex) {
        line = line.replaceAllMapped(
          RegExp(r'([^\\])\\+$'),
          (m) => '${m[1]}',
        ).trimRight();
      }

      final trimmed = line.trim();
      if (trimmed.startsWith(r'$$') &&
          trimmed.endsWith(r'$') &&
          !trimmed.endsWith(r'$$') &&
          trimmed.length > 3) {
        line = '$trimmed\$';
      }

      cleaned.add(line);
    }

    return cleaned.join('\n');
  }
}
