import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(Supabase.instance.client),
);

/// Session courante, réémise à chaque connexion / déconnexion.
final sessionProvider = StreamProvider<Session?>((ref) async* {
  final repository = ref.watch(authRepositoryProvider);
  yield repository.currentSession;
  yield* repository.watchAuthChanges().map((state) => state.session);
});

/// Traduit les erreurs Supabase en messages lisibles par un élève.
String describeAuthError(Object error) {
  if (error is! AuthException) return 'Connexion impossible. Vérifie ton réseau.';
  final message = error.message.toLowerCase();
  if (message.contains('invalid login')) return 'E-mail ou mot de passe incorrect.';
  if (message.contains('already registered')) return 'Un compte existe déjà avec cet e-mail.';
  if (message.contains('password')) return 'Mot de passe trop court (6 caractères minimum).';
  return error.message;
}
