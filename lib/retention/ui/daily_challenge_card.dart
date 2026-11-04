import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/reward_chest_modal.dart';
import '../logic/retention_providers.dart';

/// Carte interactive affichant le coffre de révision quotidien et l'entraînement rapide.
class DailyChallengeCard extends ConsumerWidget {
  const DailyChallengeCard({
    super.key,
    this.selectedSubjectId = 'maths',
  });

  final String selectedSubjectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(retentionNotifierProvider);
    final ratio = (progress.duelsToday / 3).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: progress.isChestUnlocked ? AppPalette.duoYellow : AppPalette.border,
          width: 1.8,
        ),
        boxShadow: const [
          BoxShadow(
            color: AppPalette.borderShadow,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppPalette.warningSurface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppPalette.gold.withValues(alpha: 0.4)),
                ),
                child: Text(
                  'OBJECTIF QUOTIDIEN',
                  style: AppTypography.label.copyWith(color: AppPalette.gold, fontSize: 10),
                ),
              ),
              const Spacer(),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.local_fire_department_rounded, size: 16, color: AppPalette.duoOrange),
                  const SizedBox(width: 4),
                  Text(
                    '${progress.streakDays} j',
                    style: AppTypography.label.copyWith(color: AppPalette.ink),
                  ),
                  if (progress.streakFreezeAvailable) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppPalette.successSurface,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppPalette.move.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        'GEL ACTIF',
                        style: AppTypography.label.copyWith(color: AppPalette.move, fontSize: 9),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  progress.chestClaimedToday
                      ? 'Coffre quotidien récupéré !'
                      : 'Coffre de révision (3 duels)',
                  style: AppTypography.title.copyWith(fontSize: 16),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${progress.duelsToday}/3',
                style: AppTypography.number.copyWith(color: AppPalette.gold, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: AppPalette.panel,
              valueColor: const AlwaysStoppedAnimation(AppPalette.gold),
            ),
          ),
          const SizedBox(height: 16),
          if (progress.isChestUnlocked)
            PressableButton(
              label: 'Ouvrir mon coffre (+75 XP)',
              tone: PressableTone.gold,
              onPressed: () => RewardChestModal.show(context),
            )
          else
            PressableButton(
              label: 'Défi du Jour (Révision Active)',
              tone: PressableTone.move,
              onPressed: () => context.push('/battle?mode=solo&subject=$selectedSubjectId'),
            ),
        ],
      ),
    );
  }
}
