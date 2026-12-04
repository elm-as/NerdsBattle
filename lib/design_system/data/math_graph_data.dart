import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import '../app_palette.dart';

/// Convertit un code couleur hexadécimal (`#3b82f6`, `#RGB`, `#AARRGGBB`) en [Color] avec repli sûr.
Color parseGraphHexColor(String? hex, Color fallback) {
  if (hex == null || hex.isEmpty) return fallback;
  final clean = hex.trim();
  if (!clean.startsWith('#')) return fallback;

  final code = clean.substring(1);
  if (code.length == 6) {
    final val = int.tryParse('FF$code', radix: 16);
    if (val != null) return Color(val);
  } else if (code.length == 8) {
    final val = int.tryParse(code, radix: 16);
    if (val != null) return Color(val);
  } else if (code.length == 3) {
    final expanded = code.split('').map((c) => '$c$c').join();
    final val = int.tryParse('FF$expanded', radix: 16);
    if (val != null) return Color(val);
  }
  return fallback;
}

/// Modèle typé immuable extrait d'un bloc JSON `mathgraph`.
class MathGraphSpec {
  const MathGraphSpec({
    required this.type,
    required this.title,
    required this.xRange,
    required this.yRange,
    required this.functions,
    required this.points,
    required this.histogramClasses,
    required this.verticalLines,
    required this.pieSegments,
    required this.histogramBars,
    required this.hasArea,
    this.constantValue,
    this.constantColor = AppPalette.duoOrange,
  });

  static final _escapedJsonNewlineRegex = RegExp(
    r'(?<!\\)\\n(?!(?:eq|otin|u|abla|eg|leq|geq|atural|mid|parallel|i|rightarrow|Rightarrow|leftrightarrow|Leftrightarrow|supseteq|subseteq|ewline|oindent|onumber|ormalsize|ot|sim|cong|exists)(?![a-zA-Z]))',
  );

  final String type;
  final String title;
  final (double, double) xRange;
  final (double, double) yRange;
  final List<({String expression, String name, Color color, bool dashed})> functions;
  final List<({double x, double y, String name, Color color})> points;
  final List<({double min, double max, double value, Color color})> histogramClasses;
  final List<({double x, Color color})> verticalLines;
  final List<({String label, double value, Color color})> pieSegments;
  final List<({String label, double value, Color color})> histogramBars;
  final bool hasArea;
  final double? constantValue;
  final Color constantColor;

  /// Décode un JSON `mathgraph` en essayant d'abord le JSON brut pour préserver `\neq`,
  /// puis en repliant sur le décodage double-échappé (`\"`, `\n`).
  static Map<String, dynamic>? tryDecodeJson(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    final direct = _tryJsonObject(trimmed);
    if (direct != null) return direct;

    final normalized = trimmed
        .replaceAll(r'\"', '"')
        .replaceAll(_escapedJsonNewlineRegex, '\n');
    return _tryJsonObject(normalized);
  }

  static Map<String, dynamic>? _tryJsonObject(String candidate) {
    try {
      final decoded = jsonDecode(candidate);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    } on Object {
      return null;
    }
  }

  /// Parse un bloc `mathgraph` brut en [MathGraphSpec] ou retourne `null`.
  static MathGraphSpec? tryParse(String raw) {
    final data = tryDecodeJson(raw);
    if (data == null) return null;

    final constant = data['constant'] is Map<String, dynamic>
        ? data['constant'] as Map<String, dynamic>
        : null;
    final histMap = data['histogram'] is Map<String, dynamic>
        ? data['histogram'] as Map<String, dynamic>
        : null;

    final explicitXRange = _parseExplicitRange(data['xRange']);
    final explicitYRange = _parseExplicitRange(data['yRange']);
    final parsedPoints = _parsePoints(data['points']);
    final sequencePoints = parsedPoints.isNotEmpty
        ? parsedPoints
        : _parseSequenceValues(data['values'], data);
    final classes = _parseClasses(histMap?['classes']);

    return MathGraphSpec(
      type: (data['type'] as String? ?? 'function').toLowerCase(),
      title: (data['title'] as String?) ?? 'Modélisation mathématique',
      xRange: explicitXRange ?? _inferXRange(sequencePoints, classes),
      yRange: explicitYRange ?? _inferYRange(sequencePoints, classes),
      functions: _parseFunctions(data['functions']),
      points: sequencePoints,
      histogramClasses: classes,
      verticalLines: _parseVerticalLines(data['verticalLines']),
      pieSegments: _parseLabeledValues(data['segments']),
      histogramBars: _parseLabeledValues(data['bars']),
      hasArea: data['area'] != null,
      constantValue: (constant?['value'] as num?)?.toDouble(),
      constantColor: parseGraphHexColor(
        constant?['color'] as String?,
        AppPalette.duoOrange,
      ),
    );
  }

  static (double, double)? _parseExplicitRange(dynamic raw) {
    if (raw is! List || raw.length < 2) return null;
    final a = (raw[0] as num?)?.toDouble();
    final b = (raw[1] as num?)?.toDouble();
    if (a != null && b != null && b > a) return (a, b);
    return null;
  }

  static (double, double) _inferXRange(
    List<({double x, double y, String name, Color color})> points,
    List<({double min, double max, double value, Color color})> classes,
  ) {
    if (classes.isNotEmpty) {
      final minX = classes.map((c) => c.min).reduce(math.min);
      final maxX = classes.map((c) => c.max).reduce(math.max);
      if (maxX > minX) return (minX, maxX);
    }
    if (points.isNotEmpty) {
      final minX = points.map((p) => p.x).reduce(math.min);
      final maxX = points.map((p) => p.x).reduce(math.max);
      if (maxX > minX) return (minX, maxX);
      return (minX - 1, maxX + 1);
    }
    return const (0.0, 5.0);
  }

  static (double, double) _inferYRange(
    List<({double x, double y, String name, Color color})> points,
    List<({double min, double max, double value, Color color})> classes,
  ) {
    if (classes.isNotEmpty) {
      final maxY = classes.map((c) => c.value).reduce(math.max);
      return (0.0, maxY > 0 ? maxY * 1.15 : 10.0);
    }
    if (points.isNotEmpty) {
      final minY = math.min(0.0, points.map((p) => p.y).reduce(math.min));
      final maxY = points.map((p) => p.y).reduce(math.max);
      if (maxY > minY) return (minY, maxY * 1.15);
      return (minY - 1, maxY + 1);
    }
    return const (0.0, 10.0);
  }

  static List<({String expression, String name, Color color, bool dashed})>
      _parseFunctions(dynamic raw) {
    if (raw is! List) return const [];
    final out = <({String expression, String name, Color color, bool dashed})>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final expr = item['expression']?.toString() ?? '';
      if (expr.isEmpty) continue;
      out.add((
        expression: expr,
        name: item['name']?.toString() ?? 'f(x)',
        color: parseGraphHexColor(item['color'] as String?, AppPalette.duoGreen),
        dashed: (item['lineStyle']?.toString().toLowerCase() ?? '') == 'dashed',
      ));
    }
    return out;
  }

  static List<({double x, double y, String name, Color color})> _parsePoints(
    dynamic raw,
  ) {
    if (raw is! List) return const [];
    final out = <({double x, double y, String name, Color color})>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final x = (item['x'] as num?)?.toDouble();
      final y = (item['y'] as num?)?.toDouble();
      if (x == null || y == null) continue;
      out.add((
        x: x,
        y: y,
        name: item['name']?.toString() ??
            '(${x.toStringAsFixed(0)}, ${y.toStringAsFixed(0)})',
        color: parseGraphHexColor(item['color'] as String?, AppPalette.duoBlue),
      ));
    }
    return out;
  }

  static List<({double x, double y, String name, Color color})>
      _parseSequenceValues(dynamic raw, Map<String, dynamic> data) {
    if (raw is! List || raw.isEmpty) return const [];
    final startIdx = _resolveSequenceStartIndex(raw.length, data);
    final out = <({double x, double y, String name, Color color})>[];

    for (var i = 0; i < raw.length; i++) {
      final pt = _parseSequenceEntry(raw[i], startIdx + i);
      if (pt != null) out.add(pt);
    }
    return out;
  }

  static int _resolveSequenceStartIndex(int count, Map<String, dynamic> data) {
    final explicit = (data['startIndex'] as num?)?.toInt();
    if (explicit != null) return explicit;
    final range = _parseExplicitRange(data['xRange']);
    if (range != null && (range.$2 - range.$1).round() + 1 == count) {
      return range.$1.round();
    }
    return 0;
  }

  static ({double x, double y, String name, Color color})? _parseSequenceEntry(
    dynamic item,
    int index,
  ) {
    if (item is num) {
      return (
        x: index.toDouble(),
        y: item.toDouble(),
        name: 'u_$index',
        color: AppPalette.duoBlue,
      );
    }
    if (item is! Map<String, dynamic>) return null;
    final rawX = item['x'] ?? item['n'] ?? item['index'];
    final x = (rawX is num ? rawX : num.tryParse('${rawX ?? ''}') ?? index).toDouble();
    final rawY = item['y'] ?? item['value'];
    final y = (rawY is num ? rawY : num.tryParse('${rawY ?? ''}') )?.toDouble();
    if (y == null) return null;
    return (
      x: x,
      y: y,
      name: item['name']?.toString() ?? 'u_${x.toInt()}',
      color: parseGraphHexColor(item['color'] as String?, AppPalette.duoBlue),
    );
  }

  static List<({double min, double max, double value, Color color})>
      _parseClasses(dynamic raw) {
    if (raw is! List) return const [];
    final out = <({double min, double max, double value, Color color})>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final minVal = (item['min'] as num?)?.toDouble();
      final maxVal = (item['max'] as num?)?.toDouble();
      final val = (item['value'] as num?)?.toDouble();
      if (minVal == null || maxVal == null || val == null) continue;
      out.add((
        min: minVal,
        max: maxVal,
        value: val,
        color: parseGraphHexColor(item['color'] as String?, AppPalette.duoBlue),
      ));
    }
    return out;
  }

  static List<({double x, Color color})> _parseVerticalLines(dynamic raw) {
    if (raw is! List) return const [];
    final out = <({double x, Color color})>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final x = (item['x'] as num?)?.toDouble();
      if (x == null) continue;
      out.add((
        x: x,
        color: parseGraphHexColor(item['color'] as String?, AppPalette.duoGreen),
      ));
    }
    return out;
  }

  static List<({String label, double value, Color color})> _parseLabeledValues(
    dynamic raw,
  ) {
    if (raw is! List) return const [];
    const palette = [
      AppPalette.duoBlue,
      AppPalette.duoGreen,
      AppPalette.duoYellow,
      AppPalette.duoOrange,
      AppPalette.duoPurple,
    ];
    final out = <({String label, double value, Color color})>[];
    for (var i = 0; i < raw.length; i++) {
      final item = raw[i];
      if (item is! Map<String, dynamic>) continue;
      out.add((
        label: item['label']?.toString() ?? 'Part ${i + 1}',
        value: (item['value'] as num?)?.toDouble() ?? 0,
        color: parseGraphHexColor(
          item['color'] as String?,
          palette[i % palette.length],
        ),
      ));
    }
    return out;
  }
}
