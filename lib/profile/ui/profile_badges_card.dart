import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../data/player_profile.dart';

/// Section présentant les badges et trophées calculés dynamiquement selon le parcours réel de l'élève.
class ProfileBadgesCard extends StatelessWidget {
  const ProfileBadgesCard({
    super.key,
    required this.profile,
    this.streakCount = 0,
  });

  final PlayerProfile profile;
  final int streakCount;

  @override
  Widget build(BuildContext context) {
    final badges = [
      (
        name: 'Premier Duel',
        subtitle: '1+ victoire',
        icon: Icons.sports_kabaddi_rounded,
        color: AppPalette.duoBlue,
        unlocked: profile.wins >= 1,
      ),
      (
        name: 'Érudit 500 XP',
        subtitle: '${profile.totalXp}/500 XP',
        icon: Icons.school_rounded,
        color: AppPalette.duoGreen,
        unlocked: profile.totalXp >= 500,
      ),
      (
        name: 'Série Flamme',
        subtitle: '3j consécutifs',
        icon: Icons.local_fire_department_rounded,
        color: AppPalette.duoOrange,
        unlocked: streakCount >= 3 || profile.winStreak >= 3,
      ),
      (
        name: 'Ligue Argent+',
        subtitle: '1200+ Elo',
        icon: Icons.workspace_premium_rounded,
        color: AppPalette.duoYellow,
        unlocked: profile.elo >= 1200,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Badges & Titres',
          style: AppTypography.title.copyWith(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        GridView(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 74,
          ),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: badges
              .map(
                (b) => _BadgeChip(
                  name: b.name,
                  subtitle: b.subtitle,
                  icon: b.icon,
                  color: b.color,
                  unlocked: b.unlocked,
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _BadgeChip extends StatelessWidget {
  const _BadgeChip({
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.unlocked,
  });

  final String name;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = unlocked ? color : AppPalette.inkMute;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: unlocked ? AppPalette.panelRaised : AppPalette.panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: unlocked ? color.withValues(alpha: 0.4) : Colors.transparent,
          width: 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: effectiveColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              unlocked ? icon : Icons.lock_outline_rounded,
              color: effectiveColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: unlocked ? AppPalette.ink : AppPalette.inkMute,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  unlocked ? 'Débloqué' : subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body.copyWith(
                    fontSize: 10,
                    color: unlocked ? effectiveColor : AppPalette.inkMute,
                    fontWeight: unlocked ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
