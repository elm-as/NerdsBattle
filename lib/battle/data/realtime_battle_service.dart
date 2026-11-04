import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Événement reçu depuis le canal Realtime d'un duel.
sealed class RealtimeBattleEvent {
  const RealtimeBattleEvent();
}

class OpponentJoinedEvent extends RealtimeBattleEvent {
  const OpponentJoinedEvent({
    required this.opponentId,
    required this.opponentName,
    required this.opponentElo,
  });

  final String opponentId;
  final String opponentName;
  final int opponentElo;
}

class OpponentAnsweredEvent extends RealtimeBattleEvent {
  const OpponentAnsweredEvent({
    required this.questionIndex,
    required this.answerIndex,
  });

  final int questionIndex;
  final int answerIndex;
}

/// Service de communication en direct (WebSockets via Supabase Realtime Broadcast).
/// Inclut un accusé de réception (`player_ack`) pour synchroniser hôte et invité.
class RealtimeBattleService {
  RealtimeBattleService(this._client);

  final SupabaseClient? _client;
  RealtimeChannel? _channel;
  StreamController<RealtimeBattleEvent>? _controller;

  Stream<RealtimeBattleEvent> get events {
    _controller ??= StreamController<RealtimeBattleEvent>.broadcast();
    return _controller!.stream;
  }

  Future<bool> joinChannel({
    required String channelId,
    required String playerName,
    required int playerElo,
  }) async {
    final client = _client;
    if (client == null) return false;

    try {
      await leaveChannel();
      final channel = client.channel('battle:$channelId');
      _channel = channel;
      final selfId = client.auth.currentUser?.id ??
          'guest_${DateTime.now().millisecondsSinceEpoch}';

      channel.onBroadcast(
        event: 'player_joined',
        callback: (payload) {
          final senderId = payload['user_id'] as String?;
          if (senderId != null && senderId != selfId) {
            _controller?.add(
              OpponentJoinedEvent(
                opponentId: senderId,
                opponentName: (payload['name'] as String?) ?? 'Adversaire',
                opponentElo: (payload['elo'] as num?)?.toInt() ?? 1000,
              ),
            );
            // Répondre immédiatement à l'invité pour que les deux joueurs démarrent
            channel.sendBroadcastMessage(
              event: 'player_ack',
              payload: {
                'user_id': selfId,
                'name': playerName,
                'elo': playerElo,
              },
            );
          }
        },
      );

      channel.onBroadcast(
        event: 'player_ack',
        callback: (payload) {
          final senderId = payload['user_id'] as String?;
          if (senderId != null && senderId != selfId) {
            _controller?.add(
              OpponentJoinedEvent(
                opponentId: senderId,
                opponentName: (payload['name'] as String?) ?? 'Adversaire',
                opponentElo: (payload['elo'] as num?)?.toInt() ?? 1000,
              ),
            );
          }
        },
      );

      channel.onBroadcast(
        event: 'player_answer',
        callback: (payload) {
          final senderId = payload['user_id'] as String?;
          if (senderId != null && senderId != selfId) {
            _controller?.add(
              OpponentAnsweredEvent(
                questionIndex: (payload['question_index'] as num?)?.toInt() ?? 0,
                answerIndex: (payload['answer_index'] as num?)?.toInt() ?? -1,
              ),
            );
          }
        },
      );

      channel.subscribe();

      // Annonce de présence auprès des pairs connectés
      await channel.sendBroadcastMessage(
        event: 'player_joined',
        payload: {
          'user_id': selfId,
          'name': playerName,
          'elo': playerElo,
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> sendAnswer({
    required int questionIndex,
    required int answerIndex,
  }) async {
    final channel = _channel;
    final client = _client;
    if (channel == null || client == null) return;

    try {
      await channel.sendBroadcastMessage(
        event: 'player_answer',
        payload: {
          'user_id': client.auth.currentUser?.id,
          'question_index': questionIndex,
          'answer_index': answerIndex,
        },
      );
    } catch (_) {
      // Tolérance réseau
    }
  }

  Future<void> leaveChannel() async {
    final client = _client;
    final channel = _channel;
    if (client != null && channel != null) {
      try {
        await client.removeChannel(channel);
      } catch (_) {
        // Nettoyage silencieux
      }
    }
    _channel = null;
  }

  void dispose() {
    leaveChannel();
    _controller?.close();
    _controller = null;
  }
}
