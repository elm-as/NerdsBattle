import 'package:flutter/material.dart';

import '../../battle/logic/elo_calculator.dart';
import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../data/leaderboard_entry.dart';

/// Bannière affichant la ligue et la cote Elo du joueur connecté.
class LeaderboardLeagueBanner extends StatelessWidget {
  const LeaderboardLeagueBanner({super.key, required this.playerElo});

  final int playerElo;

  @override
  Widget build(BuildContext context) {
    final fullRank = EloCalculator.formatFullRank(playerElo).toUpperCase();
    final tier = EloCalculator.resolveTier(playerElo);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.duoBlue, width: 1.8),
        boxShadow: const [
          BoxShadow(color: AppPalette.duoBlueShadow, offset: Offset(0, 3.5)),
        ],
      ),
      child: Row(
        children: [
          RankCrestBadge(elo: playerElo, size: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'LIGUE $fullRank',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(
                          color: AppPalette.duoBlue,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppPalette.warningSurface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppPalette.duoYellow),
                      ),
                      child: Text(
                        '$playerElo ELO',
                        style: AppTypography.number.copyWith(
                          color: AppPalette.duoYellowShadow,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  tier == EloTier.legend
                      ? 'Sommet national atteint : défends ton trône !'
                      : 'Gagne des duels classés pour monter de division.',
                  style: AppTypography.body.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Podium visuel du Top 3 national du classement.
class LeaderboardPodium extends StatelessWidget {
  const LeaderboardPodium({super.key, required this.topThree});

  final List<LeaderboardEntry> topThree;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: _PodiumColumn(
            entry: topThree[1],
            rank: 2,
            height: 105,
            crownColor: const Color(0xFF7B8C9E),
            icon: Icons.military_tech_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PodiumColumn(
            entry: topThree[0],
            rank: 1,
            height: 135,
            crownColor: AppPalette.duoYellow,
            icon: Icons.workspace_premium_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PodiumColumn(
            entry: topThree[2],
            rank: 3,
            height: 90,
            crownColor: const Color(0xFFB86F28),
            icon: Icons.military_tech_rounded,
          ),
        ),
      ],
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({
    required this.entry,
    required this.rank,
    required this.height,
    required this.crownColor,
    required this.icon,
  });

  final LeaderboardEntry entry;
  final int rank;
  final double height;
  final Color crownColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: crownColor.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: crownColor, size: 24),
        ),
        const SizedBox(height: 4),
        Text(
          entry.name,
          maxLines: 1,
          style: AppTypography.title.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          '${entry.elo} Elo',
          style: AppTypography.number.copyWith(fontSize: 14, color: AppPalette.duoYellow),
        ),
        const SizedBox(height: 8),
        Container(
          height: height,
          decoration: BoxDecoration(
            color: AppPalette.panelRaised,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            border: Border.all(color: crownColor, width: 2),
            boxShadow: [
              BoxShadow(color: AppPalette.bezelOf(crownColor, 0.14), offset: const Offset(0, 3)),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            '#$rank',
            style: AppTypography.number.copyWith(
              color: crownColor,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

/// État affiché lorsqu'aucun joueur n'apparaît encore dans le classement filtré.
class LeaderboardEmptyStateCard extends StatelessWidget {
  const LeaderboardEmptyStateCard({super.key, required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border, width: 1.6),
      ),
      child: Column(
        children: [
          const Icon(Icons.emoji_events_outlined, size: 36, color: AppPalette.duoYellow),
          const SizedBox(height: 10),
          const Text('Classement en cours d\'ouverture', style: AppTypography.title),
          const SizedBox(height: 6),
          const Text(
            'Dispute un duel classé pour devenir le premier élève classé de ta ligue.',
            textAlign: TextAlign.center,
            style: AppTypography.body,
          ),
          const SizedBox(height: 14),
          PressableButton(
            label: 'Actualiser',
            tone: PressableTone.panel,
            onPressed: onRefresh,
          ),
        ],
      ),
    );
  }
}
