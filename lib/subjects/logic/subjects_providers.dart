import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/course_summary.dart';
import '../data/subject_model.dart';
import '../data/subjects_registry.dart';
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

/// Matière active partagée par l'Accueil et l'onglet Cours :
/// la choisir à un endroit la retrouve partout ailleurs.
final selectedSubjectProvider =
    NotifierProvider<SelectedSubjectNotifier, String>(SelectedSubjectNotifier.new);

class SelectedSubjectNotifier extends Notifier<String> {
  @override
  String build() => 'maths';

  void select(String subjectId) {
    final normalized = SubjectsRegistry.normalizeId(subjectId);
    if (normalized == state) return;
    state = normalized;
  }
}

/// Résout la matière réellement affichable pour un niveau : la matière choisie
/// si elle est au programme, sinon la première matière disponible.
Subject resolveActiveSubject(String selectedId, String levelId) {
  final available = SubjectsRegistry.getSubjectsForLevel(levelId);
  final normalized = SubjectsRegistry.normalizeId(selectedId);
  for (final subject in available) {
    if (subject.id == normalized) return subject;
  }
  return available.isNotEmpty ? available.first : SubjectsRegistry.findById('maths');
}
