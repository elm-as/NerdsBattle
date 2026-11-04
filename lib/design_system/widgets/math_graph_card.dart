import 'dart:convert';
import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'math_formatted_text.dart';

/// Carte de modélisation graphique (`mathgraph`) reproduisant fidèlement `MathGraphCard.jsx`
/// avec grille orthonormée vectorielle, courbe, aire sous la courbe, asymptote/constante et légende TeX.
class MathGraphCard extends StatelessWidget {
  const MathGraphCard({super.key, required this.rawCode});

  final String rawCode;

  static Color _parseHexColor(String? hex, Color fallback) {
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

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic>? data;
    try {
      final decoded = jsonDecode(rawCode.trim());
      if (decoded is Map<String, dynamic>) data = decoded;
    } catch (_) {
      data = null;
    }

    if (data == null) {
      return Container(
        margin: const EdgeInsets.symmetric(vertical: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppPalette.panel,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppPalette.border),
        ),
        child: Text(
          rawCode.trim(),
          style: AppTypography.number.copyWith(fontSize: 12, color: AppPalette.inkSoft),
        ),
      );
    }

    final title = (data['title'] as String?) ?? 'Modélisation mathématique';
    final xRangeRaw = data['xRange'];
    final xRange = (xRangeRaw is List && xRangeRaw.length >= 2)
        ? [xRangeRaw[0], xRangeRaw[1]]
        : const [0, 5];
    final functionsRaw = data['functions'];
    final functions = functionsRaw is List
        ? functionsRaw.whereType<Map<String, dynamic>>().toList()
        : const <Map<String, dynamic>>[];
    final constant = data['constant'] is Map<String, dynamic>
        ? data['constant'] as Map<String, dynamic>
        : null;
    final hasArea = data['area'] != null;
    final primaryCurveColor = _parseHexColor(
      functions.isNotEmpty ? functions.first['color'] as String? : null,
      AppPalette.duoGreen,
    );
    final constantColor = _parseHexColor(
      constant?['color'] as String?,
      AppPalette.duoOrange,
    );

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.border, width: 1.5),
        boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: const BoxDecoration(
              color: AppPalette.panel,
              borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
              border: Border(bottom: BorderSide(color: AppPalette.border)),
            ),
            child: Row(
              children: [
                const Icon(Icons.show_chart_rounded, size: 16, color: AppPalette.duoGreen),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(
                      color: AppPalette.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppPalette.successSurface,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'FIGURE',
                    style: AppTypography.label.copyWith(
                      color: AppPalette.duoGreenShadow,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 360 / 160,
                  child: CustomPaint(
                    painter: _MathGraphPainter(
                      curveColor: primaryCurveColor,
                      hasArea: hasArea,
                      constantLabel: constant?['name']?.toString(),
                      constantColor: constantColor,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(color: AppPalette.border, height: 1),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final fn in functions)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: _parseHexColor(fn['color'] as String?, AppPalette.duoGreen),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${fn['name'] ?? 'f(x)'} : ',
                            style: AppTypography.body.copyWith(fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                          MathFormattedText(
                            text: '\$${fn['expression'] ?? 'f(x)'}\$',
                            fontSize: 12,
                          ),
                        ],
                      ),
                    if (constant != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(width: 12, height: 2, color: constantColor),
                          const SizedBox(width: 6),
                          Text(
                            '${constant['name'] ?? 'μ'} = ${constant['value'] ?? ''}',
                            style: AppTypography.number.copyWith(
                              fontSize: 12,
                              color: constantColor,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    Text(
                      'Domaine : [${xRange[0]}, ${xRange[1]}]',
                      style: AppTypography.number.copyWith(fontSize: 11, color: AppPalette.inkMute),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MathGraphPainter extends CustomPainter {
  const _MathGraphPainter({
    required this.curveColor,
    required this.hasArea,
    required this.constantLabel,
    required this.constantColor,
  });

  final Color curveColor;
  final bool hasArea;
  final String? constantLabel;
  final Color constantColor;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 360.0;
    final sy = size.height / 160.0;

    final gridPaint = Paint()
      ..color = AppPalette.border.withValues(alpha: 0.65)
      ..strokeWidth = 0.8;
    for (double x = 0; x <= size.width; x += 30 * sx) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += 30 * sy) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final axisPaint = Paint()
      ..color = AppPalette.inkMute
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(30 * sx, 135 * sy), Offset(340 * sx, 135 * sy), axisPaint);
    canvas.drawLine(Offset(30 * sx, 145 * sy), Offset(30 * sx, 15 * sy), axisPaint);

    if (hasArea) {
      final areaPath = Path()
        ..moveTo(50 * sx, 135 * sy)
        ..cubicTo(100 * sx, 60 * sy, 160 * sx, 50 * sy, 220 * sx, 85 * sy)
        ..cubicTo(260 * sx, 100 * sy, 290 * sx, 70 * sy, 310 * sx, 135 * sy)
        ..close();
      canvas.drawPath(
        areaPath,
        Paint()..color = curveColor.withValues(alpha: 0.18),
      );
    }

    if (constantLabel != null) {
      final dashPaint = Paint()
        ..color = constantColor
        ..strokeWidth = 1.8;
      for (double x = 30 * sx; x < 330 * sx; x += 10 * sx) {
        canvas.drawLine(Offset(x, 80 * sy), Offset(x + 5 * sx, 80 * sy), dashPaint);
      }
    }

    final curvePath = Path()
      ..moveTo(35 * sx, 120 * sy)
      ..cubicTo(90 * sx, 40 * sy, 150 * sx, 45 * sy, 210 * sx, 90 * sy)
      ..cubicTo(260 * sx, 120 * sy, 290 * sx, 50 * sy, 330 * sx, 40 * sy);
    canvas.drawPath(
      curvePath,
      Paint()
        ..color = curveColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _MathGraphPainter oldDelegate) =>
      oldDelegate.curveColor != curveColor || oldDelegate.hasArea != hasArea;
}

