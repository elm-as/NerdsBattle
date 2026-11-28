import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../../design_system/widgets/responsive_content_frame.dart';
import '../../design_system/widgets/tactile_card.dart';
import '../data/course_summary.dart';
import '../data/subject_model.dart';
import '../data/subjects_registry.dart';
import '../logic/subjects_providers.dart';
import 'course_detail_sections.dart';

/// Fiche Mémo officielle structurée façon Nomad Education / Mimo.
class CourseDetailScreen extends ConsumerWidget {
  const CourseDetailScreen({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courseAsync = ref.watch(courseDetailProvider(slug));

    return courseAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppPalette.canvas,
        body: Center(
          child: CircularProgressIndicator(
            color: AppPalette.duoGreen,
            strokeWidth: 3,
          ),
        ),
      ),
      error: (_, _) => Scaffold(
        backgroundColor: AppPalette.canvas,
        appBar: AppBar(
          backgroundColor: AppPalette.canvas,
          foregroundColor: AppPalette.ink,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Impossible de charger cette fiche de cours.',
                  textAlign: TextAlign.center,
                  style: AppTypography.body,
                ),
                const SizedBox(height: 16),
                PressableButton(
                  label: 'Réessayer',
                  tone: PressableTone.blue,
                  onPressed: () => ref.invalidate(courseDetailProvider(slug)),
                ),
              ],
            ),
          ),
        ),
      ),
      data: (course) {
        if (course == null) {
          return Scaffold(
            backgroundColor: AppPalette.canvas,
            appBar: AppBar(
              backgroundColor: AppPalette.canvas,
              foregroundColor: AppPalette.ink,
            ),
            body: const Center(
              child: Text('Fiche de cours introuvable.', style: AppTypography.body),
            ),
          );
        }

        final subject = SubjectsRegistry.findById(course.subjectId);

        return Scaffold(
          backgroundColor: AppPalette.canvas,
          appBar: AppBar(
            backgroundColor: AppPalette.canvas,
            foregroundColor: AppPalette.ink,
            elevation: 0,
            title: Text(subject.name, style: AppTypography.title),
          ),
          body: ResponsiveContentFrame(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                _buildHeader(course, subject),
                const SizedBox(height: 16),
                _buildSummaryCard(course.summary),
                if (course.lesson.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _buildLessonCard(course.lesson),
                ],
                const SizedBox(height: 16),
                CourseKeyPointsSection(keyPoints: course.keyPoints),
                if (course.examPitfalls.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  CoursePitfallsSection(pitfalls: course.examPitfalls),
                ],
                const SizedBox(height: 22),
                TactileCard(
                  backgroundColor: AppPalette.successSurface,
                  borderColor: AppPalette.duoGreen,
                  bezelColor: AppPalette.duoGreenShadow,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'PRÊT POUR L\'ÉVALUATION ?',
                        style: AppTypography.label.copyWith(
                          color: AppPalette.duoGreenShadow,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Valide ta maîtrise du chapitre sans impacter ton Elo classé.',
                        style: AppTypography.body.copyWith(
                          color: AppPalette.ink,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 14),
                      PressableButton(
                        label: 'Quiz d\'assimilation du chapitre',
                        tone: PressableTone.green,
                        leading: const Icon(
                          Icons.quiz_rounded,
                          color: AppPalette.onAccent,
                          size: 20,
                        ),
                        onPressed: () => context.push(
                          '/quiz/${course.slug}?subject=${course.subjectId}',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(CourseSummary course, Subject subject) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: subject.flatColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: subject.flatColor),
              ),
              child: Text(
                subject.shortName.toUpperCase(),
                style: AppTypography.label.copyWith(color: subject.flatColor),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppPalette.warningSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppPalette.duoYellow),
              ),
              child: Text(
                'FICHE OFFICIELLE',
                style: AppTypography.label.copyWith(
                  color: AppPalette.duoYellowShadow,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.schedule_rounded, size: 14, color: AppPalette.inkMute),
                const SizedBox(width: 4),
                Text(
                  '${course.estimatedMinutes} min',
                  style: AppTypography.number.copyWith(color: AppPalette.inkMute, fontSize: 12.5),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        MathFormattedText(
          text: course.title,
          textStyle: AppTypography.display.copyWith(fontSize: 23),
          fontSize: 23,
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String summary) {
    return TactileCard(
      bezelHeight: 3,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('SYNTHÈSE DU CHAPITRE', style: AppTypography.label),
          const SizedBox(height: 8),
          MathFormattedText(
            text: summary,
            textStyle: AppTypography.body.copyWith(color: AppPalette.ink, height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _buildLessonCard(String lesson) {
    return TactileCard(
      bezelHeight: 3,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('CONTENU DU COURS (EXIGIBLE)', style: AppTypography.label),
          const SizedBox(height: 10),
          MathFormattedText(
            text: lesson,
            textStyle: AppTypography.body.copyWith(color: AppPalette.ink, height: 1.48),
          ),
        ],
      ),
    );
  }
}
