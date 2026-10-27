import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/reward_chest_modal.dart';
import '../logic/retention_providers.dart';

/// Carte interactive affichant le coffre du jour et la Question Mystère.
class DailyChallengeCard extends ConsumerWidget {
  const DailyChallengeCard({super.key});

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
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: progress.isChestUnlocked ? AppPalette.duoYellowShadow : AppPalette.borderShadow,
            offset: const Offset(0, 4),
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
                  color: AppPalette.gold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'OBJECTIF DU JOUR',
                  style: AppTypography.label.copyWith(color: AppPalette.gold, fontSize: 11),
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  const Text('🔥 ', style: TextStyle(fontSize: 14)),
                  Text(
                    '${progress.streakDays} j',
                    style: AppTypography.label.copyWith(color: AppPalette.ink),
                  ),
                  if (progress.streakFreezeAvailable) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppPalette.move.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'GEL ACTIF',
                        style: AppTypography.label.copyWith(color: AppPalette.moveLight, fontSize: 9),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                progress.chestClaimedToday
                    ? 'Coffre quotidien récupéré !'
                    : 'Coffre de révision (3 duels)',
                style: AppTypography.title.copyWith(fontSize: 16),
              ),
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
              minHeight: 6,
              backgroundColor: AppPalette.night,
              valueColor: const AlwaysStoppedAnimation(AppPalette.gold),
            ),
          ),
          const SizedBox(height: 16),
          if (progress.isChestUnlocked) ...[
            PressableButton(
              label: 'Ouvrir mon coffre 🎁',
              tone: PressableTone.gold,
              onPressed: () => RewardChestModal.show(context),
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: PressableButton(
                    label: 'Question du Jour (XP x2)',
                    tone: PressableTone.move,
                    onPressed: () => context.push('/battle?mode=solo'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
