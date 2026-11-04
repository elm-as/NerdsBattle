import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../logic/battle_state.dart';
import '../logic/elo_calculator.dart';

/// Vue d'affichage des résultats à la fin d'un duel ou d'un quiz.
class BattleFinishedView extends StatelessWidget {
  const BattleFinishedView({
    super.key,
    required this.state,
    required this.onPlayAgain,
  });

  final BattleState state;
  final VoidCallback onPlayAgain;

  @override
  Widget build(BuildContext context) {
    final outcome = state.outcome;
    final isVictory = outcome == BattleOutcome.victory;
    final title = isVictory
        ? 'VICTOIRE !'
        : (outcome == BattleOutcome.defeat ? 'DÉFAITE' : 'ÉGALITÉ');
    final titleColor = isVictory
        ? AppPalette.duoGreen
        : (outcome == BattleOutcome.defeat
            ? AppPalette.duoRed
            : AppPalette.duoYellow);
    final outcomeIcon = isVictory
        ? Icons.emoji_events_rounded
        : (outcome == BattleOutcome.defeat
            ? Icons.shield_rounded
            : Icons.handshake_rounded);

    final updatedElo = state.mode == BattleMode.solo
        ? state.playerElo
        : (state.playerElo + state.eloDelta).clamp(EloCalculator.minElo, 9999);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: titleColor.withValues(alpha: 0.14),
                shape: BoxShape.circle,
                border: Border.all(color: titleColor, width: 2.5),
              ),
              child: Icon(outcomeIcon, color: titleColor, size: 40),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: AppTypography.display.copyWith(
                color: titleColor,
                fontSize: 34,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${state.playerScore} - ${state.opponentScore} contre ${state.opponentName}',
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
            const SizedBox(height: 14),
            Text(
              state.matchInsight,
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(
                color: AppPalette.inkSoft,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppPalette.panelRaised,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppPalette.border, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: AppPalette.borderShadow,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RankCrestBadge(elo: updatedElo, size: 34),
                      const SizedBox(width: 10),
                      _buildStat(
                        state.mode == BattleMode.solo
                            ? 'ELO'
                            : 'ELO • ${EloCalculator.formatFullRank(updatedElo).toUpperCase()}',
                        state.mode == BattleMode.solo
                            ? '0'
                            : '${state.eloDelta >= 0 ? '+' : ''}${state.eloDelta}',
                        AppPalette.duoYellow,
                      ),
                    ],
                  ),
                  _buildStat(
                    'XP GAGNÉS',
                    '+${state.xpGained}',
                    AppPalette.duoGreen,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            PressableButton(
              label: state.mode == BattleMode.solo
                  ? 'Nouvelle session'
                  : 'Rejouer un duel',
              tone: PressableTone.green,
              onPressed: onPlayAgain,
            ),
            const SizedBox(height: 12),
            PressableButton(
              label: 'Retour à l\'arène',
              tone: PressableTone.panel,
              onPressed: () => context.go('/'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.number.copyWith(fontSize: 26, color: color),
        ),
        const SizedBox(height: 4),
        Text(label, style: AppTypography.label.copyWith(fontSize: 10)),
      ],
    );
  }
}
