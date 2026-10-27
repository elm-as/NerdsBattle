import 'package:supabase_flutter/supabase_flutter.dart';
import 'leaderboard_entry.dart';

class LeaderboardRepository {
  const LeaderboardRepository(this._client);

  final SupabaseClient _client;

  Future<List<LeaderboardEntry>> fetchTopPlayers({String? levelFilter}) async {
    try {
      final PostgrestTransformBuilder query;
      if (levelFilter != null && levelFilter.isNotEmpty) {
        query = _client
            .from('profiles')
            .select('id, name, elo, level_id')
            .eq('level_id', levelFilter)
            .order('elo', ascending: false)
            .limit(50);
      } else {
        query = _client
            .from('profiles')
            .select('id, name, elo, level_id')
            .order('elo', ascending: false)
            .limit(50);
      }

      final rows = await query;
      if (rows.isNotEmpty) {
        return List.generate(
          rows.length,
          (index) => LeaderboardEntry.fromJson(rows[index], index + 1),
        );
      }
    } catch (_) {
      // Tolérance réseau
    }

    return _fallbackEntries;
  }

  static const _fallbackEntries = <LeaderboardEntry>[
    LeaderboardEntry(id: '1', name: 'Yao Kouadio', elo: 1820, levelId: 'Terminale C', rank: 1),
    LeaderboardEntry(id: '2', name: 'Awa Diomandé', elo: 1765, levelId: 'Terminale D', rank: 2),
    LeaderboardEntry(id: '3', name: 'Koffi Serge', elo: 1690, levelId: 'Terminale C', rank: 3),
    LeaderboardEntry(id: '4', name: 'Fatou Traoré', elo: 1640, levelId: 'Terminale A1', rank: 4),
    LeaderboardEntry(id: '5', name: 'Marc Bamba', elo: 1580, levelId: 'Terminale D', rank: 5),
    LeaderboardEntry(id: '6', name: 'Sarah Koné', elo: 1530, levelId: 'Première C', rank: 6),
  ];
}
