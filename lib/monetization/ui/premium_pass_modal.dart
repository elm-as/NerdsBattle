import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../logic/monetization_providers.dart';

/// Modale de présentation et d'activation du Pass Sans Pub à paiement unique.
class PremiumPassModal extends ConsumerStatefulWidget {
  const PremiumPassModal({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.selectionClick();
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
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
          backgroundColor: AppPalette.moveDeep,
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
    return Dialog(
      backgroundColor: AppPalette.panelRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppPalette.gold, width: 1.5),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('PASS ACADÉMIQUE SANS PUB', style: AppTypography.label),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppPalette.inkSoft, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppPalette.warningSurface,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppPalette.gold, width: 1.5),
                ),
                child: const Icon(Icons.workspace_premium_rounded, color: AppPalette.gold, size: 34),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Révise sans aucune interruption',
              textAlign: TextAlign.center,
              style: AppTypography.title,
            ),
            const SizedBox(height: 6),
            const Text(
              'Contribution unique pour soutenir les serveurs de tournois scolaires, valable à vie.',
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
            const SizedBox(height: 18),
            _buildBenefitTile(Icons.block_rounded, 'Zéro coupure publicitaire après les duels'),
            _buildBenefitTile(Icons.military_tech_rounded, 'Distinction Membre Soutien sur ton profil'),
            _buildBenefitTile(Icons.shield_rounded, 'Recharge automatique du gel de série dans le coffre'),
            if (_statusMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppPalette.infoSurface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppPalette.duoBlue),
                ),
                child: Text(
                  _statusMessage!,
                  style: AppTypography.body.copyWith(fontSize: 12, color: AppPalette.ink),
                ),
              ),
            ],
            const SizedBox(height: 16),
            PressableButton(
              label: 'Activer (2 500 FCFA)',
              tone: PressableTone.gold,
              isLoading: _isProcessing,
              onPressed: _handleUnlock,
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildBenefitTile(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppPalette.gold, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: AppTypography.body.copyWith(fontSize: 13, color: AppPalette.ink)),
          ),
        ],
      ),
    );
  }
}
