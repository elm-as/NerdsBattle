import 'math_unicode_equation_wrapper.dart';
import 'math_unicode_normalizer.dart';

/// Nettoyeur et préprocesseur LaTeX / Markdown académique.
/// Fonctions pures garantissant un rendu sans scories d'échappement JSON ni commandes TeX orphelines.
class MathTexSanitizer {
  const MathTexSanitizer._();

  /// Regex partagée pour les formules inline `$...$` avec garde monétaire anti-faux-positifs
  /// (ex: `$67 en 1953 à $35.000` ou `$67 ... $x$` ne capture pas `$67`).
  static const String inlineMathSource =
      r'(?<!(?:^|[^\\])(?:\\\\)*\\)\$(?!\d+(?:[.,]\d+)*(?:[.,;:!?)\]]|\s+(?![+\-*/=<>≤≥≠±×÷·\\])|$))(?:[^$\n\\]|\\.)+?\$(?!\d)';

  static final RegExp inlineMathPattern = RegExp(inlineMathSource);

  /// Convertit les `\n` / `\\n` littéraux (JSON échappé ou doublement échappé) sans toucher aux commandes TeX (`\neq`, `\nu`, etc.).
  static final _escapedNewlineAnyDepthRegex = RegExp(
    r'\\+(?:r\\+)?n(?!(?:eq|otin|u|abla|eg|leq|geq|atural|mid|parallel|i|rightarrow|Rightarrow|leftrightarrow|Leftrightarrow|supseteq|subseteq|ewline|oindent|onumber|ormalsize|ot|sim|cong|exists)(?![a-zA-Z]))',
  );
  static final _fenceNewlineBeforeRegex = RegExp(r'\\+(?:r\\+)?n(?=[ \t]*```)');
  static final _fenceNewlineAfterRegex = RegExp(r'(?<=```[a-zA-Z0-9_-]*[ \t]*)\\+(?:r\\+)?n');
  static final _escapedQuoteRegex = RegExp(r'\\"');
  static final _htmlBreakRegex = RegExp(r'<br\s*/?>', caseSensitive: false);
  static final _escapedMultXRegex = RegExp(r'(?<=\d)\\+x(?=\s|$)');
  static final _rowBreakPlusCmdRegex = RegExp(r'(?<!\\)\\{3}([a-zA-Z]{2,})');
  static final _quadRowBreakRegex = RegExp(r'\\{4,}');
  static final _doubleBackslashCmdRegex = RegExp(r'\\{2,}([a-zA-Z]{2,})');
  static final _doubleBackslashSymRegex =
      RegExp(r'\\{2,}([,;:!|%$&#_{}()\[\]])');
  static final _doubleBackslashNonDelimSymRegex =
      RegExp(r'\\{2,}([,;:!|%$&#_{}])');
  static final _strayBackslashBeforeScriptRegex = RegExp(r'\\+(?=\^|_|°)');
  static final _rowBreakSpacingRegex = RegExp(
    r'^\[\s*-?\d+(?:\.\d+)?\s*(?:pt|em|ex|mm|cm|in|pc|bp|dd|cc|sp)\s*\]',
  );

  static final _altDisplayRegex = RegExp(
    r'(?<!\\)((?:\\\\)*)\\\[([\s\S]+?)(?<!\\)((?:\\\\)*)\\\]',
  );
  static final _altInlineRegex = RegExp(
    r'(?<!\\)((?:\\\\)*)\\\(([\s\S]+?)(?<!\\)((?:\\\\)*)\\\)',
  );
  static final _mathSegmentSplitRegex = RegExp(
    r'(\$\$[\s\S]+?\$\$|' + inlineMathSource + r'|`[^`\n]+`)',
  );

  static final _orphanEnvRegex = RegExp(
    r'\\begin\{([a-zA-Z*]+)\}[\s\S]*?\\end\{\1\}',
  );
  static const String _texCommandAtom =
      r'''(?:[0-9]+(?:\.[0-9]+)?|[a-zA-Z])?\\[a-zA-Z]{2,}(?:\{(?:[^{}]|\{[^{}]*\})*\})*(?:\\\{[^{}]*\})?(?:[\^_]\{?[^{}\s,+\-*/=<>≤≥≠±×÷·)\]"]+\}?)*(?:\x27)*''';
  static const String _rhsOperandAtom =
      '(?:$_texCommandAtom|'
      r'''[a-zA-Z0-9]+(?:[\^_]\{?[^{}\s,+\-*/=<>≤≥≠±×÷·)\]"]+\}?|\{[^{}]*\})*(?:\\%|%)?(?:\x27)*)''';
  static const String _binaryMathOp =
      r'''(?:[\^_]\{?[^{}\s]+\}?|[+\-*/=<>≤≥≠±×÷·⇒⇔→]|\\times|\\cdot|\\in|\\notin|\\subset|\\cup|\\cap|\\setminus|\\circ|\\to|\\rightarrow|\\Rightarrow|\\Leftrightarrow|\\iff|\\leq|\\geq|\\neq|\\approx)''';
  static final _orphanCommandSequenceRegex = RegExp(
    '($_texCommandAtom'
    r'(?:\s*'
    '$_binaryMathOp'
    r'\s*'
    '$_rhsOperandAtom'
    r''')*)(?=[\s.,;:!?)\]"'»]|$)''',
  );
  static final _orphanRelationCommandRegex = RegExp(
    r'''((?:\\(?:approx|geq|leq|neq|equiv|pm|mp|sim|simeq|cong|propto))\s*[+-]?[0-9]+(?:[.,][0-9]+)?(?:\\?%)?)(?=[\s.,;:!?)\]"'»]|$)''',
  );
  static final _orphanSingleCommandRegex = RegExp(
    r'''((?:[0-9]+(?:\.[0-9]+)?|[a-zA-Z])?\\[a-zA-Z]{2,}(?:\{(?:[^{}]|\{[^{}]*\})*\})*(?:\\\{[^{}]*\})?(?:[\^_]\{?[^{}\s,+\-*/=<>≤≥≠±×÷·)\]"]+\}?)*(?:\x27)*)''',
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
  static final _unsupportedEnvRegex = RegExp(
    r'\\begin\{(align\*?|split|eqnarray\*?|gather\*?|gathered)\}([\s\S]*?)\\end\{\1\}',
  );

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
          RegExp(
            r'\\?\t(imes|extstyle|ext|heta|riangle|ilde|frac|binom|op|herefore|wohead|anh)',
          ),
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
          RegExp(
            r'\\?\x08(egin|eta|inom|igcup|igcap|ig|ar|oxed|ullet|matrix|mod|oldsymbol|ot)(?![a-zA-Z])',
          ),
          (m) => '\\b${m[1]}',
        )
        .replaceAllMapped(
          RegExp(r'\\?\x0C(rac|orall|lat|rown|box)'),
          (m) => '\\f${m[1]}',
        )
        .replaceAllMapped(
          RegExp(r'\\?\r(ightleftharpoons|ightarrow|ight|ho|angle|ceil|floor)'),
          (m) => '\\r${m[1]}',
        )
        .replaceAllMapped(
          RegExp(
            r'\\\s*\n\s*(eq|u|abla|otin|atural|eg|i|mid|parallel|cong|exists)(?![a-zA-Z])',
          ),
          (m) => '\\n${m[1]}',
        )
        .replaceAllMapped(
          RegExp(r'(?<=[\s*+/=({h\\]|\\times|\\cdot)\n\s*u(?![a-zA-Z])'),
          (_) => r'\nu',
        )
        .replaceAllMapped(
          RegExp(r'\n(eq|otin|abla|leq|geq|parallel|mid|exists)(?![a-zA-Z])'),
          (m) => '\\n${m[1]}',
        );
  }

  static String _decodeHexAndUnicodeEscapes(String raw) {
    return raw
        .replaceAll(RegExp(r'\\+x27', caseSensitive: false), "'")
        .replaceAll(RegExp(r'\\+u0027', caseSensitive: false), "'")
        .replaceAll(RegExp(r'\\+x22', caseSensitive: false), '"')
        .replaceAll(RegExp(r'\\+u0022', caseSensitive: false), '"');
  }

  /// Réduit les antislashs doublés par l'échappement JSON sans détruire `\\` dans les matrices.
  static String collapseEscapedBackslashes(String raw) {
    if (raw.isEmpty) return '';
    var s = raw
        .replaceAll(_strayBackslashBeforeScriptRegex, '')
        .replaceAllMapped(_rowBreakPlusCmdRegex, (m) => '\\\\ \\${m[1]}')
        .replaceAll(_quadRowBreakRegex, r'\\')
        .replaceAllMapped(_doubleBackslashCmdRegex, (m) => '\\${m[1]}');

    return _collapseSymbolsOutsideEnvironments(s);
  }

  static String _collapseSymbolsOutsideEnvironments(String input) {
    final buffer = StringBuffer();
    var lastEnd = 0;

    for (final match in _orphanEnvRegex.allMatches(input)) {
      if (match.start > lastEnd) {
        buffer.write(_collapsePlainSymbols(input.substring(lastEnd, match.start)));
      }
      buffer.write(
        match.group(0)!.replaceAllMapped(
          _doubleBackslashNonDelimSymRegex,
          (m) => '\\${m[1]}',
        ),
      );
      lastEnd = match.end;
    }

    if (lastEnd < input.length) {
      buffer.write(_collapsePlainSymbols(input.substring(lastEnd)));
    }
    return buffer.toString();
  }

  static String _collapsePlainSymbols(String segment) {
    return segment.replaceAllMapped(_doubleBackslashSymRegex, (m) {
      final sym = m[1]!;
      if (sym == '[') {
        final tail = segment.substring(m.end - 1);
        if (_rowBreakSpacingRegex.hasMatch(tail)) {
          return r'\\[';
        }
      }
      return '\\$sym';
    });
  }

  /// Nettoie une expression TeX interne avant passage à `Math.tex`.
  static String cleanTeX(String raw) {
    if (raw.isEmpty) return '';
    var s = restoreCorruptedControlEscapes(raw);
    s = _decodeHexAndUnicodeEscapes(s);
    s = collapseEscapedBackslashes(s);
    s = normalizeUnicodeMathInTeX(s);
    s = _replaceCeCommands(s);
    s = _normalizeUnsupportedEnvironments(s);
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

  static String _normalizeUnsupportedEnvironments(String tex) {
    var out = tex;
    while (_unsupportedEnvRegex.hasMatch(out)) {
      out = out.replaceAllMapped(_unsupportedEnvRegex, (m) {
        final env = m[1]!;
        final body = m[2]!;
        if (env == 'gather' || env == 'gather*' || env == 'gathered') {
          return '\\begin{array}{c}$body\\end{array}';
        }
        if (env == 'eqnarray' || env == 'eqnarray*') {
          final isThreeCol = RegExp(r'&[^&\n]*&').hasMatch(body);
          return isThreeCol
              ? '\\begin{array}{rcl}$body\\end{array}'
              : '\\begin{aligned}$body\\end{aligned}';
        }
        return '\\begin{aligned}$body\\end{aligned}';
      });
    }
    return out;
  }

  static String _replaceCeCommands(String input) {
    if (!input.contains(r'\ce')) return input;
    final buffer = StringBuffer();
    final ceRegex = RegExp(r'\\ce\s*\{');
    var cursor = 0;

    while (cursor < input.length) {
      final match = ceRegex.firstMatch(input.substring(cursor));
      if (match == null) {
        buffer.write(input.substring(cursor));
        break;
      }
      final absStart = cursor + match.start;
      final openBrace = cursor + match.end - 1;
      final closeBrace = _findClosingBrace(input, openBrace);
      if (closeBrace == -1) {
        buffer.write(input.substring(cursor));
        break;
      }
      buffer.write(input.substring(cursor, absStart));
      buffer.write(_translateChemicalFormula(input.substring(openBrace + 1, closeBrace)));
      cursor = closeBrace + 1;
    }
    return buffer.toString();
  }

  static int _findClosingBrace(String input, int openIdx) {
    var depth = 0;
    for (var i = openIdx; i < input.length; i++) {
      if (i > 0 && input[i - 1] == r'\') continue;
      if (input[i] == '{') {
        depth++;
      } else if (input[i] == '}') {
        depth--;
        if (depth == 0) return i;
      }
    }
    return -1;
  }

  static String _translateChemicalFormula(String expr) {
    final out = StringBuffer();
    var i = 0;
    var atTermStart = true;
    var hasAtomBase = false;

    while (i < expr.length) {
      final ch = expr[i];
      if (ch == ' ' || ch == '\t' || ch == '\n') {
        if (out.isNotEmpty && !out.toString().endsWith(' ')) out.write(' ');
        atTermStart = true;
        hasAtomBase = false;
        i++;
        continue;
      }

      final arrow = _matchChemicalArrow(expr, i);
      if (arrow != null) {
        _writeTrimmedArrow(out, arrow.tex);
        atTermStart = true;
        hasAtomBase = false;
        i += arrow.length;
        continue;
      }

      if ((ch == '+' || ch == '-') && _isBinaryChemOperator(expr, i, atTermStart)) {
        out.write(ch);
        atTermStart = true;
        hasAtomBase = false;
        i++;
        continue;
      }

      if ((ch == '+' || ch == '-') && hasAtomBase) {
        out.write('^$ch');
        i++;
        continue;
      }

      if (ch == '^' || ch == '_') {
        final script = _consumeChemScript(expr, i, hasAtomBase);
        out.write(script.tex);
        hasAtomBase = true;
        i = script.nextIndex;
        continue;
      }

      if (ch == r'\') {
        final cmd = RegExp(r'^\\[a-zA-Z]+').firstMatch(expr.substring(i));
        final token = cmd?.group(0) ?? ch;
        out.write(token);
        hasAtomBase = true;
        atTermStart = false;
        i += token.length;
        continue;
      }

      if (_isAsciiLetter(ch)) {
        final letters = RegExp(r'^[A-Za-z]+').firstMatch(expr.substring(i))!.group(0)!;
        out.write('\\text{$letters}');
        hasAtomBase = true;
        atTermStart = false;
        i += letters.length;
        continue;
      }

      if (_isAsciiDigit(ch)) {
        final digits = RegExp(r'^[0-9]+').firstMatch(expr.substring(i))!.group(0)!;
        final isSub = !atTermStart && hasAtomBase;
        out.write(isSub ? (digits.length == 1 ? '_$digits' : '_{$digits}') : digits);
        atTermStart = false;
        i += digits.length;
        continue;
      }

      out.write(ch);
      hasAtomBase = ch == ')' || ch == ']';
      atTermStart = false;
      i++;
    }
    return out.toString().trim();
  }

  static ({String tex, int length})? _matchChemicalArrow(String expr, int i) {
    final rest = expr.substring(i);
    if (rest.startsWith('<=>>') || rest.startsWith('<=>') || rest.startsWith('<->')) {
      final len = rest.startsWith('<=>>') ? 4 : 3;
      return (tex: r'\rightleftharpoons', length: len);
    }
    if (rest.startsWith('->')) return (tex: r'\longrightarrow', length: 2);
    if (rest.startsWith('<-')) return (tex: r'\longleftarrow', length: 2);
    return null;
  }

  static void _writeTrimmedArrow(StringBuffer out, String tex) {
    final current = out.toString();
    if (current.isNotEmpty && !current.endsWith(' ')) out.write(' ');
    out.write('$tex ');
  }

  static bool _isBinaryChemOperator(String expr, int i, bool atTermStart) {
    if (atTermStart) return true;
    final nextSpace = i + 1 < expr.length && expr[i + 1] == ' ';
    final prevSpace = i > 0 && expr[i - 1] == ' ';
    return prevSpace && nextSpace;
  }

  static ({String tex, int nextIndex}) _consumeChemScript(
    String expr,
    int i,
    bool hasAtomBase,
  ) {
    final prefix = hasAtomBase ? '' : '{}';
    final kind = expr[i];
    if (i + 1 < expr.length && expr[i + 1] == '{') {
      final end = _findClosingBrace(expr, i + 1);
      if (end != -1) {
        return (tex: '$prefix$kind${expr.substring(i + 1, end + 1)}', nextIndex: end + 1);
      }
    }
    if (kind == '^') {
      final sup = RegExp(r'^\^([0-9]*[+-]|[0-9a-zA-Z])').firstMatch(expr.substring(i));
      if (sup != null) {
        final inner = sup.group(1)!;
        final wrapped = inner.length == 1 ? inner : '{$inner}';
        return (tex: '$prefix^$wrapped', nextIndex: i + sup.group(0)!.length);
      }
    }
    if (kind == '_') {
      final sub = RegExp(r'^_([0-9]+|[a-zA-Z])').firstMatch(expr.substring(i));
      if (sub != null) {
        final inner = sub.group(1)!;
        final wrapped = inner.length == 1 ? inner : '{$inner}';
        return (tex: '${prefix}_$wrapped', nextIndex: i + sub.group(0)!.length);
      }
    }
    return (tex: '$prefix$kind', nextIndex: i + 1);
  }

  static bool _isAsciiLetter(String ch) {
    final c = ch.codeUnitAt(0);
    return (c >= 65 && c <= 90) || (c >= 97 && c <= 122);
  }

  static bool _isAsciiDigit(String ch) {
    final c = ch.codeUnitAt(0);
    return c >= 48 && c <= 57;
  }

  /// Normalise les délimiteurs LaTeX `\[...\]` et `\(...\)` en `$$...$$` et `$...$`.
  static String normalizeDelimiters(String input) {
    return input
        .replaceAllMapped(
          _altDisplayRegex,
          (m) => '${m[1]}\$\$${m[2]}${m[3]}\$\$',
        )
        .replaceAllMapped(
          _altInlineRegex,
          (m) => '${m[1]}\$${m[2]}${m[3]}\$',
        );
  }

  /// Détecte si une chaîne entière sans `$` est une formule mathématique pure (hors prose).
  static bool isRawMathExpression(String input) {
    final s = input.trim();
    if (s.isEmpty || s.contains('\n') || s.contains('`')) return false;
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
    text = _decodeHexAndUnicodeEscapes(text)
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
    var lastEnd = 0;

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
      (plain) => plain.replaceAllMapped(_orphanEnvRegex, (m) {
        final body = m[0]!;
        final delim = body.contains('\n') ? r'$$' : r'$';
        return '$delim$body$delim';
      }),
    );

    updated = _applyOutsideMathSegments(
      updated,
      (plain) => plain.replaceAllMapped(_orphanRelationCommandRegex, (m) {
        return '\$${m.group(1)!.trim()}\$';
      }),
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

    updated = _applyOutsideMathSegments(
      updated,
      (plain) => plain.replaceAllMapped(_orphanSingleCommandRegex, (m) {
        return '\$${m.group(1)!}\$';
      }),
    );

    updated = _applyOutsideMathSegments(
      updated,
      (plain) => plain.replaceAllMapped(_orphanSubSupRegex, (m) => '\$${m[1]}\$'),
    );

    return _applyOutsideMathSegments(updated, wrapBareUnicodeMathInPlainSegment);
  }

  /// Décode un bloc texte/diagramme doublement échappé (`\n`, `\\n`, `\"`, `\x27`, `\\`)
  /// en préservant les commandes LaTeX (`\neq`, `\nu`, `\nabla`, etc.) et environnements.
  static String unescapeDoubleEscapedBlock(String raw) {
    if (raw.isEmpty) return '';
    var s = _decodeEscapedNewlinesOutsideEnvironments(
      raw.replaceAll('\r\n', '\n').replaceAll(r'\r\n', '\n'),
    );
    s = s.replaceAll(_escapedQuoteRegex, '"');
    s = _decodeHexAndUnicodeEscapes(s);
    return collapseEscapedBackslashes(s);
  }

  static String _decodeEscapedNewlinesOutsideEnvironments(String input) {
    final buffer = StringBuffer();
    var lastEnd = 0;

    for (final match in _orphanEnvRegex.allMatches(input)) {
      if (match.start > lastEnd) {
        buffer.write(
          input
              .substring(lastEnd, match.start)
              .replaceAll(_escapedNewlineAnyDepthRegex, '\n'),
        );
      }
      buffer.write(match.group(0));
      lastEnd = match.end;
    }

    if (lastEnd < input.length) {
      buffer.write(
        input.substring(lastEnd).replaceAll(_escapedNewlineAnyDepthRegex, '\n'),
      );
    }
    return buffer.toString();
  }

  static String _stripStrayBackslashesOutsideEnvs(String plain) {
    final buffer = StringBuffer();
    var lastEnd = 0;

    for (final match in _orphanEnvRegex.allMatches(plain)) {
      if (match.start > lastEnd) {
        buffer.write(
          plain
              .substring(lastEnd, match.start)
              .replaceAll(RegExp(r'(?<!\\)\\{2,}(?=\s)'), ''),
        );
      }
      buffer.write(match.group(0));
      lastEnd = match.end;
    }

    if (lastEnd < plain.length) {
      buffer.write(
        plain
            .substring(lastEnd)
            .replaceAll(RegExp(r'(?<!\\)\\{2,}(?=\s)'), ''),
      );
    }
    return buffer.toString();
  }

  /// Normalise défensivement un document Markdown complet (tables GFM, blocs TeX multilignes).
  /// Protège intégralement les blocs fenced ```` ```...``` ```` contre toute altération JSON/code.
  static String sanitizeMarkdownDocument(String raw) {
    if (raw.isEmpty) return '';
    final withFenceBoundaries = raw
        .replaceAll('\r\n', '\n')
        .replaceAll(_fenceNewlineBeforeRegex, '\n')
        .replaceAll(_fenceNewlineAfterRegex, '\n');

    final segments = _splitFencedCodeSegments(withFenceBoundaries);
    final buffer = StringBuffer();
    for (var i = 0; i < segments.length; i++) {
      if (i > 0) buffer.write('\n');
      final seg = segments[i];
      buffer.write(seg.isCode ? seg.text : _sanitizeMarkdownSegment(seg.text));
    }
    return buffer.toString();
  }

  static List<({bool isCode, String text})> _splitFencedCodeSegments(String doc) {
    final lines = doc.split('\n');
    final segments = <({bool isCode, String text})>[];
    final plainLines = <String>[];
    var i = 0;

    while (i < lines.length) {
      final closeIdx = lines[i].trim().startsWith('```')
          ? _findClosingFenceLine(lines, i + 1)
          : -1;
      if (closeIdx == -1) {
        plainLines.add(lines[i]);
        i++;
        continue;
      }
      if (plainLines.isNotEmpty) {
        segments.add((isCode: false, text: plainLines.join('\n')));
        plainLines.clear();
      }
      segments.add((isCode: true, text: lines.sublist(i, closeIdx + 1).join('\n')));
      i = closeIdx + 1;
    }

    if (plainLines.isNotEmpty) {
      segments.add((isCode: false, text: plainLines.join('\n')));
    }
    return segments;
  }

  static int _findClosingFenceLine(List<String> lines, int startIdx) {
    for (var i = startIdx; i < lines.length; i++) {
      if (lines[i].trim().startsWith('```')) return i;
    }
    return -1;
  }

  static String _sanitizeMarkdownSegment(String segment) {
    var s = restoreCorruptedControlEscapes(segment);
    s = _decodeEscapedNewlinesOutsideEnvironments(
      s.replaceAll(r'\r\n', '\n'),
    );
    s = _decodeHexAndUnicodeEscapes(s)
        .replaceAll(_escapedQuoteRegex, '"')
        .replaceAll(_escapedMultXRegex, '×');
    s = _replaceHtmlBreaksTableAware(s);
    s = collapseEscapedBackslashes(s);
    s = normalizeDelimiters(s);
    s = _applyOutsideMathSegments(s, _stripStrayBackslashesOutsideEnvs);

    final lines = s.split('\n');
    final cleaned = <String>[];
    var inMultilineLatex = false;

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

      line = _cleanTrailingLineBackslash(line, inMultilineLatex);
      cleaned.add(_fixOddTrailingDisplayDollar(line));
    }
    return cleaned.join('\n');
  }

  static String _replaceHtmlBreaksTableAware(String input) {
    if (!input.contains('<')) return input;
    final lines = input.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final replacement = RegExp(r'^\s*\|').hasMatch(lines[i]) ? ' ; ' : '\n';
      lines[i] = lines[i].replaceAll(_htmlBreakRegex, replacement);
    }
    return lines.join('\n');
  }

  static String _cleanTrailingLineBackslash(String line, bool inMultilineLatex) {
    if (RegExp(r'^\s*\|.*\|\s*\\+\s*$').hasMatch(line)) {
      return line.replaceFirst(RegExp(r'\|\s*\\+\s*$'), '|');
    }
    if (RegExp(r'\$\$\s*\\+\s*$').hasMatch(line)) {
      return line.replaceFirst(RegExp(r'\$\$\s*\\+\s*$'), r'$$');
    }
    if (inMultilineLatex) return line;
    return line
        .replaceAllMapped(RegExp(r'([^\\])\\+$'), (m) => '${m[1]}')
        .trimRight();
  }

  static String _fixOddTrailingDisplayDollar(String line) {
    final trimmed = line.trim();
    if (trimmed.startsWith(r'$$') &&
        trimmed.endsWith(r'$') &&
        !trimmed.endsWith(r'$$') &&
        trimmed.length > 3) {
      return '$trimmed\$';
    }
    return line;
  }
}
