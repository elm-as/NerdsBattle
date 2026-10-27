import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/board_pattern.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../profile/logic/profile_providers.dart';
import '../../profile/ui/player_card.dart';
import '../../subjects/data/subjects_registry.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildTopBar(),
            const SizedBox(height: 18),
            profile.when(
              data: (value) => value == null ? const SizedBox.shrink() : PlayerCard(profile: value),
              loading: () => const SizedBox(height: 78),
              error: (_, _) => Text('Profil indisponible.',
                  style: AppTypography.body.copyWith(color: AppPalette.loss)),
            ),
            const SizedBox(height: 20),
            _buildStreakBanner(),
            const SizedBox(height: 24),
            const _BattleHero(),
            const SizedBox(height: 28),
            _buildQuickSubjects(context),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        Text('NERDSBATTLE', style: AppTypography.label.copyWith(color: AppPalette.move)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppPalette.panel,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppPalette.border),
          ),
          child: Row(
            children: [
              const Text('🔥', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 4),
              Text('4j', style: AppTypography.number.copyWith(fontSize: 13, color: AppPalette.gold)),
              const SizedBox(width: 12),
              const Icon(Icons.bolt_rounded, size: 16, color: AppPalette.moveLight),
              Text('450', style: AppTypography.number.copyWith(fontSize: 13, color: AppPalette.moveLight)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStreakBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppPalette.gold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text('🔥', style: TextStyle(fontSize: 20)),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('SÉRIE ACTIVE : 4 JOURS', style: AppTypography.label),
                SizedBox(height: 2),
                Text('Fais un duel aujourd\'hui pour préserver ta flamme.', style: AppTypography.body),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickSubjects(BuildContext context) {
    final topSubjects = SubjectsRegistry.all.take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('MATIÈRES CLÉS', style: AppTypography.label),
            TextButton(
              onPressed: () => context.go('/courses'),
              child: Text('Tout voir', style: AppTypography.body.copyWith(color: AppPalette.moveLight, fontSize: 13)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: topSubjects.map((sub) {
            return Expanded(
              child: GestureDetector(
                onTap: () => context.go('/courses'),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: AppPalette.panel,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppPalette.border),
                  ),
                  child: Column(
                    children: [
                      Icon(sub.icon, color: sub.flatColor, size: 26),
                      const SizedBox(height: 6),
                      Text(sub.shortName, style: AppTypography.label.copyWith(fontSize: 11)),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _BattleHero extends StatelessWidget {
  const _BattleHero();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        color: AppPalette.panel,
        child: Stack(
          children: [
            const Positioned.fill(child: BoardPattern(color: Color(0x0AF0D9B5), cellSize: 22)),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Duel rapide', style: AppTypography.display),
                  const SizedBox(height: 6),
                  const Text('10 questions, un adversaire de ton niveau.',
                      style: AppTypography.body),
                  const SizedBox(height: 20),
                  PressableButton(
                    label: 'Trouver un adversaire',
                    onPressed: () => context.push('/battle'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
