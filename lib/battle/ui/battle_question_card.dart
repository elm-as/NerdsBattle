import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';
import '../../quiz/data/quiz_question.dart';
import '../logic/battle_state.dart';

/// En-tête de score temps réel joueur contre adversaire pendant un duel.
class BattleDuelHeader extends StatelessWidget {
  const BattleDuelHeader({super.key, required this.state});

  final BattleState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.border, width: 1.6),
        boxShadow: const [
          BoxShadow(color: AppPalette.borderBezel, offset: Offset(0, 2.5)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                const Icon(Icons.person_rounded, size: 18, color: AppPalette.duoGreen),
                const SizedBox(width: 4),
                Text('TOI', style: AppTypography.label.copyWith(color: AppPalette.duoGreen)),
                const SizedBox(width: 8),
                TweenAnimationBuilder<double>(
                  key: ValueKey('p-${state.playerScore}'),
                  tween: Tween(begin: state.playerScore > 0 ? 1.28 : 1.0, end: 1.0),
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) {
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: Text(
                    '${state.playerScore}',
                    style: AppTypography.number.copyWith(fontSize: 18, color: AppPalette.duoGreen),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              'VS',
              style: AppTypography.label.copyWith(fontSize: 10, color: AppPalette.inkMute),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TweenAnimationBuilder<double>(
                  key: ValueKey('o-${state.opponentScore}'),
                  tween: Tween(begin: state.opponentScore > 0 ? 1.24 : 1.0, end: 1.0),
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) {
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: Text(
                    '${state.opponentScore}',
                    style: AppTypography.number.copyWith(fontSize: 18, color: AppPalette.duoRed),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    state.opponentName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(color: AppPalette.duoRed),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  state.isRealtime
                      ? Icons.person_outline_rounded
                      : Icons.smart_toy_rounded,
                  size: 16,
                  color: AppPalette.duoRed,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Carte affichant l'énoncé officiel de la question courante avec rendu mathématique.
class BattleQuestionCard extends StatelessWidget {
  const BattleQuestionCard({super.key, required this.question});

  final QuizQuestion question;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.border, width: 1.8),
        boxShadow: const [
          BoxShadow(color: AppPalette.borderBezel, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppPalette.duoBlue.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    question.subject.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.label.copyWith(
                      color: AppPalette.duoBlue,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Icon(Icons.school_rounded, size: 14, color: AppPalette.duoGreen),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Question Officielle',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.label.copyWith(
                          fontSize: 11,
                          color: AppPalette.inkSoft,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          MathFormattedText(
            text: question.prompt,
            textStyle: AppTypography.title.copyWith(fontSize: 17, height: 1.35),
            fontSize: 17,
          ),
        ],
      ),
    );
  }
}
