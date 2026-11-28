import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../battle/logic/elo_calculator.dart';
import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/responsive_content_frame.dart';
import '../../profile/logic/profile_providers.dart';
import '../data/leaderboard_entry.dart';
import '../logic/leaderboard_providers.dart';
import 'leaderboard_podium.dart';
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
        child: ResponsiveContentFrame(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: _buildSegmentedHeader(),
              ),
              Expanded(
                child: _selectedTab == 0
                    ? _buildPlayersView()
                    : const SchoolLeaderboardView(),
              ),
            ],
          ),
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
          Expanded(
            child: _buildSegmentTab(
              index: 0,
              label: 'TOP ÉLÈVES',
              icon: Icons.person_rounded,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _buildSegmentTab(
              index: 1,
              label: 'TOP LYCÉES',
              icon: Icons.account_balance_rounded,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentTab({
    required int index,
    required String label,
    required IconData icon,
  }) {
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
              ? const [BoxShadow(color: AppPalette.duoGreenShadow, offset: Offset(0, 2.5))]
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
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppPalette.duoGreen, strokeWidth: 3),
      ),
      error: (_, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 40, color: AppPalette.inkMute),
              const SizedBox(height: 12),
              const Text(
                'Impossible de charger le classement.',
                textAlign: TextAlign.center,
                style: AppTypography.body,
              ),
              const SizedBox(height: 16),
              PressableButton(
                label: 'Réessayer',
                tone: PressableTone.blue,
                onPressed: () => ref.invalidate(leaderboardProvider),
              ),
            ],
          ),
        ),
      ),
      data: (entries) {
        final hasPodium = entries.length >= 3;
        final listEntries = hasPodium ? entries.skip(3).toList() : entries;
        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          children: [
            LeaderboardLeagueBanner(playerElo: playerElo),
            const SizedBox(height: 20),
            if (entries.isEmpty) ...[
              LeaderboardEmptyStateCard(
                onRefresh: () => ref.invalidate(leaderboardProvider),
              ),
            ] else ...[
              if (hasPodium) ...[
                LeaderboardPodium(topThree: entries.take(3).toList()),
                const SizedBox(height: 24),
              ],
              _buildPromotionDivider(),
              const SizedBox(height: 14),
              _buildRankingList(listEntries),
            ],
          ],
        );
      },
    );
  }

  Widget _buildPromotionDivider() {
    return Row(
      children: [
        const Icon(Icons.arrow_upward_rounded, size: 14, color: AppPalette.duoGreen),
        const SizedBox(width: 6),
        Text(
          'CLASSEMENT GÉNÉRAL',
          style: AppTypography.label.copyWith(
            color: AppPalette.duoGreen,
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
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
            border: Border.all(color: AppPalette.border, width: 1.6),
            boxShadow: const [BoxShadow(color: AppPalette.borderBezel, offset: Offset(0, 3))],
          ),
          child: Row(
            children: [
              SizedBox(
                width: 34,
                child: Text(
                  '#${entry.rank}',
                  style: AppTypography.number.copyWith(color: AppPalette.inkMute, fontSize: 13),
                ),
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
