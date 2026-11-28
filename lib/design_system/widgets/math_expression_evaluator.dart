import 'dart:math' as math;

/// Évaluateur mathématique pur (descente récursive) pour tracer les courbes
/// réelles des blocs `mathgraph` (ex: `x^2`, `2*x-1`, `-0.15*(x-2000)^2 + 35`, `sin(x)`).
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
      if (!value.isFinite) return null;
      return value;
    } catch (_) {
      return null;
    }
  }

  static String _normalize(String raw) {
    return raw
        .replaceAll(' ', '')
        .replaceAll('²', '^2')
        .replaceAll('³', '^3')
        .replaceAll('×', '*')
        .replaceAll('÷', '/')
        .replaceAll('−', '-')
        .replaceAll('π', 'pi')
        .replaceAll('Math.', '')
        .replaceAll('**', '^');
  }

  double _parseAddSub(double x) {
    var left = _parseMulDiv(x);
    while (_pos < _source.length) {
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
    var left = _parsePower(x);
    while (_pos < _source.length) {
      final ch = _source[_pos];
      if (ch == '*') {
        _pos++;
        left *= _parsePower(x);
      } else if (ch == '/') {
        _pos++;
        final right = _parsePower(x);
        if (right.abs() < 1e-12) return double.nan;
        left /= right;
      } else if (ch == '(' || ch == 'x' || _isLetter(ch)) {
        left *= _parsePower(x);
      } else {
        break;
      }
    }
    return left;
  }

  double _parsePower(double x) {
    final base = _parseUnary(x);
    if (_pos < _source.length && _source[_pos] == '^') {
      _pos++;
      final exp = _parsePower(x);
      return math.pow(base, exp).toDouble();
    }
    return base;
  }

  double _parseUnary(double x) {
    if (_pos < _source.length && _source[_pos] == '+') {
      _pos++;
      return _parseUnary(x);
    }
    if (_pos < _source.length && _source[_pos] == '-') {
      _pos++;
      return -_parseUnary(x);
    }
    return _parsePrimary(x);
  }

  double _parsePrimary(double x) {
    if (_pos >= _source.length) return double.nan;

    if (_source[_pos] == '(') {
      _pos++;
      final val = _parseAddSub(x);
      if (_pos < _source.length && _source[_pos] == ')') _pos++;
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
      final start = _pos;
      while (_pos < _source.length && _isLetter(_source[_pos])) {
        _pos++;
      }
      final name = _source.substring(start, _pos).toLowerCase();
      if (name == 'x' || name == 't' || name == 'n') return x;
      if (name == 'pi') return math.pi;
      if (name == 'e') return math.e;

      final arg = _parseUnary(x);
      return _applyFunction(name, arg);
    }

    return double.nan;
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
