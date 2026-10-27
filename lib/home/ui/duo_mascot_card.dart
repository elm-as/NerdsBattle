import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';

/// Mascotte "NerdOwi" avec bulle de dialogue motivante façon Duolingo.
class DuoMascotCard extends StatelessWidget {
  const DuoMascotCard({
    super.key,
    required this.streakDays,
    required this.duelsToday,
    required this.chestClaimed,
  });

  final int streakDays;
  final int duelsToday;
  final bool chestClaimed;

  String _resolveMessage() {
    if (chestClaimed) {
      return 'Coffre récupéré ! Continue tes duels pour viser la Ligue Diamant !';
    }
    if (duelsToday >= 3) {
      return 'Ton coffre mystère est prêt ! Ouvre-le pour gagner ton bonus XP !';
    }
    final remaining = 3 - duelsToday;
    return 'Plus que $remaining duel${remaining > 1 ? 's' : ''} aujourd\'hui pour débloquer ton coffre !';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: AppPalette.borderShadow,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppPalette.duoGreen.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(color: AppPalette.duoGreen, width: 1.5),
            ),
            alignment: Alignment.center,
            child: const Text('🦉', style: TextStyle(fontSize: 26)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'NERDOWI',
                      style: AppTypography.label.copyWith(
                        color: AppPalette.duoGreen,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '• COACH',
                      style: AppTypography.label.copyWith(fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _resolveMessage(),
                  style: AppTypography.body.copyWith(
                    fontSize: 13,
                    color: AppPalette.ink,
                    fontWeight: FontWeight.w600,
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
