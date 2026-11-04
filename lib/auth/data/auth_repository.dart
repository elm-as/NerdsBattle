import 'package:supabase_flutter/supabase_flutter.dart';

import '../../battle/logic/elo_calculator.dart';
import '../../config/app_environment.dart';

/// Accès Supabase Auth. Seule porte d'entrée vers l'authentification.
class AuthRepository {
  const AuthRepository(this._client);

  final SupabaseClient _client;

  Stream<AuthState> watchAuthChanges() => _client.auth.onAuthStateChange;

  Session? get currentSession => _client.auth.currentSession;

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  /// Inscrit un nouvel élève avec son prénom/pseudo et initialise sa ligne `profiles`.
  /// Retourne `true` si la session est immédiatement ouverte, `false` si une confirmation e-mail est requise.
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    String? name,
  }) async {
    final trimmedName = (name != null && name.trim().isNotEmpty)
        ? name.trim()
        : email.split('@').first;

    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'name': trimmedName},
    );

    final user = response.user;
    if (user != null && response.session != null) {
      try {
        await _client.from('profiles').upsert(
          {
            'id': user.id,
            'name': trimmedName,
            'elo': EloCalculator.initialElo,
          },
          onConflict: 'id',
        );
      } catch (_) {
        // Tolérance si le trigger serveur a déjà créé la ligne
      }
    }

    return response.session != null;
  }

  Future<void> signInWithGoogle() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: AppEnvironment.oauthRedirectUrl,
    );
  }

  Future<void> signOut() => _client.auth.signOut();
}
