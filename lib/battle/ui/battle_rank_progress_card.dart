import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';
import '../../design_system/widgets/tactile_card.dart';
import '../logic/elo_calculator.dart';

/// Barre animée de progression vers la division Elo suivante en fin de duel.
/// Met en avant les promotions de division et le faible écart restant avant le palier.
class BattleRankProgressCard extends StatelessWidget {
  const BattleRankProgressCard({
    super.key,
    required this.previousElo,
    required this.updatedElo,
  });

  final int previousElo;
  final int updatedElo;

  @override
  Widget build(BuildContext context) {
    final before = EloCalculator.computeDivisionProgress(previousElo);
    final after = EloCalculator.computeDivisionProgress(updatedElo);
    final promoted = before.currentRank != after.currentRank && updatedElo > previousElo;
    final startFill = promoted ? 0.0 : before.progress;
    final accent = promoted ? AppPalette.duoGreen : AppPalette.duoBlue;

    return TactileCard(
      borderColor: promoted ? AppPalette.duoGreen : AppPalette.border,
      bezelColor: promoted ? AppPalette.duoGreenShadow : AppPalette.borderBezel,
      borderRadius: 16,
      bezelHeight: 3.5,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              RankCrestBadge(elo: updatedElo, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          after.currentRank,
                          style: AppTypography.title.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (promoted)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppPalette.duoGreen,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'PROMOTION',
                              style: AppTypography.label.copyWith(
                                color: AppPalette.onAccent,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      after.isMaxRank
                          ? 'Sommet national atteint — chaque point compte.'
                          : 'Plus que ${after.pointsToNext} Elo pour atteindre ${after.nextRank}',
                      style: AppTypography.body.copyWith(
                        fontSize: 12,
                        color: promoted ? AppPalette.duoGreenShadow : AppPalette.inkSoft,
                        fontWeight: promoted ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TweenAnimationBuilder<int>(
                tween: IntTween(begin: previousElo, end: updatedElo),
                duration: const Duration(milliseconds: 650),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  return Text(
                    '$value Elo',
                    style: AppTypography.number.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 11),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: startFill, end: after.progress),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return Container(
                height: 12,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: AppPalette.panel,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppPalette.border, width: 1.2),
                ),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: value.clamp(0.06, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          if (!after.isMaxRank) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${after.floorElo}',
                  style: AppTypography.number.copyWith(fontSize: 10.5, color: AppPalette.inkMute),
                ),
                Text(
                  '${after.nextRank} (${after.nextFloorElo})',
                  style: AppTypography.number.copyWith(fontSize: 10.5, color: AppPalette.inkSoft),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
