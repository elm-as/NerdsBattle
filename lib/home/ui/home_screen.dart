import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/logic/auth_providers.dart';
import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/board_pattern.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../profile/logic/profile_providers.dart';
import '../../profile/ui/player_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildTopBar(ref),
            const SizedBox(height: 20),
            profile.when(
              data: (value) => value == null ? const SizedBox.shrink() : PlayerCard(profile: value),
              loading: () => const SizedBox(height: 78),
              error: (_, _) => Text('Profil indisponible.',
                  style: AppTypography.body.copyWith(color: AppPalette.loss)),
            ),
            const SizedBox(height: 28),
            const _BattleHero(),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(WidgetRef ref) {
    return Row(
      children: [
        Text('NERDSBATTLE', style: AppTypography.label.copyWith(color: AppPalette.move)),
        const Spacer(),
        IconButton(
          tooltip: 'Se déconnecter',
          icon: const Icon(Icons.logout_rounded, color: AppPalette.inkMute),
          onPressed: () => ref.read(authRepositoryProvider).signOut(),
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
