import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'premium_pass_modal.dart';
import '../../subjects/data/subjects_registry.dart';

/// Barre supérieure de statut inspirée de Duolingo :
/// Sélecteur de matière à gauche, et pilules tactiles (Flamme, Elo, VIP) à droite.
class DuoTopBar extends StatelessWidget {
  const DuoTopBar({
    super.key,
    required this.streakDays,
    required this.elo,
    required this.isPremium,
    this.currentSubject = 'Maths',
    this.onSubjectChanged,
  });

  final int streakDays;
  final int elo;
  final bool isPremium;
  final String currentSubject;
  final ValueChanged<String>? onSubjectChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _buildSubjectPill(context),
        const Spacer(),
        _buildStreakPill(context),
        const SizedBox(width: 8),
        _buildEloPill(context),
        const SizedBox(width: 8),
        _buildVipPill(context),
      ],
    );
  }

  Widget _buildSubjectPill(BuildContext context) {
    return GestureDetector(
      onTap: () => _showSubjectPicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppPalette.border, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: AppPalette.borderShadow,
              offset: Offset(0, 2.5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📐', style: TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Text(
              currentSubject,
              style: AppTypography.label.copyWith(
                color: AppPalette.ink,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_drop_down_rounded, size: 18, color: AppPalette.inkSoft),
          ],
        ),
      ),
    );
  }

  Widget _buildStreakPill(BuildContext context) {
    return GestureDetector(
      onTap: () => _showStreakDialog(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppPalette.border, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: AppPalette.borderShadow,
              offset: Offset(0, 2.5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🔥', style: TextStyle(fontSize: 14)),
            const SizedBox(width: 4),
            Text(
              '$streakDays',
              style: AppTypography.number.copyWith(
                color: AppPalette.duoOrange,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEloPill(BuildContext context) {
    return GestureDetector(
      onTap: () => _showEloDialog(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppPalette.border, width: 1.5),
          boxShadow: const [
            BoxShadow(
              color: AppPalette.borderShadow,
              offset: Offset(0, 2.5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bolt_rounded, size: 16, color: AppPalette.duoBlue),
            const SizedBox(width: 3),
            Text(
              '$elo',
              style: AppTypography.number.copyWith(
                color: AppPalette.duoBlue,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVipPill(BuildContext context) {
    return GestureDetector(
      onTap: () => PremiumPassModal.show(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: isPremium
              ? AppPalette.duoYellow.withValues(alpha: 0.18)
              : AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isPremium ? AppPalette.duoYellow : AppPalette.border,
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: AppPalette.borderShadow,
              offset: Offset(0, 2.5),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isPremium ? '👑' : '❤️',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(width: 4),
            Text(
              isPremium ? 'VIP' : '5',
              style: AppTypography.label.copyWith(
                color: isPremium ? AppPalette.duoYellow : AppPalette.duoRed,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSubjectPicker(BuildContext context) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppPalette.panel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppPalette.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Text('CHOISIR UNE MATIÈRE', style: AppTypography.label),
                const SizedBox(height: 12),
                ...SubjectsRegistry.all.take(5).map((s) {
                  final isSelected = s.shortName == currentSubject;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        Navigator.pop(ctx);
                        onSubjectChanged?.call(s.shortName);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppPalette.duoBlue.withValues(alpha: 0.15)
                              : AppPalette.panelRaised,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? AppPalette.duoBlue : AppPalette.border,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(s.icon, color: s.flatColor, size: 22),
                            const SizedBox(width: 12),
                            Text(s.name, style: AppTypography.title.copyWith(fontSize: 15)),
                            const Spacer(),
                            if (isSelected)
                              const Icon(Icons.check_circle_rounded, color: AppPalette.duoBlue, size: 20),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showStreakDialog(BuildContext context) {
    HapticFeedback.selectionClick();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppPalette.panelRaised,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Text('🔥 ', style: TextStyle(fontSize: 22)),
            Text('Série Quotidienne', style: AppTypography.title),
          ],
        ),
        content: Text(
          'Tu as une série de $streakDays jours consécutifs ! Reviens chaque jour faire au moins 1 duel pour garder ta flamme allumée.',
          style: AppTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('SUPER !', style: AppTypography.label.copyWith(color: AppPalette.duoGreen)),
          ),
        ],
      ),
    );
  }

  void _showEloDialog(BuildContext context) {
    HapticFeedback.selectionClick();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppPalette.panelRaised,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.bolt_rounded, color: AppPalette.duoBlue, size: 24),
            SizedBox(width: 8),
            Text('Score Elo & Énergie', style: AppTypography.title),
          ],
        ),
        content: Text(
          'Ton niveau actuel est de $elo Elo. Remporte des duels classés pour gravir les ligues jusqu\'à Grand Maître !',
          style: AppTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('COMPRIS', style: AppTypography.label.copyWith(color: AppPalette.duoBlue)),
          ),
        ],
      ),
    );
  }
}
