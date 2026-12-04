import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';

/// Section épurée listant les formules, théorèmes et définitions clés du chapitre.
class CourseKeyPointsSection extends StatelessWidget {
  const CourseKeyPointsSection({super.key, required this.keyPoints});

  final List<String> keyPoints;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.successSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.duoGreen.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bookmark_added_rounded,
                size: 16,
                color: AppPalette.duoGreenShadow,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'À retenir',
                  style: AppTypography.title.copyWith(
                    color: AppPalette.duoGreenShadow,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < keyPoints.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i < keyPoints.length - 1 ? 10 : 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${i + 1}.',
                    style: AppTypography.number.copyWith(
                      color: AppPalette.duoGreenShadow,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MathFormattedText(
                      text: keyPoints[i],
                      textStyle: AppTypography.body.copyWith(
                        color: AppPalette.ink,
                        height: 1.42,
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

/// Section épurée listant les pièges récurrents et erreurs classiques d'examen.
class CoursePitfallsSection extends StatelessWidget {
  const CoursePitfallsSection({super.key, required this.pitfalls});

  final List<String> pitfalls;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.errorSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppPalette.duoRed.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                size: 16,
                color: AppPalette.duoRedShadow,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pièges fréquents',
                  style: AppTypography.title.copyWith(
                    color: AppPalette.duoRedShadow,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < pitfalls.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: i < pitfalls.length - 1 ? 8 : 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Icon(
                      Icons.priority_high_rounded,
                      size: 15,
                      color: AppPalette.duoRed,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MathFormattedText(
                      text: pitfalls[i],
                      textStyle: AppTypography.body.copyWith(
                        color: AppPalette.ink,
                        height: 1.42,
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
