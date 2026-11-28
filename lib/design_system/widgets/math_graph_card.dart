import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'math_formatted_text.dart';
import 'math_graph_data.dart';
import 'math_graph_painters.dart';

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
            child: switch (spec.type) {
              'pie' => _buildPieBody(spec),
              'histogram' => _buildHistogramBarsBody(spec),
              _ => _buildCartesianBody(spec),
            },
          ),
        ],
      ),
    );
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
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.title.copyWith(
                color: AppPalette.ink,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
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
                  Text(
                    total > 0
                        ? '${seg.label} (${(seg.value * 100 / total).round()}%)'
                        : seg.label,
                    style: AppTypography.number.copyWith(
                      fontSize: 11.5,
                      color: AppPalette.ink,
                      fontWeight: FontWeight.w700,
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
                child: Text(
                  bar.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(fontSize: 12, fontWeight: FontWeight.w700),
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
          aspectRatio: 360 / 170,
          child: CustomPaint(
            painter: CartesianMathGraphPainter(
              xMin: spec.xRange.$1,
              xMax: spec.xRange.$2,
              yMin: spec.yRange.$1,
              yMax: spec.yRange.$2,
              functions: spec.functions
                  .map((f) => (expression: f.expression, color: f.color, dashed: f.dashed))
                  .toList(),
              points: spec.points
                  .map((p) => (x: p.x, y: p.y, color: p.color))
                  .toList(),
              histogramClasses: spec.histogramClasses,
              verticalLines: spec.verticalLines,
              constantValue: spec.constantValue,
              constantColor: spec.constantColor,
              hasArea: spec.hasArea,
            ),
          ),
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: fn.color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: MathFormattedText(
                      text: fn.name,
                      textStyle: AppTypography.body.copyWith(fontSize: 11.5, fontWeight: FontWeight.w700),
                      fontSize: 11.5,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            for (final pt in spec.points.take(5))
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: pt.color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    pt.name,
                    style: AppTypography.number.copyWith(fontSize: 11, color: AppPalette.inkSoft),
                  ),
                ],
              ),
            Text(
              'x ∈ [${_fmtNum(spec.xRange.$1)}, ${_fmtNum(spec.xRange.$2)}]',
              style: AppTypography.number.copyWith(fontSize: 11, color: AppPalette.inkMute),
            ),
          ],
        ),
      ],
    );
  }

  String _fmtNum(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);
}
