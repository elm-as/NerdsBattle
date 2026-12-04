import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import '../data/math_graph_data.dart';
import 'math_graph_painters.dart';
import 'math_inline_text.dart';

/// Carte de modélisation graphique (`mathgraph`) supportant les 5 types réels
/// du programme : `function`, `points`, `sequence`, `histogram` et `pie`.
class MathGraphCard extends StatelessWidget {
  const MathGraphCard({super.key, required this.rawCode});

  final String rawCode;

  static Map<String, dynamic>? tryDecodeGraphJson(String raw) =>
      MathGraphSpec.tryDecodeJson(raw);

  @override
  Widget build(BuildContext context) {
    final spec = MathGraphSpec.tryParse(rawCode);
    if (spec == null) {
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
          _buildHeader(spec.title, spec.type),
          Padding(
            padding: const EdgeInsets.all(14),
            child: _buildBody(spec),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(MathGraphSpec spec) {
    if (spec.type == 'pie') return _buildPieBody(spec);
    if (spec.type == 'histogram' &&
        (spec.histogramBars.isNotEmpty || spec.histogramClasses.isEmpty)) {
      return _buildHistogramBarsBody(spec);
    }
    return _buildCartesianBody(spec);
  }

  Widget _buildHeader(String title, String type) {
    final icon = switch (type) {
      'pie' => Icons.pie_chart_rounded,
      'histogram' => Icons.bar_chart_rounded,
      _ => Icons.show_chart_rounded,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: const BoxDecoration(
        color: AppPalette.panel,
        borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
        border: Border(bottom: BorderSide(color: AppPalette.border)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppPalette.duoGreen),
          const SizedBox(width: 8),
          Expanded(
            child: MathInlineText(
              text: title,
              options: (
                baseStyle: AppTypography.title.copyWith(
                  color: AppPalette.ink,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
                mathColor: AppPalette.ink,
                fontSize: 12.5,
                textAlign: TextAlign.start,
                maxLines: 2,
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
    );
  }

  Widget _buildPieBody(MathGraphSpec spec) {
    final segments = spec.pieSegments;
    final total = segments.fold<double>(0, (s, e) => s + math.max(0, e.value));

    return Column(
      children: [
        SizedBox(
          height: 150,
          child: CustomPaint(
            painter: PieMathGraphPainter(segments: segments),
            size: const Size(double.infinity, 150),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final seg in segments)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: seg.color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: MathInlineText(
                      text: total > 0
                          ? '${seg.label} (${(seg.value * 100 / total).round()}%)'
                          : seg.label,
                      options: (
                        baseStyle: AppTypography.number.copyWith(
                          fontSize: 11.5,
                          color: AppPalette.ink,
                          fontWeight: FontWeight.w700,
                        ),
                        mathColor: AppPalette.ink,
                        fontSize: 11.5,
                        textAlign: TextAlign.start,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildHistogramBarsBody(MathGraphSpec spec) {
    final bars = spec.histogramBars;
    final maxVal = bars.fold<double>(1, (m, b) => math.max(m, b.value));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final bar in bars) ...[
          Row(
            children: [
              Expanded(
                flex: 4,
                child: MathInlineText(
                  text: bar.label,
                  options: (
                    baseStyle: AppTypography.body.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                    mathColor: AppPalette.ink,
                    fontSize: 12,
                    textAlign: TextAlign.start,
                    maxLines: 1,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 6,
                child: Container(
                  height: 14,
                  decoration: BoxDecoration(
                    color: AppPalette.panel,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (bar.value / maxVal).clamp(0.04, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: bar.color,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _fmtNum(bar.value),
                style: AppTypography.number.copyWith(
                  fontSize: 12,
                  color: bar.color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildCartesianBody(MathGraphSpec spec) {
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 360 / 180,
          child: CustomPaint(painter: CartesianMathGraphPainter(spec: spec)),
        ),
        const SizedBox(height: 10),
        const Divider(color: AppPalette.border, height: 1),
        const SizedBox(height: 10),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final fn in spec.functions)
              _buildLegendBadge(fn.color, fn.name, AppPalette.ink),
            for (final pt in spec.points.take(5))
              _buildLegendBadge(pt.color, pt.name, AppPalette.inkSoft),
            Text(
              'x ∈ [${_fmtNum(spec.xRange.$1)}, ${_fmtNum(spec.xRange.$2)}]',
              style: AppTypography.number.copyWith(
                fontSize: 11,
                color: AppPalette.inkMute,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendBadge(Color color, String label, Color textColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: MathInlineText(
            text: label,
            options: (
              baseStyle: AppTypography.body.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
              mathColor: textColor,
              fontSize: 11.5,
              textAlign: TextAlign.start,
              maxLines: 1,
            ),
          ),
        ),
      ],
    );
  }

  String _fmtNum(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
}
