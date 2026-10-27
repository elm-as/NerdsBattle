import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/app_environment.dart';

/// Accès Supabase Auth. Seule porte d'entrée vers l'authentification.
class AuthRepository {
  const AuthRepository(this._client);

  final SupabaseClient _client;

  Stream<AuthState> watchAuthChanges() => _client.auth.onAuthStateChange;

  Session? get currentSession => _client.auth.currentSession;

  Future<void> signInWithEmail({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signUpWithEmail({required String email, required String password}) async {
    await _client.auth.signUp(email: email, password: password);
  }

  Future<void> signInWithGoogle() async {
    await _client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: AppEnvironment.oauthRedirectUrl,
    );
  }

  Future<void> signOut() => _client.auth.signOut();
}
