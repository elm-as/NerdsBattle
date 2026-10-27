import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';

/// Tiroir inférieur de validation immédiate style Duolingo :
/// Banderole verte (succès) ou rouge (erreur) avec bouton 3D "CONTINUER".
class BattleResultDrawer extends StatelessWidget {
  const BattleResultDrawer({
    super.key,
    required this.isCorrect,
    required this.correctAnswerText,
    required this.onContinue,
  });

  final bool isCorrect;
  final String correctAnswerText;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final bgColor = isCorrect ? const Color(0xFF14301B) : const Color(0xFF38161A);
    final borderColor = isCorrect ? AppPalette.duoGreen : AppPalette.duoRed;
    final title = isCorrect ? 'EXCELLENT !' : 'PAS TOUT À FAIT...';
    final titleColor = isCorrect ? AppPalette.duoGreen : AppPalette.duoRed;
    final iconData = isCorrect ? Icons.check_circle_rounded : Icons.cancel_rounded;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          top: BorderSide(color: borderColor, width: 2.5),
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
                Icon(iconData, color: titleColor, size: 28),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: AppTypography.title.copyWith(
                    color: titleColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            if (!isCorrect) ...[
              const SizedBox(height: 6),
              Text(
                'Bonne réponse : $correctAnswerText',
                style: AppTypography.body.copyWith(
                  color: AppPalette.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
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
