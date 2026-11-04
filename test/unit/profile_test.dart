import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/profile/data/player_profile.dart';

void main() {
  group('PlayerProfile.fromJson', () {
    test('parse les données valides', () {
      final json = {
        'id': 'usr_123',
        'name': 'Koffi',
        'elo': 1450,
        'level_id': 'Terminale C',
      };
      final profile = PlayerProfile.fromJson(json);

      expect(profile.id, 'usr_123');
      expect(profile.name, 'Koffi');
      expect(profile.elo, 1450);
      expect(profile.levelId, 'Terminale C');
    });

    test('utilise les valeurs par défaut en cas de champs nuls', () {
      final json = {
        'id': 'usr_456',
        'name': null,
        'elo': null,
        'level_id': null,
      };
      final profile = PlayerProfile.fromJson(json);

      expect(profile.id, 'usr_456');
      expect(profile.name, 'Élève Anonyme');
      expect(profile.elo, 1000);
      expect(profile.levelId, isNull);
      expect(profile.isProfileCompleted, isFalse);
    });

    test('détecte un profil complété avec matières et calcule le winRatio', () {
      final json = {
        'id': 'usr_789',
        'name': 'Aya',
        'elo': 1200,
        'level_id': 'terminale-c',
        'subjects': ['maths', 'physique'],
        'wins': 8,
        'losses': 2,
      };
      final profile = PlayerProfile.fromJson(json);

      expect(profile.isProfileCompleted, isTrue);
      expect(profile.winRatio, 80.0);
    });
  });
}
