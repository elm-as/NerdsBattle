import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_dialog_shell.dart';
import '../../design_system/widgets/celebration_burst.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/progress_widgets.dart';
import '../../profile/logic/profile_providers.dart';
import '../logic/retention_providers.dart';

/// Modale d'ouverture et de déblocage du Coffre de Récompenses Quotidien.
class RewardChestModal extends ConsumerStatefulWidget {
  const RewardChestModal({super.key});

  static Future<void> show(BuildContext context) {
    HapticFeedback.mediumImpact();
    return showAppDialog<void>(
      context,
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
    final accent = alreadyClaimed
        ? AppPalette.duoGreen
        : (isUnlocked ? AppPalette.duoYellow : AppPalette.inkMute);
    final remaining = (3 - retention.duelsToday).clamp(0, 3);

    return AppDialogShell(
      eyebrow: 'Coffre du jour',
      overlay: IgnorePointer(child: CelebrationBurst(active: _isOpened)),
      children: [
        ScaleTransition(
          scale: _scaleAnimation,
          child: Center(
            child: AppIconMedallion(
              icon: alreadyClaimed
                  ? Icons.military_tech_rounded
                  : (isUnlocked ? Icons.redeem_rounded : Icons.lock_rounded),
              color: accent,
              size: 96,
            ),
          ),
        ),
        const SizedBox(height: 18),
        AppDialogHeadline(
          title: alreadyClaimed
              ? 'Coffre récupéré !'
              : (isUnlocked ? 'Coffre débloqué !' : 'Coffre verrouillé'),
          titleColor: alreadyClaimed
              ? AppPalette.duoGreenShadow
              : (isUnlocked ? AppPalette.duoYellowShadow : AppPalette.ink),
          message: alreadyClaimed
              ? 'Tes +75 XP et ton gel de série sont sur ton profil. Reviens demain !'
              : (isUnlocked
                  ? 'Bravo pour tes 3 duels ! Ouvre-le pour gagner +75 XP et recharger ton gel de série.'
                  : 'Encore $remaining duel${remaining > 1 ? 's' : ''} aujourd\'hui pour l\'ouvrir.'),
        ),
        if (!alreadyClaimed) ...[
          const SizedBox(height: 16),
          AnimatedProgressBar(
            progress: retention.duelsToday.clamp(0, 3) / 3,
            color: isUnlocked ? AppPalette.duoYellow : AppPalette.duoGreen,
          ),
        ],
        const SizedBox(height: 18),
        if (alreadyClaimed) ...[
          Row(
            children: [
              Expanded(child: _buildRewardBadge(Icons.bolt_rounded, '+75 XP', AppPalette.duoGreen)),
              const SizedBox(width: 10),
              Expanded(child: _buildRewardBadge(Icons.ac_unit_rounded, '1 gel actif', AppPalette.duoBlue)),
            ],
          ),
          const SizedBox(height: 18),
          PressableButton(
            label: 'Super !',
            tone: PressableTone.green,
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
    );
  }

  Widget _buildRewardBadge(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(color: AppPalette.bezelOf(color, 0.1), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
