import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';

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

    return GestureDetector(
      onTap: () => context.go('/leaderboard'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: AppPalette.duoYellow.withValues(alpha: 0.35),
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: AppPalette.borderShadow,
              offset: Offset(0, 3),
              blurRadius: 4,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppPalette.duoYellow.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(color: AppPalette.duoYellow, width: 1.2),
              ),
              child: const Icon(Icons.school_rounded, color: AppPalette.duoYellow, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'CHAMPIONNAT DES LYCÉES',
                        style: AppTypography.label.copyWith(
                          color: AppPalette.duoYellow,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppPalette.inkMute),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    displayName,
                    style: AppTypography.title.copyWith(fontSize: 14, fontWeight: FontWeight.w700),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    hasSchool ? 'Chaque victoire rapporte +3 pts à ton établissement' : 'Renseigne ton lycée pour faire grimper son classement',
                    style: AppTypography.body.copyWith(color: AppPalette.inkSoft, fontSize: 11),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
