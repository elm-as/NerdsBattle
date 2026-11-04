import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'app_brand_assets.dart';
import 'premium_pass_modal.dart';
import '../../subjects/data/subjects_registry.dart';

/// Barre supérieure de statut académique :
/// Sélecteur de matière à gauche (avec contrainte anti-débordement) et
/// pilules tactiles (Flamme, Elo avec écusson, Pass Sans Pub) à droite.
class DuoTopBar extends StatelessWidget {
  const DuoTopBar({
    super.key,
    required this.streakDays,
    required this.elo,
    required this.isPremium,
    this.currentSubject = 'Maths',
    this.availableLevel,
    this.onSubjectChanged,
  });

  final int streakDays;
  final int elo;
  final bool isPremium;
  final String currentSubject;
  final String? availableLevel;
  final ValueChanged<String>? onSubjectChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const BrandLogo(size: 32, borderRadius: 8),
        const SizedBox(width: 8),
        Flexible(child: _buildSubjectPill(context)),
        const SizedBox(width: 8),
        _buildStreakPill(context),
        const SizedBox(width: 6),
        _buildEloPill(context),
        const SizedBox(width: 6),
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
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppPalette.border, width: 1.5),
          boxShadow: const [
            BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.menu_book_rounded, color: AppPalette.duoBlue, size: 15),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                currentSubject,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.label.copyWith(
                  color: AppPalette.ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 2),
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
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppPalette.border, width: 1.5),
          boxShadow: const [
            BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.local_fire_department_rounded, color: AppPalette.duoOrange, size: 16),
            const SizedBox(width: 3),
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
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppPalette.border, width: 1.5),
          boxShadow: const [
            BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            RankCrestBadge(elo: elo, size: 18, showDivisionTag: false),
            const SizedBox(width: 4),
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
          color: isPremium ? AppPalette.warningSurface : AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isPremium ? AppPalette.duoYellow : AppPalette.border,
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(color: AppPalette.borderShadow, offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.workspace_premium_rounded,
              color: isPremium ? AppPalette.duoYellow : AppPalette.inkSoft,
              size: 15,
            ),
            const SizedBox(width: 3),
            Text(
              isPremium ? 'VIP' : 'PRO',
              style: AppTypography.label.copyWith(
                color: isPremium ? AppPalette.duoYellow : AppPalette.inkSoft,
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
    final subjects = SubjectsRegistry.getSubjectsForLevel(availableLevel ?? 'tous');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppPalette.panelRaised,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.72,
            ),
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
                  const SizedBox(height: 16),
                  const Text('CHOISIR UNE MATIÈRE D\'ARÈNE', style: AppTypography.label),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: subjects.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, index) {
                        final s = subjects[index];
                        final isSelected = s.shortName.toLowerCase() == currentSubject.toLowerCase() ||
                            s.name.toLowerCase() == currentSubject.toLowerCase() ||
                            s.id.toLowerCase() == currentSubject.toLowerCase();
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            Navigator.pop(ctx);
                            onSubjectChanged?.call(s.id);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: isSelected ? AppPalette.infoSurface : AppPalette.canvas,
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
                                Expanded(
                                  child: Text(
                                    s.name,
                                    style: AppTypography.title.copyWith(fontSize: 15),
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(Icons.check_circle_rounded, color: AppPalette.duoBlue, size: 20),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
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
            Icon(Icons.local_fire_department_rounded, color: AppPalette.duoOrange, size: 24),
            SizedBox(width: 8),
            Expanded(child: Text('Série Quotidienne', style: AppTypography.title)),
          ],
        ),
        content: Text(
          'Tu as une série de $streakDays jour(s) consécutif(s). Reviens chaque jour disputer au moins 1 duel pour garder ta régularité académique.',
          style: AppTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('COMPRIS', style: AppTypography.label.copyWith(color: AppPalette.duoGreen)),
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
        title: Row(
          children: [
            RankCrestBadge(elo: elo, size: 28, showDivisionTag: false),
            const SizedBox(width: 10),
            const Expanded(child: Text('Classement Elo Officiel', style: AppTypography.title)),
          ],
        ),
        content: Text(
          'Ta cote actuelle est de $elo Elo. Remporte des duels classés pour gravir les divisions de Bronze III jusqu\'au rang Légende (3000+ Elo).',
          style: AppTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('FERMER', style: AppTypography.label.copyWith(color: AppPalette.duoBlue)),
          ),
        ],
      ),
    );
  }
}
