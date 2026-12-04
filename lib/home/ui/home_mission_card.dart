import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../subjects/data/subject_model.dart';

/// Carte « Mission du jour » aux couleurs de la matière : réunit l'objectif
/// quotidien (3 duels → coffre) et l'unique appel à l'action principal.
class HomeMissionCard extends StatelessWidget {
  const HomeMissionCard({
    super.key,
    required this.subject,
    required this.duelsToday,
    required this.isChestUnlocked,
    required this.isChestClaimed,
    required this.onLaunchDuel,
    required this.onOpenChest,
  });

  static const dailyGoal = 3;

  final Subject subject;
  final int duelsToday;
  final bool isChestUnlocked;
  final bool isChestClaimed;
  final VoidCallback onLaunchDuel;
  final VoidCallback onOpenChest;

  @override
  Widget build(BuildContext context) {
    final color = subject.flatColor;
    final edge = AppPalette.bezelOf(color, 0.12);
    final done = duelsToday.clamp(0, dailyGoal);
    final remaining = dailyGoal - done;

    final goalText = isChestClaimed
        ? 'Mission accomplie : coffre récupéré !'
        : isChestUnlocked
            ? 'Coffre débloqué : +75 XP t\'attendent'
            : '$remaining duel${remaining > 1 ? 's' : ''} pour ouvrir le coffre du jour';

    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: edge, offset: const Offset(0, 4))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -14,
            child: Icon(
              subject.icon,
              size: 132,
              color: Colors.white.withValues(alpha: 0.1),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Flexible(
                      flex: 3,
                      child: _Tag(label: 'MISSION DU JOUR', icon: Icons.flag_rounded),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: Text(
                        subject.shortName,
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.label.copyWith(
                          color: AppPalette.onAccent.withValues(alpha: 0.9),
                          fontSize: 11.5,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Affronte un élève en direct',
                  style: AppTypography.display.copyWith(
                    color: AppPalette.onAccent,
                    fontSize: 23,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '5 questions de ton programme · Elo & points lycée',
                  style: AppTypography.body.copyWith(
                    color: AppPalette.onAccent.withValues(alpha: 0.88),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 16),
                _GoalTrack(
                  done: done,
                  goal: dailyGoal,
                  isChestUnlocked: isChestUnlocked,
                  isChestClaimed: isChestClaimed,
                  onChestTap: onOpenChest,
                ),
                const SizedBox(height: 6),
                Text(
                  goalText,
                  style: AppTypography.body.copyWith(
                    color: AppPalette.onAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                if (isChestUnlocked)
                  PressableButton(
                    label: 'Ouvrir le coffre',
                    tone: PressableTone.gold,
                    leading: const Icon(Icons.redeem_rounded, color: AppPalette.onAccent, size: 19),
                    onPressed: onOpenChest,
                  )
                else
                  PressableButton(
                    label: 'Lancer le duel',
                    tone: PressableTone.white,
                    leading: Icon(Icons.bolt_rounded, color: color, size: 20),
                    onPressed: onLaunchDuel,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppPalette.onAccent),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(color: AppPalette.onAccent, fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }
}

/// Jauge segmentée des duels du jour, terminée par le coffre.
class _GoalTrack extends StatelessWidget {
  const _GoalTrack({
    required this.done,
    required this.goal,
    required this.isChestUnlocked,
    required this.isChestClaimed,
    required this.onChestTap,
  });

  final int done;
  final int goal;
  final bool isChestUnlocked;
  final bool isChestClaimed;
  final VoidCallback onChestTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < goal; i++) ...[
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 10,
              decoration: BoxDecoration(
                color: i < done ? AppPalette.onAccent : Colors.white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
        GestureDetector(
          onTap: onChestTap,
          child: TweenAnimationBuilder<double>(
            key: ValueKey(isChestUnlocked),
            tween: Tween(begin: isChestUnlocked ? 0.5 : 1, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.elasticOut,
            builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: isChestUnlocked ? AppPalette.duoYellow : Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.5),
              ),
              child: Icon(
                isChestClaimed
                    ? Icons.check_rounded
                    : (isChestUnlocked ? Icons.redeem_rounded : Icons.inventory_2_rounded),
                color: AppPalette.onAccent,
                size: 17,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
