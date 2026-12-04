import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/tactile_card.dart';

/// Trois modes secondaires en tuiles carrées : s'entraîner, défier un ami, lire les fiches.
class HomeModesRow extends StatelessWidget {
  const HomeModesRow({
    super.key,
    required this.onTrain,
    required this.onFriend,
    required this.onCourses,
  });

  final VoidCallback onTrain;
  final VoidCallback onFriend;
  final VoidCallback onCourses;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ModeTile(
            icon: Icons.fitness_center_rounded,
            title: 'Entraînement',
            caption: 'Sans perte d\'Elo',
            color: AppPalette.duoGreen,
            onTap: onTrain,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ModeTile(
            icon: Icons.groups_rounded,
            title: 'Défier un ami',
            caption: 'Salon privé',
            color: AppPalette.duoOrange,
            onTap: onFriend,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ModeTile(
            icon: Icons.auto_stories_rounded,
            title: 'Fiches',
            caption: 'Cours & quiz',
            color: AppPalette.duoBlue,
            onTap: onCourses,
          ),
        ),
      ],
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.icon,
    required this.title,
    required this.caption,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String caption;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TactileCard(
      onTap: onTap,
      borderRadius: 18,
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 12),
      child: Column(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.title.copyWith(fontSize: 12.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 1),
          Text(
            caption,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body.copyWith(fontSize: 10.5, color: AppPalette.inkMute),
          ),
        ],
      ),
    );
  }
}
