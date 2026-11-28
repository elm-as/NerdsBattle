import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Données pré-calculées par la couche métier pour journaliser un match ou quiz.
class BattleOutcomeRecord {
  const BattleOutcomeRecord({
    required this.userId,
    required this.courseId,
    required this.subjectId,
    required this.mode,
    required this.isPvp,
    required this.isRanked,
    required this.isVictory,
    required this.isDefeat,
    required this.playerScore,
    required this.totalQuestions,
    required this.eloDelta,
    required this.newElo,
    required this.eloRank,
    required this.eloDivision,
    required this.earnedXp,
  });

  final String userId;
  final String courseId;
  final String subjectId;
  final String mode;
  final bool isPvp;
  final bool isRanked;
  final bool isVictory;
  final bool isDefeat;
  final int playerScore;
  final int totalQuestions;
  final int eloDelta;
  final int newElo;
  final String eloRank;
  final String eloDivision;
  final int earnedXp;
}

/// Dépôt de persistance des résultats de combat et d'entraînement dans Supabase.
/// Respecte strictement la séparation Data : aucune dépendance vers la couche Logic.
class BattleHistoryRepository {
  const BattleHistoryRepository(this._client);

  static const int minEloFloor = 200;

  final SupabaseClient? _client;

  /// Enregistre le bilan d'un entraînement Solo via la RPC sécurisée puis fallback tolérant.
  Future<void> recordSoloOutcome(BattleOutcomeRecord record) async {
    final client = _client;
    if (client == null) return;

    try {
      await client.rpc(
        'submit_solo_quiz_result',
        params: {
          'p_course_id': record.courseId,
          'p_subject_id': record.subjectId,
          'p_correct': record.playerScore,
          'p_total': record.totalQuestions,
        },
      );
      return;
    } catch (error) {
      debugPrint('[BattleHistoryRepository] Fallback solo RPC: $error');
    }

    await recordBattleOutcome(record);
  }

  /// Persiste les statistiques pré-calculées d'une partie dans `profiles`, `quiz_history` et `subject_xp`.
  Future<void> recordBattleOutcome(BattleOutcomeRecord record) async {
    final client = _client;
    if (client == null) return;

    try {
      final profile = await client
          .from('profiles')
          .select('elo, wins, losses, win_streak, total_xp, level_id')
          .eq('id', record.userId)
          .maybeSingle();

      final currentElo = (profile?['elo'] as num?)?.toInt() ?? 400;
      final currentWins = (profile?['wins'] as num?)?.toInt() ?? 0;
      final currentLosses = (profile?['losses'] as num?)?.toInt() ?? 0;
      final currentWinStreak = (profile?['win_streak'] as num?)?.toInt() ?? 0;
      final currentXp = (profile?['total_xp'] as num?)?.toInt() ?? 0;
      final levelId = (profile?['level_id'] as String?) ?? 'terminale-d';

      final safeNewElo = record.isRanked
          ? max(minEloFloor, currentElo + record.eloDelta)
          : currentElo;

      await client.from('profiles').update({
        if (record.isRanked) 'elo': safeNewElo,
        if (record.isRanked) 'elo_rank': record.eloRank,
        if (record.isRanked)
          'elo_division': record.eloDivision.isEmpty ? 'I' : record.eloDivision,
        if (record.isPvp) 'wins': currentWins + (record.isVictory ? 1 : 0),
        if (record.isPvp) 'losses': currentLosses + (record.isDefeat ? 1 : 0),
        if (record.isPvp)
          'win_streak': record.isVictory ? currentWinStreak + 1 : 0,
        'total_xp': currentXp + record.earnedXp,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', record.userId);

      final accuracy = record.totalQuestions <= 0
          ? 0.0
          : (record.playerScore / record.totalQuestions).clamp(0.0, 1.0);

      await client.from('quiz_history').insert({
        'user_id': record.userId,
        'course_id': record.courseId,
        'subject_id': record.subjectId,
        'level_id': levelId,
        'mode': record.mode,
        'ranked': record.isRanked,
        'score': record.playerScore,
        'accuracy': accuracy,
        'correct': record.playerScore,
        'total': record.totalQuestions,
        'elo_change': record.isRanked ? record.eloDelta : 0,
        'new_elo': safeNewElo,
      });

      await _upsertSubjectXp(
        client,
        record.userId,
        record.subjectId,
        record.earnedXp,
      );
    } catch (error) {
      debugPrint('[BattleHistoryRepository] Échec enregistrement bilan: $error');
    }
  }

  Future<void> _upsertSubjectXp(
    SupabaseClient client,
    String userId,
    String subject,
    int earnedXp,
  ) async {
    try {
      final existing = await client
          .from('subject_xp')
          .select('id, xp')
          .eq('user_id', userId)
          .eq('subject_id', subject)
          .maybeSingle();

      if (existing != null) {
        final currentXp = (existing['xp'] as num?)?.toInt() ?? 0;
        await client.from('subject_xp').update({
          'xp': currentXp + earnedXp,
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', existing['id']);
      } else {
        await client.from('subject_xp').insert({
          'user_id': userId,
          'subject_id': subject,
          'xp': earnedXp,
        });
      }
    } catch (error) {
      debugPrint('[BattleHistoryRepository] Erreur mise à jour subject_xp: $error');
    }
  }
}
