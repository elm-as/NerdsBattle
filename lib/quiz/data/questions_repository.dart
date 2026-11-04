import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../subjects/data/subjects_registry.dart';
import 'official_curriculum_questions.dart';
import 'quiz_question.dart';

/// Dépôt d'accès aux questions de quiz connectées à la base Supabase `courses`.
/// S'appuie sur le programme officiel du niveau et de la matière de l'élève.
class QuestionsRepository {
  const QuestionsRepository([this._client]);

  final SupabaseClient? _client;

  Future<List<QuizQuestion>> fetchBattleQuestions({
    String? subject,
    String? levelId,
    int count = 5,
  }) async {
    final normalizedSubject =
        (subject == null || subject.isEmpty || subject == 'tous')
            ? null
            : SubjectsRegistry.normalizeId(subject);

    final client = _client;
    if (client != null) {
      try {
        var query =
            client.from('courses').select('id, subject_id, level_id, questions');
        if (normalizedSubject != null) {
          query = query.eq('subject_id', normalizedSubject);
        }
        if (levelId != null && levelId.isNotEmpty) {
          query = query.eq('level_id', levelId);
        }

        var rows = await query.limit(40);
        // Si aucune ligne pour le couple (subject_id, level_id), relâcher le filtre de niveau
        if (rows.isEmpty && normalizedSubject != null && levelId != null) {
          rows = await client
              .from('courses')
              .select('id, subject_id, level_id, questions')
              .eq('subject_id', normalizedSubject)
              .limit(40);
        }

        final collected = <QuizQuestion>[];

        for (final row in rows) {
          final subj = SubjectsRegistry.normalizeId(
            row['subject_id'] as String? ?? 'maths',
          );
          final rawQuestions = row['questions'] as List<dynamic>? ?? [];
          for (final q in rawQuestions) {
            if (q is Map<String, dynamic> && q['type'] == 'mcq') {
              collected.add(
                QuizQuestion(
                  id: (q['id'] as String?) ?? 'q_${collected.length}',
                  subject: subj,
                  prompt: (q['prompt'] as String?) ?? '',
                  options: (q['options'] as List<dynamic>?)
                          ?.map((e) => e.toString())
                          .toList() ??
                      const [],
                  correctIndex: (q['answer'] as num?)?.toInt() ?? 0,
                  explanation: (q['explanation'] as String?) ?? '',
                ),
              );
            }
          }
        }

        if (collected.isNotEmpty) {
          collected.shuffle(Random());
          return collected.take(count).toList();
        }
      } catch (_) {
        // En cas d'indisponibilité réseau, bascule sur la banque officielle embarquée
      }
    }

    return _getCurriculumFallbackQuestions(
      subject: normalizedSubject,
      count: count,
    );
  }

  List<QuizQuestion> _getCurriculumFallbackQuestions({
    String? subject,
    required int count,
  }) {
    var pool = List.of(officialCurriculumQuestions);
    if (subject != null && subject.isNotEmpty) {
      final filtered = pool.where((q) => q.subject == subject).toList();
      if (filtered.isNotEmpty) {
        pool = filtered;
      }
    }
    pool.shuffle(Random());
    return pool.take(count).toList();
  }
}
