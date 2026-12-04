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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        children: [
          RankCrestBadge(elo: playerElo, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Ligue $fullRank',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.title.copyWith(
                          color: AppPalette.ink,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppPalette.infoSurface,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$playerElo ELO',
                        style: AppTypography.number.copyWith(
                          color: AppPalette.duoBlue,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  tier == EloTier.legend
                      ? 'Sommet national atteint'
                      : 'Gagne des duels pour monter de division',
                  style: AppTypography.body.copyWith(fontSize: 12.5),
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
            color: crownColor.withValues(alpha: 0.12),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            border: Border.all(color: crownColor.withValues(alpha: 0.45), width: 1.0),
          ),
          alignment: Alignment.center,
          child: Text(
            '#$rank',
            style: AppTypography.number.copyWith(
              color: crownColor,
              fontSize: 21,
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
