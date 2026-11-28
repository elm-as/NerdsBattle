import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/tactile_card.dart';
import '../logic/retention_providers.dart';
import 'reward_chest_modal.dart';

/// Carte interactive affichant l'objectif quotidien en 3 paliers façon Duolingo.
class DailyChallengeCard extends ConsumerWidget {
  const DailyChallengeCard({
    super.key,
    this.selectedSubjectId = 'maths',
  });

  final String selectedSubjectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(retentionNotifierProvider);

    return TactileCard(
      borderColor: progress.isChestUnlocked ? AppPalette.duoYellow : AppPalette.border,
      bezelColor: progress.isChestUnlocked ? AppPalette.duoYellowShadow : AppPalette.borderBezel,
      borderRadius: 18,
      bezelHeight: 4,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppPalette.warningSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppPalette.gold.withValues(alpha: 0.45)),
                ),
                child: Text(
                  'OBJECTIF QUOTIDIEN',
                  style: AppTypography.label.copyWith(color: AppPalette.duoYellowShadow, fontSize: 10),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.local_fire_department_rounded, size: 17, color: AppPalette.duoOrange),
                  const SizedBox(width: 4),
                  Text(
                    '${progress.streakDays} j',
                    style: AppTypography.number.copyWith(
                      color: AppPalette.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (progress.streakFreezeAvailable) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppPalette.successSurface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppPalette.move.withValues(alpha: 0.45)),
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
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: progress.isChestUnlocked
                      ? AppPalette.warningSurface
                      : AppPalette.panel,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: progress.isChestUnlocked ? AppPalette.duoYellow : AppPalette.border,
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  progress.chestClaimedToday
                      ? Icons.verified_rounded
                      : Icons.inventory_2_rounded,
                  color: progress.isChestUnlocked ? AppPalette.duoYellowShadow : AppPalette.inkSoft,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      progress.chestClaimedToday
                          ? 'Coffre quotidien récupéré !'
                          : 'Coffre de révision (3 duels)',
                      style: AppTypography.title.copyWith(fontSize: 15.5, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      progress.isChestUnlocked
                          ? 'Bonus +75 XP prêt à être débloqué !'
                          : progress.chestClaimedToday
                              ? 'Série sécurisée — reviens demain pour continuer'
                              : progress.duelsToday == 2
                                  ? 'Plus qu\'1 seul duel pour débloquer ton coffre +75 XP !'
                                  : 'Plus que ${3 - progress.duelsToday} duels aujourd\'hui pour +75 XP',
                      style: AppTypography.body.copyWith(
                        fontSize: 12,
                        color: progress.duelsToday == 2 && !progress.chestClaimedToday
                            ? AppPalette.duoOrangeShadow
                            : AppPalette.inkSoft,
                        fontWeight: progress.duelsToday == 2 && !progress.chestClaimedToday
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${progress.duelsToday}/3',
                style: AppTypography.number.copyWith(color: AppPalette.duoYellowShadow, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SegmentedProgressTrack(completedSteps: progress.duelsToday, totalSteps: 3),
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

class _SegmentedProgressTrack extends StatelessWidget {
  const _SegmentedProgressTrack({
    required this.completedSteps,
    required this.totalSteps,
  });

  final int completedSteps;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(totalSteps, (index) {
        final isFilled = index < completedSteps;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index < totalSteps - 1 ? 6 : 0),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              height: 12,
              decoration: BoxDecoration(
                color: isFilled ? AppPalette.duoYellow : AppPalette.panel,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isFilled ? AppPalette.duoYellowShadow : AppPalette.border,
                  width: 1.2,
                ),
              ),
              child: isFilled
                  ? Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        height: 3.5,
                        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    )
                  : null,
            ),
          ),
        );
      }),
    );
  }
}
