import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'pressable_button.dart';
import '../../monetization/logic/monetization_providers.dart';

/// Modale de présentation et d'achat du Pass Premium à paiement unique.
class PremiumPassModal extends ConsumerStatefulWidget {
  const PremiumPassModal({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.selectionClick();
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => const PremiumPassModal(),
    );
  }

  @override
  ConsumerState<PremiumPassModal> createState() => _PremiumPassModalState();
}

class _PremiumPassModalState extends ConsumerState<PremiumPassModal> {
  bool _isProcessing = false;

  Future<void> _handleUnlock() async {
    setState(() => _isProcessing = true);
    HapticFeedback.heavyImpact();

    // Simulation du paiement unique
    await Future.delayed(const Duration(milliseconds: 700));
    await ref.read(monetizationNotifierProvider.notifier).unlockPremiumLifetime();

    if (mounted) {
      setState(() => _isProcessing = false);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('👑 Félicitations ! Tu es désormais Membre Premium à vie.'),
          backgroundColor: AppPalette.moveDeep,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppPalette.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppPalette.gold, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text('PASS PREMIUM', style: AppTypography.label),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: AppPalette.inkSoft, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Center(
              child: Container(
                width: 68,
                height: 68,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppPalette.night,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppPalette.gold),
                ),
                child: const Text('👑', style: TextStyle(fontSize: 34)),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'L\'Expérience Ultime NerdsBattle',
              textAlign: TextAlign.center,
              style: AppTypography.title,
            ),
            const SizedBox(height: 6),
            const Text(
              'Paiement unique, sans abonnement, valable à vie.',
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
            const SizedBox(height: 20),
            _buildBenefitTile(Icons.block, 'Suppression totale des publicités à vie'),
            _buildBenefitTile(Icons.military_tech, 'Badge Couronne Dorée sur ton profil élève'),
            _buildBenefitTile(Icons.bolt, 'Bonus d\'XP doublé sur tous les coffres quotidiens'),
            const SizedBox(height: 24),
            PressableButton(
              label: 'Débloquer (2 500 FCFA / 4,99 €)',
              tone: PressableTone.gold,
              isLoading: _isProcessing,
              onPressed: _handleUnlock,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefitTile(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: AppPalette.gold, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: AppTypography.body.copyWith(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
