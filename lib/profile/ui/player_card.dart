import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../data/player_profile.dart';

/// Carte joueur : pseudo, niveau scolaire et Elo en chiffres tabulaires.
class PlayerCard extends StatelessWidget {
  const PlayerCard({super.key, required this.profile});

  final PlayerProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.border),
      ),
      child: Row(
        children: [
          _buildInitialBadge(),
          const SizedBox(width: 14),
          Expanded(child: _buildIdentity()),
          _buildElo(),
        ],
      ),
    );
  }

  Widget _buildInitialBadge() {
    final initial = profile.name.isEmpty ? '?' : profile.name[0].toUpperCase();
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppPalette.boardLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(initial, style: AppTypography.title.copyWith(color: AppPalette.night)),
    );
  }

  Widget _buildIdentity() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(profile.name, style: AppTypography.title, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 2),
        Text(profile.levelId ?? 'Niveau à choisir', style: AppTypography.body),
      ],
    );
  }

  Widget _buildElo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text('${profile.elo}', style: AppTypography.number.copyWith(color: AppPalette.gold)),
        const Text('ELO', style: AppTypography.label),
      ],
    );
  }
}
