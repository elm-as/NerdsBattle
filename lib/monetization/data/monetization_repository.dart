import 'package:supabase_flutter/supabase_flutter.dart';

/// Dépôt d'accès à l'état de monétisation et au statut Premium de l'élève.
/// Aucun état global statique : l'instance est gérée par Riverpod.
class MonetizationRepository {
  MonetizationRepository([this._client]);

  final SupabaseClient? _client;
  bool _sessionIsPremium = false;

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
          _sessionIsPremium = (row['is_premium'] as bool?) ?? false;
          return _sessionIsPremium;
        }
      } catch (_) {
        // Tolérance réseau
      }
    }
    return _sessionIsPremium;
  }

  Future<void> saveIsPremium(bool isPremium) async {
    _sessionIsPremium = isPremium;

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
