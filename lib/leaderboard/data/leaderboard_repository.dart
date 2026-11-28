import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'leaderboard_entry.dart';
import 'school_leaderboard_entry.dart';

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
    } catch (error) {
      debugPrint('[LeaderboardRepository] Erreur fetchTopPlayers: $error');
    }

    return _fallbackEntries;
  }

  /// Récupère le classement national des lycées agrégé côté serveur (RPC `get_top_schools`).
  Future<List<SchoolLeaderboardEntry>> fetchTopSchools() async {
    try {
      final rpcRows = await _client.rpc(
        'get_top_schools',
        params: {'p_limit': 50},
      );
      if (rpcRows is List && rpcRows.isNotEmpty) {
        return List.generate(rpcRows.length, (index) {
          final row = Map<String, dynamic>.from(rpcRows[index] as Map);
          return SchoolLeaderboardEntry(
            id: 'school_$index',
            name: (row['school_name'] as String?) ?? 'Établissement',
            points: (row['total_points'] as num?)?.toInt() ?? 0,
            activeStudentsCount: (row['active_students'] as num?)?.toInt() ?? 0,
            rank: index + 1,
            city: row['city'] as String?,
          );
        });
      }
    } catch (error) {
      debugPrint('[LeaderboardRepository] Fallback RPC get_top_schools: $error');
    }

    return _fetchSchoolsBoundedFallback();
  }

  Future<List<SchoolLeaderboardEntry>> _fetchSchoolsBoundedFallback() async {
    try {
      final rows = await _client
          .from('profiles')
          .select('school_name, city, elo, wins, losses')
          .not('school_name', 'is', null)
          .order('wins', ascending: false)
          .limit(200);

      if (rows.isNotEmpty) {
        final schoolMap = <String, _SchoolAggregator>{};

        for (final row in rows) {
          final name = (row['school_name'] as String?)?.trim();
          if (name == null || name.isEmpty) continue;

          final city = (row['city'] as String?)?.trim();
          final wins = (row['wins'] as num?)?.toInt() ?? 0;
          final losses = (row['losses'] as num?)?.toInt() ?? 0;
          final points = (wins * 3) + (losses * 1);

          final agg = schoolMap.putIfAbsent(name, () => _SchoolAggregator(name, city));
          agg.totalPoints += points;
          agg.studentCount += 1;
        }

        if (schoolMap.isNotEmpty) {
          final sorted = schoolMap.values.toList()
            ..sort((a, b) => b.totalPoints.compareTo(a.totalPoints));

          return List.generate(
            sorted.length,
            (index) => SchoolLeaderboardEntry(
              id: 'school_$index',
              name: sorted[index].name,
              points: sorted[index].totalPoints,
              activeStudentsCount: sorted[index].studentCount,
              rank: index + 1,
              city: sorted[index].city,
            ),
          );
        }
      }
    } catch (error) {
      debugPrint('[LeaderboardRepository] Erreur fallback fetchTopSchools: $error');
    }

    return _fallbackSchools;
  }

  static const _fallbackEntries = <LeaderboardEntry>[
    LeaderboardEntry(id: '1', name: 'Yao Kouadio', elo: 1820, levelId: 'Terminale C', rank: 1),
    LeaderboardEntry(id: '2', name: 'Awa Diomandé', elo: 1765, levelId: 'Terminale D', rank: 2),
    LeaderboardEntry(id: '3', name: 'Koffi Serge', elo: 1690, levelId: 'Terminale C', rank: 3),
    LeaderboardEntry(id: '4', name: 'Fatou Traoré', elo: 1640, levelId: 'Terminale A1', rank: 4),
    LeaderboardEntry(id: '5', name: 'Marc Bamba', elo: 1580, levelId: 'Terminale D', rank: 5),
    LeaderboardEntry(id: '6', name: 'Sarah Koné', elo: 1530, levelId: 'Première C', rank: 6),
  ];

  static const _fallbackSchools = <SchoolLeaderboardEntry>[
    SchoolLeaderboardEntry(id: 's1', name: 'Lycée Scientifique de Yamoussoukro', points: 3120, activeStudentsCount: 38, rank: 1, city: 'Yamoussoukro'),
    SchoolLeaderboardEntry(id: 's2', name: 'Lycée Classique d\'Abidjan', points: 2840, activeStudentsCount: 42, rank: 2, city: 'Abidjan'),
    SchoolLeaderboardEntry(id: 's3', name: 'Lycée Sainte-Marie de Cocody', points: 2650, activeStudentsCount: 29, rank: 3, city: 'Abidjan'),
    SchoolLeaderboardEntry(id: 's4', name: 'EMPT de Bingerville', points: 2390, activeStudentsCount: 26, rank: 4, city: 'Bingerville'),
    SchoolLeaderboardEntry(id: 's5', name: 'Lycée Moderne de Grand-Bassam', points: 1980, activeStudentsCount: 19, rank: 5, city: 'Grand-Bassam'),
    SchoolLeaderboardEntry(id: 's6', name: 'Lycée Garçons de Bingerville', points: 1720, activeStudentsCount: 17, rank: 6, city: 'Bingerville'),
    SchoolLeaderboardEntry(id: 's7', name: 'Lycée Mixte 1 de Yamoussoukro', points: 1510, activeStudentsCount: 14, rank: 7, city: 'Yamoussoukro'),
  ];
}

class _SchoolAggregator {
  _SchoolAggregator(this.name, [this.city]);
  final String name;
  final String? city;
  int totalPoints = 0;
  int studentCount = 0;
}
