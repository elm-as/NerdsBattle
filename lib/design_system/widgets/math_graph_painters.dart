import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_palette.dart';
import 'math_expression_evaluator.dart';

/// Convertit un code couleur hexadécimal (`#3b82f6`) en [Color] avec repli sûr.
Color parseGraphHexColor(String? hex, Color fallback) {
  if (hex == null || hex.isEmpty) return fallback;
  final clean = hex.trim();
  if (clean.startsWith('#')) {
    final code = clean.substring(1);
    if (code.length == 6) {
      final val = int.tryParse('FF$code', radix: 16);
      if (val != null) return Color(val);
    }
  }
  return fallback;
}

/// Peintre vectoriel de repère cartésien traçant les fonctions évaluées,
/// points nommés, histogrammes de classes et droites constantes.
class CartesianMathGraphPainter extends CustomPainter {
  const CartesianMathGraphPainter({
    required this.xMin,
    required this.xMax,
    required this.yMin,
    required this.yMax,
    required this.functions,
    required this.points,
    required this.histogramClasses,
    this.verticalLines = const [],
    this.constantValue,
    this.constantColor = AppPalette.duoOrange,
    this.hasArea = false,
  });

  final double xMin;
  final double xMax;
  final double yMin;
  final double yMax;
  final List<({String expression, Color color, bool dashed})> functions;
  final List<({double x, double y, Color color})> points;
  final List<({double min, double max, double value, Color color})> histogramClasses;
  final List<({double x, Color color})> verticalLines;
  final double? constantValue;
  final Color constantColor;
  final bool hasArea;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(26, 10, size.width - 38, size.height - 28);
    if (rect.width <= 10 || rect.height <= 10) return;

    final safeXSpan = (xMax - xMin).abs() < 1e-6 ? 1.0 : (xMax - xMin);
    final safeYSpan = (yMax - yMin).abs() < 1e-6 ? 1.0 : (yMax - yMin);

    double mapX(double x) => rect.left + ((x - xMin) / safeXSpan) * rect.width;
    double mapY(double y) => rect.bottom - ((y - yMin) / safeYSpan) * rect.height;

    _paintGrid(canvas, rect);
    _paintAxes(canvas, rect, mapX, mapY);

    canvas.save();
    canvas.clipRect(rect);

    for (final cls in histogramClasses) {
      final left = mapX(cls.min);
      final right = mapX(cls.max);
      final top = mapY(cls.value);
      final barRect = Rect.fromLTRB(left + 1, top, right - 1, rect.bottom);
      canvas.drawRect(barRect, Paint()..color = cls.color.withValues(alpha: 0.72));
      canvas.drawRect(
        barRect,
        Paint()
          ..color = cls.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }

    for (final vLine in verticalLines) {
      final vx = mapX(vLine.x);
      final dashPaint = Paint()
        ..color = vLine.color
        ..strokeWidth = 1.6;
      for (double y = rect.top; y < rect.bottom; y += 9) {
        canvas.drawLine(Offset(vx, y), Offset(vx, math.min(y + 5, rect.bottom)), dashPaint);
      }
    }

    if (constantValue != null) {
      final cy = mapY(constantValue!);
      final dashPaint = Paint()
        ..color = constantColor
        ..strokeWidth = 1.8;
      for (double x = rect.left; x < rect.right; x += 10) {
        canvas.drawLine(Offset(x, cy), Offset(math.min(x + 5, rect.right), cy), dashPaint);
      }
    }

    for (var fi = 0; fi < functions.length; fi++) {
      _paintFunctionCurve(
        canvas: canvas,
        rect: rect,
        fn: functions[fi],
        mapX: mapX,
        mapY: mapY,
        shadeArea: hasArea && fi == 0,
      );
    }

    for (final pt in points) {
      final center = Offset(mapX(pt.x), mapY(pt.y));
      canvas.drawCircle(center, 4.5, Paint()..color = pt.color);
      canvas.drawCircle(
        center,
        4.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }

    canvas.restore();
  }

  void _paintGrid(Canvas canvas, Rect rect) {
    final gridPaint = Paint()
      ..color = AppPalette.border.withValues(alpha: 0.6)
      ..strokeWidth = 0.8;
    const steps = 4;
    for (var i = 0; i <= steps; i++) {
      final gx = rect.left + (rect.width * i / steps);
      final gy = rect.top + (rect.height * i / steps);
      canvas.drawLine(Offset(gx, rect.top), Offset(gx, rect.bottom), gridPaint);
      canvas.drawLine(Offset(rect.left, gy), Offset(rect.right, gy), gridPaint);
    }
  }

  void _paintAxes(
    Canvas canvas,
    Rect rect,
    double Function(double) mapX,
    double Function(double) mapY,
  ) {
    final axisPaint = Paint()
      ..color = AppPalette.inkMute
      ..strokeWidth = 1.5;
    final yAxisX = (xMin <= 0 && xMax >= 0) ? mapX(0) : rect.left;
    final xAxisY = (yMin <= 0 && yMax >= 0) ? mapY(0) : rect.bottom;
    canvas.drawLine(Offset(rect.left, xAxisY), Offset(rect.right, xAxisY), axisPaint);
    canvas.drawLine(Offset(yAxisX, rect.top), Offset(yAxisX, rect.bottom), axisPaint);
  }

  void _paintFunctionCurve({
    required Canvas canvas,
    required Rect rect,
    required ({String expression, Color color, bool dashed}) fn,
    required double Function(double) mapX,
    required double Function(double) mapY,
    required bool shadeArea,
  }) {
    const samples = 120;
    final path = Path();
    Path? areaPath;
    var penDown = false;
    Offset? lastPoint;

    for (var i = 0; i <= samples; i++) {
      final x = xMin + (xMax - xMin) * (i / samples);
      final y = MathExpressionEvaluator.evaluate(fn.expression, x);
      if (y == null || y < yMin - (yMax - yMin) * 2 || y > yMax + (yMax - yMin) * 2) {
        penDown = false;
        continue;
      }
      final px = mapX(x);
      final py = mapY(y);
      final point = Offset(px, py);

      if (fn.dashed && i.isOdd) {
        penDown = false;
        continue;
      }

      if (!penDown) {
        path.moveTo(px, py);
        if (shadeArea) {
          areaPath ??= Path()..moveTo(px, rect.bottom);
          areaPath.lineTo(px, py);
        }
        penDown = true;
      } else {
        path.lineTo(px, py);
        areaPath?.lineTo(px, py);
      }
      lastPoint = point;
    }

    if (shadeArea && areaPath != null && lastPoint != null) {
      areaPath
        ..lineTo(lastPoint.dx, rect.bottom)
        ..close();
      canvas.drawPath(areaPath, Paint()..color = fn.color.withValues(alpha: 0.16));
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = fn.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = fn.dashed ? 1.8 : 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CartesianMathGraphPainter oldDelegate) {
    return oldDelegate.xMin != xMin ||
        oldDelegate.xMax != xMax ||
        oldDelegate.yMin != yMin ||
        oldDelegate.yMax != yMax ||
        oldDelegate.functions.length != functions.length ||
        oldDelegate.points.length != points.length;
  }
}

/// Peintre vectoriel de diagramme circulaire (camembert) proportionnel.
class PieMathGraphPainter extends CustomPainter {
  const PieMathGraphPainter({required this.segments});

  final List<({String label, double value, Color color})> segments;

  @override
  void paint(Canvas canvas, Size size) {
    final total = segments.fold<double>(0, (sum, s) => sum + math.max(0, s.value));
    if (total <= 0) return;

    final radius = math.min(size.width, size.height) * 0.42;
    final center = Offset(size.width / 2, size.height / 2);
    final rect = Rect.fromCircle(center: center, radius: radius);
    var startAngle = -math.pi / 2;

    for (final segment in segments) {
      if (segment.value <= 0) continue;
      final sweep = (segment.value / total) * math.pi * 2;
      canvas.drawArc(rect, startAngle, sweep, true, Paint()..color = segment.color);
      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        true,
        Paint()
          ..color = AppPalette.panelRaised
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant PieMathGraphPainter oldDelegate) =>
      oldDelegate.segments.length != segments.length;
}
