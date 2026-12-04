import 'package:flutter/material.dart';

import '../../monetization/ui/premium_pass_modal.dart';
import '../../subjects/ui/subject_picker_bottom_sheet.dart';
import '../app_palette.dart';
import '../app_typography.dart';
import 'app_brand_assets.dart';
import 'status_info_dialogs.dart';

/// Barre supérieure de statut académique :
/// Sélecteur de matière à gauche (adaptatif sous 360dp) et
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
    this.onVipTap,
  });

  final int streakDays;
  final int elo;
  final bool isPremium;
  final String currentSubject;
  final String? availableLevel;
  final ValueChanged<String>? onSubjectChanged;
  final VoidCallback? onVipTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 360;
        final gap = isNarrow ? 4.0 : 6.0;
        final horizontalPad = isNarrow ? 5.5 : 9.0;

        return Row(
          children: [
            BrandLogo(size: isNarrow ? 26 : 32, borderRadius: 8),
            SizedBox(width: isNarrow ? 5 : 8),
            Expanded(
              flex: 4,
              child: _buildSubjectPill(context, isNarrow: isNarrow),
            ),
            SizedBox(width: gap),
            Flexible(
              flex: 6,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildStreakPill(
                      context,
                      horizontalPad: horizontalPad,
                      isNarrow: isNarrow,
                    ),
                    SizedBox(width: gap),
                    _buildEloPill(
                      context,
                      horizontalPad: horizontalPad,
                      isNarrow: isNarrow,
                    ),
                    SizedBox(width: gap),
                    _buildVipPill(
                      context,
                      horizontalPad: horizontalPad,
                      isNarrow: isNarrow,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSubjectPill(BuildContext context, {required bool isNarrow}) {
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        onTap: () => SubjectPickerBottomSheet.show(
          context,
          currentSubject: currentSubject,
          availableLevel: availableLevel,
          onSelected: onSubjectChanged,
        ),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isNarrow ? 7 : 10,
            vertical: 6,
          ),
          decoration: BoxDecoration(
            color: AppPalette.panel,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.menu_book_rounded,
                color: AppPalette.duoBlue,
                size: isNarrow ? 13 : 15,
              ),
              SizedBox(width: isNarrow ? 4 : 6),
              Flexible(
                child: Text(
                  currentSubject,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    color: AppPalette.ink,
                    fontSize: isNarrow ? 11.5 : 12.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: isNarrow ? 15 : 17,
                color: AppPalette.inkSoft,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStreakPill(
    BuildContext context, {
    required double horizontalPad,
    required bool isNarrow,
  }) {
    final isActive = streakDays > 0;
    return GestureDetector(
      onTap: () => StatusInfoDialogs.showStreakDialog(context, streakDays),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 6),
        decoration: BoxDecoration(
          color: isActive ? AppPalette.warningSurface : AppPalette.panel,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_fire_department_rounded,
              color: isActive ? AppPalette.duoOrange : AppPalette.inkMute,
              size: isNarrow ? 14 : 16,
            ),
            SizedBox(width: isNarrow ? 2 : 3),
            Text(
              '$streakDays',
              style: AppTypography.number.copyWith(
                color: isActive ? AppPalette.duoOrange : AppPalette.inkSoft,
                fontSize: isNarrow ? 12 : 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEloPill(
    BuildContext context, {
    required double horizontalPad,
    required bool isNarrow,
  }) {
    return GestureDetector(
      onTap: () => StatusInfoDialogs.showEloDialog(context, elo),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 5),
        decoration: BoxDecoration(
          color: AppPalette.infoSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            RankCrestBadge(elo: elo, size: isNarrow ? 15 : 18, showDivisionTag: false),
            SizedBox(width: isNarrow ? 3 : 4),
            Text(
              '$elo',
              style: AppTypography.number.copyWith(
                color: AppPalette.duoBlue,
                fontSize: isNarrow ? 12 : 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVipPill(
    BuildContext context, {
    required double horizontalPad,
    required bool isNarrow,
  }) {
    return GestureDetector(
      onTap: onVipTap ?? () => PremiumPassModal.show(context),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: horizontalPad, vertical: 6),
        decoration: BoxDecoration(
          color: isPremium ? AppPalette.warningSurface : AppPalette.panel,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.workspace_premium_rounded,
              color: isPremium ? AppPalette.duoYellow : AppPalette.inkSoft,
              size: isNarrow ? 13 : 15,
            ),
            SizedBox(width: isNarrow ? 2 : 3),
            Text(
              isPremium ? 'VIP' : 'PRO',
              style: AppTypography.label.copyWith(
                color: isPremium ? AppPalette.duoYellowShadow : AppPalette.inkSoft,
                fontSize: isNarrow ? 10 : 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
