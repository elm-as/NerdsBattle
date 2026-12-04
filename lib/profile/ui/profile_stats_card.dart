import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../data/player_profile.dart';

/// Carte affichant les statistiques de combat complètes de l'élève.
class ProfileStatsCard extends StatelessWidget {
  const ProfileStatsCard({super.key, required this.profile});

  final PlayerProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Statistiques',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title.copyWith(fontSize: 14.5, fontWeight: FontWeight.w800),
                ),
              ),
              if (profile.playerTag != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppPalette.panel,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '#${profile.playerTag}',
                    style: AppTypography.number.copyWith(
                      color: AppPalette.inkSoft,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (profile.schoolName != null && profile.schoolName!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.school_outlined,
                  size: 16,
                  color: AppPalette.inkSoft,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    profile.schoolName!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.body.copyWith(
                      color: AppPalette.inkSoft,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildMetric('VICTOIRES', '${profile.wins}', AppPalette.duoGreen)),
              Expanded(child: _buildMetric('DÉFAITES', '${profile.losses}', AppPalette.duoRed)),
              Expanded(
                child: _buildMetric(
                  'RATIO V/D',
                  '${profile.winRatio.toStringAsFixed(0)}%',
                  AppPalette.duoBlue,
                ),
              ),
              Expanded(
                child: _buildMetric(
                  'SÉRIE MAX',
                  '${profile.winStreak}',
                  AppPalette.duoOrange,
                  icon: Icons.local_fire_department_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetric(
    String label,
    String value,
    Color color, {
    IconData? icon,
  }) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 3),
              ],
              Text(
                value,
                style: AppTypography.number.copyWith(
                  fontSize: 18,
                  color: color,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppTypography.label.copyWith(
            fontSize: 9,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
