import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';

/// Barre supérieure de combat style Duolingo / Mimo :
/// Bouton quitter [X], piste 3D avec reflet brillant interne et minuteur tabulaire.
class BattleProgressBar extends StatelessWidget {
  const BattleProgressBar({
    super.key,
    required this.currentIndex,
    required this.totalQuestions,
    required this.secondsLeft,
    required this.onClose,
  });

  final int currentIndex;
  final int totalQuestions;
  final int secondsLeft;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final progress = totalQuestions > 0 ? (currentIndex + 1) / totalQuestions : 0.0;
    final isUrgent = secondsLeft <= 3;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: onClose,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppPalette.panelRaised,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: AppPalette.border, width: 1.5),
                boxShadow: const [
                  BoxShadow(color: AppPalette.borderBezel, offset: Offset(0, 2)),
                ],
              ),
              child: const Icon(Icons.close_rounded, color: AppPalette.inkSoft, size: 22),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              height: 18,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: AppPalette.panel,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppPalette.border, width: 1.5),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      width: constraints.maxWidth * progress.clamp(0.0, 1.0),
                      decoration: BoxDecoration(
                        color: AppPalette.duoGreen,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.38),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 12),
          TweenAnimationBuilder<double>(
            key: ValueKey(isUrgent ? 'urgent-$secondsLeft' : 'calm'),
            tween: Tween(begin: isUrgent ? 1.12 : 1.0, end: 1.0),
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutBack,
            builder: (context, scale, child) {
              return Transform.scale(scale: scale, child: child);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isUrgent ? AppPalette.errorSurface : AppPalette.panelRaised,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isUrgent ? AppPalette.duoRed : AppPalette.border,
                  width: 1.6,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isUrgent ? AppPalette.duoRedShadow : AppPalette.borderBezel,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.timer_rounded,
                    size: 15,
                    color: isUrgent ? AppPalette.duoRed : AppPalette.duoYellowShadow,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${secondsLeft}s',
                    style: AppTypography.number.copyWith(
                      color: isUrgent ? AppPalette.duoRed : AppPalette.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
