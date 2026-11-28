import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/tactile_card.dart';

/// Grille des deux modes d'action secondaires : Entraînement Solo et Salon Privé.
class ArenaQuickModes extends StatelessWidget {
  const ArenaQuickModes({
    super.key,
    required this.onLaunchSolo,
    required this.onLaunchFriend,
  });

  final VoidCallback onLaunchSolo;
  final VoidCallback onLaunchFriend;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickModeTile(
            title: 'Entraînement',
            subtitle: 'Zéro perte d\'Elo',
            icon: Icons.school_rounded,
            accentColor: AppPalette.duoGreen,
            onTap: onLaunchSolo,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _QuickModeTile(
            title: 'Salon Privé',
            subtitle: 'Défier un ami',
            icon: Icons.groups_rounded,
            accentColor: AppPalette.duoYellow,
            onTap: onLaunchFriend,
          ),
        ),
      ],
    );
  }
}

class _QuickModeTile extends StatelessWidget {
  const _QuickModeTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TactileCard(
      onTap: onTap,
      borderRadius: 16,
      bezelHeight: 3.5,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.45),
                width: 1.5,
              ),
            ),
            child: Icon(icon, color: accentColor, size: 21),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.title.copyWith(fontSize: 14, fontWeight: FontWeight.w800),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.body.copyWith(color: AppPalette.inkSoft, fontSize: 11.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
