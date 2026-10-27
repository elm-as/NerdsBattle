import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/leaderboard/data/leaderboard_entry.dart';

void main() {
  group('LeaderboardEntry', () {
    test('parse les données valides avec le rang', () {
      final json = {
        'id': 'p1',
        'name': 'Awa',
        'elo': 1750,
        'level_id': 'Terminale C',
      };
      final entry = LeaderboardEntry.fromJson(json, 1);

      expect(entry.id, 'p1');
      expect(entry.name, 'Awa');
      expect(entry.elo, 1750);
      expect(entry.levelId, 'Terminale C');
      expect(entry.rank, 1);
    });

    test('gère les valeurs nulles gracieusement', () {
      final json = {
        'id': 'p2',
        'name': null,
        'elo': null,
        'level_id': null,
      };
      final entry = LeaderboardEntry.fromJson(json, 7);

      expect(entry.id, 'p2');
      expect(entry.name, 'Élève Anonyme');
      expect(entry.elo, 1000);
      expect(entry.rank, 7);
    });
  });
}
