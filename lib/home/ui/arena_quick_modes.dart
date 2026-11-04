import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';

/// Grille des deux modes d'action secondaires : Entraînement Solo et Salon d'Amis.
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
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppPalette.panelRaised,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppPalette.border, width: 1.5),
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
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
                border: Border.all(color: accentColor.withValues(alpha: 0.4), width: 1),
              ),
              child: Icon(icon, color: accentColor, size: 20),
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
