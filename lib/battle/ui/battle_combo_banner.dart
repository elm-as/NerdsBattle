import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';

/// Bandeau compact d'élan de série affiché dès 2 bonnes réponses consécutives.
class BattleComboBanner extends StatelessWidget {
  const BattleComboBanner({
    super.key,
    required this.streak,
  });

  final int streak;

  @override
  Widget build(BuildContext context) {
    if (streak < 2) return const SizedBox.shrink();

    final isOnFire = streak >= 3;
    final isPerfect = streak >= 5;
    final accent = isPerfect
        ? AppPalette.duoGreen
        : (isOnFire ? AppPalette.duoOrange : AppPalette.duoYellow);
    final bg = isPerfect
        ? AppPalette.successSurface
        : AppPalette.warningSurface;
    final label = isPerfect
        ? 'Série x$streak — Sans-faute !'
        : (isOnFire ? 'Série x$streak — En feu !' : 'Série x$streak d\'affilée');

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 2),
      child: TweenAnimationBuilder<double>(
        key: ValueKey(streak),
        tween: Tween(begin: 0.86, end: 1.0),
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) {
          return Transform.scale(scale: scale, child: child);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: accent, width: 1.6),
            boxShadow: [
              BoxShadow(
                color: AppPalette.bezelOf(accent, 0.14).withValues(alpha: 0.35),
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isPerfect
                    ? Icons.workspace_premium_rounded
                    : Icons.local_fire_department_rounded,
                size: 16,
                color: accent,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    color: AppPalette.bezelOf(accent, 0.18),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
