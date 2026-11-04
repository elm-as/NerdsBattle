import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';
import '../../design_system/widgets/pressable_button.dart';

/// Tiroir inférieur de validation immédiate de combat d'Arène.
/// Affiche le statut (succès/erreur), la bonne réponse et la clé pédagogique TeX.
class BattleResultDrawer extends StatelessWidget {
  const BattleResultDrawer({
    super.key,
    required this.isCorrect,
    required this.correctAnswerText,
    this.explanation,
    required this.onContinue,
  });

  final bool isCorrect;
  final String correctAnswerText;
  final String? explanation;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final bgColor =
        isCorrect ? AppPalette.successSurface : AppPalette.errorSurface;
    final borderColor = isCorrect ? AppPalette.duoGreen : AppPalette.duoRed;
    final title = isCorrect ? 'EXCELLENT !' : 'PAS TOUT À FAIT...';
    final titleColor =
        isCorrect ? AppPalette.duoGreenShadow : AppPalette.duoRedShadow;
    final iconData =
        isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          top: BorderSide(color: borderColor, width: 2.0),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(iconData, color: borderColor, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.title.copyWith(
                      color: titleColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            if (!isCorrect) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bonne réponse : ',
                    style: AppTypography.body.copyWith(
                      color: AppPalette.inkSoft,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Expanded(
                    child: MathFormattedText(
                      text: correctAnswerText,
                      textStyle: AppTypography.body.copyWith(
                        color: AppPalette.duoGreenShadow,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                      mathColor: AppPalette.duoGreenShadow,
                    ),
                  ),
                ],
              ),
            ],
            if (explanation != null && explanation!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppPalette.panelRaised,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppPalette.border, width: 1.0),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.lightbulb_rounded,
                      size: 16,
                      color: AppPalette.duoYellow,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MathFormattedText(
                        text: explanation!,
                        textStyle: AppTypography.body.copyWith(
                          fontSize: 13,
                          color: AppPalette.ink,
                          height: 1.3,
                        ),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            PressableButton(
              label: 'Continuer',
              tone: isCorrect ? PressableTone.green : PressableTone.red,
              onPressed: onContinue,
            ),
          ],
        ),
      ),
    );
  }
}
