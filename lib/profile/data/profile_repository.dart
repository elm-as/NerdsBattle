import 'package:supabase_flutter/supabase_flutter.dart';

import 'player_profile.dart';

class ProfileRepository {
  const ProfileRepository(this._client);

  final SupabaseClient _client;

  /// Retourne `null` si le profil n'a pas encore été créé par le trigger serveur.
  Future<PlayerProfile?> fetchPlayerProfile(String userId) async {
    final row = await _client
        .from('profiles')
        .select('id, name, elo, level_id')
        .eq('id', userId)
        .maybeSingle();
    return row == null ? null : PlayerProfile.fromJson(row);
  }

  Future<void> updateProfile({
    required String userId,
    required String name,
    required String levelId,
  }) async {
    await _client.from('profiles').update({
      'name': name,
      'level_id': levelId,
    }).eq('id', userId);
  }
}
