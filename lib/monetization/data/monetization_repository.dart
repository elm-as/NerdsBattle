import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Dépôt d'accès à l'état de monétisation et au statut Premium de l'élève.
/// Aucune élévation de privilège directe côté client : seul le serveur valide un achat.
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
      } catch (error) {
        debugPrint('[MonetizationRepository] Erreur lecture is_premium: $error');
      }
    }
    return _sessionIsPremium;
  }

  /// Met à jour l'état en mode hors-ligne test uniquement.
  /// En production, refuse toute activation sans vérification boutique côté serveur.
  Future<void> saveIsPremium(bool isPremium) async {
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      _sessionIsPremium = isPremium;
      return;
    }

    throw StateError(
      'Activation directe interdite : utilise verifyAndActivatePremium avec un reçu vérifié.',
    );
  }

  /// Active le statut Premium uniquement après vérification serveur d'un reçu Store.
  Future<void> verifyAndActivatePremium(String purchaseToken) async {
    final token = purchaseToken.trim();
    if (token.isEmpty) {
      throw ArgumentError('Jeton d\'achat Store manquant.');
    }
    final client = _client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      _sessionIsPremium = true;
      return;
    }

    try {
      await client.rpc(
        'verify_premium_purchase',
        params: {'p_purchase_token': token},
      );
      _sessionIsPremium = true;
    } catch (error) {
      debugPrint('[MonetizationRepository] Échec vérification achat serveur: $error');
      rethrow;
    }
  }
}
