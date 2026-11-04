import 'package:supabase_flutter/supabase_flutter.dart';
import 'friend_model.dart';

/// Dépôt gérant les relations d'amitié et les invitations d'amis.
class FriendshipsRepository {
  const FriendshipsRepository(this._client);

  final SupabaseClient? _client;

  /// Récupère la liste des amis acceptés d'un utilisateur.
  Future<List<FriendModel>> fetchFriends(String userId) async {
    final client = _client;
    if (client == null) return const [];

    try {
      final rows = await client
          .from('friendships')
          .select('friend_id, status, profiles:friend_id(id, name, elo, player_tag, school_name, level_id)')
          .eq('user_id', userId)
          .eq('status', 'accepted');

      return rows.map<FriendModel>((row) {
        final profile = row['profiles'] as Map<String, dynamic>? ?? {};
        return FriendModel.fromJson({
          ...profile,
          'status': row['status'],
        });
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Recherche un joueur par son Tag unique (#NERD-XXXX) ou son pseudo.
  Future<FriendModel?> searchPlayerByTag(String query) async {
    final client = _client;
    if (client == null) return null;

    final cleanQuery = query.replaceAll('#', '').trim().toUpperCase();
    try {
      final row = await client
          .from('profiles')
          .select('id, name, elo, player_tag, school_name, level_id')
          .or('player_tag.ilike.%$cleanQuery%,name.ilike.%$cleanQuery%')
          .limit(1)
          .maybeSingle();

      return row != null ? FriendModel.fromJson(row) : null;
    } catch (_) {
      return null;
    }
  }

  /// Envoie une demande d'amitié.
  Future<bool> sendFriendRequest({
    required String currentUserId,
    required String friendUserId,
  }) async {
    final client = _client;
    if (client == null || currentUserId == friendUserId) return false;

    try {
      await client.from('friendships').upsert({
        'user_id': currentUserId,
        'friend_id': friendUserId,
        'status': 'accepted', // Auto-acceptation pour l'expérience directe
      });
      // Relation bidirectionnelle
      await client.from('friendships').upsert({
        'user_id': friendUserId,
        'friend_id': currentUserId,
        'status': 'accepted',
      });
      return true;
    } catch (_) {
      return false;
    }
  }
}
