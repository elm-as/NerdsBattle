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
        color: AppPalette.panel,
        borderRadius: BorderRadius.circular(14),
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
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: isSelected ? AppPalette.panelRaised : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? const [BoxShadow(color: AppPalette.borderShadow, blurRadius: 4, offset: Offset(0, 1))]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: isSelected ? AppPalette.duoGreen : AppPalette.inkMute),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  color: isSelected ? AppPalette.ink : AppPalette.inkMute,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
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
    return Text(
      'Classement général',
      style: AppTypography.title.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
    );
  }

  Widget _buildRankingList(List<LeaderboardEntry> rest) {
    if (rest.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rest.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppPalette.border),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 32,
                    child: Text(
                      '#${rest[i].rank}',
                      style: AppTypography.number.copyWith(color: AppPalette.inkMute, fontSize: 13),
                    ),
                  ),
                  RankCrestBadge(elo: rest[i].elo, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          rest[i].name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.title.copyWith(fontSize: 14.5, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          rest[i].levelId,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.body.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${rest[i].elo}',
                    style: AppTypography.number.copyWith(fontSize: 15, color: AppPalette.duoBlue),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
