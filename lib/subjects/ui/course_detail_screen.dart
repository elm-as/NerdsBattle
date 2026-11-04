import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/math_formatted_text.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../data/course_summary.dart';
import '../data/subject_model.dart';
import '../data/subjects_registry.dart';
import '../data/syllabus_repository.dart';

/// Fiche Mémo officielle d'un chapitre de cours.
class CourseDetailScreen extends StatelessWidget {
  const CourseDetailScreen({super.key, required this.slug});

  final String slug;
  static const _repository = SyllabusRepository();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CourseSummary?>(
      future: _repository.findCourseBySlug(slug),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AppPalette.canvas,
            body: Center(
              child: CircularProgressIndicator(
                color: AppPalette.duoGreen,
                strokeWidth: 3,
              ),
            ),
          );
        }

        final course = snapshot.data;
        if (course == null) {
          return Scaffold(
            backgroundColor: AppPalette.canvas,
            appBar: AppBar(
              backgroundColor: AppPalette.canvas,
              foregroundColor: AppPalette.ink,
            ),
            body: const Center(
              child: Text(
                'Fiche de cours introuvable.',
                style: AppTypography.body,
              ),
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
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _buildHeader(course, subject),
              const SizedBox(height: 18),
              _buildSummaryCard(course.summary),
              if (course.lesson.isNotEmpty) ...[
                const SizedBox(height: 18),
                _buildLessonCard(course.lesson),
              ],
              const SizedBox(height: 20),
              _buildKeyPointsSection(course.keyPoints),
              if (course.examPitfalls.isNotEmpty) ...[
                const SizedBox(height: 20),
                _buildPitfallsSection(course.examPitfalls),
              ],
              const SizedBox(height: 28),
              PressableButton(
                label: 'S\'entraîner sur ce chapitre',
                tone: PressableTone.green,
                onPressed: () => context.push(
                  '/battle?mode=solo&subject=${course.subjectId}',
                ),
              ),
              const SizedBox(height: 24),
            ],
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
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: subject.flatColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(6),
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
                borderRadius: BorderRadius.circular(6),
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
            Text(
              '${course.estimatedMinutes} min',
              style: AppTypography.body.copyWith(
                color: AppPalette.inkMute,
                fontSize: 13,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        MathFormattedText(
          text: course.title,
          textStyle: AppTypography.display.copyWith(fontSize: 22),
          fontSize: 22,
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String summary) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('SYNTHÈSE DU CHAPITRE', style: AppTypography.label),
          const SizedBox(height: 8),
          MathFormattedText(
            text: summary,
            textStyle: AppTypography.body.copyWith(
              color: AppPalette.ink,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLessonCard(String lesson) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.panelRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'CONTENU DU COURS (EXTRAIT EXIGIBLE)',
            style: AppTypography.label,
          ),
          const SizedBox(height: 10),
          MathFormattedText(
            text: lesson,
            textStyle: AppTypography.body.copyWith(
              color: AppPalette.ink,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKeyPointsSection(List<String> keyPoints) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.successSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.duoGreen, width: 1.5),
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
                  'FORMULES & DÉFINITIONS CLÉS',
                  style: AppTypography.label.copyWith(
                    color: AppPalette.duoGreenShadow,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...keyPoints.map(
            (point) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppPalette.duoGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MathFormattedText(
                      text: point,
                      textStyle: AppTypography.body.copyWith(
                        color: AppPalette.ink,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPitfallsSection(List<String> pitfalls) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppPalette.errorSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppPalette.duoRed, width: 1.5),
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
          ...pitfalls.map(
            (pitfall) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppPalette.duoRed,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MathFormattedText(
                      text: pitfall,
                      textStyle: AppTypography.body.copyWith(
                        color: AppPalette.ink,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
