import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';
import '../../design_system/widgets/pressable_button.dart';

/// Tiroir inférieur de validation immédiate façon Duolingo / Mimo :
/// apparition glissée fluide, récompense XP/combo instantanée et astuce TeX.
class BattleResultDrawer extends StatefulWidget {
  const BattleResultDrawer({
    super.key,
    required this.isCorrect,
    required this.correctAnswerText,
    this.explanation,
    this.currentStreak = 0,
    required this.onContinue,
  });

  final bool isCorrect;
  final String correctAnswerText;
  final String? explanation;
  final int currentStreak;
  final VoidCallback onContinue;

  @override
  State<BattleResultDrawer> createState() => _BattleResultDrawerState();
}

class _BattleResultDrawerState extends State<BattleResultDrawer> {
  @override
  void initState() {
    super.initState();
    if (widget.isCorrect) {
      if (widget.currentStreak >= 2) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    } else {
      HapticFeedback.heavyImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCorrect = widget.isCorrect;
    final bgColor = isCorrect ? AppPalette.successSurface : AppPalette.errorSurface;
    final borderColor = isCorrect ? AppPalette.duoGreen : AppPalette.duoRed;
    final title = _resolveFeedbackTitle(isCorrect, widget.currentStreak);
    final titleColor = isCorrect ? AppPalette.duoGreenShadow : AppPalette.duoRedShadow;
    final iconData = isCorrect ? Icons.check_rounded : Icons.close_rounded;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 190),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Transform.translate(
          offset: Offset(0, 28 * (1 - t)),
          child: Opacity(opacity: t, child: child),
        );
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
        decoration: BoxDecoration(
          color: bgColor,
          border: Border(top: BorderSide(color: borderColor, width: 2.2)),
        ),
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.48,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: borderColor,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(iconData, color: AppPalette.onAccent, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          title,
                          style: AppTypography.title.copyWith(
                            color: titleColor,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      if (isCorrect)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppPalette.duoGreen,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            widget.currentStreak >= 2
                                ? '+20 XP • x${widget.currentStreak}'
                                : '+20 XP',
                            style: AppTypography.number.copyWith(
                              color: AppPalette.onAccent,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (!isCorrect) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: AppPalette.panelRaised,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppPalette.duoGreen.withValues(alpha: 0.5)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bonne réponse :',
                            style: AppTypography.label.copyWith(
                              color: AppPalette.inkSoft,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          MathFormattedText(
                            text: widget.correctAnswerText,
                            textStyle: AppTypography.body.copyWith(
                              color: AppPalette.duoGreenShadow,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                            mathColor: AppPalette.duoGreenShadow,
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (widget.explanation != null && widget.explanation!.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppPalette.panelRaised,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppPalette.border, width: 1.2),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.lightbulb_rounded, size: 17, color: AppPalette.duoYellow),
                          const SizedBox(width: 8),
                          Expanded(
                            child: MathFormattedText(
                              text: widget.explanation!,
                              textStyle: AppTypography.body.copyWith(
                                fontSize: 13,
                                color: AppPalette.ink,
                                height: 1.35,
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
                    onPressed: widget.onContinue,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _resolveFeedbackTitle(bool isCorrect, int streak) {
    if (!isCorrect) return 'Pas tout à fait...';
    if (streak >= 4) return 'Inarrêtable !';
    if (streak >= 3) return 'Série en feu !';
    if (streak == 2) return 'Bien enchaîné !';
    return 'Excellent !';
  }
}
