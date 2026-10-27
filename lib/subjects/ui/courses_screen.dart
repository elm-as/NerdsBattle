import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../design_system/app_palette.dart';
import '../../design_system/app_typography.dart';
import '../../design_system/widgets/board_pattern.dart';
import '../data/subjects_registry.dart';
import '../data/syllabus_repository.dart';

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
        child: Stack(
          children: [
            const Positioned.fill(child: BoardPattern(color: Color(0x06F0D9B5))),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(),
                _buildSubjectChips(),
                Expanded(child: _buildCourseList(courses)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('COURS & FICHES', style: AppTypography.label),
          SizedBox(height: 6),
          Text('Programme officiel', style: AppTypography.display),
        ],
      ),
    );
  }

  Widget _buildSubjectChips() {
    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: SubjectsRegistry.all.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final subject = SubjectsRegistry.all[index];
          final isSelected = subject.id == _selectedSubjectId;

          return ChoiceChip(
            label: Text(subject.shortName),
            selected: isSelected,
            onSelected: (_) => setState(() => _selectedSubjectId = subject.id),
            selectedColor: subject.flatColor,
            backgroundColor: AppPalette.panel,
            labelStyle: AppTypography.label.copyWith(
              color: isSelected ? AppPalette.night : AppPalette.ink,
              fontWeight: FontWeight.w700,
            ),
            side: BorderSide(
              color: isSelected ? subject.flatColor : AppPalette.border,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
        final subject = SubjectsRegistry.findById(course.subjectId);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppPalette.panel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppPalette.border),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: subject.flatColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(subject.icon, color: subject.flatColor),
            ),
            title: Text(course.title, style: AppTypography.title),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${course.estimatedMinutes} min de lecture',
                style: AppTypography.body.copyWith(color: AppPalette.inkMute, fontSize: 13),
              ),
            ),
            trailing: const Icon(Icons.chevron_right_rounded, color: AppPalette.inkMute),
            onTap: () => context.push('/courses/${course.slug}'),
          ),
        );
      },
    );
  }
}
