import 'package:flutter/material.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/tactile_card.dart';
import '../data/course_summary.dart';
import '../data/subject_model.dart';

/// Bannière d'unité aux couleurs de la matière, même langage visuel que la
/// carte mission de l'accueil : résumé du programme et entraînement global.
class UnitHeaderCard extends StatelessWidget {
  const UnitHeaderCard({
    super.key,
    required this.subject,
    required this.levelLabel,
    required this.chapterCount,
    this.totalMinutes,
    this.onPractice,
  });

  final Subject subject;
  final String levelLabel;
  final int chapterCount;
  final int? totalMinutes;
  final VoidCallback? onPractice;

  @override
  Widget build(BuildContext context) {
    final color = subject.flatColor;
    final chapterText = chapterCount > 1 ? '$chapterCount chapitres' : '$chapterCount chapitre';
    final meta = totalMinutes == null ? chapterText : '$chapterText · ~$totalMinutes min';

    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: AppPalette.bezelOf(color, 0.12), offset: const Offset(0, 4))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -16,
            top: -12,
            child: Icon(subject.icon, size: 120, color: Colors.white.withValues(alpha: 0.1)),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  levelLabel.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.label.copyWith(
                    color: AppPalette.onAccent.withValues(alpha: 0.85),
                    fontSize: 10.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subject.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.display.copyWith(color: AppPalette.onAccent, fontSize: 22),
                ),
                const SizedBox(height: 4),
                Text(
                  meta,
                  style: AppTypography.body.copyWith(
                    color: AppPalette.onAccent.withValues(alpha: 0.9),
                    fontSize: 12.5,
                  ),
                ),
                if (onPractice != null) ...[
                  const SizedBox(height: 14),
                  PressableButton(
                    label: 'S\'entraîner sur la matière',
                    tone: PressableTone.white,
                    leading: Icon(Icons.fitness_center_rounded, color: color, size: 18),
                    onPressed: onPractice,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Nœud de chapitre du parcours : pastille numérotée reliée par un fil,
/// carte de lecture et raccourci direct vers le quiz du chapitre.
class CoursePathCard extends StatelessWidget {
  const CoursePathCard({
    super.key,
    required this.index,
    required this.isLast,
    required this.course,
    required this.subject,
    required this.levelLabel,
    required this.onTap,
    this.onQuiz,
  });

  final int index;
  final bool isLast;
  final CourseSummary course;
  final Subject subject;
  final String levelLabel;
  final VoidCallback onTap;
  final VoidCallback? onQuiz;

  @override
  Widget build(BuildContext context) {
    final accent = subject.flatColor;

    return Stack(
      children: [
        if (!isLast)
          Positioned(
            left: 16,
            top: 44,
            bottom: 0,
            child: Container(width: 2, color: accent.withValues(alpha: 0.18)),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppPalette.bezelOf(accent, 0.1), width: 2),
                ),
                child: Text(
                  '${index + 1}',
                  style: AppTypography.number.copyWith(
                    color: AppPalette.onAccent,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TactileCard(
                  onTap: onTap,
                  borderRadius: 18,
                  padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            MathFormattedText(
                              text: course.title,
                              textStyle: AppTypography.title.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 2,
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 10,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _MetaPill(
                                  icon: Icons.schedule_rounded,
                                  label: '${course.estimatedMinutes} min',
                                  color: AppPalette.inkMute,
                                ),
                                _MetaPill(
                                  icon: Icons.menu_book_rounded,
                                  label: 'Fiche',
                                  color: accent,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (onQuiz != null)
                        _QuizShortcut(color: accent, onTap: onQuiz!)
                      else
                        const Icon(Icons.chevron_right_rounded, color: AppPalette.inkMute, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuizShortcut extends StatelessWidget {
  const _QuizShortcut({required this.color, required this.onTap});

  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Quiz du chapitre',
      child: Semantics(
        button: true,
        label: 'Quiz du chapitre',
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.bolt_rounded, color: color, size: 22),
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12.5, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTypography.label.copyWith(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.1,
          ),
        ),
      ],
    );
  }
}
