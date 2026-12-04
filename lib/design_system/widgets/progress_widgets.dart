import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_palette.dart';
import '../app_typography.dart';

/// Anneau de progression animé (objectif du jour, maîtrise d'un chapitre…).
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.progress,
    required this.color,
    this.size = 64,
    this.strokeWidth = 7,
    this.trackColor = AppPalette.panel,
    this.child,
  });

  final double progress;
  final Color color;
  final double size;
  final double strokeWidth;
  final Color trackColor;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0)),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, value, inner) => CustomPaint(
          painter: _RingPainter(
            progress: value,
            color: color,
            trackColor: trackColor,
            strokeWidth: strokeWidth,
          ),
          child: inner,
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(strokeWidth / 2);
    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, track);
    if (progress <= 0) return;
    final arc = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;
    canvas.drawArc(arcRect, -math.pi / 2, math.pi * 2 * progress, false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.trackColor != trackColor;
}

/// Frise de la semaine en cours (L → D) : chaque jour couvert par la série
/// est allumé d'une flamme, aujourd'hui est cerclé.
class StreakWeekStrip extends StatelessWidget {
  const StreakWeekStrip({
    super.key,
    required this.streakDays,
    required this.isTodayDone,
    this.now,
  });

  final int streakDays;

  /// Vrai si l'élève a déjà joué aujourd'hui (la flamme du jour est gagnée).
  final bool isTodayDone;
  final DateTime? now;

  static const _letters = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final today = now ?? DateTime.now();
    final todayIndex = today.weekday - 1;
    // Jours consécutifs déjà acquis se terminant hier (ou aujourd'hui si joué).
    final lastLitIndex = isTodayDone ? todayIndex : todayIndex - 1;
    final litCount = isTodayDone ? streakDays : math.max(0, streakDays - 1);
    final firstLitIndex = lastLitIndex - litCount + 1;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (i) {
        final isLit = litCount > 0 && i >= firstLitIndex && i <= lastLitIndex;
        final isToday = i == todayIndex;
        final isFuture = i > todayIndex;
        return _DayDot(
          letter: _letters[i],
          isLit: isLit,
          isToday: isToday,
          isFuture: isFuture,
        );
      }),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.letter,
    required this.isLit,
    required this.isToday,
    required this.isFuture,
  });

  final String letter;
  final bool isLit;
  final bool isToday;
  final bool isFuture;

  @override
  Widget build(BuildContext context) {
    final fill = isLit ? AppPalette.duoOrange : AppPalette.panel;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          letter,
          style: AppTypography.label.copyWith(
            fontSize: 10.5,
            color: isToday ? AppPalette.ink : AppPalette.inkMute,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 5),
        AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: isToday
                ? Border.all(
                    color: isLit ? AppPalette.duoOrangeShadow : AppPalette.duoOrange,
                    width: 2,
                  )
                : null,
          ),
          alignment: Alignment.center,
          child: Icon(
            isLit ? Icons.local_fire_department_rounded : Icons.circle,
            size: isLit ? 17 : 5,
            color: isLit
                ? AppPalette.onAccent
                : (isFuture ? AppPalette.border : AppPalette.borderBezel),
          ),
        ),
      ],
    );
  }
}

/// Jauge horizontale arrondie et animée.
class AnimatedProgressBar extends StatelessWidget {
  const AnimatedProgressBar({
    super.key,
    required this.progress,
    required this.color,
    this.height = 10,
    this.trackColor = AppPalette.panel,
  });

  final double progress;
  final Color color;
  final double height;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: trackColor)),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: progress.clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => FractionallySizedBox(
                widthFactor: value,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(height),
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      margin: EdgeInsets.fromLTRB(height / 2, height * 0.2, height / 2, 0),
                      height: height * 0.22,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(height),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// En-tête de section : titre court et action textuelle optionnelle.
class AppSectionHeader extends StatelessWidget {
  const AppSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: AppTypography.title.copyWith(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
          if (actionLabel != null && onAction != null)
            GestureDetector(
              onTap: onAction,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  actionLabel!,
                  style: AppTypography.label.copyWith(
                    color: AppPalette.duoBlue,
                    fontSize: 12,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
