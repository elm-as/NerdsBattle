import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../auth/logic/auth_providers.dart';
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
  ref.watch(sessionProvider.select((s) => s.value?.user.id));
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
  MonetizationRepository get _repository =>
      ref.read(monetizationRepositoryProvider);

  @override
  MonetizationState build() {
    final repository = ref.watch(monetizationRepositoryProvider);
    _loadInitialState(repository);
    return const MonetizationState();
  }

  Future<void> _loadInitialState(MonetizationRepository repository) async {
    try {
      final isPremium = await repository.fetchIsPremium();
      if (!ref.mounted || state.isPremium) return;
      if (isPremium) {
        state = state.copyWith(isPremium: true);
      }
    } catch (error) {
      debugPrint('[MonetizationNotifier] Erreur chargement statut VIP: $error');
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

  /// Active le Pass Premium à vie (paiement unique vérifié avant mutation locale).
  Future<void> unlockPremiumLifetime() async {
    await _repository.saveIsPremium(true);
    if (!ref.mounted) return;
    state = state.copyWith(isPremium: true, duelsSinceLastAd: 0);
  }
}
