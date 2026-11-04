import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../battle/logic/elo_calculator.dart';
import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';
import '../../profile/logic/profile_providers.dart';
import '../data/leaderboard_entry.dart';
import '../logic/leaderboard_providers.dart';
import 'school_leaderboard_view.dart';

/// Écran de classement national avec bascule [ TOP ÉLÈVES | TOP LYCÉES ].
class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
              child: _buildSegmentedHeader(),
            ),
            Expanded(
              child: _selectedTab == 0 ? _buildPlayersView() : const SchoolLeaderboardView(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentedHeader() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.border, width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(child: _buildSegmentTab(index: 0, label: 'TOP ÉLÈVES', icon: Icons.person_rounded)),
          const SizedBox(width: 4),
          Expanded(child: _buildSegmentTab(index: 1, label: 'TOP LYCÉES', icon: Icons.account_balance_rounded)),
        ],
      ),
    );
  }

  Widget _buildSegmentTab({required int index, required String label, required IconData icon}) {
    final isSelected = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppPalette.duoGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 2))]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17, color: isSelected ? AppPalette.onAccent : AppPalette.inkMute),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  color: isSelected ? AppPalette.onAccent : AppPalette.inkMute,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayersView() {
    final state = ref.watch(leaderboardProvider);
    final profile = ref.watch(currentProfileProvider).value;
    final playerElo = profile?.elo ?? EloCalculator.initialElo;

    return state.when(
      loading: () => const Center(child: CircularProgressIndicator(color: AppPalette.duoGreen, strokeWidth: 3)),
      error: (_, _) => const Center(child: Text('Impossible de charger le classement.', style: AppTypography.body)),
      data: (entries) => ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        children: [
          _buildLeagueBanner(playerElo),
          const SizedBox(height: 20),
          if (entries.length >= 3) _buildPodium(entries.take(3).toList()),
          const SizedBox(height: 24),
          _buildPromotionDivider(),
          const SizedBox(height: 14),
          _buildRankingList(entries.skip(3).toList()),
        ],
      ),
    );
  }

  Widget _buildLeagueBanner(int playerElo) {
    final fullRank = EloCalculator.formatFullRank(playerElo).toUpperCase();
    final tier = EloCalculator.resolveTier(playerElo);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.duoBlue, width: 2),
        boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 4))],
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

  Widget _buildPodium(List<LeaderboardEntry> topThree) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(child: _buildPodiumColumn(topThree[1], 2, 105, const Color(0xFF7B8C9E), Icons.military_tech_rounded)),
        const SizedBox(width: 10),
        Expanded(child: _buildPodiumColumn(topThree[0], 1, 135, AppPalette.duoYellow, Icons.workspace_premium_rounded)),
        const SizedBox(width: 10),
        Expanded(child: _buildPodiumColumn(topThree[2], 3, 90, const Color(0xFFB86F28), Icons.military_tech_rounded)),
      ],
    );
  }

  Widget _buildPodiumColumn(LeaderboardEntry entry, int rank, double height, Color crownColor, IconData icon) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: crownColor.withValues(alpha: 0.15), shape: BoxShape.circle),
          child: Icon(icon, color: crownColor, size: 24),
        ),
        const SizedBox(height: 4),
        Text(
          entry.name,
          maxLines: 1,
          style: AppTypography.title.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
          overflow: TextOverflow.ellipsis,
        ),
        Text('${entry.elo} Elo', style: AppTypography.number.copyWith(fontSize: 14, color: AppPalette.duoYellow)),
        const SizedBox(height: 8),
        Container(
          height: height,
          decoration: BoxDecoration(
            color: AppPalette.panelRaised,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            border: Border.all(color: crownColor, width: 2),
            boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 3))],
          ),
          alignment: Alignment.center,
          child: Text('#$rank', style: AppTypography.number.copyWith(color: crownColor, fontSize: 22, fontWeight: FontWeight.w900)),
        ),
      ],
    );
  }

  Widget _buildPromotionDivider() {
    return Row(
      children: [
        const Icon(Icons.arrow_upward_rounded, size: 14, color: AppPalette.duoGreen),
        const SizedBox(width: 6),
        Text(
          'CLASSEMENT GÉNÉRAL',
          style: AppTypography.label.copyWith(color: AppPalette.duoGreen, fontSize: 10, fontWeight: FontWeight.w900),
        ),
        const SizedBox(width: 8),
        const Expanded(child: Divider(color: AppPalette.duoGreen, thickness: 1.5)),
      ],
    );
  }

  Widget _buildRankingList(List<LeaderboardEntry> rest) {
    return Column(
      children: rest.map((entry) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppPalette.panelRaised,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppPalette.border, width: 1.5),
            boxShadow: const [BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 2))],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Text('#${entry.rank}', style: AppTypography.number.copyWith(color: AppPalette.inkMute, fontSize: 13)),
              ),
              RankCrestBadge(elo: entry.elo, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.title.copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    Text(
                      entry.levelId,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.body.copyWith(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text('${entry.elo}', style: AppTypography.number.copyWith(fontSize: 16, color: AppPalette.duoYellow)),
            ],
          ),
        );
      }).toList(),
    );
  }
}
