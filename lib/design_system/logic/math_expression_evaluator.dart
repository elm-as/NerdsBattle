import 'dart:math' as math;

/// Évaluateur mathématique pur (descente récursive) pour tracer les courbes
/// réelles des blocs `mathgraph` (ex: `x^2`, `e^{-x}`, `\frac{1}{x}`, `\sin(n)`).
class MathExpressionEvaluator {
  MathExpressionEvaluator._(this._source);

  final String _source;
  int _pos = 0;

  /// Évalue [expression] au point [x]. Retourne `null` si indéfini (NaN/Infini/syntaxe).
  static double? evaluate(String expression, double x) {
    final normalized = _normalize(expression);
    if (normalized.isEmpty) return null;
    try {
      final parser = MathExpressionEvaluator._(normalized);
      final value = parser._parseAddSub(x);
      parser._skipWhitespace();
      if (parser._pos != parser._source.length || !value.isFinite) return null;
      return value;
    } catch (_) {
      return null;
    }
  }

  static String _normalize(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return '';
    s = s
        .replaceAll('²', '^2')
        .replaceAll('³', '^3')
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll('π', ' pi ')
        .replaceAll('Math.', '')
        .replaceAll('**', '^')
        .replaceAll(r'\left(', '(')
        .replaceAll(r'\right)', ')')
        .replaceAll(r'\left|', 'abs(')
        .replaceAll(r'\right|', ')')
        .replaceAll(r'\cdot', '*')
        .replaceAll(r'\times', '*')
        .replaceAll(r'\div', '/')
        .replaceAll(r'\pi', ' pi ');

    s = _expandFracCommands(s);
    s = s.replaceAllMapped(
      RegExp(r'\\(sin|cos|tan|ln|log|exp|sqrt|abs)\b'),
      (m) => '${m[1]} ',
    );
    return s.replaceAll('{', '(').replaceAll('}', ')');
  }

  static String _expandFracCommands(String input) {
    var s = input;
    while (s.contains(r'\frac')) {
      final idx = s.indexOf(r'\frac');
      final num = _readBraceArg(s, idx + 5);
      if (num == null) break;
      final den = _readBraceArg(s, num.nextIndex);
      if (den == null) break;
      s = '${s.substring(0, idx)}((${num.value})/(${den.value}))${s.substring(den.nextIndex)}';
    }
    return s;
  }

  static ({String value, int nextIndex})? _readBraceArg(String s, int start) {
    var i = start;
    while (i < s.length && s[i] == ' ') {
      i++;
    }
    if (i >= s.length) return null;
    if (s[i] != '{') {
      return (value: s[i], nextIndex: i + 1);
    }
    var depth = 0;
    for (var j = i; j < s.length; j++) {
      if (s[j] == '{') depth++;
      if (s[j] == '}') {
        depth--;
        if (depth == 0) return (value: s.substring(i + 1, j), nextIndex: j + 1);
      }
    }
    return null;
  }

  void _skipWhitespace() {
    while (_pos < _source.length && _source[_pos] == ' ') {
      _pos++;
    }
  }

  double _parseAddSub(double x) {
    var left = _parseMulDiv(x);
    while (true) {
      _skipWhitespace();
      if (_pos >= _source.length) break;
      final ch = _source[_pos];
      if (ch == '+') {
        _pos++;
        left += _parseMulDiv(x);
      } else if (ch == '-') {
        _pos++;
        left -= _parseMulDiv(x);
      } else {
        break;
      }
    }
    return left;
  }

  double _parseMulDiv(double x) {
    var left = _parseUnary(x);
    while (true) {
      _skipWhitespace();
      if (_pos >= _source.length) break;
      final ch = _source[_pos];
      if (ch == '*') {
        _pos++;
        left *= _parseUnary(x);
      } else if (ch == '/') {
        _pos++;
        final right = _parseUnary(x);
        if (right.abs() < 1e-12) return double.nan;
        left /= right;
      } else if (ch == '(' || _isLetter(ch)) {
        left *= _parseUnary(x);
      } else {
        break;
      }
    }
    return left;
  }

  double _parsePower(double x) {
    final base = _parsePrimary(x);
    _skipWhitespace();
    if (_pos < _source.length && _source[_pos] == '^') {
      _pos++;
      final exp = _parseUnary(x);
      return math.pow(base, exp).toDouble();
    }
    return base;
  }

  double _parseUnary(double x) {
    _skipWhitespace();
    if (_pos < _source.length && _source[_pos] == '+') {
      _pos++;
      return _parseUnary(x);
    }
    if (_pos < _source.length && _source[_pos] == '-') {
      _pos++;
      return -_parseUnary(x);
    }
    return _parsePower(x);
  }

  double _parsePrimary(double x) {
    _skipWhitespace();
    if (_pos >= _source.length) return double.nan;

    if (_source[_pos] == '(') {
      _pos++;
      final val = _parseAddSub(x);
      _skipWhitespace();
      if (_pos >= _source.length || _source[_pos] != ')') return double.nan;
      _pos++;
      return val;
    }

    if (_isDigitOrDot(_source[_pos])) {
      final start = _pos;
      while (_pos < _source.length && _isDigitOrDot(_source[_pos])) {
        _pos++;
      }
      return double.tryParse(_source.substring(start, _pos)) ?? double.nan;
    }

    if (_isLetter(_source[_pos])) {
      return _parseIdentifier(x);
    }
    return double.nan;
  }

  double _parseIdentifier(double x) {
    final start = _pos;
    while (_pos < _source.length && _isLetter(_source[_pos])) {
      _pos++;
    }
    final name = _source.substring(start, _pos).toLowerCase();
    if (name == 'x' || name == 't' || name == 'n') return x;
    if (name == 'pi') return math.pi;
    if (name == 'e') return math.e;

    if (name == 'min' || name == 'max') {
      return _parseBinaryFunction(name, x);
    }
    final arg = _parseUnary(x);
    return _applyFunction(name, arg);
  }

  double _parseBinaryFunction(String name, double x) {
    _skipWhitespace();
    if (_pos >= _source.length || _source[_pos] != '(') return double.nan;
    _pos++;
    final first = _parseAddSub(x);
    _skipWhitespace();
    if (_pos >= _source.length || _source[_pos] != ',') return double.nan;
    _pos++;
    final second = _parseAddSub(x);
    _skipWhitespace();
    if (_pos >= _source.length || _source[_pos] != ')') return double.nan;
    _pos++;
    return name == 'min' ? math.min(first, second) : math.max(first, second);
  }

  double _applyFunction(String name, double arg) {
    return switch (name) {
      'sin' => math.sin(arg),
      'cos' => math.cos(arg),
      'tan' => math.tan(arg),
      'sqrt' => arg < 0 ? double.nan : math.sqrt(arg),
      'abs' => arg.abs(),
      'exp' => math.exp(arg),
      'ln' => arg <= 0 ? double.nan : math.log(arg),
      'log' => arg <= 0 ? double.nan : math.log(arg) / math.ln10,
      _ => double.nan,
    };
  }

  bool _isDigitOrDot(String ch) {
    final code = ch.codeUnitAt(0);
    return (code >= 48 && code <= 57) || code == 46;
  }

  bool _isLetter(String ch) {
    final code = ch.codeUnitAt(0);
    return (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
  }
}
