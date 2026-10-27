import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'quiz_question.dart';
import 'sample_questions.dart';

/// Dépôt d'accès aux questions de quiz (Supabase + fallback local).
class QuestionsRepository {
  const QuestionsRepository([this._client]);

  final SupabaseClient? _client;

  Future<List<QuizQuestion>> fetchBattleQuestions({
    String? subject,
    int count = 5,
  }) async {
    final client = _client;
    if (client != null) {
      try {
        var query = client.from('questions').select();
        if (subject != null && subject.isNotEmpty) {
          query = query.eq('subject', subject);
        }

        final rows = await query.limit(count * 2);
        if (rows.isNotEmpty) {
          final list = rows.map((r) => QuizQuestion.fromJson(r)).toList();
          list.shuffle(Random());
          return list.take(count).toList();
        }
      } catch (_) {
        // Tolérance réseau : fallback sur la banque locale
      }
    }

    return _getLocalFallbackQuestions(subject: subject, count: count);
  }

  List<QuizQuestion> _getLocalFallbackQuestions({
    String? subject,
    required int count,
  }) {
    var pool = List.of(sampleQuizQuestions);
    if (subject != null && subject.isNotEmpty) {
      final filtered = pool.where((q) => q.subject == subject).toList();
      if (filtered.isNotEmpty) pool = filtered;
    }
    pool.shuffle(Random());
    return pool.take(count).toList();
  }
}
