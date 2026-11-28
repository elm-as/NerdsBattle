import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'friend_model.dart';

/// Résultat typé d'une action sur une demande d'amitié.
class FriendRequestResult {
  const FriendRequestResult(this.success, this.message);

  final bool success;
  final String message;
}

/// Dépôt gérant les relations d'amitié, demandes reçues et défis directs.
class FriendshipsRepository {
  const FriendshipsRepository(this._client);

  final SupabaseClient? _client;

  /// Récupère la liste des amis acceptés dans les deux sens de la relation.
  Future<List<FriendModel>> fetchFriends(String userId) async {
    final client = _client;
    if (client == null || userId.isEmpty) return const [];

    try {
      final rows = await client
          .from('friendships')
          .select(
            'id, status, user_id, friend_id, '
            'user_profile:user_id(id, name, elo, player_tag, school_name, level_id), '
            'friend_profile:friend_id(id, name, elo, player_tag, school_name, level_id)',
          )
          .or('user_id.eq.$userId,friend_id.eq.$userId')
          .eq('status', 'accepted');

      final seenIds = <String>{};
      final friends = <FriendModel>[];

      for (final row in rows) {
        final isSender = row['user_id'] == userId;
        final rawProfile = isSender ? row['friend_profile'] : row['user_profile'];
        if (rawProfile is! Map<String, dynamic>) continue;
        final friendId = rawProfile['id'] as String?;
        if (friendId == null || friendId == userId || !seenIds.add(friendId)) {
          continue;
        }
        friends.add(
          FriendModel.fromJson({
            ...rawProfile,
            'status': 'accepted',
            'friendship_id': row['id'],
          }),
        );
      }
      return friends;
    } catch (error) {
      debugPrint('[FriendshipsRepository.fetchFriends] $error');
      return const [];
    }
  }

  /// Récupère les demandes d'amitié reçues en attente de validation.
  Future<List<FriendModel>> fetchPendingRequests(String userId) async {
    final client = _client;
    if (client == null || userId.isEmpty) return const [];

    try {
      final rows = await client
          .from('friendships')
          .select(
            'id, status, user_id, '
            'sender:user_id(id, name, elo, player_tag, school_name, level_id)',
          )
          .eq('friend_id', userId)
          .eq('status', 'pending');

      final requests = <FriendModel>[];
      for (final row in rows) {
        final sender = row['sender'];
        if (sender is! Map<String, dynamic>) continue;
        requests.add(
          FriendModel.fromJson({
            ...sender,
            'status': 'pending',
            'friendship_id': row['id'],
          }),
        );
      }
      return requests;
    } catch (error) {
      debugPrint('[FriendshipsRepository.fetchPendingRequests] $error');
      return const [];
    }
  }

  /// Recherche un joueur par son Tag unique (#NERD-XXXX) ou son pseudo.
  Future<FriendModel?> searchPlayerByTag(
    String query, {
    String? excludeUserId,
  }) async {
    final client = _client;
    if (client == null) return null;

    final cleanQuery = query.replaceAll('#', '').trim();
    if (cleanQuery.length < 2) return null;

    try {
      var req = client
          .from('profiles')
          .select('id, name, elo, player_tag, school_name, level_id');
      if (excludeUserId != null && excludeUserId.isNotEmpty) {
        req = req.neq('id', excludeUserId);
      }
      final row = await req
          .or('player_tag.ilike.%$cleanQuery%,name.ilike.%$cleanQuery%')
          .limit(1)
          .maybeSingle();

      return row != null ? FriendModel.fromJson(row) : null;
    } catch (error) {
      debugPrint('[FriendshipsRepository.findUserByFriendCode] $error');
      return null;
    }
  }

  /// Envoie une demande d'amitié en statut `pending` (ou accepte automatiquement si réciproque).
  Future<FriendRequestResult> sendFriendRequest({
    required String currentUserId,
    required String friendUserId,
  }) async {
    final client = _client;
    if (client == null || currentUserId.isEmpty || currentUserId == friendUserId) {
      return const FriendRequestResult(false, 'Action impossible pour ce joueur.');
    }

    try {
      final existing = await client
          .from('friendships')
          .select('id, status, user_id')
          .or(
            'and(user_id.eq.$currentUserId,friend_id.eq.$friendUserId),'
            'and(user_id.eq.$friendUserId,friend_id.eq.$currentUserId)',
          )
          .maybeSingle();

      if (existing != null) {
        final status = existing['status'] as String?;
        if (status == 'accepted') {
          return const FriendRequestResult(false, 'Vous êtes déjà amis !');
        }
        if (status == 'pending') {
          if (existing['user_id'] == friendUserId) {
            final accepted = await acceptFriendRequest(existing['id'].toString());
            return FriendRequestResult(
              accepted,
              accepted
                  ? 'Demande réciproque acceptée !'
                  : 'Impossible d\'accepter la demande.',
            );
          }
          return const FriendRequestResult(false, 'Demande déjà envoyée en attente.');
        }
      }

      await client.from('friendships').insert({
        'user_id': currentUserId,
        'friend_id': friendUserId,
        'status': 'pending',
      });
      return const FriendRequestResult(true, 'Demande d\'ami envoyée !');
    } catch (error) {
      debugPrint('[FriendshipsRepository.sendFriendRequest] $error');
      return const FriendRequestResult(
        false,
        'Impossible d\'envoyer la demande pour le moment.',
      );
    }
  }

  /// Accepte une demande d'amitié reçue.
  Future<bool> acceptFriendRequest(String friendshipId) async {
    final client = _client;
    if (client == null || friendshipId.isEmpty) return false;
    try {
      await client
          .from('friendships')
          .update({'status': 'accepted'})
          .eq('id', friendshipId);
      return true;
    } catch (error) {
      debugPrint('[FriendshipsRepository.acceptFriendRequest] $error');
      return false;
    }
  }

  /// Refuse une demande ou supprime une relation d'amitié existante.
  Future<bool> removeOrDeclineFriendship(String friendshipId) async {
    final client = _client;
    if (client == null || friendshipId.isEmpty) return false;
    try {
      await client.from('friendships').delete().eq('id', friendshipId);
      return true;
    } catch (error) {
      debugPrint('[FriendshipsRepository.removeOrDeclineFriendship] $error');
      return false;
    }
  }
}
