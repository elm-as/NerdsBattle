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
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppPalette.warningSurface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.account_balance_rounded, color: AppPalette.duoYellowShadow, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: AppTypography.title.copyWith(fontSize: 14.5, fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  hasSchool
                      ? '+3 pts pour ton lycée à chaque victoire'
                      : 'Classement des lycées — associer mon établissement',
                  style: AppTypography.body.copyWith(color: AppPalette.inkSoft, fontSize: 11.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right_rounded, size: 20, color: AppPalette.inkMute),
        ],
      ),
    );
  }
}
