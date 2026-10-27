import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/pressable_button.dart';
import '../data/subjects_registry.dart';
import '../data/syllabus_repository.dart';

class CourseDetailScreen extends StatelessWidget {
  const CourseDetailScreen({super.key, required this.slug});

  final String slug;
  static const _repository = SyllabusRepository();

  @override
  Widget build(BuildContext context) {
    final course = _repository.findCourseBySlug(slug);

    if (course == null) {
      return Scaffold(
        backgroundColor: AppPalette.canvas,
        appBar: AppBar(backgroundColor: AppPalette.canvas),
        body: const Center(
          child: Text('Cours introuvable', style: AppTypography.body),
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
          const SizedBox(height: 20),
          _buildSummaryCard(course.summary),
          const SizedBox(height: 24),
          _buildKeyPointsSection(course.keyPoints),
          const SizedBox(height: 32),
          PressableButton(
            label: 'S\'entraîner sur ce cours',
            onPressed: () => context.push('/battle'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildHeader(dynamic course, dynamic subject) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: subject.flatColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: subject.flatColor),
              ),
              child: Text(
                subject.shortName.toUpperCase(),
                style: AppTypography.label.copyWith(color: subject.flatColor),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${course.estimatedMinutes} min',
              style: AppTypography.body.copyWith(color: AppPalette.inkMute),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(course.title, style: AppTypography.display.copyWith(fontSize: 26)),
      ],
    );
  }

  Widget _buildSummaryCard(String summary) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppPalette.panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('RÉSUMÉ DU COURS', style: AppTypography.label),
          const SizedBox(height: 10),
          Text(summary, style: AppTypography.body.copyWith(color: AppPalette.ink)),
        ],
      ),
    );
  }

  Widget _buildKeyPointsSection(List<String> keyPoints) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('POINTS CLÉS À RETENIR', style: AppTypography.label),
        const SizedBox(height: 12),
        ...keyPoints.map(
          (point) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppPalette.move,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(point, style: AppTypography.body)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
