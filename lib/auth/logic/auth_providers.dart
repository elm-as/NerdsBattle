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

class GuestModeNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void enableGuestMode() => state = true;
  void disableGuestMode() => state = false;
}

/// Permet l'accès direct en mode invité / découverte hors-ligne.
final guestModeProvider = NotifierProvider<GuestModeNotifier, bool>(GuestModeNotifier.new);


/// Traduit les erreurs Supabase en messages lisibles par un élève.
String describeAuthError(Object error) {
  if (error is! AuthException) return 'Connexion impossible. Vérifie ton réseau.';
  final message = error.message.toLowerCase();
  if (message.contains('socketexception') ||
      message.contains('failed host lookup') ||
      message.contains('clientexception') ||
      message.contains('no address associated')) {
    return 'Connexion impossible. Vérifie ton réseau.';
  }
  if (message.contains('invalid login') || message.contains('invalid credentials')) {
    return 'E-mail ou mot de passe incorrect.';
  }
  if (message.contains('already registered') || message.contains('already exists')) {
    return 'Un compte existe déjà avec cet e-mail.';
  }
  if (message.contains('password')) return 'Mot de passe trop court (6 caractères minimum).';
  return error.message;
}

