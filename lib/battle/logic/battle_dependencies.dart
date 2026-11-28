import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../quiz/data/questions_repository.dart';
import '../data/battle_history_repository.dart';
import '../data/matchmaking_repository.dart';
import '../data/realtime_battle_service.dart';

final _supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  try {
    return Supabase.instance.client;
  } catch (_) {
    return null;
  }
});

final questionsRepositoryProvider = Provider<QuestionsRepository>((ref) {
  return QuestionsRepository(ref.watch(_supabaseClientProvider));
});

final matchmakingRepositoryProvider = Provider<MatchmakingRepository>((ref) {
  return MatchmakingRepository(ref.watch(_supabaseClientProvider));
});

final realtimeBattleServiceProvider = Provider<RealtimeBattleService>((ref) {
  final service = RealtimeBattleService(ref.watch(_supabaseClientProvider));
  ref.onDispose(service.dispose);
  return service;
});

final battleHistoryRepositoryProvider = Provider<BattleHistoryRepository>((ref) {
  return BattleHistoryRepository(ref.watch(_supabaseClientProvider));
});
