import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';
import '../../design_system/widgets/tactile_card.dart';
import '../logic/battle_state.dart';

/// Carte dépliable permettant à l'élève de revoir ses erreurs avec rendu LaTeX.
class BattleMistakesCard extends StatefulWidget {
  const BattleMistakesCard({
    super.key,
    required this.mistakes,
  });

  final List<BattleMistake> mistakes;

  @override
  State<BattleMistakesCard> createState() => _BattleMistakesCardState();
}

class _BattleMistakesCardState extends State<BattleMistakesCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return TactileCard(
      borderRadius: 16,
      bezelHeight: 3,
      padding: const EdgeInsets.all(14),
      onTap: () => setState(() => _isExpanded = !_isExpanded),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, size: 18, color: AppPalette.duoRed),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Revoir mes erreurs (${widget.mistakes.length})',
                  style: AppTypography.title.copyWith(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ),
              Icon(
                _isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                color: AppPalette.inkSoft,
              ),
            ],
          ),
          if (_isExpanded) ...[
            const SizedBox(height: 12),
            ...widget.mistakes.map(_buildMistakeItem),
          ],
        ],
      ),
    );
  }

  Widget _buildMistakeItem(BattleMistake mistake) {
    final q = mistake.question;
    final correctText = q.options.isNotEmpty
        ? q.options[q.correctIndex.clamp(0, q.options.length - 1)]
        : '';
    final chosenText = mistake.wasTimeout ||
            mistake.selectedOptionIndex < 0 ||
            mistake.selectedOptionIndex >= q.options.length
        ? 'Temps écoulé'
        : q.options[mistake.selectedOptionIndex];

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppPalette.canvas,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MathFormattedText(
            text: q.prompt,
            textStyle: AppTypography.title.copyWith(fontSize: 13, height: 1.3),
            fontSize: 13,
          ),
          const SizedBox(height: 6),
          MathFormattedText(
            text: 'Ta réponse : $chosenText',
            textStyle: AppTypography.body.copyWith(fontSize: 12, color: AppPalette.duoRed),
            mathColor: AppPalette.duoRed,
            fontSize: 12,
          ),
          const SizedBox(height: 3),
          MathFormattedText(
            text: 'Bonne réponse : $correctText',
            textStyle: AppTypography.body.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppPalette.duoGreen,
            ),
            mathColor: AppPalette.duoGreen,
            fontSize: 12,
          ),
          if (q.explanation.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            MathFormattedText(
              text: q.explanation,
              textStyle: AppTypography.body.copyWith(fontSize: 12, color: AppPalette.inkSoft),
              fontSize: 12,
            ),
          ],
        ],
      ),
    );
  }
}
