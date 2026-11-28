import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';
import '../../design_system/widgets/tactile_card.dart';

/// Section listant les formules, théorèmes et définitions clés du chapitre.
class CourseKeyPointsSection extends StatelessWidget {
  const CourseKeyPointsSection({super.key, required this.keyPoints});

  final List<String> keyPoints;

  @override
  Widget build(BuildContext context) {
    return TactileCard(
      backgroundColor: AppPalette.successSurface,
      borderColor: AppPalette.duoGreen,
      bezelColor: AppPalette.duoGreenShadow,
      bezelHeight: 3.5,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bookmark_added_rounded,
                size: 17,
                color: AppPalette.duoGreenShadow,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'FORMULES & DÉFINITIONS CLÉS',
                  style: AppTypography.label.copyWith(
                    color: AppPalette.duoGreenShadow,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < keyPoints.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i < keyPoints.length - 1 ? 12 : 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppPalette.duoGreen,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: AppTypography.number.copyWith(
                        color: AppPalette.onAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MathFormattedText(
                      text: keyPoints[i],
                      textStyle: AppTypography.body.copyWith(
                        color: AppPalette.ink,
                        height: 1.38,
                      ),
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

/// Section listant les pièges récurrents et erreurs classiques d'examen.
class CoursePitfallsSection extends StatelessWidget {
  const CoursePitfallsSection({super.key, required this.pitfalls});

  final List<String> pitfalls;

  @override
  Widget build(BuildContext context) {
    return TactileCard(
      backgroundColor: AppPalette.errorSurface,
      borderColor: AppPalette.duoRed,
      bezelColor: AppPalette.duoRedShadow,
      bezelHeight: 3.5,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 17,
                color: AppPalette.duoRedShadow,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'PIÈGES D\'ANNALES DU BACCALAURÉAT',
                  style: AppTypography.label.copyWith(
                    color: AppPalette.duoRedShadow,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < pitfalls.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i < pitfalls.length - 1 ? 10 : 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.priority_high_rounded,
                      size: 16,
                      color: AppPalette.duoRed,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MathFormattedText(
                      text: pitfalls[i],
                      textStyle: AppTypography.body.copyWith(
                        color: AppPalette.ink,
                        height: 1.38,
                      ),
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
