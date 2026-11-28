import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_palette.dart';
import '../app_typography.dart';
import 'app_brand_assets.dart';

/// Modales informatives de la barre supérieure (Série quotidienne et Rang Elo).
class StatusInfoDialogs {
  const StatusInfoDialogs._();

  static Future<void> showStreakDialog(BuildContext context, int streakDays) {
    HapticFeedback.selectionClick();
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppPalette.panelRaised,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(
              Icons.local_fire_department_rounded,
              color: AppPalette.duoOrange,
              size: 24,
            ),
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
            child: Text(
              'COMPRIS',
              style: AppTypography.label.copyWith(color: AppPalette.duoGreen),
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> showEloDialog(BuildContext context, int elo) {
    HapticFeedback.selectionClick();
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppPalette.panelRaised,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            RankCrestBadge(elo: elo, size: 28, showDivisionTag: false),
            const SizedBox(width: 10),
            const Expanded(
              child: Text('Classement Elo Officiel', style: AppTypography.title),
            ),
          ],
        ),
        content: Text(
          'Ta cote actuelle est de $elo Elo. Remporte des duels classés pour gravir les divisions de Bronze III jusqu\'au rang Légende (3000+ Elo).',
          style: AppTypography.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'FERMER',
              style: AppTypography.label.copyWith(color: AppPalette.duoBlue),
            ),
          ),
        ],
      ),
    );
  }
}
