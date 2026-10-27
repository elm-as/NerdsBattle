/// Configuration injectée à la compilation via `--dart-define-from-file=env.json`.
///
/// Aucune clé n'est versionnée : `env.json` est ignoré par git,
/// seul `env.example.json` sert de modèle.
abstract final class AppEnvironment {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Schéma de redirection OAuth partagé avec l'ancienne app Capacitor,
  /// déjà déclaré dans les URLs autorisées du projet Supabase.
  static const oauthRedirectUrl = 'com.elmascore.nerdsbattle://auth/callback';

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
