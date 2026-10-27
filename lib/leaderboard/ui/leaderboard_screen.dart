import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../data/leaderboard_entry.dart';
import '../logic/leaderboard_providers.dart';

/// Écran de classement national structuré en Ligues style Duolingo.
class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(leaderboardProvider);

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: state.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppPalette.duoGreen, strokeWidth: 3),
          ),
          error: (_, _) => const Center(
            child: Text('Impossible de charger le classement.', style: AppTypography.body),
          ),
          data: (entries) => ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            children: [
              _buildLeagueBanner(),
              const SizedBox(height: 20),
              if (entries.length >= 3) _buildPodium(entries.take(3).toList()),
              const SizedBox(height: 24),
              _buildPromotionDivider(),
              const SizedBox(height: 14),
              _buildRankingList(entries.skip(3).toList()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeagueBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.duoBlue, width: 2),
        boxShadow: const [
          BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppPalette.duoBlue.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(color: AppPalette.duoBlue, width: 1.5),
            ),
            alignment: Alignment.center,
            child: const Text('💎', style: TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'LIGUE SAPHIR',
                      style: AppTypography.title.copyWith(
                        color: AppPalette.duoBlue,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppPalette.duoYellow.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'FIN DANS 2J',
                        style: AppTypography.label.copyWith(
                          color: AppPalette.duoYellow,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                const Text(
                  'Top 3 promu en Ligue Diamant !',
                  style: AppTypography.body,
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
        Expanded(child: _buildPodiumColumn(topThree[1], 2, 105, const Color(0xFFC0D0D8), '🥈')),
        const SizedBox(width: 10),
        Expanded(child: _buildPodiumColumn(topThree[0], 1, 135, AppPalette.duoYellow, '👑')),
        const SizedBox(width: 10),
        Expanded(child: _buildPodiumColumn(topThree[2], 3, 90, const Color(0xFFCD7F32), '🥉')),
      ],
    );
  }

  Widget _buildPodiumColumn(LeaderboardEntry entry, int rank, double height, Color crownColor, String emoji) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 4),
        Text(
          entry.name,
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
            boxShadow: const [
              BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 3)),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            '#$rank',
            style: AppTypography.title.copyWith(color: crownColor, fontSize: 22, fontWeight: FontWeight.w900),
          ),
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
          'ZONE DE PROMOTION (LIGUE SUPÉRIEURE)',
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
            boxShadow: const [
              BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 2)),
            ],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                child: Text(
                  '#${entry.rank}',
                  style: AppTypography.label.copyWith(color: AppPalette.inkMute, fontWeight: FontWeight.w800),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.name, style: AppTypography.title.copyWith(fontSize: 15, fontWeight: FontWeight.w700)),
                    Text(entry.levelId, style: AppTypography.body.copyWith(fontSize: 12)),
                  ],
                ),
              ),
              Text(
                '${entry.elo}',
                style: AppTypography.number.copyWith(fontSize: 16, color: AppPalette.duoYellow),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
