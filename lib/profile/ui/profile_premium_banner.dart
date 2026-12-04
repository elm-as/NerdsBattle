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
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppPalette.duoYellow.withValues(alpha: 0.45)),
        ),
        child: const Row(
          children: [
            Icon(Icons.workspace_premium_rounded, color: AppPalette.duoYellowShadow, size: 22),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Pass Sans Pub actif à vie',
                style: AppTypography.title,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium_rounded, color: AppPalette.duoYellow, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pass Sans Pub — 2 500 FCFA à vie',
                  style: AppTypography.title.copyWith(fontSize: 14.5, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PressableButton(
            label: 'Passer en Premium',
            tone: PressableTone.yellow,
            onPressed: () => PremiumPassModal.show(context),
          ),
        ],
      ),
    );
  }
}
