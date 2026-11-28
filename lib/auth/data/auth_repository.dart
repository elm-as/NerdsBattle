import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_environment.dart';

/// Accès Supabase Auth. Seule porte d'entrée vers l'authentification.
class AuthRepository {
  const AuthRepository(this._client);

  static const int defaultInitialElo = 400;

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
            'elo': defaultInitialElo,
          },
          onConflict: 'id',
        );
      } catch (error) {
        debugPrint('[AuthRepository] Profil déjà initialisé par trigger ou erreur réseau: $error');
      }
    }

    return response.session != null;
  }

  /// Envoie un e-mail de réinitialisation de mot de passe via Supabase Auth.
  Future<void> resetPasswordForEmail(String email) async {
    await _client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: AppEnvironment.oauthRedirectUrl,
    );
  }

  Future<void> signInWithGoogle() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: AppEnvironment.oauthRedirectUrl,
    );
  }

  Future<void> signOut() => _client.auth.signOut();
}
