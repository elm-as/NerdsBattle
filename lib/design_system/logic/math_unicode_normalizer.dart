/// Normalise les glyphes Unicode scientifiques (exposants, indices, lettres grecques,
/// ensembles mathématiques, racines et opérateurs) vers des commandes KaTeX natives.
String normalizeUnicodeMathInTeX(String input) {
  if (input.isEmpty) return '';
  final textCmdRegex = RegExp(r'\\text\{([^{}]*)\}');
  final buffer = StringBuffer();
  var last = 0;

  for (final match in textCmdRegex.allMatches(input)) {
    if (match.start > last) {
      buffer.write(_convertUnicodeMathChunk(input.substring(last, match.start)));
    }
    buffer.write(_cleanInsideTextCommand(match.group(1) ?? ''));
    last = match.end;
  }
  if (last < input.length) {
    buffer.write(_convertUnicodeMathChunk(input.substring(last)));
  }
  return buffer.toString();
}

const Map<String, String> _supGlyphs = {
  '⁰': '0', '¹': '1', '²': '2', '³': '3', '⁴': '4',
  '⁵': '5', '⁶': '6', '⁷': '7', '⁸': '8', '⁹': '9',
  '⁺': '+', '⁻': '-', '⁼': '=', '⁽': '(', '⁾': ')',
  'ᵃ': 'a', 'ᵇ': 'b', 'ᶜ': 'c', 'ᵈ': 'd', 'ᵉ': 'e',
  'ᶠ': 'f', 'ᵍ': 'g', 'ʰ': 'h', 'ⁱ': 'i', 'ʲ': 'j',
  'ᵏ': 'k', 'ˡ': 'l', 'ᵐ': 'm', 'ⁿ': 'n', 'ᵒ': 'o',
  'ᵖ': 'p', 'ʳ': 'r', 'ˢ': 's', 'ᵗ': 't', 'ᵘ': 'u',
  'ᵛ': 'v', 'ʷ': 'w', 'ˣ': 'x', 'ʸ': 'y', 'ᶻ': 'z',
};

const Map<String, String> _subGlyphs = {
  '₀': '0', '₁': '1', '₂': '2', '₃': '3', '₄': '4',
  '₅': '5', '₆': '6', '₇': '7', '₈': '8', '₉': '9',
  '₊': '+', '₋': '-', '₌': '=', '₍': '(', '₎': ')',
  'ₐ': 'a', 'ₑ': 'e', 'ₕ': 'h', 'ᵢ': 'i', 'ⱼ': 'j',
  'ₖ': 'k', 'ₗ': 'l', 'ₘ': 'm', 'ₙ': 'n', 'ₒ': 'o',
  'ₚ': 'p', 'ᵣ': 'r', 'ₛ': 's', 'ₜ': 't', 'ᵤ': 'u',
  'ᵥ': 'v', 'ₓ': 'x', 'ᵧ': r'\gamma',
};

const Map<String, String> _unicodeTexSymbols = {
  'ℝ': r'\mathbb{R}', 'ℕ': r'\mathbb{N}', 'ℤ': r'\mathbb{Z}',
  'ℚ': r'\mathbb{Q}', 'ℂ': r'\mathbb{C}',
  '×': r'\times ', '÷': r'\div ', '·': r'\cdot ', '±': r'\pm ',
  '≤': r'\leq ', '≥': r'\geq ', '≠': r'\neq ', '≈': r'\approx ',
  '≡': r'\equiv ', '≢': r'\not\equiv ', '∝': r'\propto ',
  '≪': r'\ll ', '≫': r'\gg ',
  '∈': r'\in ', '∉': r'\notin ', '⊂': r'\subset ',
  '⊆': r'\subseteq ', '⊇': r'\supseteq ',
  '∪': r'\cup ', '∩': r'\cap ', '∅': r'\emptyset ',
  '∖': r'\setminus ', '∘': r'\circ ',
  '→': r'\to ', '←': r'\leftarrow ', '↔': r'\leftrightarrow ',
  '↦': r'\mapsto ', '⟶': r'\longrightarrow ',
  '⇒': r'\Rightarrow ', '⇔': r'\Leftrightarrow ',
  '⟹': r'\Longrightarrow ', '⟺': r'\Longleftrightarrow ',
  '∀': r'\forall ', '∃': r'\exists ', '¬': r'\neg ',
  '∧': r'\wedge ', '∨': r'\vee ', '⊕': r'\oplus ', '⊗': r'\otimes ',
  '∑': r'\sum ', '∏': r'\prod ', '∫': r'\int ',
  '∂': r'\partial ', '∇': r'\nabla ', '∞': r'\infty ',
  '⊥': r'\perp ', '∥': r'\parallel ',
  'ℓ': r'\ell ', 'ℏ': r'\hbar ', '″': "''",
  'α': r'\alpha ', 'β': r'\beta ', 'γ': r'\gamma ', 'δ': r'\delta ',
  'ε': r'\varepsilon ', 'ζ': r'\zeta ', 'η': r'\eta ', 'θ': r'\theta ',
  'ι': r'\iota ', 'κ': r'\kappa ', 'λ': r'\lambda ', 'μ': r'\mu ',
  'ν': r'\nu ', 'ξ': r'\xi ', 'π': r'\pi ', 'ρ': r'\rho ',
  'σ': r'\sigma ', 'τ': r'\tau ', 'υ': r'\upsilon ', 'φ': r'\varphi ',
  'χ': r'\chi ', 'ψ': r'\psi ', 'ω': r'\omega ',
  'Γ': r'\Gamma ', 'Δ': r'\Delta ', 'Θ': r'\Theta ', 'Λ': r'\Lambda ',
  'Ξ': r'\Xi ', 'Π': r'\Pi ', 'Σ': r'\Sigma ', 'Υ': r'\Upsilon ',
  'Φ': r'\Phi ', 'Ψ': r'\Psi ', 'Ω': r'\Omega ',
};

final RegExp _supRunRegex = RegExp('[${_supGlyphs.keys.join()}]+');
final RegExp _subRunRegex = RegExp('[${_subGlyphs.keys.join()}]+');
final RegExp _sqrtTokenRegex = RegExp(r'^(\\[a-zA-Z]+|[A-Za-z0-9]+)');

String _cleanInsideTextCommand(String inner) {
  final cleaned = inner
      .replaceAll('·', r'}\cdot\text{')
      .replaceAll('²', r'}^2\text{')
      .replaceAll('³', r'}^3\text{');
  return '\\text{$cleaned}'.replaceAll(r'\text{}', '');
}

String _convertUnicodeMathChunk(String chunk) {
  var out = _normalizeMathItalicLetters(chunk)
      .replaceAll('’', "'")
      .replaceAll('‘', "'")
      .replaceAll('′', "'")
      .replaceAll('−', '-')
      .replaceAll(RegExp(r'\^\s*°'), r'^{\circ}')
      .replaceAll('°', r'^{\circ}')
      .replaceAllMapped(
        RegExp(r"([A-Za-z]{2,})('?)\u0302"),
        (m) => '\\widehat{${m[1]}}${m[2]}',
      )
      .replaceAllMapped(
        RegExp(r"([A-Za-z])('?)\u0302"),
        (m) => '\\hat{${m[1]}}${m[2]}',
      )
      .replaceAll('\u0302', '');

  out = out.replaceAllMapped(
    _supRunRegex,
    (m) => '^{${m[0]!.split('').map((c) => _supGlyphs[c] ?? c).join()}}',
  );
  out = out.replaceAllMapped(
    _subRunRegex,
    (m) => '_{${m[0]!.split('').map((c) => _subGlyphs[c] ?? c).join()}}',
  );

  _unicodeTexSymbols.forEach((glyph, cmd) {
    out = out.replaceAll(glyph, cmd);
  });

  return _replaceUnicodeRadicals(out);
}

String _replaceUnicodeRadicals(String input) {
  if (!input.contains('√')) return input;
  final buffer = StringBuffer();
  var i = 0;

  while (i < input.length) {
    if (input[i] != '√') {
      buffer.write(input[i]);
      i++;
      continue;
    }
    final consumed = _consumeRadicalArgument(input, i + 1);
    buffer.write('\\sqrt{${_replaceUnicodeRadicals(consumed.arg)}}');
    i = consumed.nextIndex;
  }
  return buffer.toString();
}

({String arg, int nextIndex}) _consumeRadicalArgument(String input, int start) {
  var idx = start;
  while (idx < input.length && input[idx] == ' ') {
    idx++;
  }
  if (idx >= input.length) return (arg: '', nextIndex: start);

  final opener = input[idx];
  if (opener == '(' || opener == '{') {
    final closer = opener == '(' ? ')' : '}';
    final end = _findMatchingDelimiter(input, idx, (open: opener, close: closer));
    if (end != -1) {
      return (arg: input.substring(idx + 1, end), nextIndex: end + 1);
    }
  }

  final tokenMatch = _sqrtTokenRegex.firstMatch(input.substring(idx));
  if (tokenMatch != null) {
    final token = tokenMatch.group(1)!;
    return (arg: token, nextIndex: idx + token.length);
  }
  return (arg: '', nextIndex: start);
}

int _findMatchingDelimiter(
  String input,
  int openIdx,
  ({String open, String close}) pair,
) {
  var depth = 0;
  for (var i = openIdx; i < input.length; i++) {
    final ch = input[i];
    if (ch == pair.open) {
      depth++;
    } else if (ch == pair.close) {
      depth--;
      if (depth == 0) return i;
    }
  }
  return -1;
}

String _normalizeMathItalicLetters(String input) {
  final buffer = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x1D434 && rune <= 0x1D44D) {
      buffer.writeCharCode(0x41 + (rune - 0x1D434));
    } else if (rune >= 0x1D44E && rune <= 0x1D467) {
      buffer.writeCharCode(0x61 + (rune - 0x1D44E));
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}
