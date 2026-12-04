import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_dialog_shell.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../logic/monetization_providers.dart';

/// Modale de présentation et d'activation du Pass Sans Pub à paiement unique.
class PremiumPassModal extends ConsumerStatefulWidget {
  const PremiumPassModal({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.selectionClick();
    return showAppDialog<void>(
      context,
      builder: (_) => const PremiumPassModal(),
    );
  }

  @override
  ConsumerState<PremiumPassModal> createState() => _PremiumPassModalState();
}

class _PremiumPassModalState extends ConsumerState<PremiumPassModal> {
  bool _isProcessing = false;
  String? _statusMessage;

  Future<void> _handleUnlock() async {
    setState(() {
      _isProcessing = true;
      _statusMessage = null;
    });
    HapticFeedback.selectionClick();

    try {
      await ref.read(monetizationNotifierProvider.notifier).unlockPremiumLifetime();
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pass Sans Pub activé sur ton compte élève.'),
          backgroundColor: AppPalette.duoGreenShadow,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusMessage =
            'Paiement Google Play en cours de finalisation. Aucun débit effectué : le Pass sera vérifié automatiquement côté serveur dès l\'activation du store.';
      });
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      eyebrow: 'Pass académique',
      icon: Icons.workspace_premium_rounded,
      accent: AppPalette.duoYellow,
      children: [
        const AppDialogHeadline(
          title: 'Révise sans interruption',
          message: 'Paiement unique, valable à vie. Tu soutiens les serveurs de tournois scolaires.',
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
          decoration: BoxDecoration(
            color: AppPalette.warningSurface,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              _buildBenefitTile(Icons.block_rounded, 'Zéro coupure publicitaire après les duels'),
              _buildBenefitTile(Icons.military_tech_rounded, 'Distinction Membre Soutien sur ton profil'),
              _buildBenefitTile(Icons.ac_unit_rounded, 'Recharge automatique du gel de série'),
            ],
          ),
        ),
        if (_statusMessage != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppPalette.infoSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _statusMessage!,
              style: AppTypography.body.copyWith(fontSize: 12, color: AppPalette.ink),
            ),
          ),
        ],
        const SizedBox(height: 18),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '2 500 ',
                style: AppTypography.number.copyWith(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              TextSpan(
                text: 'FCFA • une seule fois',
                style: AppTypography.body.copyWith(fontSize: 12.5),
              ),
            ],
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        PressableButton(
          label: 'Activer le Pass',
          tone: PressableTone.gold,
          isLoading: _isProcessing,
          onPressed: _handleUnlock,
        ),
      ],
    );
  }

  Widget _buildBenefitTile(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppPalette.duoYellowShadow, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: AppTypography.body.copyWith(fontSize: 13, color: AppPalette.ink)),
          ),
        ],
      ),
    );
  }
}
