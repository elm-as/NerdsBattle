import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../data/subjects_registry.dart';
import '../data/syllabus_repository.dart';

/// Écran des fiches de cours style Guidebook Duolingo.
class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  static const _repository = SyllabusRepository();
  String _selectedSubjectId = 'maths';

  @override
  Widget build(BuildContext context) {
    final courses = _repository.fetchCoursesForSubject(_selectedSubjectId);

    return Scaffold(
      backgroundColor: AppPalette.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(),
            _buildSubjectChips(),
            const SizedBox(height: 10),
            Expanded(child: _buildCourseList(courses)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'GUIDES & FICHES DU BAC',
                style: AppTypography.label.copyWith(color: AppPalette.duoYellow, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text('Programme officiel', style: AppTypography.display),
        ],
      ),
    );
  }

  Widget _buildSubjectChips() {
    return SizedBox(
      height: 46,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: SubjectsRegistry.all.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final subject = SubjectsRegistry.all[index];
          final isSelected = subject.id == _selectedSubjectId;

          return GestureDetector(
            onTap: () => setState(() => _selectedSubjectId = subject.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? subject.flatColor : AppPalette.panelRaised,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isSelected ? subject.flatColor : AppPalette.border,
                  width: 1.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isSelected ? AppPalette.borderShadow : AppPalette.borderShadow,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Icon(
                    subject.icon,
                    size: 16,
                    color: isSelected ? AppPalette.canvas : subject.flatColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    subject.shortName,
                    style: AppTypography.label.copyWith(
                      color: isSelected ? AppPalette.canvas : AppPalette.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCourseList(List<dynamic> courses) {
    if (courses.isEmpty) {
      return Center(
        child: Text(
          'Fiches en cours de rédaction.',
          style: AppTypography.body.copyWith(color: AppPalette.inkMute),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: courses.length,
      itemBuilder: (context, index) {
        final course = courses[index];
        final subject = SubjectsRegistry.findById(course.subjectId as String);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppPalette.panelRaised,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppPalette.border, width: 2),
            boxShadow: const [
              BoxShadow(
                color: AppPalette.borderShadow,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: subject.flatColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: subject.flatColor, width: 1.5),
              ),
              child: Icon(subject.icon, color: subject.flatColor, size: 22),
            ),
            title: Text(course.title as String, style: AppTypography.title.copyWith(fontSize: 16, fontWeight: FontWeight.w800)),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  const Icon(Icons.access_time_rounded, size: 13, color: AppPalette.inkMute),
                  const SizedBox(width: 4),
                  Text(
                    '${course.estimatedMinutes} min • Fiche essentielle',
                    style: AppTypography.body.copyWith(color: AppPalette.inkMute, fontSize: 12),
                  ),
                ],
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded, color: AppPalette.inkSoft),
            onTap: () => context.push('/courses/${course.slug}'),
          ),
        );
      },
    );
  }
}
