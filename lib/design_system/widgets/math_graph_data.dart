import 'dart:convert';

import 'package:flutter/material.dart';

import '../app_palette.dart';
import 'math_graph_painters.dart';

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

  /// Décode un JSON `mathgraph` même doublement échappé (`\"`, `\n`).
  static Map<String, dynamic>? tryDecodeJson(String raw) {
    final normalized = raw.trim().replaceAll(r'\"', '"').replaceAll(r'\n', '\n');
    try {
      final decoded = jsonDecode(normalized);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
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
    final histMap = data['histogram'] as Map<String, dynamic>?;

    return MathGraphSpec(
      type: (data['type'] as String? ?? 'function').toLowerCase(),
      title: (data['title'] as String?) ?? 'Modélisation mathématique',
      xRange: _parseRange(data['xRange'], const (0.0, 5.0)),
      yRange: _parseRange(data['yRange'], const (0.0, 10.0)),
      functions: _parseFunctions(data['functions']),
      points: _parsePoints(data['points']),
      histogramClasses: _parseClasses(histMap?['classes']),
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

  static (double, double) _parseRange(dynamic raw, (double, double) fallback) {
    if (raw is List && raw.length >= 2) {
      final a = (raw[0] as num?)?.toDouble();
      final b = (raw[1] as num?)?.toDouble();
      if (a != null && b != null && b > a) return (a, b);
    }
    return fallback;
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
