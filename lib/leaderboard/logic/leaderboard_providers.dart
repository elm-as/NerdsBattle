import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/leaderboard_entry.dart';
import '../data/leaderboard_repository.dart';
import '../data/school_leaderboard_entry.dart';

final leaderboardRepositoryProvider = Provider<LeaderboardRepository>(
  (ref) => LeaderboardRepository(Supabase.instance.client),
);

final leaderboardProvider = FutureProvider<List<LeaderboardEntry>>((ref) async {
  final repository = ref.watch(leaderboardRepositoryProvider);
  return repository.fetchTopPlayers();
});

final schoolLeaderboardProvider =
    FutureProvider<List<SchoolLeaderboardEntry>>((ref) async {
  final repository = ref.watch(leaderboardRepositoryProvider);
  return repository.fetchTopSchools();
});

