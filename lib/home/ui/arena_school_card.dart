import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/tactile_card.dart';

/// Carte de fierté et de classement de l'établissement scolaire de l'élève.
class ArenaSchoolCard extends StatelessWidget {
  const ArenaSchoolCard({
    super.key,
    required this.schoolName,
  });

  final String? schoolName;

  @override
  Widget build(BuildContext context) {
    final hasSchool = schoolName != null && schoolName!.trim().isNotEmpty;
    final displayName = hasSchool ? schoolName!.trim() : 'Ton Lycée / Collège';

    return TactileCard(
      onTap: () => context.go('/leaderboard'),
      borderColor: AppPalette.duoYellow.withValues(alpha: 0.55),
      bezelColor: AppPalette.borderBezel,
      borderRadius: 18,
      bezelHeight: 3.5,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppPalette.warningSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppPalette.duoYellow, width: 1.5),
            ),
            child: const Icon(Icons.account_balance_rounded, color: AppPalette.duoYellowShadow, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CHAMPIONNAT DES LYCÉES',
                  style: AppTypography.label.copyWith(
                    color: AppPalette.duoYellowShadow,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  displayName,
                  style: AppTypography.title.copyWith(fontSize: 15, fontWeight: FontWeight.w800),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  hasSchool
                      ? 'Chaque victoire rapporte +3 pts à ton établissement'
                      : 'Renseigne ton lycée pour faire grimper son classement',
                  style: AppTypography.body.copyWith(color: AppPalette.inkSoft, fontSize: 11.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded, size: 22, color: AppPalette.inkSoft),
        ],
      ),
    );
  }
}
