import 'package:supabase_flutter/supabase_flutter.dart';

/// Dépôt d'accès à l'état de monétisation et au statut Premium de l'élève.
class MonetizationRepository {
  MonetizationRepository([this._client]);

  final SupabaseClient? _client;
  static bool _cachedIsPremium = false;

  Future<bool> fetchIsPremium() async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client != null && user != null) {
      try {
        final row = await client
            .from('profiles')
            .select('is_premium')
            .eq('id', user.id)
            .maybeSingle();

        if (row != null && row['is_premium'] != null) {
          _cachedIsPremium = (row['is_premium'] as bool?) ?? false;
          return _cachedIsPremium;
        }
      } catch (_) {
        // Tolérance réseau
      }
    }
    return _cachedIsPremium;
  }

  Future<void> saveIsPremium(bool isPremium) async {
    _cachedIsPremium = isPremium;

    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) return;

    try {
      await client.from('profiles').update({
        'is_premium': isPremium,
      }).eq('id', user.id);
    } catch (_) {
      // Tolérance réseau
    }
  }
}
