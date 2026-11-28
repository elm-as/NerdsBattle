import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/app_brand_assets.dart';
import '../../design_system/widgets/celebration_burst.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/tactile_card.dart';
import '../logic/battle_state.dart';
import '../logic/elo_calculator.dart';
import 'battle_mistakes_card.dart';
import 'battle_rank_progress_card.dart';

/// Vue de bilan à la fin d'un duel ou d'un quiz d'assimilation :
/// compteurs animés, explosion de victoire et jauge de promotion Elo.
class BattleFinishedView extends StatefulWidget {
  const BattleFinishedView({
    super.key,
    required this.state,
    required this.onPlayAgain,
  });

  final BattleState state;
  final VoidCallback onPlayAgain;

  @override
  State<BattleFinishedView> createState() => _BattleFinishedViewState();
}

class _BattleFinishedViewState extends State<BattleFinishedView> {
  @override
  void initState() {
    super.initState();
    final isVictory = _isVictory(widget.state);
    if (isVictory) {
      HapticFeedback.mediumImpact();
    }
  }

  bool _isVictory(BattleState state) {
    final total = state.questions.length;
    if (state.mode == BattleMode.solo) {
      return total > 0 && state.playerScore * 2 >= total;
    }
    return state.outcome == BattleOutcome.victory;
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final isSolo = state.mode == BattleMode.solo;
    final outcome = state.outcome;
    final total = state.questions.length;
    final accuracy = total > 0 ? ((state.playerScore * 100) / total).round() : 0;
    final isVictory = _isVictory(state);
    final isPerfect = total > 0 && state.mistakes.isEmpty && state.playerScore == total;

    final title = _resolveTitle(isSolo, isVictory, outcome);
    final titleColor = _resolveTitleColor(isSolo, isVictory, outcome);
    final outcomeIcon = _resolveOutcomeIcon(isSolo, isVictory, outcome);
    final updatedElo = isSolo
        ? state.playerElo
        : (state.playerElo + state.eloDelta).clamp(EloCalculator.minElo, 9999);

    return Stack(
      children: [
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildOutcomeBadge(titleColor, outcomeIcon),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTypography.display.copyWith(color: titleColor, fontSize: 30),
                  ),
                  if (isPerfect || state.bestStreak >= 3) ...[
                    const SizedBox(height: 8),
                    _buildHighlightPill(isPerfect: isPerfect, bestStreak: state.bestStreak),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    isSolo
                        ? 'Score : ${state.playerScore} / $total bonnes réponses ($accuracy %)'
                        : '${state.playerScore} - ${state.opponentScore} contre ${state.opponentName}',
                    textAlign: TextAlign.center,
                    style: AppTypography.title.copyWith(fontSize: 15, color: AppPalette.ink),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isSolo
                        ? 'Entraînement ciblé sans impact sur ton Elo classé.'
                        : state.matchInsight,
                    textAlign: TextAlign.center,
                    style: AppTypography.body.copyWith(color: AppPalette.inkSoft, fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  _buildMetricsCard(state, accuracy, isSolo, updatedElo),
                  if (!isSolo) ...[
                    const SizedBox(height: 14),
                    BattleRankProgressCard(
                      previousElo: state.playerElo,
                      updatedElo: updatedElo,
                    ),
                  ],
                  if (state.mistakes.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    BattleMistakesCard(mistakes: state.mistakes),
                  ],
                  const SizedBox(height: 22),
                  PressableButton(
                    label: isSolo ? 'Nouvelle session' : 'Rejouer un duel',
                    tone: PressableTone.green,
                    onPressed: widget.onPlayAgain,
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
          ),
        ),
        Positioned.fill(
          child: CelebrationBurst(active: isVictory),
        ),
      ],
    );
  }

  String _resolveTitle(bool isSolo, bool isVictory, BattleOutcome outcome) {
    if (isSolo) return isVictory ? 'Chapitre maîtrisé !' : 'Quiz terminé';
    if (isVictory) return 'Victoire !';
    return outcome == BattleOutcome.defeat ? 'Défaite' : 'Égalité';
  }

  Color _resolveTitleColor(bool isSolo, bool isVictory, BattleOutcome outcome) {
    if (isVictory) return AppPalette.duoGreen;
    if (isSolo) return AppPalette.duoBlue;
    return outcome == BattleOutcome.defeat ? AppPalette.duoRed : AppPalette.duoYellow;
  }

  IconData _resolveOutcomeIcon(bool isSolo, bool isVictory, BattleOutcome outcome) {
    if (isSolo) return Icons.school_rounded;
    if (isVictory) return Icons.emoji_events_rounded;
    return outcome == BattleOutcome.defeat
        ? Icons.shield_rounded
        : Icons.handshake_rounded;
  }

  Widget _buildOutcomeBadge(Color color, IconData icon) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.72, end: 1.0),
      duration: const Duration(milliseconds: 420),
      curve: Curves.elasticOut,
      builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
      child: Container(
        width: 82,
        height: 82,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: color, width: 2.2),
          boxShadow: [
            BoxShadow(color: AppPalette.bezelOf(color, 0.16), offset: const Offset(0, 4)),
          ],
        ),
        child: Icon(icon, color: color, size: 42),
      ),
    );
  }

  Widget _buildHighlightPill({required bool isPerfect, required int bestStreak}) {
    final accent = isPerfect ? AppPalette.duoGreen : AppPalette.duoOrange;
    final bg = isPerfect ? AppPalette.successSurface : AppPalette.warningSurface;
    final text = isPerfect ? 'SANS-FAUTE PARFAIT' : 'MEILLEURE SÉRIE x$bestStreak';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent, width: 1.4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPerfect ? Icons.auto_awesome_rounded : Icons.local_fire_department_rounded,
            size: 14,
            color: accent,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: AppTypography.label.copyWith(
              color: AppPalette.bezelOf(accent, 0.16),
              fontSize: 10.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsCard(
    BattleState state,
    int accuracy,
    bool isSolo,
    int updatedElo,
  ) {
    return TactileCard(
      borderRadius: 18,
      bezelHeight: 4,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      child: Row(
        children: [
          Expanded(
            child: _AnimatedMetricColumn(
              label: 'PRÉCISION',
              targetValue: accuracy,
              suffix: '%',
              color: AppPalette.duoBlue,
            ),
          ),
          _verticalDivider(),
          Expanded(
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RankCrestBadge(elo: updatedElo, size: 22),
                      const SizedBox(width: 5),
                      TweenAnimationBuilder<int>(
                        tween: IntTween(begin: 0, end: isSolo ? 0 : state.eloDelta),
                        duration: const Duration(milliseconds: 620),
                        curve: Curves.easeOutCubic,
                        builder: (context, val, _) {
                          final formatted = isSolo
                              ? '0'
                              : '${val >= 0 ? '+' : ''}$val';
                          return Text(
                            formatted,
                            style: AppTypography.number.copyWith(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: AppPalette.duoYellowShadow,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isSolo ? 'ELO' : EloCalculator.formatFullRank(updatedElo).toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
          _verticalDivider(),
          Expanded(
            child: _AnimatedMetricColumn(
              label: 'XP GAGNÉS',
              targetValue: state.xpGained,
              prefix: '+',
              color: AppPalette.duoGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(width: 1.5, height: 38, color: AppPalette.border);
  }
}

class _AnimatedMetricColumn extends StatelessWidget {
  const _AnimatedMetricColumn({
    required this.label,
    required this.targetValue,
    required this.color,
    this.prefix = '',
    this.suffix = '',
  });

  final String label;
  final int targetValue;
  final Color color;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: targetValue),
            duration: const Duration(milliseconds: 620),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return Text(
                '$prefix$value$suffix',
                style: AppTypography.number.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.label.copyWith(fontSize: 10),
        ),
      ],
    );
  }
}
