import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';
import '../../design_system/widgets/tactile_card.dart';
import '../../subjects/data/course_summary.dart';
import '../../subjects/data/subject_model.dart';
import '../../subjects/logic/subjects_providers.dart';

/// Carrousel horizontal des chapitres de la matière choisie :
/// l'accès le plus court entre l'accueil et une fiche de cours.
class HomeChaptersCarousel extends ConsumerWidget {
  const HomeChaptersCarousel({
    super.key,
    required this.subject,
    required this.levelId,
  });

  static const _cardWidth = 208.0;
  static const _height = 148.0;

  final Subject subject;
  final String levelId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coursesAsync = ref.watch(
      subjectCoursesProvider((subjectId: subject.id, levelId: levelId)),
    );

    return SizedBox(
      height: _height,
      child: coursesAsync.when(
        loading: () => _buildSkeleton(),
        error: (_, _) => _buildEmpty(context, 'Fiches indisponibles hors connexion.'),
        data: (courses) {
          if (courses.isEmpty) {
            return _buildEmpty(context, 'Pas encore de fiche pour cette matière.');
          }
          final visible = courses.take(6).toList();
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: visible.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _ChapterCard(
              index: i,
              course: visible[i],
              color: subject.flatColor,
              onTap: () => context.push('/courses/${visible[i].slug}'),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSkeleton() {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 2,
      separatorBuilder: (_, _) => const SizedBox(width: 10),
      itemBuilder: (_, _) => Container(
        width: _cardWidth,
        decoration: BoxDecoration(
          color: AppPalette.panel,
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context, String text) {
    return TactileCard(
      onTap: () => context.go('/courses'),
      borderRadius: 18,
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: AppTypography.body.copyWith(fontSize: 13),
        ),
      ),
    );
  }
}

class _ChapterCard extends StatelessWidget {
  const _ChapterCard({
    required this.index,
    required this.course,
    required this.color,
    required this.onTap,
  });

  final int index;
  final CourseSummary course;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: HomeChaptersCarousel._cardWidth,
      child: TactileCard(
        onTap: onTap,
        borderRadius: 18,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${index + 1}',
                    style: AppTypography.number.copyWith(
                      color: AppPalette.onAccent,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Spacer(),
                const Icon(Icons.schedule_rounded, size: 13, color: AppPalette.inkMute),
                const SizedBox(width: 3),
                Text(
                  '${course.estimatedMinutes} min',
                  style: AppTypography.body.copyWith(fontSize: 11, color: AppPalette.inkMute),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: ClipRect(
                child: MathFormattedText(
                  text: course.title,
                  textStyle: AppTypography.title.copyWith(fontSize: 14, fontWeight: FontWeight.w800),
                  maxLines: 2,
                ),
              ),
            ),
            Row(
              children: [
                Text(
                  'Réviser',
                  style: AppTypography.label.copyWith(color: color, fontSize: 11.5, letterSpacing: 0.2),
                ),
                const SizedBox(width: 3),
                Icon(Icons.arrow_forward_rounded, size: 15, color: color),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
