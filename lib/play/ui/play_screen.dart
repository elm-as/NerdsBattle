import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/board_pattern.dart';
import '../../design_system/widgets/pressable_button.dart';
import 'friend_room_dialog.dart';

class PlayScreen extends StatelessWidget {
  const PlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned.fill(child: BoardPattern(color: Color(0x06F0D9B5))),
            ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildHeader(),
                const SizedBox(height: 24),
                _buildModeCard(
                  title: 'Duel Classé 1v1',
                  subtitle: 'Affronte un élève en temps réel. Gain ou perte d\'Elo en jeu.',
                  badge: 'COMPÉTITIF',
                  badgeColor: AppPalette.gold,
                  buttonLabel: 'Lancer un duel',
                  tone: PressableTone.gold,
                  onPressed: () => context.push('/battle?mode=ranked'),
                ),
                const SizedBox(height: 16),
                _buildModeCard(
                  title: 'Entraînement Solo',
                  subtitle: 'Révise à ton rythme. Zéro pression, conserve ton classement et gagne de l\'XP.',
                  badge: 'SANS PRESSION',
                  badgeColor: AppPalette.move,
                  buttonLabel: 'S\'entraîner',
                  tone: PressableTone.move,
                  onPressed: () => context.push('/battle?mode=solo'),
                ),
                const SizedBox(height: 16),
                _buildModeCard(
                  title: 'Défi Direct d\'Ami',
                  subtitle: 'Partage un code de salon et joue contre ton camarade de classe.',
                  badge: 'ENTRE AMIS',
                  badgeColor: AppPalette.inkSoft,
                  buttonLabel: 'Rejoindre ou créer',
                  tone: PressableTone.panel,
                  onPressed: () => FriendRoomDialog.show(context),
                ),
              ],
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
        Text('ARÈNE DE JEU', style: AppTypography.label),
        SizedBox(height: 6),
        Text('Choisis ton mode', style: AppTypography.display),
      ],
    );
  }

  Widget _buildModeCard({
    required String title,
    required String subtitle,
    required String badge,
    required Color badgeColor,
    required String buttonLabel,
    required PressableTone tone,
    required VoidCallback onPressed,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppPalette.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: AppTypography.label.copyWith(color: badgeColor, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(title, style: AppTypography.title.copyWith(fontSize: 19)),
          const SizedBox(height: 6),
          Text(subtitle, style: AppTypography.body),
          const SizedBox(height: 20),
          PressableButton(
            label: buttonLabel,
            tone: tone,
            onPressed: onPressed,
          ),
        ],
      ),
    );
  }
}
