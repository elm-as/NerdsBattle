/// Détecte et encapsule les équations, coordonnées de points et expressions
/// algébriques Unicode brutes (sans délimiteurs `$`) hors des segments LaTeX.
///
/// Garantit zéro faux positif sur la prose française, les unités (`km²`),
/// la chimie (`H₂O`) et les URLs / liens Markdown, tout en restant idempotent.
String wrapBareUnicodeMathInPlainSegment(String segment) {
  if (segment.isEmpty) return segment;
  if (!_containsMathSignal(segment)) return segment;

  return _applyOutsideProtectedSpans(segment, (plain) {
    var out = _wrapBareEquations(plain);
    out = _wrapBarePointCoordinates(out);
    out = _wrapUnicodeSetNotations(out);
    out = _wrapCompactUnicodeExpressions(out);
    return out;
  });
}

bool _containsMathSignal(String s) {
  return s.contains('=') ||
      s.contains('≤') ||
      s.contains('≥') ||
      s.contains('≠') ||
      s.contains('<') ||
      s.contains('>') ||
      s.contains('±') ||
      s.contains('(') ||
      RegExp(r'[ℝℕℤℚℂ]').hasMatch(s) ||
      RegExp(r'[⁰¹²³⁴⁵⁶⁷⁸⁹₀₁₂₃₄₅₆₇₈₉α-ωΑ-Ω]').hasMatch(s);
}

final _unicodeSetExprRegex = RegExp(
  r'(?:[ℝℕℤℚℂ](?:\s*[*+⁻⁺⁰¹²³⁴⁵⁶⁷⁸⁹]+|\^\d+)?)(?:\s*(?:×|[xX])\s*[ℝℕℤℚℂ](?:\s*[*+⁻⁺⁰¹²³⁴⁵⁶⁷⁸⁹]+|\^\d+)?)*',
);

/// Wraps standalone blackboard-bold set notations (`ℝ`, `ℝ x ℝ`, `ℝ²`, `ℝ*`)
/// in `$...$` and normalizes ASCII ` x ` separators inside set products to ` × `.
String _wrapUnicodeSetNotations(String input) {
  return _applyOutsideProtectedSpans(input, (plain) {
    return plain.replaceAllMapped(_unicodeSetExprRegex, (m) {
      final raw = m.group(0)!;
      final normalized = raw.replaceAll(RegExp(r'\s+[xX]\s+'), ' × ');
      return '\$$normalized\$';
    });
  });
}

const String _inlineMathCurrencyGuardedSource =
    r'(?<!(?:^|[^\\])(?:\\\\)*\\)\$(?!\d+(?:[.,]\d+)*(?:[.,;:!?)\]]|\s+(?![+\-*/=<>≤≥≠±×÷·\\])|$))(?:[^$\n\\]|\\.)+?\$(?!\d)';

final RegExp _protectedSpanRegex = RegExp(
  r'(\$\$[\s\S]+?\$\$'
  '|$_inlineMathCurrencyGuardedSource'
  r'|`[^`\n]+`'
  r'|\[[^\]\n]+\]\([^)\s]+\)'
  r'|https?://\S+)',
);

String _applyOutsideProtectedSpans(
  String input,
  String Function(String plain) transform,
) {
  final buffer = StringBuffer();
  var lastEnd = 0;

  for (final match in _protectedSpanRegex.allMatches(input)) {
    if (match.start > lastEnd) {
      buffer.write(transform(input.substring(lastEnd, match.start)));
    }
    buffer.write(match.group(0));
    lastEnd = match.end;
  }

  if (lastEnd < input.length) {
    buffer.write(transform(input.substring(lastEnd)));
  }
  return buffer.toString();
}

const String _supSubChars =
    r'⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁼⁽⁾ᵃᵇᶜᵈᵉᶠᵍʰⁱʲᵏˡᵐⁿᵒᵖʳˢᵗᵘᵛʷˣʸᶻ₀₁₂₃₄₅₆₇₈₉₊₋₌₍₎ₐₑₕᵢⱼₖₗₘₙₒₚᵣₛₜᵤᵥₓᵧ';
const String _greekChars = r'αβγδεζηθικλμνξπρστυφχψωΓΔΘΛΞΠΣΥΦΨΩ';
const String _relOps = r'=≤≥≠<>';
const String _allOps = r'=≤≥≠<>+\-−*/×·±⇒⇔→';

final RegExp _bareEquationCandidateRegex = RegExp(
  '(?<![\\w$_supSubChars$_greekChars\\\\])'
  '([A-Za-z0-9$_supSubChars$_greekChars(\\[{±\\-\']'
  '[A-Za-z0-9$_supSubChars$_greekChars()\\[\\]\\s$_allOps.,\']*?'
  '[$_relOps]'
  '[A-Za-z0-9$_supSubChars$_greekChars()\\[\\]\\s$_allOps.,\']*'
  '[A-Za-z0-9$_supSubChars$_greekChars)\\]\'])'
  '(?=[\\s.,;:!?)"\\]\'»*]|\$)',
);

final RegExp _proseAccentRegex = RegExp(r'[éèêëàâîïôùûçÉÈÊÀ]');
final RegExp _longWordRegex = RegExp(r'[A-Za-z]{3,}');
final RegExp _hasScriptOrGreekRegex =
    RegExp('[$_supSubChars$_greekChars±]');
final RegExp _inlineFractionInEqRegex = RegExp(
  r'(?<![\w/])'
  '([A-Za-z0-9$_supSubChars$_greekChars\']+|\\([^()\\n]+\\))'
  r'\s*/\s*'
  '([A-Za-z0-9$_supSubChars$_greekChars\']+|\\([^()\\n]+\\))'
  r'(?![\w/])',
);
final RegExp _chainedRelRegex = RegExp(r'[<>=≤≥≠].*[<>=≤≥≠]');
final RegExp _trailingZeroEqRegex = RegExp(r'[=]\s*0\s*$');
final RegExp _unitLikeEqRegex = RegExp(r'\b(?:km|cm|mm|kg|mg|ml|hab|kW|kJ|eV|Pa|Hz)\b');

const Set<String> _allowedMathWords = {
  'sin', 'cos', 'tan', 'ln', 'log', 'exp', 'lim',
  'mod', 'det', 'max', 'min', 'abs', 'sqrt', 'deg',
};

const Set<String> _frenchStopWords = {
  'le', 'la', 'un', 'du', 'au', 'en', 'et', 'ou', 'si', 'il', 'on', 'ce', 'se', 'ne', 'ni', 'de',
};

final RegExp _leadingProseWordRegex =
    RegExp(r"^([A-Za-zÉÈÊÀéèêëàâîïôùûç']+\s+)");

String _wrapBareEquations(String plain) {
  return _applyOutsideProtectedSpans(plain, (segment) {
    return segment.replaceAllMapped(_bareEquationCandidateRegex, (m) {
      final raw = m.group(1)!;
      final split = _splitLeadingProsePrefix(raw);
      final expr = split.expr.trim();
      if (!_isGenuineBareEquation(expr)) return m.group(0)!;
      final promoted = _promoteAlgebraicFractions(expr);
      return '${split.prefix}\$$promoted\$';
    });
  });
}

({String prefix, String expr}) _splitLeadingProsePrefix(String raw) {
  var expr = raw;
  final prefix = StringBuffer();
  while (true) {
    final m = _leadingProseWordRegex.firstMatch(expr);
    if (m == null) break;
    final tokenWithSpace = m.group(1)!;
    final word = tokenWithSpace.trim().toLowerCase();
    final isProseWord = _proseAccentRegex.hasMatch(word) ||
        word.contains("'") ||
        _frenchStopWords.contains(word) ||
        (word.length >= 3 && !_allowedMathWords.contains(word));
    if (!isProseWord) break;
    prefix.write(tokenWithSpace);
    expr = expr.substring(tokenWithSpace.length);
  }
  return (prefix: prefix.toString(), expr: expr);
}

bool _isGenuineBareEquation(String candidate) {
  if (candidate.length < 3) return false;
  if (candidate.contains('**')) return false;
  if (_proseAccentRegex.hasMatch(candidate)) return false;
  if (_unitLikeEqRegex.hasMatch(candidate)) return false;
  if (!_hasBalancedDelimiters(candidate)) return false;

  // Empêcher l'enveloppement d'intervalles de texte ou d'énumérations prose avec virgules multiples.
  if (RegExp(r'\s,\s').hasMatch(candidate)) return false;
  if (candidate.startsWith('(') && candidate.endsWith(')') && !candidate.contains('=') && !candidate.contains('≤') && !candidate.contains('≥')) {
    return false;
  }

  for (final wordMatch in _longWordRegex.allMatches(candidate)) {
    final word = wordMatch.group(0)!.toLowerCase();
    if (!_allowedMathWords.contains(word)) return false;
  }

  // Au moins un signal algébrique fort pour éviter les comparaisons textuelles.
  if (_hasScriptOrGreekRegex.hasMatch(candidate)) return true;
  if (_inlineFractionInEqRegex.hasMatch(candidate)) return true;
  if (_chainedRelRegex.hasMatch(candidate)) return true;

  final hasAlgebraicVarWithOp =
      RegExp(r'(?:[0-9]+[a-zA-Z]|[a-zA-Z]\s*[+\-*/]|^[a-zA-Z]\s*=)').hasMatch(candidate);
  if (_trailingZeroEqRegex.hasMatch(candidate) && hasAlgebraicVarWithOp) {
    return true;
  }
  return RegExp(r'[a-zA-Z][0-9]*[+\-*/=]').hasMatch(candidate) &&
      RegExp(r'[=≤≥≠]').hasMatch(candidate);
}

bool _hasBalancedDelimiters(String text) {
  var parens = 0;
  var brackets = 0;
  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    if (ch == '(') parens++;
    if (ch == ')') parens--;
    if (ch == '[') brackets++;
    if (ch == ']') brackets--;
    if (parens < 0 || brackets < 0) return false;
  }
  return parens == 0 && brackets == 0;
}

String _promoteAlgebraicFractions(String expr) {
  return expr.replaceAllMapped(_inlineFractionInEqRegex, (m) {
    final numRaw = m[1]!;
    final denRaw = m[2]!;
    final numClean = _stripOuterParensIfSimple(numRaw);
    final denClean = _stripOuterParensIfSimple(denRaw);
    return '\\frac{$numClean}{$denClean}';
  });
}

String _stripOuterParensIfSimple(String token) {
  if (token.startsWith('(') && token.endsWith(')') && token.length > 2) {
    final inner = token.substring(1, token.length - 1);
    if (!inner.contains('(') && !inner.contains(')')) {
      return inner;
    }
  }
  return token;
}

final RegExp _barePointRegex = RegExp(
  r"(?<![A-Za-z0-9$])([A-Z][₀-₉]?'?\([^()\n]{1,28}\))(?![A-Za-z0-9])",
);
final RegExp _plusMinusCoordRegex = RegExp(
  r'(\([^()\n]*±[^()\n]*\))',
);

String _wrapBarePointCoordinates(String input) {
  var out = _applyOutsideProtectedSpans(input, (segment) {
    return segment.replaceAllMapped(_barePointRegex, (m) {
      final token = m.group(1)!;
      final openIdx = token.indexOf('(');
      final inside = token.substring(openIdx + 1, token.length - 1);
      if (_proseAccentRegex.hasMatch(inside)) return token;
      if (_longWordRegex.hasMatch(inside)) return token;
      final hasSignal =
          RegExp('[$_supSubChars$_greekChars±]').hasMatch(token) ||
          RegExp(r'[A-Za-z0-9]/[A-Za-z0-9]').hasMatch(inside);
      if (!hasSignal) return token;
      final promoted = _promoteAlgebraicFractions(token);
      return '\$$promoted\$';
    });
  });

  out = _applyOutsideProtectedSpans(out, (segment) {
    return segment.replaceAllMapped(_plusMinusCoordRegex, (m) {
      final coord = m.group(1)!;
      if (_proseAccentRegex.hasMatch(coord) || _longWordRegex.hasMatch(coord)) {
        return coord;
      }
      return '\$$coord\$';
    });
  });

  return out;
}

final RegExp _compactUnicodeExprRegex = RegExp(
  '(?<![A-Za-z0-9\$_supSubChars\\\\])'
  '([A-Za-z][$_supSubChars]+'
  '(?:\\s*[+\\-−×·]\\s*[A-Za-z0-9][$_supSubChars]*)+)'
  '(?=[\\s.,;:!?)"\\]\'»]|\$)',
);

String _wrapCompactUnicodeExpressions(String input) {
  return _applyOutsideProtectedSpans(input, (segment) {
    return segment.replaceAllMapped(_compactUnicodeExprRegex, (m) {
      final expr = m.group(1)!;
      if (_unitLikeEqRegex.hasMatch(expr)) return expr;
      // Exclure les formules chimiques courantes contenant H₂O, CO₂, O₂, etc.
      if (RegExp(r'^(?:H|O|N|C|S|P|K|Na|Cl|Ca|Fe|Al|Cu|Mg)[₀-₉⁺⁻]*').hasMatch(expr) &&
          expr.contains('₂')) {
        return expr;
      }
      return '\$$expr\$';
    });
  });
}
