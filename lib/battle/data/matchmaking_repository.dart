import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../quiz/data/questions_repository.dart';
import '../../quiz/data/quiz_question.dart';

/// Informations minimales du joueur connecté nécessaires au matchmaking.
class PlayerMatchSnapshot {
  const PlayerMatchSnapshot({
    required this.userId,
    required this.name,
    required this.elo,
    this.levelId,
  });

  final String? userId;
  final String name;
  final int elo;
  final String? levelId;
}

/// Résultat d'allocation ou de jonction d'une salle de duel côté serveur.
class RankedRoomSession {
  const RankedRoomSession({
    required this.roomId,
    required this.role,
    required this.questions,
    this.opponentName,
    this.opponentElo,
  });

  final String roomId;
  final String role;
  final List<QuizQuestion> questions;
  final String? opponentName;
  final int? opponentElo;

  bool get hasImmediateOpponent =>
      role == 'guest' && opponentName != null && opponentName!.isNotEmpty;
}

/// Dépôt de matchmaking et d'actions serveur de duel (RPCs Supabase).
class MatchmakingRepository {
  const MatchmakingRepository([this._client]);

  static const int defaultInitialElo = 400;

  final SupabaseClient? _client;

  String? get currentUserId => _client?.auth.currentUser?.id;

  /// Récupère l'identité, l'Elo et la classe scolaire du joueur connecté.
  Future<PlayerMatchSnapshot> fetchPlayerSnapshot() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      return const PlayerMatchSnapshot(
        userId: null,
        name: 'Élève',
        elo: defaultInitialElo,
      );
    }

    try {
      final profile = await client
          .from('profiles')
          .select('name, elo, level_id')
          .eq('id', user.id)
          .maybeSingle();
      if (profile != null) {
        return PlayerMatchSnapshot(
          userId: user.id,
          name: (profile['name'] as String?) ??
              (user.email?.split('@').first ?? 'Élève'),
          elo: (profile['elo'] as num?)?.toInt() ?? defaultInitialElo,
          levelId: profile['level_id'] as String?,
        );
      }
    } catch (error, stackTrace) {
      debugPrint('[MatchmakingRepository] Erreur lecture profil: $error');
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stackTrace),
      );
    }

    return PlayerMatchSnapshot(
      userId: user.id,
      name: user.email?.split('@').first ?? 'Élève',
      elo: defaultInitialElo,
    );
  }

  /// Alloue ou rejoint atomiquement une salle classée côté serveur (`game_rooms`).
  Future<RankedRoomSession?> createOrJoinRankedRoom({
    String? subject,
    String? levelId,
  }) async {
    final client = _client;
    if (client == null || client.auth.currentUser == null) return null;

    try {
      final raw = await client.rpc(
        'create_or_join_ranked_room',
        params: {
          'p_subject_id': subject,
          'p_level_id': levelId ?? 'terminale-d',
          'p_mode': '1v1',
        },
      );
      if (raw is! Map) return null;
      final data = Map<String, dynamic>.from(raw);
      final roomId = data['room_id']?.toString();
      if (roomId == null || roomId.isEmpty) return null;

      final rawQuestions = (data['questions'] as List<dynamic>?) ?? const [];
      final parsedQuestions = QuestionsRepository.parseCourseQuestions(
        rawQuestions,
        subject ?? 'maths',
      );

      return RankedRoomSession(
        roomId: roomId,
        role: (data['role'] as String?) ?? 'host',
        questions: parsedQuestions,
        opponentName: data['opponent_name'] as String?,
        opponentElo: (data['opponent_elo'] as num?)?.toInt(),
      );
    } catch (error) {
      debugPrint('[MatchmakingRepository] Fallback RPC matchmaking: $error');
      return null;
    }
  }

  /// Envoie la réponse d'un joueur au serveur pour validation anti-triche et anti-rejeu.
  Future<void> submitBattleAnswer({
    required String roomId,
    required int questionIndex,
    required int selectedIndex,
  }) async {
    final client = _client;
    if (client == null || client.auth.currentUser == null) return;

    try {
      await client.rpc(
        'submit_battle_answer',
        params: {
          'p_room_id': roomId,
          'p_question_index': questionIndex,
          'p_selected_index': selectedIndex,
        },
      );
    } catch (error) {
      debugPrint('[MatchmakingRepository] Validation réponse serveur indisponible: $error');
    }
  }

  /// Finalise atomiquement le duel côté serveur (calcul Elo, gains et quiz_history).
  Future<bool> finishBattleMatch(String roomId) async {
    final client = _client;
    if (client == null || client.auth.currentUser == null) return false;

    try {
      await client.rpc('finish_battle_match', params: {'p_room_id': roomId});
      return true;
    } catch (error) {
      debugPrint('[MatchmakingRepository] Fallback finalisation match: $error');
      return false;
    }
  }

  /// Déclare l'abandon ou annule la salle en attente côté serveur.
  Future<void> forfeitBattleMatch(String roomId) async {
    final client = _client;
    if (client == null || client.auth.currentUser == null) return;

    try {
      await client.rpc('forfeit_battle_match', params: {'p_room_id': roomId});
    } catch (error) {
      debugPrint('[MatchmakingRepository] Erreur forfait/annulation salle: $error');
    }
  }
}
