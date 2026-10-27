import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/board_pattern.dart';
import '../data/leaderboard_entry.dart';
import '../logic/leaderboard_providers.dart';

class LeaderboardScreen extends ConsumerWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(leaderboardProvider);

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned.fill(child: BoardPattern(color: Color(0x06F0D9B5))),
            state.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppPalette.move),
              ),
              error: (_, _) => const Center(
                child: Text('Impossible de charger le classement.', style: AppTypography.body),
              ),
              data: (entries) => ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  if (entries.length >= 3) _buildPodium(entries.take(3).toList()),
                  const SizedBox(height: 28),
                  _buildRankingList(entries.skip(3).toList()),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('CLASSEMENT NATIONAL', style: AppTypography.label),
        SizedBox(height: 6),
        Text('Les Meilleurs Élèves', style: AppTypography.display),
      ],
    );
  }

  Widget _buildPodium(List<LeaderboardEntry> topThree) {
    final first = topThree[0];
    final second = topThree[1];
    final third = topThree[2];

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(child: _buildPodiumColumn(second, 2, 110, AppPalette.inkSoft)),
        const SizedBox(width: 10),
        Expanded(child: _buildPodiumColumn(first, 1, 140, AppPalette.gold)),
        const SizedBox(width: 10),
        Expanded(child: _buildPodiumColumn(third, 3, 90, const Color(0xFFCD7F32))),
      ],
    );
  }

  Widget _buildPodiumColumn(LeaderboardEntry entry, int rank, double height, Color crownColor) {
    return Column(
      children: [
        Icon(Icons.emoji_events_rounded, color: crownColor, size: 28),
        const SizedBox(height: 4),
        Text(entry.name, style: AppTypography.title.copyWith(fontSize: 14), overflow: TextOverflow.ellipsis),
        Text('${entry.elo}', style: AppTypography.number.copyWith(fontSize: 16, color: AppPalette.gold)),
        const SizedBox(height: 8),
        Container(
          height: height,
          decoration: BoxDecoration(
            color: AppPalette.panelRaised,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            border: Border.all(color: AppPalette.border),
          ),
          alignment: Alignment.center,
          child: Text('#$rank', style: AppTypography.title.copyWith(color: crownColor, fontSize: 20)),
        ),
      ],
    );
  }

  Widget _buildRankingList(List<LeaderboardEntry> rest) {
    return Column(
      children: rest.map((entry) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppPalette.panel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppPalette.border),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                child: Text('#${entry.rank}', style: AppTypography.label.copyWith(color: AppPalette.inkMute)),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.name, style: AppTypography.title.copyWith(fontSize: 15)),
                    Text(entry.levelId, style: AppTypography.body.copyWith(fontSize: 12)),
                  ],
                ),
              ),
              Text('${entry.elo}', style: AppTypography.number.copyWith(fontSize: 17, color: AppPalette.gold)),
            ],
          ),
        );
      }).toList(),
    );
  }
}
