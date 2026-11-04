import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/daily_progress_model.dart';
import '../data/retention_repository.dart';

final retentionRepositoryProvider = Provider<RetentionRepository>((ref) {
  try {
    return RetentionRepository(Supabase.instance.client);
  } catch (_) {
    return RetentionRepository();
  }
});

final retentionNotifierProvider =
    NotifierProvider<RetentionNotifier, DailyProgressModel>(
  RetentionNotifier.new,
);

class RetentionNotifier extends Notifier<DailyProgressModel> {
  late final RetentionRepository _repository;

  @override
  DailyProgressModel build() {
    _repository = ref.watch(retentionRepositoryProvider);
    _loadInitialState();
    return DailyProgressModel.initial(DateTime.now());
  }

  Future<void> _loadInitialState() async {
    final progress = await _repository.fetchProgress();
    state = progress;
  }

  Future<void> recordDuel() async {
    final updated = state.recordDuel(DateTime.now());
    state = updated;
    await _repository.saveProgress(updated);
  }

  Future<int> claimDailyChest() async {
    if (!state.isChestUnlocked) return 0;

    const rewardXp = 75;
    final updated = state.claimChest();
    state = updated;
    await _repository.saveProgress(updated);
    await _repository.awardBonusXp(rewardXp);
    return rewardXp;
  }

  Future<void> completeDailyChallenge() async {
    final updated = state.completeDailyChallenge();
    state = updated;
    await _repository.saveProgress(updated);
  }

  Future<void> advanceStep(int stepIndex) async {
    final updated = state.advanceStep(stepIndex);
    state = updated;
    await _repository.saveProgress(updated);
  }
}
