import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nerdsbattle_app/monetization/data/monetization_repository.dart';
import 'package:nerdsbattle_app/monetization/logic/monetization_providers.dart';

class _FakeMonetizationRepository extends MonetizationRepository {
  bool isPremium = false;
  bool failOnSave = false;

  @override
  Future<bool> fetchIsPremium() async => isPremium;

  @override
  Future<void> saveIsPremium(bool value) async {
    if (failOnSave) {
      throw StateError('Billing verification unavailable');
    }
    isPremium = value;
  }
}

void main() {
  group('MonetizationNotifier', () {
    late ProviderContainer container;
    late _FakeMonetizationRepository fakeRepo;

    setUp(() {
      fakeRepo = _FakeMonetizationRepository();
      container = ProviderContainer(
        overrides: [
          monetizationRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
    });

    tearDown(() => container.dispose());

    test('déclenche une pub de 5s au 3e duel pour les utilisateurs standards', () {
      final notifier = container.read(monetizationNotifierProvider.notifier);

      // Duel 1
      final ad1 = notifier.onDuelCompleted();
      expect(ad1, isFalse);
      expect(container.read(monetizationNotifierProvider).duelsSinceLastAd, 1);

      // Duel 2
      final ad2 = notifier.onDuelCompleted();
      expect(ad2, isFalse);
      expect(container.read(monetizationNotifierProvider).duelsSinceLastAd, 2);

      // Duel 3 -> Doit afficher la publicité !
      final ad3 = notifier.onDuelCompleted();
      expect(ad3, isTrue);
      expect(container.read(monetizationNotifierProvider).duelsSinceLastAd, 0);
      expect(container.read(monetizationNotifierProvider).totalAdsViewed, 1);
    });

    test('exempte totalement les membres Premium de toute publicité', () async {
      final notifier = container.read(monetizationNotifierProvider.notifier);

      // Passage en Premium
      await notifier.unlockPremiumLifetime();
      expect(container.read(monetizationNotifierProvider).isPremium, isTrue);

      // Même après 3, 6 ou 10 duels : 0 publicité
      for (var i = 0; i < 10; i++) {
        final showAd = notifier.onDuelCompleted();
        expect(showAd, isFalse);
      }
      expect(container.read(monetizationNotifierProvider).totalAdsViewed, 0);
    });

    test('ne bascule pas en Premium si la persistance échoue', () async {
      fakeRepo.failOnSave = true;
      final notifier = container.read(monetizationNotifierProvider.notifier);

      await expectLater(
        notifier.unlockPremiumLifetime(),
        throwsA(isA<StateError>()),
      );
      expect(container.read(monetizationNotifierProvider).isPremium, isFalse);
    });
  });
}
