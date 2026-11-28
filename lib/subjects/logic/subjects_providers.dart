import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/course_summary.dart';
import '../data/syllabus_repository.dart';

final syllabusRepositoryProvider = Provider<SyllabusRepository>((ref) {
  try {
    return SyllabusRepository(Supabase.instance.client);
  } catch (_) {
    return const SyllabusRepository();
  }
});

typedef SubjectCoursesQuery = ({String subjectId, String levelId});

final subjectCoursesProvider = FutureProvider.autoDispose
    .family<List<CourseSummary>, SubjectCoursesQuery>((ref, query) async {
  final repository = ref.watch(syllabusRepositoryProvider);
  return repository.fetchCoursesForSubject(
    query.subjectId,
    levelId: query.levelId,
  );
});

final courseDetailProvider = FutureProvider.autoDispose
    .family<CourseSummary?, String>((ref, slug) async {
  final repository = ref.watch(syllabusRepositoryProvider);
  return repository.findCourseBySlug(slug);
});
