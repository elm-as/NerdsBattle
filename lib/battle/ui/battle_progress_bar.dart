import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';

/// Barre supérieure de combat style Duolingo :
/// Bouton quitter [X], barre de progression verte à reflet 3D et timer tabulaire.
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          GestureDetector(
            onTap: onClose,
            child: const Icon(Icons.close_rounded, color: AppPalette.inkSoft, size: 28),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 14,
                color: AppPalette.panelRaised,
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
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [
                            BoxShadow(
                              color: AppPalette.duoGreenShadow,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Container(
                            height: 4,
                            margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppPalette.duoGreenLight.withValues(alpha: 0.6),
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
          ),
          const SizedBox(width: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: secondsLeft <= 3
                  ? AppPalette.duoRed.withValues(alpha: 0.2)
                  : AppPalette.panelRaised,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: secondsLeft <= 3 ? AppPalette.duoRed : AppPalette.border,
                width: 1.5,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 14,
                  color: secondsLeft <= 3 ? AppPalette.duoRed : AppPalette.duoYellow,
                ),
                const SizedBox(width: 4),
                Text(
                  '${secondsLeft}s',
                  style: AppTypography.number.copyWith(
                    color: secondsLeft <= 3 ? AppPalette.duoRed : AppPalette.duoYellow,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
