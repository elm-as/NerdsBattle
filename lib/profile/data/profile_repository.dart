import 'package:supabase_flutter/supabase_flutter.dart';

import 'player_profile.dart';

/// Dépôt d'accès aux profils utilisateurs Supabase.
class ProfileRepository {
  const ProfileRepository(this._client);

  final SupabaseClient _client;

  /// Retourne `null` si le profil n'a pas encore été créé.
  Future<PlayerProfile?> fetchPlayerProfile(String userId) async {
    try {
      final row = await _client
          .from('profiles')
          .select('*')
          .eq('id', userId)
          .maybeSingle();
      return row == null ? null : PlayerProfile.fromJson(row);
    } catch (_) {
      return null;
    }
  }

  /// Complète l'onboarding obligatoire à la création de compte via `upsert`
  /// afin de garantir la création du profil même si aucune ligne initiale n'existait.
  Future<void> completeOnboarding({
    required String userId,
    required String levelId,
    required List<String> subjects,
    String? name,
    String? schoolName,
    String? playerTag,
  }) async {
    final payload = <String, dynamic>{
      'id': userId,
      'level_id': levelId,
      'subjects': subjects,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (name != null && name.trim().isNotEmpty) {
      payload['name'] = name.trim();
    }
    if (schoolName != null && schoolName.trim().isNotEmpty) {
      payload['school_name'] = schoolName.trim();
    }
    if (playerTag != null && playerTag.trim().isNotEmpty) {
      payload['player_tag'] = playerTag.trim();
    }

    await _client.from('profiles').upsert(payload, onConflict: 'id');
  }

  Future<void> updateProfile({
    required String userId,
    required String name,
    required String levelId,
  }) async {
    await _client.from('profiles').upsert(
      {
        'id': userId,
        'name': name.trim(),
        'level_id': levelId,
        'updated_at': DateTime.now().toIso8601String(),
      },
      onConflict: 'id',
    );
  }
}
