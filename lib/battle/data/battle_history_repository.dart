import 'dart:math';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../logic/battle_state.dart';
import '../logic/elo_calculator.dart';

/// Dépôt de persistance des résultats de combat dans les tables Supabase :
/// `profiles`, `quiz_history` et `subject_xp`.
class BattleHistoryRepository {
  const BattleHistoryRepository(this._client);

  final SupabaseClient? _client;

  Future<void> recordBattleOutcome({
    required String userId,
    required BattleState state,
  }) async {
    final client = _client;
    if (client == null) return;

    try {
      final profile = await client
          .from('profiles')
          .select('elo, wins, losses, win_streak, total_xp, level_id')
          .eq('id', userId)
          .maybeSingle();

      final currentElo =
          (profile?['elo'] as num?)?.toInt() ?? EloCalculator.initialElo;
      final currentWins = (profile?['wins'] as num?)?.toInt() ?? 0;
      final currentLosses = (profile?['losses'] as num?)?.toInt() ?? 0;
      final currentWinStreak = (profile?['win_streak'] as num?)?.toInt() ?? 0;
      final currentXp = (profile?['total_xp'] as num?)?.toInt() ?? 0;
      final levelId = (profile?['level_id'] as String?) ?? 'terminale-d';

      final isVictory = state.outcome == BattleOutcome.victory;
      final isDefeat = state.outcome == BattleOutcome.defeat;
      final isRanked = state.mode == BattleMode.ranked;
      final earnedXp = state.xpGained > 0 ? state.xpGained : (isVictory ? 50 : 20);

      final newElo = isRanked
          ? max(EloCalculator.minElo, currentElo + state.eloDelta)
          : currentElo;
      final tier = EloCalculator.resolveTier(newElo);
      final eloRank = tier.name.toLowerCase();
      final eloDivision = EloCalculator.resolveDivision(newElo);

      // 1. Mise à jour du profil joueur
      await client.from('profiles').update({
        if (isRanked) 'elo': newElo,
        if (isRanked) 'elo_rank': eloRank,
        if (isRanked) 'elo_division': eloDivision.isEmpty ? 'I' : eloDivision,
        'wins': currentWins + (isVictory ? 1 : 0),
        'losses': currentLosses + (isDefeat ? 1 : 0),
        'win_streak': isVictory ? currentWinStreak + 1 : 0,
        'total_xp': currentXp + earnedXp,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', userId);

      // 2. Historisation dans quiz_history
      final subject =
          state.questions.isNotEmpty ? state.questions.first.subject : 'maths';
      final courseId =
          state.questions.isNotEmpty ? state.questions.first.id : 'arena_duel';
      final accuracy = state.questions.isEmpty
          ? 0.0
          : (state.playerScore / state.questions.length).clamp(0.0, 1.0);

      await client.from('quiz_history').insert({
        'user_id': userId,
        'course_id': courseId,
        'subject_id': subject,
        'level_id': levelId,
        'mode': state.mode == BattleMode.solo ? 'solo' : '1v1',
        'ranked': isRanked,
        'score': state.playerScore,
        'accuracy': accuracy,
        'correct': state.playerScore,
        'total': state.questions.length,
        'elo_change': isRanked ? state.eloDelta : 0,
        'new_elo': newElo,
      });

      // 3. Mise à jour de l'expérience par matière
      await _upsertSubjectXp(client, userId, subject, earnedXp);
    } catch (_) {
      // Tolérance réseau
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
    } catch (_) {
      // Tolérance réseau
    }
  }
}
