import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/celebration_burst.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../profile/logic/profile_providers.dart';
import '../logic/retention_providers.dart';

/// Modale d'ouverture et de déblocage du Coffre de Récompenses Quotidien.
class RewardChestModal extends ConsumerStatefulWidget {
  const RewardChestModal({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.mediumImpact();
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (_) => const RewardChestModal(),
    );
  }

  @override
  ConsumerState<RewardChestModal> createState() => _RewardChestModalState();
}

class _RewardChestModalState extends ConsumerState<RewardChestModal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnimation;
  bool _isOpened = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleOpenChest() async {
    HapticFeedback.heavyImpact();
    await ref.read(retentionNotifierProvider.notifier).claimDailyChest();
    ref.invalidate(currentProfileProvider);
    if (mounted) {
      setState(() => _isOpened = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final retention = ref.watch(retentionNotifierProvider);
    final alreadyClaimed = retention.chestClaimedToday || _isOpened;
    final isUnlocked = retention.duelsToday >= 3;

    return Dialog(
      backgroundColor: AppPalette.panelRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppPalette.border, width: 2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('COFFRE DE RÉVISION DU JOUR', style: AppTypography.label),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppPalette.inkSoft, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ScaleTransition(
              scale: _scaleAnimation,
              child: Container(
                height: 92,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: alreadyClaimed
                      ? AppPalette.successSurface
                      : (isUnlocked ? AppPalette.warningSurface : AppPalette.canvas),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: alreadyClaimed
                        ? AppPalette.duoGreen
                        : (isUnlocked ? AppPalette.duoYellow : AppPalette.border),
                    width: 2.5,
                  ),
                ),
                child: Icon(
                  alreadyClaimed
                      ? Icons.military_tech_rounded
                      : (isUnlocked ? Icons.workspace_premium_rounded : Icons.lock_rounded),
                  color: alreadyClaimed
                      ? AppPalette.duoGreen
                      : (isUnlocked ? AppPalette.duoYellow : AppPalette.inkSoft),
                  size: 46,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              alreadyClaimed
                  ? 'COFFRE DÉJÀ RÉCUPÉRÉ'
                  : (isUnlocked ? 'COFFRE DÉBLOQUÉ !' : 'COFFRE VERROUILLÉ (${retention.duelsToday}/3)'),
              textAlign: TextAlign.center,
              style: AppTypography.title.copyWith(
                color: alreadyClaimed
                    ? AppPalette.duoGreen
                    : (isUnlocked ? AppPalette.duoYellow : AppPalette.ink),
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              alreadyClaimed
                  ? 'Tes +75 XP et ton gel de série ont été ajoutés à ton profil. Reviens demain !'
                  : (isUnlocked
                      ? 'Bravo pour tes 3 duels ! Ouvre le coffre pour créditer +75 XP et recharger ton gel de série.'
                      : 'Termine encore ${3 - retention.duelsToday} duel(s) aujourd\'hui pour ouvrir ce coffre.'),
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 18),
            if (alreadyClaimed) ...[
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                decoration: BoxDecoration(
                  color: AppPalette.canvas,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppPalette.border),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _buildRewardBadge(Icons.bolt_rounded, '+75 XP Crédités', AppPalette.duoGreen),
                    _buildRewardBadge(Icons.shield_rounded, '1 Gel Actif', AppPalette.duoYellow),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              PressableButton(
                label: 'Fermer',
                tone: PressableTone.panel,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ] else if (isUnlocked) ...[
              PressableButton(
                label: 'Ouvrir le coffre (+75 XP)',
                tone: PressableTone.gold,
                onPressed: _handleOpenChest,
              ),
            ] else ...[
              PressableButton(
                label: 'Continuer les révisions',
                tone: PressableTone.green,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ],
        ),
            ),
            Positioned.fill(
              child: CelebrationBurst(active: _isOpened),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRewardBadge(IconData icon, String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: AppTypography.label.copyWith(color: color, fontSize: 12),
          ),
        ),
      ],
    );
  }
}
