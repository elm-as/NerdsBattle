import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'pressable_button.dart';
import '../../retention/logic/retention_providers.dart';

/// Modale d'ouverture et de déblocage du Coffre de Récompenses Quotidien.
class RewardChestModal extends ConsumerStatefulWidget {
  const RewardChestModal({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.mediumImpact();
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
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
    setState(() => _isOpened = true);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppPalette.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppPalette.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Text('COFFRE DU JOUR', style: AppTypography.label),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: AppPalette.inkSoft, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ScaleTransition(
              scale: _scaleAnimation,
              child: Container(
                height: 110,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppPalette.night,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _isOpened ? AppPalette.gold : AppPalette.move,
                    width: 2,
                  ),
                ),
                child: Text(
                  _isOpened ? '💎' : '🎁',
                  style: const TextStyle(fontSize: 54),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _isOpened ? 'RÉCOMPENSES RÉCUPÉRÉES !' : '3 DUELS TERMINÉS !',
              textAlign: TextAlign.center,
              style: AppTypography.title.copyWith(
                color: _isOpened ? AppPalette.gold : AppPalette.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _isOpened
                  ? 'Félicitations pour ta régularité aujourd\'hui !'
                  : 'Ouvre ton coffre pour récupérer tes points d\'expérience et ton gel de flamme.',
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
            const SizedBox(height: 20),
            if (_isOpened) ...[
              Container(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                decoration: BoxDecoration(
                  color: AppPalette.night,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppPalette.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildRewardBadge('⚡ +75 XP', AppPalette.moveLight),
                    _buildRewardBadge('🔥 1 Gel Sauvé', AppPalette.gold),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              PressableButton(
                label: 'Continuer',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ] else ...[
              PressableButton(
                label: 'Ouvrir le coffre',
                tone: PressableTone.gold,
                onPressed: _handleOpenChest,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRewardBadge(String label, Color color) {
    return Text(
      label,
      style: AppTypography.label.copyWith(color: color, fontSize: 13),
    );
  }
}
