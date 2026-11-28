/// Normalise les glyphes Unicode scientifiques (exposants, indices, lettres grecques,
/// ensembles mathématiques et opérateurs) vers des commandes KaTeX natives.
String normalizeUnicodeMathInTeX(String input) {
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
  '⁺': '+', '⁻': '-', 'ⁿ': 'n',
};

const Map<String, String> _subGlyphs = {
  '₀': '0', '₁': '1', '₂': '2', '₃': '3', '₄': '4',
  '₅': '5', '₆': '6', '₇': '7', '₈': '8', '₉': '9',
  'ₐ': 'a', 'ₖ': 'k', 'ᵤ': 'u', 'ₓ': 'x', 'ᵧ': r'\gamma',
};

const Map<String, String> _unicodeTexSymbols = {
  'ℝ': r'\mathbb{R}', 'ℕ': r'\mathbb{N}', 'ℤ': r'\mathbb{Z}',
  'ℚ': r'\mathbb{Q}', 'ℂ': r'\mathbb{C}',
  '×': r'\times ', '÷': r'\div ', '·': r'\cdot ', '±': r'\pm ',
  '≤': r'\leq ', '≥': r'\geq ', '≠': r'\neq ', '≈': r'\approx ',
  '∈': r'\in ', '∉': r'\notin ', '⊂': r'\subset ', '∪': r'\cup ',
  '∩': r'\cap ', '∅': r'\emptyset ', '∘': r'\circ ',
  '→': r'\to ', '←': r'\leftarrow ', '⇒': r'\Rightarrow ', '⇔': r'\Leftrightarrow ',
  '∀': r'\forall ', '∃': r'\exists ', '∞': r'\infty ',
  '⊥': r'\perp ', '∥': r'\parallel ',
  'α': r'\alpha ', 'β': r'\beta ', 'γ': r'\gamma ', 'ε': r'\varepsilon ',
  'θ': r'\theta ', 'λ': r'\lambda ', 'μ': r'\mu ', 'ν': r'\nu ',
  'π': r'\pi ', 'ρ': r'\rho ', 'σ': r'\sigma ', 'τ': r'\tau ',
  'φ': r'\varphi ', 'ω': r'\omega ', 'Δ': r'\Delta ', 'Φ': r'\Phi ',
  'Ψ': r'\Psi ', 'Ω': r'\Omega ',
};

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
    RegExp('[${_supGlyphs.keys.join()}]+'),
    (m) => '^{${m[0]!.split('').map((c) => _supGlyphs[c] ?? c).join()}}',
  );
  out = out.replaceAllMapped(
    RegExp('[${_subGlyphs.keys.join()}]+'),
    (m) => '_{${m[0]!.split('').map((c) => _subGlyphs[c] ?? c).join()}}',
  );

  _unicodeTexSymbols.forEach((glyph, cmd) {
    out = out.replaceAll(glyph, cmd);
  });
  return out;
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
