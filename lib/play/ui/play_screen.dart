import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import 'friend_room_dialog.dart';

/// Écran de sélection des modes de duel style Duolingo.
class PlayScreen extends StatelessWidget {
  const PlayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          children: [
            _buildHeader(),
            const SizedBox(height: 22),
            _buildModeCard(
              title: 'Duel Classé 1v1',
              subtitle: 'Affronte un élève en temps réel. Gain ou perte d\'Elo pour grimper dans les ligues !',
              badge: 'COMPÉTITIF • EN DIRECT',
              badgeColor: AppPalette.duoBlue,
              iconEmoji: '⚔️',
              buttonLabel: 'Lancer un duel',
              tone: PressableTone.blue,
              onPressed: () => context.push('/battle?mode=ranked'),
            ),
            const SizedBox(height: 16),
            _buildModeCard(
              title: 'Entraînement Solo',
              subtitle: 'Révise sans stress. Zéro impact sur ton classement Elo, gagne de l\'XP et allume ta flamme.',
              badge: 'SANS PRESSION',
              badgeColor: AppPalette.duoGreen,
              iconEmoji: '🧠',
              buttonLabel: 'S\'entraîner solo',
              tone: PressableTone.green,
              onPressed: () => context.push('/battle?mode=solo'),
            ),
            const SizedBox(height: 16),
            _buildModeCard(
              title: 'Défi Entre Amis',
              subtitle: 'Crée un salon privé avec un code secret et défie directement ton camarade de classe.',
              badge: 'SALON PRIVÉ',
              badgeColor: AppPalette.duoYellow,
              iconEmoji: '🤝',
              buttonLabel: 'Rejoindre ou créer',
              tone: PressableTone.yellow,
              onPressed: () => FriendRoomDialog.show(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'ARÈNE DES NERDS',
              style: AppTypography.label.copyWith(color: AppPalette.duoBlue, fontWeight: FontWeight.w900),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text('Choisis ton combat', style: AppTypography.display),
      ],
    );
  }

  Widget _buildModeCard({
    required String title,
    required String subtitle,
    required String badge,
    required Color badgeColor,
    required String iconEmoji,
    required String buttonLabel,
    required PressableTone tone,
    required VoidCallback onPressed,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border, width: 2),
        boxShadow: const [
          BoxShadow(
            color: AppPalette.borderShadow,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: badgeColor, width: 1.5),
                ),
                child: Text(iconEmoji, style: const TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  badge,
                  style: AppTypography.label.copyWith(color: badgeColor, fontSize: 10, fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(title, style: AppTypography.title.copyWith(fontSize: 19, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(subtitle, style: AppTypography.body.copyWith(fontSize: 14)),
          const SizedBox(height: 18),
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
