import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../subjects/data/subjects_registry.dart';
import '../../subjects/data/syllabus_repository.dart';
import 'official_curriculum_questions.dart';
import 'quiz_question.dart';

/// Dépôt d'accès aux questions de quiz connectées à la base Supabase `courses`.
/// S'appuie sur le programme officiel du niveau et du chapitre de l'élève.
class QuestionsRepository {
  const QuestionsRepository([this._client]);

  final SupabaseClient? _client;

  /// Parse une liste brute JSON `questions` (QCM et Vrai/Faux) en [QuizQuestion].
  static List<QuizQuestion> parseCourseQuestions(
    List<dynamic> rawQuestions,
    String subject, {
    int offset = 0,
  }) {
    final collected = <QuizQuestion>[];
    for (final q in rawQuestions) {
      if (q is! Map<String, dynamic>) continue;
      final type = (q['type'] as String? ?? 'mcq').toLowerCase();
      final prompt = (q['prompt'] as String?)?.trim() ?? '';
      if (prompt.isEmpty) continue;

      if (type == 'mcq') {
        final options = (q['options'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [];
        if (options.length < 2) continue;
        final correctIdx = ((q['answer'] as num?)?.toInt() ?? 0)
            .clamp(0, options.length - 1);
        collected.add(
          QuizQuestion(
            id: (q['id'] as String?) ?? 'q_${offset + collected.length}',
            subject: subject,
            prompt: prompt,
            options: options,
            correctIndex: correctIdx,
            explanation: (q['explanation'] as String?) ?? '',
          ),
        );
      } else if (type == 'truefalse') {
        final rawAnswer = q['answer'];
        final isTrue = rawAnswer == true || rawAnswer == 0 || rawAnswer == 'true';
        collected.add(
          QuizQuestion(
            id: (q['id'] as String?) ?? 'q_${offset + collected.length}',
            subject: subject,
            prompt: prompt,
            options: const ['Vrai', 'Faux'],
            correctIndex: isTrue ? 0 : 1,
            explanation: (q['explanation'] as String?) ?? '',
          ),
        );
      }
    }
    return collected;
  }

  Future<List<QuizQuestion>> fetchBattleQuestions({
    String? subject,
    String? levelId,
    String? courseSlug,
    int count = 5,
  }) async {
    final normalizedSubject =
        (subject == null || subject.isEmpty || subject == 'tous')
            ? null
            : SubjectsRegistry.normalizeId(subject);
    final baseLevel = SyllabusRepository.resolveBaseLevel(levelId);

    final client = _client;
    if (client != null) {
      try {
        // 1. Mode Quiz d'assimilation de chapitre ciblé
        if (courseSlug != null && courseSlug.trim().isNotEmpty) {
          final slug = courseSlug.trim();
          final courseRow = await client
              .from('courses')
              .select('id, subject_id, level_id, questions')
              .or('slug.eq.$slug,id.eq.$slug')
              .limit(1)
              .maybeSingle();

          if (courseRow != null) {
            final subj = SubjectsRegistry.normalizeId(
              courseRow['subject_id'] as String? ?? normalizedSubject ?? 'maths',
            );
            final chapterQuestions = parseCourseQuestions(
              courseRow['questions'] as List<dynamic>? ?? const [],
              subj,
            );
            if (chapterQuestions.isNotEmpty) {
              chapterQuestions.shuffle(Random());
              return chapterQuestions.take(count).toList();
            }
          }
        }

        // 2. Mode Arène / Entraînement par matière & niveau normalisé (ex: 'terminale-c' -> 'terminale')
        var query =
            client.from('courses').select('id, subject_id, level_id, questions');
        if (normalizedSubject != null) {
          query = query.eq('subject_id', normalizedSubject);
        }
        if (baseLevel != null) {
          query = query.eq('level_id', baseLevel);
        }

        var rows = await query.limit(40);
        if (rows.isEmpty && normalizedSubject != null && baseLevel != null) {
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
          collected.addAll(
            parseCourseQuestions(
              row['questions'] as List<dynamic>? ?? const [],
              subj,
              offset: collected.length,
            ),
          );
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
