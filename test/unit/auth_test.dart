import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/auth/logic/auth_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('describeAuthError', () {
    test('retourne le message générique pour une erreur non-Supabase', () {
      final message = describeAuthError(Exception('Network unreachable'));
      expect(message, 'Connexion impossible. Vérifie ton réseau.');
    });

    test('détecte les identifiants invalides', () {
      const error = AuthException('Invalid login credentials');
      expect(describeAuthError(error), 'E-mail ou mot de passe incorrect.');
    });

    test('détecte un compte déjà existant', () {
      const error = AuthException('User already registered');
      expect(describeAuthError(error), 'Un compte existe déjà avec cet e-mail.');
    });

    test('détecte une exigence de mot de passe trop court', () {
      const error = AuthException('Password should be at least 6 characters');
      expect(describeAuthError(error), 'Mot de passe trop court (6 caractères minimum).');
    });
  });
}
