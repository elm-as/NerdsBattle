/// Nettoyeur et préprocesseur LaTeX / Markdown académique inspiré de `MathText.jsx` et `MarkdownRenderer.jsx`.
/// Fonctions pures garantissant un rendu sans scories d'échappement JSON ni commandes TeX orphelines.
class MathTexSanitizer {
  const MathTexSanitizer._();

  static final _doubleBackslashCmdRegex = RegExp(r'\\{2,}([a-zA-Z]+)');
  static final _doubleBackslashSpaceRegex = RegExp(r'\\{2,}([,;:!])');
  static final _quadBackslashRowBreakRegex = RegExp(r'\\{3,}');
  static final _altDisplayRegex = RegExp(r'\\\[([\s\S]+?)\\\]');
  static final _altInlineRegex = RegExp(r'\\\(([\s\S]+?)\\\)');
  static final _mathSegmentSplitRegex =
      RegExp(r'(\$\$[\s\S]+?\$\$|\$(?:[^$\\]|\\.)+?\$)');

  static final _orphanCommandSequenceRegex = RegExp(
    r'(\\[a-zA-Z]+(?:\{[^{}]*\})*(?:\s*(?:[\^_]\{?[^{}\s]+\}?|[+\-*/=<>≤≥±×÷·]|\\times|\\cdot|\\in|\\subset|\\cup|\\cap|\\to|\\rightarrow|\\iff|\\leq|\\geq|\\neq)\s*(?:\\[a-zA-Z]+(?:\{[^{}]*\})*|[a-zA-Z0-9]+(?:\{[^{}]*\})*|[0-9]+))*)',
  );

  static final _orphanSubSupRegex = RegExp(
    r'(\b[0-9a-zA-Z]+[\^_](?:\{[^{}]+\}|[0-9a-zA-Z+\-]+)(?:\s*[=<>≤≥]\s*[0-9a-zA-Z+\-]+)?)',
  );

  /// Restaure les séquences LaTeX altérées par un déséchappement JSON (\t, \n, \r, \b, \f).
  static String restoreCorruptedControlEscapes(String raw) {
    if (raw.isEmpty) return '';
    return raw
        .replaceAll(r'\r\n', '\n')
        .replaceAllMapped(
          RegExp(r'\t(imes|ext|an|heta|au|o|riangle|ilde|frac|op)\b'),
          (m) => '\\t${m[1]}',
        )
        .replaceAllMapped(
          RegExp(r'\x08(egin|eta|inom|ig|ar|oxed|ullet)\b'),
          (m) => '\\b${m[1]}',
        )
        .replaceAllMapped(
          RegExp(r'\x0C(rac|orall)\b'),
          (m) => '\\f${m[1]}',
        )
        .replaceAllMapped(
          RegExp(r'\r(ightarrow|ight|ho|angle|ceil|floor)\b'),
          (m) => '\\r${m[1]}',
        )
        .replaceAllMapped(
          RegExp(r'\\\s*\n\s*(eq|u|abla|otin|atural|eg|i|mid|parallel)\b'),
          (m) => '\\n${m[1]} ',
        )
        .replaceAllMapped(
          RegExp(r'\n(eq|otin|abla)\b'),
          (m) => '\\n${m[1]}',
        );
  }

  /// Nettoie une expression TeX interne avant passage à `Math.tex`.
  static String cleanTeX(String raw) {
    if (raw.isEmpty) return '';
    var s = restoreCorruptedControlEscapes(raw);
    s = s
        .replaceAll(_doubleBackslashSpaceRegex, r'\$1')
        .replaceAll(_quadBackslashRowBreakRegex, r'\\')
        .replaceAll(_doubleBackslashCmdRegex, r'\$1')
        .replaceAll(RegExp(r'\\{2,}([{}])'), r'$1')
        .replaceAll(r'\,', ' ')
        .replaceAll(r'\iff', r'\Longleftrightarrow')
        .trim();
    return s;
  }

  /// Normalise les délimiteurs LaTeX `\[...\]` et `\(...\)` en `$$...$$` et `$...$`.
  static String normalizeDelimiters(String input) {
    return input
        .replaceAllMapped(_altDisplayRegex, (m) => '\$\$${m[1]}\$\$')
        .replaceAllMapped(_altInlineRegex, (m) => '\$${m[1]}\$');
  }

  /// Détecte si une chaîne entière sans `$` est une expression mathématique pure.
  static bool isRawMathExpression(String input) {
    final s = input.trim();
    if (s.isEmpty) return false;
    final hasLatexCmd = RegExp(r'\\[a-zA-Z]+').hasMatch(s);
    final hasSubOrSup = RegExp(r'[\w\d]+[\^_]\{?[^\s}]+\}?').hasMatch(s);
    final isEquation = RegExp(r'^[\w\d\\_{}^+\-*/().=,\s<>≤≥±×÷|]+$').hasMatch(s) &&
        (hasLatexCmd || hasSubOrSup || RegExp(r'[=<>≤≥±×÷]').hasMatch(s));
    return hasLatexCmd || (hasSubOrSup && isEquation);
  }

  /// Prépare un segment de texte en enveloppant toutes les expressions TeX orphelines dans `$...$`,
  /// même si le texte contient déjà d'autres formules entre `$`.
  static String prepareMathInText(String input) {
    if (input.isEmpty) return '';
    var text = restoreCorruptedControlEscapes(input);
    text = text
        .replaceAll(_doubleBackslashSpaceRegex, r'\$1')
        .replaceAll(_doubleBackslashCmdRegex, r'\$1');
    text = normalizeDelimiters(text);

    if (!text.contains(r'$') && isRawMathExpression(text)) {
      return '\$${text.trim()}\$';
    }

    final buffer = StringBuffer();
    int lastEnd = 0;

    for (final match in _mathSegmentSplitRegex.allMatches(text)) {
      if (match.start > lastEnd) {
        final plainSegment = text.substring(lastEnd, match.start);
        buffer.write(_wrapOrphanMathInPlainSegment(plainSegment));
      }
      buffer.write(match.group(0));
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      buffer.write(_wrapOrphanMathInPlainSegment(text.substring(lastEnd)));
    }

    return buffer.toString();
  }

  static String _wrapOrphanMathInPlainSegment(String segment) {
    if (segment.isEmpty) return segment;
    var updated = segment.replaceAllMapped(_orphanCommandSequenceRegex, (m) {
      final token = m.group(0) ?? '';
      final trimmed = token.trim();
      if (trimmed.isEmpty) return token;
      final leading = token.substring(0, token.indexOf(trimmed));
      final trailing = token.substring(leading.length + trimmed.length);
      return '$leading\$$trimmed\$$trailing';
    });

    // Enveloppe les exposants/indices restants hors délimiteurs $
    final parts = updated.split(_mathSegmentSplitRegex);
    if (parts.length == 1 && !updated.contains(r'$')) {
      return updated.replaceAllMapped(_orphanSubSupRegex, (m) => '\$${m[1]}\$');
    }
    return updated;
  }

  /// Normalise défensivement un document Markdown complet (tables GFM, blocs TeX multilignes).
  static String sanitizeMarkdownDocument(String raw) {
    if (raw.isEmpty) return '';
    var s = restoreCorruptedControlEscapes(raw);
    s = s.replaceAll('\\r\\n', '\n').replaceAll('\\n', '\n');
    s = s
        .replaceAll(_doubleBackslashSpaceRegex, r'\$1')
        .replaceAll(_doubleBackslashCmdRegex, r'\$1');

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
        line = line.replaceFirst(RegExp(r'([^\\])\\+$'), r'$1').trimRight();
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

