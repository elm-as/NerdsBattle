import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';
import '../../design_system/widgets/tactile_card.dart';
import '../data/course_summary.dart';
import '../data/subject_model.dart';

/// Bannière d'unité thématique colorée façon Duolingo / Nomad Education.
class UnitHeaderCard extends StatelessWidget {
  const UnitHeaderCard({
    super.key,
    required this.subject,
    required this.levelLabel,
    required this.chapterCount,
  });

  final Subject subject;
  final String levelLabel;
  final int chapterCount;

  @override
  Widget build(BuildContext context) {
    final bezel = AppPalette.bezelOf(subject.flatColor, 0.16);
    final chapterText = chapterCount > 1 ? '$chapterCount chapitres' : '$chapterCount chapitre';

    return TactileCard(
      backgroundColor: subject.flatColor,
      borderColor: bezel,
      bezelColor: bezel,
      borderRadius: 18,
      bezelHeight: 4,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.4,
              ),
            ),
            child: Icon(subject.icon, color: AppPalette.onAccent, size: 25),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$levelLabel • Programme officiel'.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    color: AppPalette.onAccent.withValues(alpha: 0.85),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subject.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.title.copyWith(
                    color: AppPalette.onAccent,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              chapterText,
              style: AppTypography.number.copyWith(
                color: AppPalette.onAccent,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Nœud de chapitre connecté dans le parcours de révision façon Mimo / Duolingo.
class CoursePathCard extends StatelessWidget {
  const CoursePathCard({
    super.key,
    required this.index,
    required this.isLast,
    required this.course,
    required this.subject,
    required this.levelLabel,
    required this.onTap,
  });

  final int index;
  final bool isLast;
  final CourseSummary course;
  final Subject subject;
  final String levelLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final stepNumber = (index + 1).toString().padLeft(2, '0');
    final accent = subject.flatColor;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 38,
            child: Column(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: accent, width: 1.8),
                  ),
                  child: Text(
                    stepNumber,
                    style: AppTypography.number.copyWith(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2.5,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TactileCard(
                onTap: onTap,
                borderRadius: 16,
                bezelHeight: 3.5,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MathFormattedText(
                            text: course.title,
                            textStyle: AppTypography.title.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                            maxLines: 2,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              _MetaPill(
                                icon: Icons.schedule_rounded,
                                label: '${course.estimatedMinutes} min',
                                color: AppPalette.inkSoft,
                                background: AppPalette.panel,
                              ),
                              _MetaPill(
                                icon: Icons.quiz_rounded,
                                label: 'Fiche + Quiz',
                                color: accent,
                                background: accent.withValues(alpha: 0.12),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(Icons.chevron_right_rounded, color: accent, size: 22),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTypography.label.copyWith(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }
}
