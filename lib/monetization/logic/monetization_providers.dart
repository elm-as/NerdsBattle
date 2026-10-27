import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/monetization_repository.dart';

class MonetizationState {
  const MonetizationState({
    this.isPremium = false,
    this.duelsSinceLastAd = 0,
    this.totalAdsViewed = 0,
  });

  final bool isPremium;
  final int duelsSinceLastAd;
  final int totalAdsViewed;

  MonetizationState copyWith({
    bool? isPremium,
    int? duelsSinceLastAd,
    int? totalAdsViewed,
  }) {
    return MonetizationState(
      isPremium: isPremium ?? this.isPremium,
      duelsSinceLastAd: duelsSinceLastAd ?? this.duelsSinceLastAd,
      totalAdsViewed: totalAdsViewed ?? this.totalAdsViewed,
    );
  }
}

final monetizationRepositoryProvider = Provider<MonetizationRepository>((ref) {
  try {
    return MonetizationRepository(Supabase.instance.client);
  } catch (_) {
    return MonetizationRepository();
  }
});

final monetizationNotifierProvider =
    NotifierProvider<MonetizationNotifier, MonetizationState>(
  MonetizationNotifier.new,
);

class MonetizationNotifier extends Notifier<MonetizationState> {
  late final MonetizationRepository _repository;

  @override
  MonetizationState build() {
    _repository = ref.watch(monetizationRepositoryProvider);
    _loadInitialState();
    return const MonetizationState();
  }

  Future<void> _loadInitialState() async {
    final isPremium = await _repository.fetchIsPremium();
    if (state.isPremium) return;
    if (isPremium) {
      state = state.copyWith(isPremium: true);
    }
  }

  /// Appelé à la fin de chaque duel.
  ///
  /// Retourne `true` s'il est temps d'afficher un spot publicitaire de 5 secondes.
  bool onDuelCompleted() {
    if (state.isPremium) return false;

    final newCount = state.duelsSinceLastAd + 1;
    if (newCount >= 3) {
      state = state.copyWith(
        duelsSinceLastAd: 0,
        totalAdsViewed: state.totalAdsViewed + 1,
      );
      return true;
    }

    state = state.copyWith(duelsSinceLastAd: newCount);
    return false;
  }

  /// Active le Pass Premium à vie (paiement unique).
  Future<void> unlockPremiumLifetime() async {
    state = state.copyWith(isPremium: true, duelsSinceLastAd: 0);
    await _repository.saveIsPremium(true);
  }
}
