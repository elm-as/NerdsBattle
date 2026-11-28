import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../monetization/ui/premium_pass_modal.dart';

/// Bannière affichant le statut du Pass Sans Pub dans le profil joueur.
class ProfilePremiumBanner extends StatelessWidget {
  const ProfilePremiumBanner({
    super.key,
    required this.isPremium,
  });

  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    if (isPremium) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppPalette.warningSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppPalette.duoYellow, width: 2),
        ),
        child: const Row(
          children: [
            Icon(Icons.workspace_premium_rounded, color: AppPalette.duoYellowShadow, size: 24),
            SizedBox(width: 12),
            Expanded(child: Text('MEMBRE PREMIUM À VIE (ZÉRO PUB)', style: AppTypography.title)),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium_rounded, color: AppPalette.duoYellow, size: 20),
              const SizedBox(width: 8),
              Text(
                'PASS SANS PUB',
                style: AppTypography.label.copyWith(
                  color: AppPalette.duoYellowShadow,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text('Supprime 100% des publicités pour toujours.', style: AppTypography.body),
          const SizedBox(height: 14),
          PressableButton(
            label: 'Passer en Premium (2 500 FCFA)',
            tone: PressableTone.yellow,
            onPressed: () => PremiumPassModal.show(context),
          ),
        ],
      ),
    );
  }
}
