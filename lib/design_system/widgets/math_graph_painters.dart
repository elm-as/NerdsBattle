import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import '../data/math_graph_data.dart';
import '../logic/math_expression_evaluator.dart';

typedef _AxisMapper = ({
  double Function(double x) mapX,
  double Function(double y) mapY,
  double xSpan,
  double ySpan,
});

/// Peintre vectoriel de repère cartésien traçant les fonctions évaluées,
/// points nommés, histogrammes de classes, graduations et droites constantes.
class CartesianMathGraphPainter extends CustomPainter {
  const CartesianMathGraphPainter({required this.spec});

  final MathGraphSpec spec;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(38, 10, size.width - 50, size.height - 30);
    if (rect.width <= 10 || rect.height <= 10) return;

    final xMin = spec.xRange.$1;
    final xMax = spec.xRange.$2;
    final yMin = spec.yRange.$1;
    final yMax = spec.yRange.$2;
    final safeXSpan = (xMax - xMin).abs() < 1e-6 ? 1.0 : (xMax - xMin);
    final safeYSpan = (yMax - yMin).abs() < 1e-6 ? 1.0 : (yMax - yMin);

    final mapper = (
      mapX: (double x) => rect.left + ((x - xMin) / safeXSpan) * rect.width,
      mapY: (double y) => rect.bottom - ((y - yMin) / safeYSpan) * rect.height,
      xSpan: safeXSpan,
      ySpan: safeYSpan,
    );

    _paintGrid(canvas, rect);
    _paintAxes(canvas, rect, mapper);
    _paintTickLabels(canvas, rect, size);

    canvas.save();
    canvas.clipRect(rect);
    _paintHistogramClasses(canvas, rect, mapper);
    _paintVerticalLines(canvas, rect, mapper.mapX);
    _paintConstantLine(canvas, rect, mapper.mapY);
    _paintFunctions(canvas, rect, mapper);
    _paintPoints(canvas, mapper);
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

  void _paintAxes(Canvas canvas, Rect rect, _AxisMapper mapper) {
    final axisPaint = Paint()
      ..color = AppPalette.inkMute
      ..strokeWidth = 1.5;
    final xMin = spec.xRange.$1;
    final xMax = spec.xRange.$2;
    final yMin = spec.yRange.$1;
    final yMax = spec.yRange.$2;
    final yAxisX = (xMin <= 0 && xMax >= 0) ? mapper.mapX(0) : rect.left;
    final xAxisY = (yMin <= 0 && yMax >= 0) ? mapper.mapY(0) : rect.bottom;
    canvas.drawLine(Offset(rect.left, xAxisY), Offset(rect.right, xAxisY), axisPaint);
    canvas.drawLine(Offset(yAxisX, rect.top), Offset(yAxisX, rect.bottom), axisPaint);
  }

  void _paintTickLabels(Canvas canvas, Rect rect, Size size) {
    _drawTickLabel(canvas, _fmtTick(spec.xRange.$1), Offset(rect.left, rect.bottom + 3));
    _drawRightAlignedTick(
      canvas,
      _fmtTick(spec.xRange.$2),
      Offset(rect.right, rect.bottom + 3),
    );
    _drawLeftMarginTick(canvas, _fmtTick(spec.yRange.$2), Offset(rect.left - 4, rect.top));
    _drawLeftMarginTick(
      canvas,
      _fmtTick(spec.yRange.$1),
      Offset(rect.left - 4, rect.bottom - 11),
    );
  }

  void _drawTickLabel(Canvas canvas, String text, Offset topLeft) {
    final tp = _buildTickPainter(text);
    tp.paint(canvas, topLeft);
  }

  void _drawRightAlignedTick(Canvas canvas, String text, Offset topRight) {
    final tp = _buildTickPainter(text);
    tp.paint(canvas, Offset(topRight.dx - tp.width, topRight.dy));
  }

  void _drawLeftMarginTick(Canvas canvas, String text, Offset topRight) {
    final tp = _buildTickPainter(text);
    final x = math.max(0.0, topRight.dx - tp.width);
    tp.paint(canvas, Offset(x, topRight.dy));
  }

  TextPainter _buildTickPainter(String text) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: AppTypography.number.copyWith(
          fontSize: 9.5,
          color: AppPalette.inkMute,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    return tp;
  }

  void _paintHistogramClasses(Canvas canvas, Rect rect, _AxisMapper mapper) {
    final baselineY = mapper.mapY(0).clamp(rect.top, rect.bottom);
    for (final cls in spec.histogramClasses) {
      final left = mapper.mapX(cls.min);
      final right = mapper.mapX(cls.max);
      final top = mapper.mapY(cls.value);
      final barRect = Rect.fromLTRB(left + 1, top, right - 1, baselineY);
      canvas.drawRect(barRect, Paint()..color = cls.color.withValues(alpha: 0.72));
      canvas.drawRect(
        barRect,
        Paint()
          ..color = cls.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  void _paintVerticalLines(
    Canvas canvas,
    Rect rect,
    double Function(double) mapX,
  ) {
    for (final vLine in spec.verticalLines) {
      final vx = mapX(vLine.x);
      final dashPaint = Paint()
        ..color = vLine.color
        ..strokeWidth = 1.6;
      for (var y = rect.top; y < rect.bottom; y += 9) {
        canvas.drawLine(
          Offset(vx, y),
          Offset(vx, math.min(y + 5, rect.bottom)),
          dashPaint,
        );
      }
    }
  }

  void _paintConstantLine(
    Canvas canvas,
    Rect rect,
    double Function(double) mapY,
  ) {
    final value = spec.constantValue;
    if (value == null) return;
    final cy = mapY(value);
    final dashPaint = Paint()
      ..color = spec.constantColor
      ..strokeWidth = 1.8;
    for (var x = rect.left; x < rect.right; x += 10) {
      canvas.drawLine(
        Offset(x, cy),
        Offset(math.min(x + 5, rect.right), cy),
        dashPaint,
      );
    }
  }

  void _paintFunctions(Canvas canvas, Rect rect, _AxisMapper mapper) {
    for (var fi = 0; fi < spec.functions.length; fi++) {
      final fn = spec.functions[fi];
      _paintSingleCurve(
        canvas,
        (rect: rect, mapper: mapper),
        (expression: fn.expression, color: fn.color, dashed: fn.dashed, shade: spec.hasArea && fi == 0),
      );
    }
  }

  void _paintSingleCurve(
    Canvas canvas,
    ({Rect rect, _AxisMapper mapper}) layout,
    ({String expression, Color color, bool dashed, bool shade}) curve,
  ) {
    const samples = 180;
    final xMin = spec.xRange.$1;
    final yMin = spec.yRange.$1;
    final yMax = spec.yRange.$2;
    final jumpLimit = layout.mapper.ySpan * 1.5;
    final lowerBound = yMin - layout.mapper.ySpan * 2;
    final upperBound = yMax + layout.mapper.ySpan * 2;
    final baselineY = layout.mapper.mapY(0).clamp(layout.rect.top, layout.rect.bottom);

    final path = Path();
    final areaSegments = <Path>[];
    Path? activeArea;
    Offset? lastPoint;
    double? prevY;
    var penDown = false;

    for (var i = 0; i <= samples; i++) {
      final x = xMin + layout.mapper.xSpan * (i / samples);
      final y = MathExpressionEvaluator.evaluate(curve.expression, x);
      final outOfRange = y == null || !y.isFinite || y < lowerBound || y > upperBound;
      if (outOfRange) {
        _closeAreaSegment(activeArea, lastPoint, baselineY);
        activeArea = null;
        penDown = false;
        prevY = null;
        continue;
      }

      if (prevY != null && (y - prevY).abs() > jumpLimit) {
        _closeAreaSegment(activeArea, lastPoint, baselineY);
        activeArea = null;
        penDown = false;
      }

      final px = layout.mapper.mapX(x);
      final py = layout.mapper.mapY(y);
      if (curve.dashed && i.isOdd) {
        penDown = false;
        prevY = y;
        continue;
      }

      if (!penDown) {
        path.moveTo(px, py);
        if (curve.shade) {
          activeArea = Path()
            ..moveTo(px, baselineY)
            ..lineTo(px, py);
          areaSegments.add(activeArea);
        }
        penDown = true;
      } else {
        path.lineTo(px, py);
        activeArea?.lineTo(px, py);
      }
      lastPoint = Offset(px, py);
      prevY = y;
    }

    _closeAreaSegment(activeArea, lastPoint, baselineY);
    for (final seg in areaSegments) {
      canvas.drawPath(seg, Paint()..color = curve.color.withValues(alpha: 0.16));
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = curve.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = curve.dashed ? 1.8 : 2.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _closeAreaSegment(Path? area, Offset? lastPoint, double baselineY) {
    if (area == null || lastPoint == null) return;
    area
      ..lineTo(lastPoint.dx, baselineY)
      ..close();
  }

  void _paintPoints(Canvas canvas, _AxisMapper mapper) {
    for (final pt in spec.points) {
      final center = Offset(mapper.mapX(pt.x), mapper.mapY(pt.y));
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
  }

  String _fmtTick(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

  @override
  bool shouldRepaint(covariant CartesianMathGraphPainter oldDelegate) {
    return oldDelegate.spec.xRange != spec.xRange ||
        oldDelegate.spec.yRange != spec.yRange ||
        oldDelegate.spec.functions.length != spec.functions.length ||
        oldDelegate.spec.points.length != spec.points.length ||
        oldDelegate.spec.histogramClasses.length != spec.histogramClasses.length;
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
