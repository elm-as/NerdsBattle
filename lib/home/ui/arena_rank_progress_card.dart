import 'package:flutter/material.dart';

import '../../battle/logic/elo_calculator.dart';
import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';
import '../../design_system/widgets/tactile_card.dart';

/// Bandeau d'objectif de division sur l'accueil : matérialise l'écart exact
/// avant la promotion suivante ainsi que la série de victoires en cours.
class ArenaRankProgressCard extends StatelessWidget {
  const ArenaRankProgressCard({
    super.key,
    required this.elo,
    required this.winStreak,
    required this.onTapPlay,
  });

  final int elo;
  final int winStreak;
  final VoidCallback onTapPlay;

  @override
  Widget build(BuildContext context) {
    final division = EloCalculator.computeDivisionProgress(elo);
    final isCloseToPromotion = !division.isMaxRank && division.pointsToNext <= 35;
    final barColor = isCloseToPromotion ? AppPalette.duoGreen : AppPalette.duoBlue;

    return TactileCard(
      onTap: onTapPlay,
      borderColor: isCloseToPromotion ? AppPalette.duoGreen : AppPalette.border,
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              RankCrestBadge(elo: elo, size: 28),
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
                          division.currentRank,
                          style: AppTypography.title.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (winStreak >= 2)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppPalette.warningSurface,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.local_fire_department_rounded,
                                  size: 12,
                                  color: AppPalette.duoOrange,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '$winStreak victoires',
                                  style: AppTypography.label.copyWith(
                                    color: AppPalette.duoOrangeShadow,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      division.isMaxRank
                          ? 'Ligue Légende — défends ton rang national'
                          : isCloseToPromotion
                              ? 'À portée : plus que ${division.pointsToNext} Elo pour ${division.nextRank} !'
                              : 'Plus que ${division.pointsToNext} Elo pour ${division.nextRank}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(
                        fontSize: 12,
                        color: isCloseToPromotion
                            ? AppPalette.duoGreenShadow
                            : AppPalette.inkSoft,
                        fontWeight: isCloseToPromotion ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            height: 6,
            decoration: BoxDecoration(
              color: AppPalette.panel,
              borderRadius: BorderRadius.circular(6),
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: division.progress),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: value.clamp(0.05, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: barColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  division.isMaxRank ? 'LÉGENDE' : '${division.floorElo} Elo',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.number.copyWith(
                    fontSize: 10.5,
                    color: AppPalette.inkMute,
                  ),
                ),
              ),
              Text(
                division.isMaxRank
                    ? '$elo Elo'
                    : '$elo / ${division.nextFloorElo} Elo',
                style: AppTypography.number.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: barColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
